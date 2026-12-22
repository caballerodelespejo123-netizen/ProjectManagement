import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/project.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

class ProjectsScreen extends StatefulWidget {
  final ValueChanged<Project> onOpenProject;
  final VoidCallback onCreateProject;

  const ProjectsScreen({
    super.key,
    required this.onOpenProject,
    required this.onCreateProject,
  });

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _industryFilter = 'all';
  ProjectStatus? _statusFilter; // null = all non-archived
  bool _includeArchived = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final isWide = MediaQuery.of(context).size.width >= 900;
    final compact = state.config.compactProjectList;

    final q = _query.trim().toLowerCase();
    final filtered = state.projects.where((proj) {
      if (!_includeArchived && proj.isArchived && _statusFilter != ProjectStatus.archived) {
        return false;
      }
      if (_statusFilter != null && proj.status != _statusFilter) {
        return false;
      }
      if (_industryFilter != 'all' && proj.industryId != _industryFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        final match = proj.name.toLowerCase().contains(q) ||
            proj.code.toLowerCase().contains(q) ||
            proj.industryName.toLowerCase().contains(q) ||
            proj.summary.toLowerCase().contains(q) ||
            proj.tags.any((t) => t.toLowerCase().contains(q));
        if (!match) return false;
      }
      return true;
    }).toList();

    // Active industry IDs present in projects for clean filter chips
    final presentIndustryIds = state.projects.map((e) => e.industryId).toSet();
    final filterTemplates = state.allTemplates
        .where((t) => presentIndustryIds.contains(t.id))
        .toList();

    return Column(
      children: [
        // Top Header & Controls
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
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '全部项目',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '共 ${filtered.length} 个项目 · 统一目录与绑定文件夹集中管理',
                              style: TextStyle(fontSize: 12.5, color: p.textMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: compact ? '切换为卡片视图' : '切换为紧凑列表',
                        icon: Icon(
                          compact
                              ? Icons.grid_view_outlined
                              : Icons.view_list_outlined,
                          size: 20,
                        ),
                        onPressed: state.toggleCompactProjectList,
                      ),
                      const SizedBox(width: 6),
                      FilledButton.icon(
                        onPressed: widget.onCreateProject,
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('新建项目'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Search & Status Filter
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: isWide ? 280 : double.infinity,
                        child: TextField(
                          controller: _searchCtrl,
                          decoration: InputDecoration(
                            hintText: '筛选项目名称、编号、标签...',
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
                      _statusChip('全部活跃', null),
                      _statusChip('进行中', ProjectStatus.active),
                      _statusChip('规划中', ProjectStatus.planning),
                      _statusChip('暂停', ProjectStatus.onHold),
                      _statusChip('待归档', ProjectStatus.completed),
                      FilterChip(
                        label: const Text('含已归档'),
                        selected: _includeArchived,
                        visualDensity: VisualDensity.compact,
                        onSelected: (v) => setState(() => _includeArchived = v),
                      ),
                    ],
                  ),

                  if (filterTemplates.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: const Text('全部行业'),
                              selected: _industryFilter == 'all',
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) =>
                                  setState(() => _industryFilter = 'all'),
                            ),
                          ),
                          for (final tpl in filterTemplates)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                avatar: Icon(
                                  industryIconData(tpl.iconKey),
                                  size: 14,
                                  color: Color(tpl.accentColorValue),
                                ),
                                label: Text(tpl.name),
                                selected: _industryFilter == tpl.id,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) =>
                                    setState(() => _industryFilter = tpl.id),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Divider(height: 1, color: p.border),

        // Project Grid / List
        Expanded(
          child: filtered.isEmpty
              ? EmptyStateView(
                  icon: Icons.folder_off_outlined,
                  title: '没有符合条件的项目',
                  subtitle: '可以清空筛选条件，或使用行业模板创建一个新项目。',
                  action: FilledButton.icon(
                    onPressed: widget.onCreateProject,
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('新建项目'),
                  ),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 32 : 16,
                    vertical: 16,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1180),
                      child: compact
                          ? _buildCompactList(context, state, filtered)
                          : _buildGrid(context, state, filtered),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _statusChip(String label, ProjectStatus? status) {
    return ChoiceChip(
      label: Text(label),
      selected: _statusFilter == status,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => setState(() => _statusFilter = status),
    );
  }

  Widget _buildGrid(
    BuildContext context,
    AppState state,
    List<Project> items,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 980
            ? 3
            : (constraints.maxWidth >= 600 ? 2 : 1);
        const spacing = 14.0;
        final cardW = (constraints.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final proj in items)
              SizedBox(
                width: cardW,
                child: _ProjectCard(
                  project: proj,
                  onTap: () => widget.onOpenProject(proj),
                  onToggleStar: () => state.toggleStar(proj),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCompactList(
    BuildContext context,
    AppState state,
    List<Project> items,
  ) {
    final p = context.folio;
    return HairlineCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Divider(height: 1, color: p.border),
            _ProjectCompactRow(
              project: items[i],
              onTap: () => widget.onOpenProject(items[i]),
              onToggleStar: () => state.toggleStar(items[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;
  final VoidCallback onToggleStar;

  const _ProjectCard({
    required this.project,
    required this.onTap,
    required this.onToggleStar,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final tpl = context.watch<AppState>().templateForProject(project);
    final nextM = project.nextMilestone;

    return HairlineCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IndustryBadge(template: tpl, showIcon: true),
              const Spacer(),
              StatusPill.project(context, project.status),
              const SizedBox(width: 4),
              InkWell(
                onTap: onToggleStar,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    project.starred
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 17,
                    color: project.starred ? p.warning : p.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            project.name,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            '${project.code} · ${project.storageMode.label}',
            style: TextStyle(fontSize: 11.5, color: p.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: Text(
              project.summary.isNotEmpty ? project.summary : '暂无项目简介',
              style: TextStyle(
                fontSize: 12.5,
                color: project.summary.isNotEmpty ? p.textSecondary : p.textMuted,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: MinimalProgressBar(value: project.progress)),
              const SizedBox(width: 10),
              Text(
                Formatters.percent(project.progress),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.schedule_outlined, size: 13.5, color: p.textMuted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  project.isArchived
                      ? '归档于 ${Formatters.date(project.archiveInfo.archivedAt)}'
                      : (nextM != null
                          ? '${nextM.title} (${Formatters.relativeDeadline(nextM.dueDate)})'
                          : '截止 ${Formatters.date(project.targetDate)}'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: (nextM?.isOverdue ?? false) && !project.isArchived
                        ? p.danger
                        : p.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProjectCompactRow extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;
  final VoidCallback onToggleStar;

  const _ProjectCompactRow({
    required this.project,
    required this.onTap,
    required this.onToggleStar,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final tpl = context.watch<AppState>().templateForProject(project);
    final isWide = MediaQuery.of(context).size.width >= 700;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            InkWell(
              onTap: onToggleStar,
              child: Icon(
                project.starred
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 17,
                color: project.starred ? p.warning : p.textMuted,
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              industryIconData(tpl.iconKey),
              size: 17,
              color: Color(tpl.accentColorValue),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.name,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: p.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${project.industryName} · ${project.code} · ${project.storageMode.label}',
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                ],
              ),
            ),
            if (isWide) ...[
              SizedBox(
                width: 100,
                child: MinimalProgressBar(value: project.progress),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 88,
                child: Text(
                  Formatters.date(project.targetDate),
                  style: TextStyle(
                    fontSize: 12,
                    color: p.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
            const SizedBox(width: 8),
            StatusPill.project(context, project.status),
          ],
        ),
      ),
    );
  }
}
