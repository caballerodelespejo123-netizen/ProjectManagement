import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/project.dart';
import '../../services/platform_file_opener.dart';
import '../../services/project_file_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/file_preview_dialog.dart';

class FilesTab extends StatefulWidget {
  final Project project;

  const FilesTab({super.key, required this.project});

  @override
  State<FilesTab> createState() => _FilesTabState();
}

class _FilesTabState extends State<FilesTab> {
  static const List<String> _presetTags = [
    '核心交付',
    '定稿',
    '待审核',
    '初稿',
    '参考资料',
  ];

  final _searchCtrl = TextEditingController();
  String _currentRelDir = '';
  String _searchQuery = '';
  String? _tagFilter;
  bool _pinnedOnly = false;

  bool _loading = true;
  List<ProjectFsEntry> _entries = const [];
  List<String> _allSubdirs = const [];
  ProjectFolderStats _stats = const ProjectFolderStats(
    fileCount: 0,
    directoryCount: 0,
    totalBytes: 0,
  );

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant FilesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.project.id != widget.project.id ||
        oldWidget.project.rootPath != widget.project.rootPath) {
      _currentRelDir = '';
      _reload();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool get _isSearchMode =>
      _searchQuery.trim().isNotEmpty || _tagFilter != null || _pinnedOnly;

  Future<void> _reload() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ProjectFileService.listAllSubdirectories(widget.project.rootPath),
        ProjectFileService.computeStats(widget.project.rootPath),
        if (_isSearchMode)
          ProjectFileService.searchFiles(
            widget.project,
            query: _searchQuery,
            tagFilter: _tagFilter,
            pinnedOnly: _pinnedOnly,
          )
        else
          ProjectFileService.listDirectory(
            widget.project.rootPath,
            relativeDir: _currentRelDir,
          ),
      ]);
      if (mounted) {
        setState(() {
          _allSubdirs = results[0] as List<String>;
          _stats = results[1] as ProjectFolderStats;
          _entries = results[2] as List<ProjectFsEntry>;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _importFiles() async {
    if (widget.project.isReadOnly) return;
    final picked = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      dialogTitle: '选择要导入到当前目录的项目文件',
    );
    if (picked == null || picked.files.isEmpty || !mounted) return;
    final paths = picked.files
        .map((f) => f.path)
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toList();
    if (paths.isEmpty) return;

    final imported = await ProjectFileService.importFiles(
      projectRoot: widget.project.rootPath,
      relativeTargetDir: _currentRelDir,
      sourceFilePaths: paths,
    );
    await _reload();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已导入 ${imported.length} 个文件')),
      );
    }
  }

  Future<void> _createFolder() async {
    if (widget.project.isReadOnly) return;
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建文件夹', style: TextStyle(fontSize: 16)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: '文件夹名称',
            hintText: '例如：01_终版图纸 / 第03话分镜',
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('创建'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.trim().isEmpty || !mounted) return;
    try {
      await ProjectFileService.createFolder(
        projectRoot: widget.project.rootPath,
        relativeParentDir: _currentRelDir,
        folderName: name,
      );
      await _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('创建失败：$e')));
      }
    }
  }

  Future<void> _createNote() async {
    if (widget.project.isReadOnly) return;
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建 Markdown 笔记', style: TextStyle(fontSize: 16)),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: '文件名',
                  hintText: '如：会议纪要 / 剧情大纲 / 审图意见',
                  suffixText: '.md',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bodyCtrl,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: '正文内容（支持 Markdown）',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('保存文件'),
          ),
        ],
      ),
    );
    final title = titleCtrl.text.trim();
    final body = bodyCtrl.text;
    titleCtrl.dispose();
    bodyCtrl.dispose();

    if (created != true || title.isEmpty || !mounted) return;
    try {
      await ProjectFileService.createMarkdownNote(
        projectRoot: widget.project.rootPath,
        relativeParentDir: _currentRelDir,
        fileName: title,
        initialContent: body.isEmpty ? '# $title\n\n' : body,
      );
      await _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('新建失败：$e')));
      }
    }
  }

  Future<void> _scaffoldMissingFolders() async {
    if (widget.project.isReadOnly) return;
    final count = await context
        .read<AppState>()
        .scaffoldMissingTemplateFolders(widget.project);
    await _reload();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count > 0 ? '已按行业模板补全 $count 个标准目录' : '行业标准目录已完整，无需补全',
          ),
        ),
      );
    }
  }

  Future<void> _openEntry(ProjectFsEntry entry) async {
    if (entry.isDirectory) {
      setState(() {
        _currentRelDir = entry.relativePath;
        _searchCtrl.clear();
        _searchQuery = '';
        _tagFilter = null;
        _pinnedOnly = false;
      });
      await _reload();
      return;
    }

    if (ProjectFileService.isImageExtension(entry.extension) ||
        ProjectFileService.isTextExtension(entry.extension)) {
      final changed = await showDialog<bool>(
        context: context,
        builder: (_) => FilePreviewDialog(
          entry: entry,
          readOnly: widget.project.isReadOnly,
        ),
      );
      if (changed == true) {
        await _reload();
      }
    } else {
      final err = await PlatformFileOpener.openFile(entry.fullPath);
      if (err != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  Future<void> _editMetadata(ProjectFsEntry entry) async {
    final state = context.read<AppState>();
    final latestProject = state.projectById(widget.project.id) ?? widget.project;
    final current = latestProject.fileMetadata[entry.relativePath] ??
        FileMetadata(relativePath: entry.relativePath);

    final versionCtrl = TextEditingController(text: current.version);
    final noteCtrl = TextEditingController(text: current.note);
    final selectedTags = Set<String>.from(current.tags);
    var pinned = current.pinned;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
            '标记文件信息 · ${entry.name}',
            style: const TextStyle(fontSize: 15.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: versionCtrl,
                  decoration: const InputDecoration(
                    labelText: '版本标记（可选）',
                    hintText: '如 v1.0 / Rev.B / 终稿',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '状态标签',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tag in _presetTags)
                      FilterChip(
                        label: Text(tag),
                        selected: selectedTags.contains(tag),
                        visualDensity: VisualDensity.compact,
                        onSelected: (v) => setLocal(() {
                          if (v) {
                            selectedTags.add(tag);
                          } else {
                            selectedTags.remove(tag);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: '文件说明 / 备注',
                    hintText: '说明用途、修改点或审签状态',
                  ),
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: pinned,
                  onChanged: (v) => setLocal(() => pinned = v ?? false),
                  title: const Text('星标置顶（重要交付物）', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );

    final version = versionCtrl.text.trim();
    final note = noteCtrl.text.trim();
    versionCtrl.dispose();
    noteCtrl.dispose();

    if (saved == true && mounted) {
      await state.upsertFileMetadata(
        latestProject,
        FileMetadata(
          relativePath: entry.relativePath,
          version: version,
          tags: selectedTags.toList(),
          note: note,
          pinned: pinned,
        ),
      );
      if (_isSearchMode) await _reload();
    }
  }

  Future<void> _renameEntry(ProjectFsEntry entry) async {
    if (widget.project.isReadOnly) return;
    final ctrl = TextEditingController(text: entry.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重命名', style: TextStyle(fontSize: 16)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: '新名称'),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('确认'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (newName == null || newName.trim().isEmpty || !mounted) return;
    try {
      final newRel = await ProjectFileService.renameEntry(
        projectRoot: widget.project.rootPath,
        entry: entry,
        newName: newName,
      );
      if (mounted) {
        final state = context.read<AppState>();
        final latest = state.projectById(widget.project.id) ?? widget.project;
        await state.syncFileMetadataAfterRename(latest, entry.relativePath, newRel);
      }
      await _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('重命名失败：$e')));
      }
    }
  }

  Future<void> _moveEntry(ProjectFsEntry entry) async {
    if (widget.project.isReadOnly) return;
    final destinations = ['', ..._allSubdirs]
        .where((d) => d != entry.relativePath && !d.startsWith('${entry.relativePath}/'))
        .toList();

    final target = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('移动「${entry.name}」至目录', style: const TextStyle(fontSize: 15.5)),
        content: SizedBox(
          width: 400,
          height: 320,
          child: ListView.builder(
            itemCount: destinations.length,
            itemBuilder: (_, idx) {
              final dir = destinations[idx];
              return ListTile(
                dense: true,
                leading: const Icon(Icons.folder_outlined, size: 18),
                title: Text(dir.isEmpty ? '项目根目录 (/)' : dir),
                onTap: () => Navigator.of(ctx).pop(dir),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
        ],
      ),
    );
    if (target == null || !mounted) return;
    try {
      final newRel = await ProjectFileService.moveFile(
        projectRoot: widget.project.rootPath,
        entry: entry,
        targetRelativeDir: target,
      );
      if (mounted) {
        final state = context.read<AppState>();
        final latest = state.projectById(widget.project.id) ?? widget.project;
        await state.syncFileMetadataAfterRename(latest, entry.relativePath, newRel);
      }
      await _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('移动失败：$e')));
      }
    }
  }

  Future<void> _deleteEntry(ProjectFsEntry entry) async {
    if (widget.project.isReadOnly) return;
    final ok = await showConfirmDialog(
      context,
      title: '确认删除${entry.isDirectory ? '文件夹' : '文件'}？',
      message: '将从磁盘永久删除「${entry.name}」${entry.isDirectory ? '及其中的全部内容' : ''}，此操作不可撤销。',
      confirmLabel: '永久删除',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ProjectFileService.deleteEntry(entry);
      if (mounted) {
        final state = context.read<AppState>();
        final latest = state.projectById(widget.project.id) ?? widget.project;
        await state.removeFileMetadataForPath(latest, entry.relativePath);
      }
      await _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('删除失败：$e')));
      }
    }
  }

  IconData _fileIcon(ProjectFsEntry entry) {
    if (entry.isDirectory) return Icons.folder_outlined;
    final ext = entry.extension;
    if (ProjectFileService.isImageExtension(ext)) return Icons.image_outlined;
    if (ext == '.pdf') return Icons.picture_as_pdf_outlined;
    if ({'.doc', '.docx', '.odt', '.rtf', '.md', '.txt'}.contains(ext)) {
      return Icons.description_outlined;
    }
    if ({'.xls', '.xlsx', '.csv', '.ods'}.contains(ext)) {
      return Icons.table_chart_outlined;
    }
    if ({'.ppt', '.pptx', '.key'}.contains(ext)) {
      return Icons.slideshow_outlined;
    }
    if ({'.zip', '.rar', '.7z', '.tar', '.gz'}.contains(ext)) {
      return Icons.folder_zip_outlined;
    }
    if ({'.mp4', '.mov', '.mkv', '.avi', '.webm'}.contains(ext)) {
      return Icons.movie_outlined;
    }
    if ({'.mp3', '.wav', '.flac', '.ogg', '.aac'}.contains(ext)) {
      return Icons.audio_file_outlined;
    }
    if ({'.dwg', '.dxf', '.step', '.stp', '.blend', '.fbx', '.obj', '.psd', '.ai', '.csp', '.fig'}
        .contains(ext)) {
      return Icons.design_services_outlined;
    }
    return Icons.insert_drive_file_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final project = state.projectById(widget.project.id) ?? widget.project;
    final readOnly = project.isReadOnly;
    final isWide = MediaQuery.of(context).size.width >= 860;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isWide) ...[
          _buildFolderSidebar(p),
          VerticalDivider(width: 1, color: p.border),
        ],
        Expanded(
          child: Column(
            children: [
              // Toolbar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: _buildBreadcrumbs(p)),
                        Text(
                          '${_stats.fileCount} 文件 · ${Formatters.fileSize(_stats.totalBytes)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (!readOnly) ...[
                          FilledButton.icon(
                            onPressed: _importFiles,
                            icon: const Icon(Icons.upload_file_outlined, size: 16),
                            label: const Text('导入文件'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _createFolder,
                            icon: const Icon(
                              Icons.create_new_folder_outlined,
                              size: 16,
                            ),
                            label: const Text('新建目录'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _createNote,
                            icon: const Icon(Icons.note_add_outlined, size: 16),
                            label: const Text('新建笔记'),
                          ),
                          if (project.storageMode == StorageMode.bound)
                            TextButton.icon(
                              onPressed: _scaffoldMissingFolders,
                              icon: const Icon(Icons.auto_fix_high_outlined, size: 15),
                              label: const Text('补全行业目录'),
                            ),
                        ] else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceSubtle,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.lock_outline, size: 14, color: p.textMuted),
                                const SizedBox(width: 6),
                                Text(
                                  '已封存归档（只读保护）',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        SizedBox(
                          width: isWide ? 220 : 180,
                          child: TextField(
                            controller: _searchCtrl,
                            decoration: InputDecoration(
                              hintText: '搜索项目内文件...',
                              prefixIcon: const Icon(Icons.search, size: 16),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close, size: 15),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _searchQuery = '');
                                        _reload();
                                      },
                                    )
                                  : null,
                            ),
                            onChanged: (v) {
                              setState(() => _searchQuery = v);
                              _reload();
                            },
                          ),
                        ),
                        IconButton(
                          tooltip: '刷新文件列表',
                          icon: const Icon(Icons.refresh_outlined, size: 18),
                          onPressed: _reload,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('星标重要'),
                            selected: _pinnedOnly,
                            visualDensity: VisualDensity.compact,
                            onSelected: (v) {
                              setState(() => _pinnedOnly = v);
                              _reload();
                            },
                          ),
                          const SizedBox(width: 6),
                          for (final tag in _presetTags)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(tag),
                                selected: _tagFilter == tag,
                                visualDensity: VisualDensity.compact,
                                onSelected: (sel) {
                                  setState(() => _tagFilter = sel ? tag : null);
                                  _reload();
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: p.border),

              // Entries List
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : _entries.isEmpty
                        ? EmptyStateView(
                            icon: _isSearchMode
                                ? Icons.search_off_outlined
                                : Icons.folder_open_outlined,
                            title: _isSearchMode ? '未找到匹配的文件' : '此目录暂时为空',
                            subtitle: _isSearchMode
                                ? '尝试清除关键词或标签筛选。'
                                : '点击「导入文件」将图纸、稿件、凭证、素材放入此处，或直接在系统文件管理器中拖入文件。',
                            action: (!readOnly && !_isSearchMode)
                                ? FilledButton.icon(
                                    onPressed: _importFiles,
                                    icon: const Icon(
                                      Icons.upload_file_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('导入文件'),
                                  )
                                : null,
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            itemCount: _entries.length,
                            separatorBuilder: (_, _) =>
                                Divider(height: 1, color: p.border),
                            itemBuilder: (_, idx) {
                              final entry = _entries[idx];
                              final meta =
                                  project.fileMetadata[entry.relativePath];
                              return _buildEntryRow(
                                context,
                                p,
                                entry,
                                meta,
                                readOnly,
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFolderSidebar(FolioPalette p) {
    return SizedBox(
      width: 224,
      child: Container(
        color: p.surface,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
              child: Text(
                '项目目录树',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: p.textMuted,
                ),
              ),
            ),
            _folderTreeItem(p, '', '根目录 (/)', 0),
            for (final dir in _allSubdirs)
              _folderTreeItem(
                p,
                dir,
                dir.split('/').last,
                dir.split('/').length,
              ),
          ],
        ),
      ),
    );
  }

  Widget _folderTreeItem(FolioPalette p, String relPath, String label, int depth) {
    final selected = !_isSearchMode && _currentRelDir == relPath;
    return InkWell(
      onTap: () {
        setState(() {
          _currentRelDir = relPath;
          _searchCtrl.clear();
          _searchQuery = '';
          _tagFilter = null;
          _pinnedOnly = false;
        });
        _reload();
      },
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: EdgeInsets.fromLTRB(8 + depth * 12.0, 7, 8, 7),
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          color: selected ? p.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.folder_open : Icons.folder_outlined,
              size: 16,
              color: selected ? p.textPrimary : p.textMuted,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? p.textPrimary : p.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreadcrumbs(FolioPalette p) {
    if (_isSearchMode) {
      return Text(
        '全局文件筛选结果 (${_entries.length})',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      );
    }
    final segments = _currentRelDir.isEmpty
        ? const <String>[]
        : _currentRelDir.split('/').where((s) => s.isNotEmpty).toList();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          InkWell(
            onTap: () {
              setState(() => _currentRelDir = '');
              _reload();
            },
            borderRadius: BorderRadius.circular(5),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              child: Text(
                '项目根目录',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      segments.isEmpty ? FontWeight.w600 : FontWeight.w400,
                  color: segments.isEmpty ? p.textPrimary : p.textSecondary,
                ),
              ),
            ),
          ),
          for (var i = 0; i < segments.length; i++) ...[
            Icon(Icons.chevron_right, size: 15, color: p.textMuted),
            InkWell(
              onTap: () {
                setState(
                  () => _currentRelDir = segments.sublist(0, i + 1).join('/'),
                );
                _reload();
              },
              borderRadius: BorderRadius.circular(5),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                child: Text(
                  segments[i],
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: i == segments.length - 1
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: i == segments.length - 1
                        ? p.textPrimary
                        : p.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEntryRow(
    BuildContext context,
    FolioPalette p,
    ProjectFsEntry entry,
    FileMetadata? meta,
    bool readOnly,
  ) {
    return InkWell(
      onTap: () => _openEntry(entry),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Row(
          children: [
            Icon(
              _fileIcon(entry),
              size: 20,
              color: entry.isDirectory ? p.textPrimary : p.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (meta?.pinned == true) ...[
                        Icon(Icons.star_rounded, size: 14, color: p.warning),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          entry.name,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: entry.isDirectory
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: p.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (meta != null && meta.version.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceSubtle,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: p.border),
                          ),
                          child: Text(
                            meta.version,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontFamily: 'monospace',
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (_isSearchMode)
                        Text(
                          entry.relativePath,
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                        ),
                      if (!entry.isDirectory)
                        Text(
                          Formatters.fileSize(entry.sizeBytes),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      Text(
                        Formatters.dateTime(entry.modifiedAt),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (meta != null)
                        for (final tag in meta.tags)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceSubtle,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                      if (meta != null && meta.note.isNotEmpty)
                        Text(
                          '· ${meta.note}',
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_horiz, size: 18, color: p.textMuted),
              onSelected: (action) {
                switch (action) {
                  case 'open':
                    _openEntry(entry);
                    break;
                  case 'external':
                    PlatformFileOpener.openFile(entry.fullPath);
                    break;
                  case 'reveal':
                    PlatformFileOpener.revealInFolder(entry.fullPath);
                    break;
                  case 'meta':
                    _editMetadata(entry);
                    break;
                  case 'rename':
                    _renameEntry(entry);
                    break;
                  case 'move':
                    _moveEntry(entry);
                    break;
                  case 'delete':
                    _deleteEntry(entry);
                    break;
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'open',
                  child: Text(entry.isDirectory ? '进入目录' : '预览 / 打开'),
                ),
                if (!entry.isDirectory)
                  const PopupMenuItem(
                    value: 'external',
                    child: Text('使用系统软件打开'),
                  ),
                if (PlatformFileOpener.isDesktop)
                  const PopupMenuItem(
                    value: 'reveal',
                    child: Text('在系统文件夹中显示'),
                  ),
                if (!readOnly) ...[
                  const PopupMenuDivider(),
                  if (!entry.isDirectory)
                    const PopupMenuItem(
                      value: 'meta',
                      child: Text('标记版本 / 标签 / 备注'),
                    ),
                  const PopupMenuItem(value: 'rename', child: Text('重命名')),
                  const PopupMenuItem(value: 'move', child: Text('移动到目录...')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('删除', style: TextStyle(color: p.danger)),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
