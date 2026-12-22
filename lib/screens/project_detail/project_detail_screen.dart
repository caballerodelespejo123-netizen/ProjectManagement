import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/project.dart';
import '../../services/platform_file_opener.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';
import 'archive_tab.dart';
import 'files_tab.dart';
import 'plan_tab.dart';
import 'timeline_tab.dart';

class ProjectDetailScreen extends StatefulWidget {
  final String projectId;
  final int initialTab;
  final VoidCallback onBack;

  const ProjectDetailScreen({
    super.key,
    required this.projectId,
    this.initialTab = 0,
    required this.onBack,
  });

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
  }

  @override
  void didUpdateWidget(covariant ProjectDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _tabController.animateTo(widget.initialTab.clamp(0, 3));
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _renameProject(Project project) async {
    if (project.isReadOnly) return;
    final ctrl = TextEditingController(text: project.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重命名项目', style: TextStyle(fontSize: 16)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: '项目名称'),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (newName != null && newName.trim().isNotEmpty && mounted) {
      await context
          .read<AppState>()
          .updateProject(project.copyWith(name: newName.trim()));
    }
  }

  Future<void> _deleteProject(Project project) async {
    final p = context.folio;
    var deleteFiles = false;
    final canDeleteFiles = project.storageMode == StorageMode.managed;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('移除或删除项目？', style: TextStyle(fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                canDeleteFiles
                    ? '默认仅移除项目索引（保留磁盘上的全部项目文件），或勾选同时永久删除文件夹。'
                    : '此项目为绑定已有目录模式，解除绑定只会移除 .folio 索引，绝不删除你的原始文件。',
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
              if (canDeleteFiles) ...[
                const SizedBox(height: 10),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: deleteFiles,
                  onChanged: (v) => setLocal(() => deleteFiles = v ?? false),
                  title: Text(
                    '同时从磁盘永久删除项目文件夹及其全部文件',
                    style: TextStyle(fontSize: 12.5, color: p.danger),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: p.danger,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(deleteFiles ? '永久删除' : '确认移除'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      await context
          .read<AppState>()
          .deleteProject(project, deleteFilesOnDisk: deleteFiles);
      widget.onBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final project = state.projectById(widget.projectId);

    if (project == null) {
      return EmptyStateView(
        icon: Icons.folder_off_outlined,
        title: '项目不存在或已被移除',
        subtitle: '请返回项目列表重新选择。',
        action: OutlinedButton(
          onPressed: widget.onBack,
          child: const Text('返回'),
        ),
      );
    }

    final template = state.templateForProject(project);
    final isWide = MediaQuery.of(context).size.width >= 760;

    return Column(
      children: [
        // Clean Minimalist Header
        Padding(
          padding: EdgeInsets.fromLTRB(
            isWide ? 24 : 10,
            isWide ? 16 : 8,
            isWide ? 24 : 10,
            6,
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: '返回',
                icon: const Icon(Icons.arrow_back, size: 20),
                onPressed: widget.onBack,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IndustryBadge(template: template, showIcon: true),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '${project.code} · ${project.storageMode.label}',
                            style: TextStyle(fontSize: 11.5, color: p.textMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            project.name,
                            style: TextStyle(
                              fontSize: isWide ? 18 : 16,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (isWide)
                          Text(
                            Formatters.percent(project.progress),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: p.textMuted,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!project.isReadOnly)
                PopupMenuButton<ProjectStatus>(
                  tooltip: '切换项目状态',
                  onSelected: (next) async {
                    if (next == ProjectStatus.archived) {
                      _tabController.animateTo(3);
                      return;
                    }
                    await state.updateProject(project.copyWith(status: next));
                  },
                  itemBuilder: (_) => [
                    for (final s in ProjectStatus.values)
                      PopupMenuItem(value: s, child: Text(s.label)),
                  ],
                  child: StatusPill.project(context, project.status),
                )
              else
                StatusPill.project(context, project.status),
              const SizedBox(width: 4),
              IconButton(
                tooltip: project.starred ? '取消星标' : '星标置顶',
                icon: Icon(
                  project.starred
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 19,
                  color: project.starred ? p.warning : p.textMuted,
                ),
                onPressed: () => state.toggleStar(project),
              ),
              if (PlatformFileOpener.isDesktop)
                IconButton(
                  tooltip: '在系统文件管理器中打开项目根目录',
                  icon: const Icon(Icons.folder_open_outlined, size: 19),
                  onPressed: () =>
                      PlatformFileOpener.revealInFolder(project.rootPath),
                ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 19),
                onSelected: (action) {
                  if (action == 'rename') _renameProject(project);
                  if (action == 'archive') _tabController.animateTo(3);
                  if (action == 'delete') _deleteProject(project);
                },
                itemBuilder: (_) => [
                  if (!project.isReadOnly)
                    const PopupMenuItem(value: 'rename', child: Text('重命名项目')),
                  const PopupMenuItem(value: 'archive', child: Text('前往结项归档')),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('移除/删除项目', style: TextStyle(color: p.danger)),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 4-Tab Bar
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isWide ? 24 : 8),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: const [
                Tab(text: '文件中心'),
                Tab(text: '整体规划'),
                Tab(text: '时间节点'),
                Tab(text: '结项归档'),
              ],
            ),
          ),
        ),

        // Tab Contents
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              FilesTab(project: project),
              PlanTab(project: project),
              TimelineTab(project: project),
              ArchiveTab(project: project),
            ],
          ),
        ),
      ],
    );
  }
}
