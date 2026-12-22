import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/project.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<Project> onOpenProject;
  final void Function(Project project, int initialTab) onOpenProjectTab;
  final VoidCallback onCreateProject;
  final ValueChanged<int> onNavigateTab;

  const DashboardScreen({
    super.key,
    required this.onOpenProject,
    required this.onOpenProjectTab,
    required this.onCreateProject,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final active = state.activeProjects;
    final archived = state.archivedProjects;

    // Collect upcoming & overdue milestones across active projects
    final upcoming = <(Project, Milestone)>[];
    var overdueCount = 0;
    var dueWithin7Days = 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (final proj in active) {
      for (final m in proj.milestones) {
        if (m.status == MilestoneStatus.done) continue;
        upcoming.add((proj, m));
        if (m.isOverdue) {
          overdueCount++;
        } else if (m.dueDate != null) {
          final due = DateTime(m.dueDate!.year, m.dueDate!.month, m.dueDate!.day);
          if (due.difference(today).inDays <= 7) {
            dueWithin7Days++;
          }
        }
      }
    }

    upcoming.sort((a, b) {
      final da = a.$2.dueDate;
      final db = b.$2.dueDate;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });

    final isWide = MediaQuery.of(context).size.width >= 960;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 32 : 16,
        vertical: isWide ? 24 : 16,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '工作台总览',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${Formatters.date(now)} · 覆盖 ${state.allTemplates.length} 个行业模板 · 统一文件与节点规划',
                          style: TextStyle(fontSize: 12.5, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '扫描同步工作区',
                    icon: const Icon(Icons.refresh_outlined, size: 20),
                    onPressed: state.loading ? null : state.rescanWorkspace,
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: onCreateProject,
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('新建项目'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // KPI Metrics Row
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 720 ? 4 : 2;
                  final spacing = 12.0;
                  final itemW =
                      (constraints.maxWidth - spacing * (cols - 1)) / cols;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      SizedBox(
                        width: itemW,
                        child: _KpiTile(
                          label: '活跃项目',
                          value: '${active.length}',
                          hint: '点击查看全部',
                          onTap: () => onNavigateTab(1),
                        ),
                      ),
                      SizedBox(
                        width: itemW,
                        child: _KpiTile(
                          label: '7天内节点',
                          value: '$dueWithin7Days',
                          hint: '近期时间规划',
                          onTap: () => onNavigateTab(2),
                        ),
                      ),
                      SizedBox(
                        width: itemW,
                        child: _KpiTile(
                          label: '已逾期节点',
                          value: '$overdueCount',
                          hint: overdueCount > 0 ? '建议优先处理' : '进度良好',
                          valueColor: overdueCount > 0 ? p.danger : null,
                          onTap: () => onNavigateTab(2),
                        ),
                      ),
                      SizedBox(
                        width: itemW,
                        child: _KpiTile(
                          label: '已归档项目',
                          value: '${archived.length}',
                          hint: '封存归档库',
                          onTap: () => onNavigateTab(3),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),

              // Main Content Area
              if (active.isEmpty && archived.isEmpty)
                HairlineCard(
                  padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                  child: EmptyStateView(
                    icon: Icons.workspaces_outlined,
                    title: '还没有任何项目',
                    subtitle:
                        '支持工程设计、科研、财务、人事、出版编辑、医学、档案、案件、小说漫画艺术动画、游戏等 14+ 行业模板，既可在统一工作区新建，也可直接绑定已有文件夹。',
                    action: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: onCreateProject,
                          icon: const Icon(Icons.add, size: 17),
                          label: const Text('新建第一个项目'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => onNavigateTab(4),
                          icon: const Icon(Icons.grid_view_outlined, size: 16),
                          label: const Text('浏览行业模板'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _buildActiveProjectsSection(context, state, active),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 4,
                      child: _buildUpcomingMilestonesSection(
                        context,
                        state,
                        upcoming,
                      ),
                    ),
                  ],
                )
              else ...[
                _buildActiveProjectsSection(context, state, active),
                const SizedBox(height: 20),
                _buildUpcomingMilestonesSection(context, state, upcoming),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveProjectsSection(
    BuildContext context,
    AppState state,
    List<Project> active,
  ) {
    final p = context.folio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: '进行中的项目',
          subtitle: '按星标与最近更新时间排序',
          trailing: TextButton(
            onPressed: () => onNavigateTab(1),
            child: const Text('查看全部'),
          ),
        ),
        const SizedBox(height: 10),
        if (active.isEmpty)
          HairlineCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  '暂无活跃项目，全部项目已归档',
                  style: TextStyle(fontSize: 13, color: p.textMuted),
                ),
              ),
            ),
          )
        else
          Column(
            children: [
              for (final proj in active.take(6))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DashboardProjectRow(
                    project: proj,
                    onTap: () => onOpenProject(proj),
                    onOpenFiles: () => onOpenProjectTab(proj, 0),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildUpcomingMilestonesSection(
    BuildContext context,
    AppState state,
    List<(Project, Milestone)> upcoming,
  ) {
    final p = context.folio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: '近期时间节点',
          subtitle: '跨项目截止提醒',
          trailing: TextButton(
            onPressed: () => onNavigateTab(2),
            child: const Text('时间轴'),
          ),
        ),
        const SizedBox(height: 10),
        if (upcoming.isEmpty)
          HairlineCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  '近期暂无未完成的时间节点',
                  style: TextStyle(fontSize: 13, color: p.textMuted),
                ),
              ),
            ),
          )
        else
          HairlineCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (var i = 0; i < upcoming.take(7).length; i++) ...[
                  if (i > 0) Divider(height: 1, color: p.border),
                  _UpcomingMilestoneTile(
                    project: upcoming[i].$1,
                    milestone: upcoming[i].$2,
                    onTap: () => onOpenProjectTab(upcoming[i].$1, 2),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final String hint;
  final Color? valueColor;
  final VoidCallback onTap;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.hint,
    required this.onTap,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    return HairlineCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: valueColor ?? p.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            style: TextStyle(fontSize: 11.5, color: p.textMuted),
          ),
        ],
      ),
    );
  }
}

class _DashboardProjectRow extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;
  final VoidCallback onOpenFiles;

  const _DashboardProjectRow({
    required this.project,
    required this.onTap,
    required this.onOpenFiles,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final template = state.templateForProject(project);
    final nextM = project.nextMilestone;

    return HairlineCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IndustryBadge(template: template, showIcon: true),
              const SizedBox(width: 8),
              StatusPill.project(context, project.status),
              const Spacer(),
              if (project.starred)
                Icon(Icons.star_rounded, size: 16, color: p.warning),
              const SizedBox(width: 4),
              Text(
                Formatters.percent(project.progress),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            project.name,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (project.summary.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              project.summary,
              style: TextStyle(fontSize: 12.5, color: p.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 10),
          MinimalProgressBar(value: project.progress),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.flag_outlined, size: 13.5, color: p.textMuted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  nextM != null
                      ? '下一节点：${nextM.title} (${Formatters.relativeDeadline(nextM.dueDate)})'
                      : '所有节点已完成 · 可进入归档',
                  style: TextStyle(
                    fontSize: 12,
                    color: (nextM?.isOverdue ?? false) ? p.danger : p.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onOpenFiles,
                icon: const Icon(Icons.folder_outlined, size: 14),
                label: const Text('文件', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UpcomingMilestoneTile extends StatelessWidget {
  final Project project;
  final Milestone milestone;
  final VoidCallback onTap;

  const _UpcomingMilestoneTile({
    required this.project,
    required this.milestone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final overdue = milestone.isOverdue;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: overdue ? p.danger : const Color(0xFF3B82F6),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    milestone.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: p.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${project.name} · ${project.industryName}',
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.relativeDeadline(milestone.dueDate),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: overdue ? p.danger : p.textSecondary,
                  ),
                ),
                Text(
                  Formatters.shortDate(milestone.dueDate),
                  style: TextStyle(
                    fontSize: 11,
                    color: p.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
