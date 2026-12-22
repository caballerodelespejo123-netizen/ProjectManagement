import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/project.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

enum _TimelineFilter { allOpen, overdue, next7, next30, done }

class GlobalTimelineScreen extends StatefulWidget {
  final void Function(Project project, int initialTab) onOpenProjectTab;

  const GlobalTimelineScreen({
    super.key,
    required this.onOpenProjectTab,
  });

  @override
  State<GlobalTimelineScreen> createState() => _GlobalTimelineScreenState();
}

class _GlobalTimelineScreenState extends State<GlobalTimelineScreen> {
  _TimelineFilter _filter = _TimelineFilter.allOpen;

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final activeProjects = state.activeProjects;
    final isWide = MediaQuery.of(context).size.width >= 900;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final allItems = <(Project, Milestone)>[];
    for (final proj in activeProjects) {
      for (final m in proj.milestones) {
        allItems.add((proj, m));
      }
    }

    final filtered = allItems.where((pair) {
      final m = pair.$2;
      switch (_filter) {
        case _TimelineFilter.allOpen:
          return m.status != MilestoneStatus.done;
        case _TimelineFilter.overdue:
          return m.isOverdue;
        case _TimelineFilter.next7:
          if (m.status == MilestoneStatus.done || m.dueDate == null) return false;
          final d = DateTime(m.dueDate!.year, m.dueDate!.month, m.dueDate!.day)
              .difference(today)
              .inDays;
          return d >= 0 && d <= 7;
        case _TimelineFilter.next30:
          if (m.status == MilestoneStatus.done || m.dueDate == null) return false;
          final d = DateTime(m.dueDate!.year, m.dueDate!.month, m.dueDate!.day)
              .difference(today)
              .inDays;
          return d >= 0 && d <= 30;
        case _TimelineFilter.done:
          return m.status == MilestoneStatus.done;
      }
    }).toList();

    filtered.sort((a, b) {
      final da = a.$2.dueDate;
      final db = b.$2.dueDate;
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });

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
              Text(
                '全局时间节点',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 3),
              Text(
                '统一把控所有活跃项目的整体周期、关键里程碑与截止提醒',
                style: TextStyle(fontSize: 12.5, color: p.textMuted),
              ),
              const SizedBox(height: 18),

              // Visual Project Span Overview (Gantt-lite)
              if (activeProjects.isNotEmpty) ...[
                _ProjectSpanTimelineCard(
                  projects: activeProjects,
                  onSelectProject: (proj) => widget.onOpenProjectTab(proj, 2),
                ),
                const SizedBox(height: 22),
              ],

              // Filter bar
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _filterChip('未完成', _TimelineFilter.allOpen),
                  _filterChip('已逾期', _TimelineFilter.overdue),
                  _filterChip('7天内', _TimelineFilter.next7),
                  _filterChip('30天内', _TimelineFilter.next30),
                  _filterChip('已完成', _TimelineFilter.done),
                ],
              ),
              const SizedBox(height: 14),

              if (filtered.isEmpty)
                HairlineCard(
                  child: EmptyStateView(
                    icon: Icons.event_available_outlined,
                    title: '当前筛选下没有时间节点',
                    subtitle: '进入任意项目的「时间节点」标签可添加里程碑与子任务。',
                  ),
                )
              else
                HairlineCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < filtered.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: p.border),
                        _GlobalMilestoneRow(
                          project: filtered[i].$1,
                          milestone: filtered[i].$2,
                          onToggleDone: () async {
                            final proj = filtered[i].$1;
                            final m = filtered[i].$2;
                            final nextStatus = m.status == MilestoneStatus.done
                                ? MilestoneStatus.inProgress
                                : MilestoneStatus.done;
                            final updatedMilestones = proj.milestones
                                .map(
                                  (item) => item.id == m.id
                                      ? item.copyWith(status: nextStatus)
                                      : item,
                                )
                                .toList();
                            await state.updateProject(
                              proj.copyWith(milestones: updatedMilestones),
                            );
                          },
                          onOpen: () =>
                              widget.onOpenProjectTab(filtered[i].$1, 2),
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

  Widget _filterChip(String label, _TimelineFilter value) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}

class _ProjectSpanTimelineCard extends StatelessWidget {
  final List<Project> projects;
  final ValueChanged<Project> onSelectProject;

  const _ProjectSpanTimelineCard({
    required this.projects,
    required this.onSelectProject,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Compute visible timeline window covering active projects
    DateTime minDate = today.subtract(const Duration(days: 7));
    DateTime maxDate = today.add(const Duration(days: 60));

    for (final proj in projects) {
      if (proj.startDate != null && proj.startDate!.isBefore(minDate)) {
        minDate = proj.startDate!;
      }
      if (proj.targetDate != null && proj.targetDate!.isAfter(maxDate)) {
        maxDate = proj.targetDate!;
      }
    }
    final totalDays =
        maxDate.difference(minDate).inDays.clamp(14, 3650).toDouble();
    final todayFraction =
        (today.difference(minDate).inDays / totalDays).clamp(0.0, 1.0);

    return HairlineCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '项目周期甘特概览',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${Formatters.date(minDate)}  —  ${Formatters.date(maxDate)}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final proj in projects.take(8))
            _buildSpanRow(context, p, state, proj, minDate, totalDays, todayFraction),
        ],
      ),
    );
  }

  Widget _buildSpanRow(
    BuildContext context,
    FolioPalette p,
    AppState state,
    Project proj,
    DateTime minDate,
    double totalDays,
    double todayFraction,
  ) {
    final tpl = state.templateForProject(proj);
    final start = proj.startDate ?? proj.createdAt;
    final end = proj.targetDate ?? start.add(const Duration(days: 30));
    final startFrac =
        (start.difference(minDate).inDays / totalDays).clamp(0.0, 0.96);
    final endFrac =
        (end.difference(minDate).inDays / totalDays).clamp(startFrac + 0.04, 1.0);
    final accent = Color(tpl.accentColorValue);

    return InkWell(
      onTap: () => onSelectProject(proj),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 148,
              child: Text(
                proj.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: p.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LayoutBuilder(
                builder: (ctx, box) {
                  final w = box.maxWidth;
                  final left = w * startFrac;
                  final barW = (w * (endFrac - startFrac)).clamp(16.0, w);
                  final todayX = w * todayFraction;
                  return SizedBox(
                    height: 18,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: p.surfaceSubtle,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        Positioned(
                          left: left,
                          width: barW,
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: proj.progress.clamp(0.05, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: todayX,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: 1.5,
                            color: p.danger.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 40,
              child: Text(
                Formatters.percent(proj.progress),
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlobalMilestoneRow extends StatelessWidget {
  final Project project;
  final Milestone milestone;
  final VoidCallback onToggleDone;
  final VoidCallback onOpen;

  const _GlobalMilestoneRow({
    required this.project,
    required this.milestone,
    required this.onToggleDone,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final done = milestone.status == MilestoneStatus.done;
    final overdue = milestone.isOverdue;
    final tpl = context.watch<AppState>().templateForProject(project);

    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Checkbox(
              value: done,
              visualDensity: VisualDensity.compact,
              onChanged: (_) => onToggleDone(),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    milestone.title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: done ? p.textMuted : p.textPrimary,
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Color(tpl.accentColorValue),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${project.name} · ${project.industryName}',
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (milestone.tasks.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Text(
                          '子任务 ${milestone.tasks.where((t) => t.completed).length}/${milestone.tasks.length}',
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.relativeDeadline(milestone.dueDate, completed: done),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: overdue
                        ? p.danger
                        : (done ? p.success : p.textSecondary),
                  ),
                ),
                Text(
                  Formatters.date(milestone.dueDate),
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
