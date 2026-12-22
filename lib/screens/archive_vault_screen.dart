import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../models/project.dart';
import '../services/archive_service.dart';
import '../services/platform_file_opener.dart';
import '../services/project_file_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import '../widgets/file_preview_dialog.dart';

class ArchiveVaultScreen extends StatefulWidget {
  final ValueChanged<Project> onOpenProject;

  const ArchiveVaultScreen({
    super.key,
    required this.onOpenProject,
  });

  @override
  State<ArchiveVaultScreen> createState() => _ArchiveVaultScreenState();
}

class _ArchiveVaultScreenState extends State<ArchiveVaultScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _industryFilter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _previewManifest(Project project) async {
    final mdPath = p.join(project.rootPath, ArchiveService.manifestMdName);
    final file = File(mdPath);
    if (!file.existsSync()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('未找到 ARCHIVE_MANIFEST.md 清单文件')),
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

  Future<void> _exportZip(Project project) async {
    final state = context.read<AppState>();
    final defaultName =
        '${Formatters.sanitizeFileName(project.archiveInfo.archiveCode.isNotEmpty ? project.archiveInfo.archiveCode : project.code)}_${Formatters.sanitizeFileName(project.name)}.zip';
    String? outputPath;
    if (PlatformFileOpener.isDesktop) {
      outputPath = await FilePicker.platform.saveFile(
        dialogTitle: '导出归档 ZIP 包',
        fileName: defaultName,
        allowedExtensions: ['zip'],
        type: FileType.custom,
      );
    } else {
      final dir = await FilePicker.platform.getDirectoryPath(
        dialogTitle: '选择 ZIP 导出保存目录',
      );
      if (dir != null) {
        outputPath = p.join(dir, defaultName);
      }
    }
    if (outputPath == null || outputPath.isEmpty || !mounted) return;
    if (!outputPath.toLowerCase().endsWith('.zip')) {
      outputPath = '$outputPath.zip';
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('正在打包归档 ZIP，请稍候...')),
      );
      final saved = await state.exportProjectZip(project, outputPath);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已导出归档包：$saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$e')),
        );
      }
    }
  }

  Future<void> _unarchive(Project project) async {
    final ok = await showConfirmDialog(
      context,
      title: '解除封存并恢复项目？',
      message: '恢复后「${project.name}」将回到进行中列表并允许继续编辑文件与节点。',
      confirmLabel: '确认恢复',
    );
    if (!ok || !mounted) return;
    await context.read<AppState>().unarchiveProject(project);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已将「${project.name}」恢复为进行中')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pColors = context.folio;
    final state = context.watch<AppState>();
    final archived = state.archivedProjects;
    final isWide = MediaQuery.of(context).size.width >= 900;

    final q = _query.trim().toLowerCase();
    final filtered = archived.where((proj) {
      if (_industryFilter != 'all' && proj.industryId != _industryFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        final match = proj.name.toLowerCase().contains(q) ||
            proj.code.toLowerCase().contains(q) ||
            proj.archiveInfo.archiveCode.toLowerCase().contains(q) ||
            proj.archiveInfo.summaryNote.toLowerCase().contains(q) ||
            proj.industryName.toLowerCase().contains(q) ||
            proj.customFields.values.any((v) => v.toLowerCase().contains(q));
        if (!match) return false;
      }
      return true;
    }).toList();

    final presentIndustries = archived.map((e) => e.industryId).toSet();
    final filterTemplates = state.allTemplates
        .where((t) => presentIndustries.contains(t.id))
        .toList();

    final totalFiles =
        archived.fold<int>(0, (sum, e) => sum + e.archiveInfo.archivedFileCount);
    final totalBytes = archived.fold<int>(
      0,
      (sum, e) => sum + e.archiveInfo.archivedTotalBytes,
    );

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            isWide ? 32 : 16,
            isWide ? 24 : 16,
            isWide ? 32 : 16,
            12,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '归档库',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '已封存 ${archived.length} 个项目 · 共 $totalFiles 个归档文件 · 累计 ${Formatters.fileSize(totalBytes)}',
                    style: TextStyle(fontSize: 12.5, color: pColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: isWide ? 320 : double.infinity,
                        child: TextField(
                          controller: _searchCtrl,
                          decoration: InputDecoration(
                            hintText: '搜索档号、项目名、结项备注或行业属性...',
                            prefixIcon: const Icon(Icons.search, size: 18),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close, size: 16),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _query = '');
                                    },
                                  )
                                : null,
                          ),
                          onChanged: (v) => setState(() => _query = v),
                        ),
                      ),
                      if (filterTemplates.isNotEmpty) ...[
                        ChoiceChip(
                          label: const Text('全部行业'),
                          selected: _industryFilter == 'all',
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) =>
                              setState(() => _industryFilter = 'all'),
                        ),
                        for (final tpl in filterTemplates)
                          ChoiceChip(
                            label: Text(tpl.name),
                            selected: _industryFilter == tpl.id,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) =>
                                setState(() => _industryFilter = tpl.id),
                          ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Divider(height: 1, color: pColors.border),
        Expanded(
          child: filtered.isEmpty
              ? EmptyStateView(
                  icon: Icons.inventory_2_outlined,
                  title: archived.isEmpty ? '归档库暂无封存项目' : '未找到匹配的归档项目',
                  subtitle:
                      '在任意项目的「结项归档」标签中完成封存后，项目会自动生成含 SHA-256 校验码的归档清单并进入此处只读保护。',
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 32 : 16,
                    vertical: 16,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      child: Column(
                        children: [
                          for (final proj in filtered)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _ArchivedProjectCard(
                                project: proj,
                                onOpen: () => widget.onOpenProject(proj),
                                onPreviewManifest: () => _previewManifest(proj),
                                onExportZip: () => _exportZip(proj),
                                onUnarchive: () => _unarchive(proj),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _ArchivedProjectCard extends StatelessWidget {
  final Project project;
  final VoidCallback onOpen;
  final VoidCallback onPreviewManifest;
  final VoidCallback onExportZip;
  final VoidCallback onUnarchive;

  const _ArchivedProjectCard({
    required this.project,
    required this.onOpen,
    required this.onPreviewManifest,
    required this.onExportZip,
    required this.onUnarchive,
  });

  @override
  Widget build(BuildContext context) {
    final pColors = context.folio;
    final tpl = context.watch<AppState>().templateForProject(project);
    final info = project.archiveInfo;

    return HairlineCard(
      onTap: onOpen,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IndustryBadge(template: tpl, showIcon: true),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline, size: 12, color: pColors.textMuted),
                    const SizedBox(width: 4),
                    Text(
                      info.archiveCode.isNotEmpty ? info.archiveCode : project.code,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontFamily: 'monospace',
                        color: pColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '封存于 ${Formatters.date(info.archivedAt)}',
                style: TextStyle(
                  fontSize: 12,
                  color: pColors.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            project.name,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: pColors.textPrimary,
            ),
          ),
          if (info.summaryNote.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              info.summaryNote,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: pColors.textSecondary),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${info.archivedFileCount} 个文件 · ${Formatters.fileSize(info.archivedTotalBytes)}',
                style: TextStyle(fontSize: 12, color: pColors.textMuted),
              ),
              const SizedBox(width: 4),
              OutlinedButton.icon(
                onPressed: onPreviewManifest,
                icon: const Icon(Icons.description_outlined, size: 15),
                label: const Text('归档清单'),
              ),
              OutlinedButton.icon(
                onPressed: onExportZip,
                icon: const Icon(Icons.archive_outlined, size: 15),
                label: const Text('导出 ZIP'),
              ),
              if (PlatformFileOpener.isDesktop)
                TextButton.icon(
                  onPressed: () =>
                      PlatformFileOpener.revealInFolder(project.rootPath),
                  icon: const Icon(Icons.folder_open_outlined, size: 15),
                  label: const Text('打开目录'),
                ),
              TextButton.icon(
                onPressed: onUnarchive,
                icon: const Icon(Icons.lock_open_outlined, size: 15),
                label: const Text('解封恢复'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
