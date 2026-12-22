import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/project.dart';
import '../../services/archive_service.dart';
import '../../services/platform_file_opener.dart';
import '../../services/project_file_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/file_preview_dialog.dart';

class ArchiveTab extends StatefulWidget {
  final Project project;

  const ArchiveTab({super.key, required this.project});

  @override
  State<ArchiveTab> createState() => _ArchiveTabState();
}

class _ArchiveTabState extends State<ArchiveTab> {
  final _uuid = const Uuid();
  late final TextEditingController _summaryCtrl;
  final _newCheckCtrl = TextEditingController();

  ProjectFolderStats _stats = const ProjectFolderStats(
    fileCount: 0,
    directoryCount: 0,
    totalBytes: 0,
  );
  bool _loadingStats = true;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    _summaryCtrl =
        TextEditingController(text: widget.project.archiveInfo.summaryNote);
    _loadStats();
  }

  @override
  void didUpdateWidget(covariant ArchiveTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.project.id != widget.project.id ||
        oldWidget.project.rootPath != widget.project.rootPath) {
      _summaryCtrl.text = widget.project.archiveInfo.summaryNote;
      _loadStats();
    }
  }

  @override
  void dispose() {
    _summaryCtrl.dispose();
    _newCheckCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    setState(() => _loadingStats = true);
    final s = await ProjectFileService.computeStats(widget.project.rootPath);
    if (mounted) {
      setState(() {
        _stats = s;
        _loadingStats = false;
      });
    }
  }

  Project _latest(BuildContext context) =>
      context.read<AppState>().projectById(widget.project.id) ?? widget.project;

  Future<void> _addChecklistItem() async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;
    final label = _newCheckCtrl.text.trim();
    if (label.isEmpty) return;
    _newCheckCtrl.clear();
    final updated = [
      ...proj.archiveInfo.checklist,
      ArchiveCheckItem(id: _uuid.v4(), label: label),
    ];
    await context.read<AppState>().updateProject(
          proj.copyWith(
            archiveInfo: proj.archiveInfo.copyWith(checklist: updated),
          ),
        );
  }

  Future<void> _sealProject() async {
    final state = context.read<AppState>();
    final proj = _latest(context);
    final unchecked =
        proj.archiveInfo.checklist.where((c) => !c.checked).length;

    final uncheckedNote =
        unchecked > 0 ? '当前仍有 $unchecked 项归档核对清单未勾选。\n\n' : '';
    final moveNote = proj.storageMode == StorageMode.managed &&
            state.config.moveManagedToArchiveFolder
        ? '\n托管项目文件夹将自动整理移入 `_归档库/${DateTime.now().year}`。'
        : '';

    final confirmed = await showConfirmDialog(
      context,
      title: '确认完成并封存归档？',
      message:
          '$uncheckedNote封存后将自动计算全部文件的 SHA-256 校验码，生成 `ARCHIVE_MANIFEST.md` 归档清单，并将项目设为只读保护状态。$moveNote',
      confirmLabel: '确认封存归档',
    );
    if (!confirmed || !mounted) return;

    setState(() => _processing = true);
    try {
      final result = await state.sealAndArchiveProject(
        proj,
        summaryNote: _summaryCtrl.text.trim(),
      );
      await _loadStats();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '归档完成！档号 ${result.updatedProject.archiveInfo.archiveCode}（共 ${result.fileCount} 个文件）',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('归档失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _unarchive() async {
    final proj = _latest(context);
    final ok = await showConfirmDialog(
      context,
      title: '解除封存保护？',
      message: '解除封存后项目将恢复为「进行中」，可再次编辑文件、规划与时间节点。',
      confirmLabel: '解除封存',
    );
    if (!ok || !mounted) return;
    await context.read<AppState>().unarchiveProject(proj);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已解除封存，项目恢复为进行中')));
    }
  }

  Future<void> _previewManifest() async {
    final proj = _latest(context);
    final mdPath = p.join(proj.rootPath, ArchiveService.manifestMdName);
    final file = File(mdPath);
    if (!file.existsSync()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('尚未生成归档清单，请先执行封存归档')),
        );
      }
      return;
    }
    final stat = await file.stat();
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (_) => FilePreviewDialog(
        readOnly: true,
        entry: ProjectFsEntry(
          name: ArchiveService.manifestMdName,
          fullPath: mdPath,
          relativePath: ArchiveService.manifestMdName,
          isDirectory: false,
          sizeBytes: stat.size,
          modifiedAt: stat.modified,
          extension: '.md',
        ),
      ),
    );
  }

  Future<void> _exportZip() async {
    final state = context.read<AppState>();
    final proj = _latest(context);
    final code = proj.archiveInfo.archiveCode.isNotEmpty
        ? proj.archiveInfo.archiveCode
        : proj.code;
    final defaultName =
        '${Formatters.sanitizeFileName(code)}_${Formatters.sanitizeFileName(proj.name)}.zip';

    String? outputPath;
    if (PlatformFileOpener.isDesktop) {
      outputPath = await FilePicker.platform.saveFile(
        dialogTitle: '导出项目归档 ZIP 包',
        fileName: defaultName,
        allowedExtensions: ['zip'],
        type: FileType.custom,
      );
    } else {
      final dir = await FilePicker.platform.getDirectoryPath(
        dialogTitle: '选择 ZIP 归档包保存目录',
      );
      if (dir != null) outputPath = p.join(dir, defaultName);
    }

    if (outputPath == null || outputPath.isEmpty || !mounted) return;
    if (!outputPath.toLowerCase().endsWith('.zip')) {
      outputPath = '$outputPath.zip';
    }

    setState(() => _processing = true);
    try {
      final saved = await state.exportProjectZip(proj, outputPath);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('ZIP 归档包已导出至：$saved')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('导出失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pColors = context.folio;
    final state = context.watch<AppState>();
    final project = state.projectById(widget.project.id) ?? widget.project;
    final info = project.archiveInfo;
    final readOnly = project.isReadOnly;
    final isWide = MediaQuery.of(context).size.width >= 900;

    final doneMilestones =
        project.milestones.where((m) => m.status == MilestoneStatus.done).length;
    final checkedCount = info.checklist.where((c) => c.checked).length;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 28 : 16,
        vertical: 18,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Archived Status Banner
              if (project.isArchived) ...[
                HairlineCard(
                  backgroundColor: pColors.surface,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.verified_outlined,
                            size: 20,
                            color: pColors.success,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '该项目已完成封存归档',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: pColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: pColors.canvas,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: pColors.border),
                            ),
                            child: Text(
                              info.archiveCode,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '封存时间：${Formatters.dateTime(info.archivedAt)} · 归档快照：${info.archivedFileCount} 个文件 (${Formatters.fileSize(info.archivedTotalBytes)})',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: pColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: _processing ? null : _exportZip,
                            icon: const Icon(Icons.archive_outlined, size: 16),
                            label: Text(_processing ? '打包中...' : '导出便携 ZIP 包'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _previewManifest,
                            icon: const Icon(
                              Icons.description_outlined,
                              size: 16,
                            ),
                            label: const Text('查看归档清单'),
                          ),
                          if (PlatformFileOpener.isDesktop)
                            OutlinedButton.icon(
                              onPressed: () => PlatformFileOpener.revealInFolder(
                                project.rootPath,
                              ),
                              icon: const Icon(
                                Icons.folder_open_outlined,
                                size: 16,
                              ),
                              label: const Text('打开归档目录'),
                            ),
                          TextButton.icon(
                            onPressed: _unarchive,
                            icon: const Icon(Icons.lock_open_outlined, size: 16),
                            label: const Text('解除封存'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Snapshot Summary Stats
              HairlineCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: '项目文件与完成度快照',
                      subtitle: project.rootPath,
                      trailing: IconButton(
                        tooltip: '重新统计磁盘文件',
                        icon: const Icon(Icons.refresh_outlined, size: 18),
                        onPressed: _loadStats,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 24,
                      runSpacing: 12,
                      children: [
                        _statItem(
                          pColors,
                          '文件总数',
                          _loadingStats ? '...' : '${_stats.fileCount}',
                        ),
                        _statItem(
                          pColors,
                          '子目录数',
                          _loadingStats ? '...' : '${_stats.directoryCount}',
                        ),
                        _statItem(
                          pColors,
                          '占用空间',
                          _loadingStats
                              ? '...'
                              : Formatters.fileSize(_stats.totalBytes),
                        ),
                        _statItem(
                          pColors,
                          '节点完成',
                          '$doneMilestones / ${project.milestones.length}',
                        ),
                        _statItem(
                          pColors,
                          '核对清单',
                          '$checkedCount / ${info.checklist.length}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Readiness Checklist
              HairlineCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: '结项归档核对清单',
                      subtitle: '依据「${project.industryName}」行业规范预置，确保归档材料完整可查',
                    ),
                    const SizedBox(height: 10),
                    for (final item in info.checklist)
                      Row(
                        children: [
                          Checkbox(
                            value: item.checked,
                            visualDensity: VisualDensity.compact,
                            onChanged: readOnly
                                ? null
                                : (v) async {
                                    final next = info.checklist
                                        .map(
                                          (c) => c.id == item.id
                                              ? c.copyWith(checked: v ?? false)
                                              : c,
                                        )
                                        .toList();
                                    await state.updateProject(
                                      project.copyWith(
                                        archiveInfo:
                                            info.copyWith(checklist: next),
                                      ),
                                    );
                                  },
                          ),
                          Expanded(
                            child: Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: item.checked
                                    ? pColors.textMuted
                                    : pColors.textPrimary,
                              ),
                            ),
                          ),
                          if (!readOnly)
                            IconButton(
                              icon: Icon(
                                Icons.close,
                                size: 15,
                                color: pColors.textMuted,
                              ),
                              onPressed: () async {
                                final next = info.checklist
                                    .where((c) => c.id != item.id)
                                    .toList();
                                await state.updateProject(
                                  project.copyWith(
                                    archiveInfo: info.copyWith(checklist: next),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    if (!readOnly) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _newCheckCtrl,
                              decoration: const InputDecoration(
                                hintText: '追加自定义归档核对项...',
                              ),
                              onSubmitted: (_) => _addChecklistItem(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _addChecklistItem,
                            child: const Text('添加'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Summary Note & Seal Action
              HairlineCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: '结项总结与归档备注',
                      subtitle: '将一并写入 ARCHIVE_MANIFEST.md 永久留存',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _summaryCtrl,
                      enabled: !readOnly,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: '记录最终交付结果、版本说明、遗留事项或经验复盘...',
                      ),
                    ),
                    if (!project.isArchived) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: _processing ? null : _sealProject,
                            icon: const Icon(Icons.inventory_2_outlined, size: 16),
                            label: Text(
                              _processing ? '正在校验并封存...' : '封存归档并生成清单',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _processing ? null : _exportZip,
                            icon: const Icon(Icons.folder_zip_outlined, size: 16),
                            label: const Text('仅导出 ZIP 备份'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statItem(FolioPalette p, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11.5, color: p.textMuted)),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
