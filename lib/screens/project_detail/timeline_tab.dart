import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/project.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

class TimelineTab extends StatefulWidget {
  final Project project;

  const TimelineTab({super.key, required this.project});

  @override
  State<TimelineTab> createState() => _TimelineTabState();
}

class _TimelineTabState extends State<TimelineTab> {
  final _uuid = const Uuid();

  Project _latest(BuildContext context) =>
      context.read<AppState>().projectById(widget.project.id) ?? widget.project;

  Future<void> _openMilestoneDialog({Milestone? existing}) async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final delivCtrl =
        TextEditingController(text: existing?.deliverableNote ?? '');
    DateTime? startDate = existing?.startDate ?? DateTime.now();
    DateTime? dueDate =
        existing?.dueDate ?? DateTime.now().add(const Duration(days: 14));
    var status = existing?.status ?? MilestoneStatus.pending;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
            existing == null ? '添加时间节点' : '编辑时间节点',
            style: const TextStyle(fontSize: 16),
          ),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: '节点名称 *',
                      hintText: '如：分镜评审定稿 / 施工图送审 / 庭审举证截止',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: startDate ?? DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) setLocal(() => startDate = picked);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: '开始日期'),
                            child: Text(Formatters.date(startDate)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: dueDate ?? DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) setLocal(() => dueDate = picked);
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(labelText: '截止日期'),
                            child: Text(Formatters.date(dueDate)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<MilestoneStatus>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: '节点状态'),
                    items: [
                      for (final s in MilestoneStatus.values)
                        DropdownMenuItem(value: s, child: Text(s.label)),
                    ],
                    onChanged: (v) {
                      if (v != null) setLocal(() => status = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: delivCtrl,
                    decoration: const InputDecoration(
                      labelText: '预期节点产出 / 验收标准（可选）',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: '备注说明（可选）'),
                  ),
                ],
              ),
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

    final title = titleCtrl.text.trim();
    final desc = descCtrl.text.trim();
    final deliv = delivCtrl.text.trim();
    titleCtrl.dispose();
    descCtrl.dispose();
    delivCtrl.dispose();

    if (saved != true || title.isEmpty || !mounted) return;

    final list = List<Milestone>.from(proj.milestones);
    if (existing == null) {
      list.add(
        Milestone(
          id: _uuid.v4(),
          title: title,
          description: desc,
          startDate: startDate,
          dueDate: dueDate,
          status: status,
          deliverableNote: deliv,
        ),
      );
    } else {
      final idx = list.indexWhere((m) => m.id == existing.id);
      if (idx >= 0) {
        list[idx] = existing.copyWith(
          title: title,
          description: desc,
          startDate: startDate,
          dueDate: dueDate,
          status: status,
          deliverableNote: deliv,
        );
      }
    }
    await context.read<AppState>().updateProject(proj.copyWith(milestones: list));
  }

  Future<void> _updateMilestone(Milestone updated) async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;
    final list = proj.milestones
        .map((m) => m.id == updated.id ? updated : m)
        .toList();
    await context.read<AppState>().updateProject(proj.copyWith(milestones: list));
  }

  Future<void> _deleteMilestone(Milestone milestone) async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;
    final ok = await showConfirmDialog(
      context,
      title: '删除时间节点？',
      message: '将移除里程碑「${milestone.title}」及其子任务。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final list = proj.milestones.where((m) => m.id != milestone.id).toList();
    await context.read<AppState>().updateProject(proj.copyWith(milestones: list));
  }

  Future<void> _addSubtask(Milestone milestone) async {
    final ctrl = TextEditingController();
    var priority = TaskPriority.normal;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('添加子任务 · ${milestone.title}',
              style: const TextStyle(fontSize: 15)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(labelText: '子任务内容 *'),
                onSubmitted: (_) => Navigator.of(ctx).pop(true),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('优先级：', style: TextStyle(fontSize: 13)),
                  for (final prio in TaskPriority.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(prio.label),
                        selected: priority == prio,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setLocal(() => priority = prio),
                      ),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('添加'),
            ),
          ],
        ),
      ),
    );
    final title = ctrl.text.trim();
    ctrl.dispose();
    if (ok == true && title.isNotEmpty && mounted) {
      final updatedTasks = [
        ...milestone.tasks,
        ProjectTask(id: _uuid.v4(), title: title, priority: priority),
      ];
      await _updateMilestone(milestone.copyWith(tasks: updatedTasks));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final project = state.projectById(widget.project.id) ?? widget.project;
    final readOnly = project.isReadOnly;
    final milestones = project.milestones;
    final isWide = MediaQuery.of(context).size.width >= 900;

    final doneCount =
        milestones.where((m) => m.status == MilestoneStatus.done).length;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 28 : 16,
        vertical: 18,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1020),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Header + Horizontal Visual Stepper
              HairlineCard(
                padding: const EdgeInsets.all(18),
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
                                '项目时间轴与里程碑规划',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '已完成 $doneCount / ${milestones.length} 个关键节点 · 总体进度 ${Formatters.percent(project.progress)} · 周期 ${Formatters.date(project.startDate)} ~ ${Formatters.date(project.targetDate)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!readOnly)
                          FilledButton.icon(
                            onPressed: () => _openMilestoneDialog(),
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('添加节点'),
                          ),
                      ],
                    ),
                    if (milestones.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _HorizontalTimelineStrip(milestones: milestones),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (milestones.isEmpty)
                HairlineCard(
                  child: EmptyStateView(
                    icon: Icons.timeline_outlined,
                    title: '尚未规划时间节点',
                    subtitle: '添加阶段性里程碑与细化子任务，清晰把控每一阶段截止日期。',
                    action: !readOnly
                        ? FilledButton.icon(
                            onPressed: () => _openMilestoneDialog(),
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('创建第一个节点'),
                          )
                        : null,
                  ),
                )
              else
                for (var i = 0; i < milestones.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _MilestoneCard(
                      index: i + 1,
                      milestone: milestones[i],
                      readOnly: readOnly,
                      onStatusChange: (s) => _updateMilestone(
                        milestones[i].copyWith(status: s),
                      ),
                      onEdit: () => _openMilestoneDialog(existing: milestones[i]),
                      onDelete: () => _deleteMilestone(milestones[i]),
                      onAddTask: () => _addSubtask(milestones[i]),
                      onToggleTask: (task) {
                        final nextTasks = milestones[i].tasks
                            .map(
                              (t) => t.id == task.id
                                  ? t.copyWith(completed: !t.completed)
                                  : t,
                            )
                            .toList();
                        final allDone = nextTasks.isNotEmpty &&
                            nextTasks.every((t) => t.completed);
                        _updateMilestone(
                          milestones[i].copyWith(
                            tasks: nextTasks,
                            status: allDone
                                ? MilestoneStatus.done
                                : (milestones[i].status == MilestoneStatus.done
                                    ? MilestoneStatus.inProgress
                                    : milestones[i].status),
                          ),
                        );
                      },
                      onDeleteTask: (task) {
                        final nextTasks = milestones[i]
                            .tasks
                            .where((t) => t.id != task.id)
                            .toList();
                        _updateMilestone(
                          milestones[i].copyWith(tasks: nextTasks),
                        );
                      },
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HorizontalTimelineStrip extends StatelessWidget {
  final List<Milestone> milestones;

  const _HorizontalTimelineStrip({required this.milestones});

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < milestones.length; i++) ...[
            _node(p, milestones[i]),
            if (i < milestones.length - 1)
              Container(
                width: 44,
                height: 2,
                margin: const EdgeInsets.only(top: 10),
                color: milestones[i].status == MilestoneStatus.done
                    ? p.success
                    : p.border,
              ),
          ],
        ],
      ),
    );
  }

  Widget _node(FolioPalette p, Milestone m) {
    final done = m.status == MilestoneStatus.done;
    final overdue = m.isOverdue;
    final dotColor = done
        ? p.success
        : (overdue
            ? p.danger
            : (m.status == MilestoneStatus.inProgress
                ? const Color(0xFF3B82F6)
                : p.borderStrong));

    return SizedBox(
      width: 112,
      child: Column(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? p.success : p.canvas,
              border: Border.all(color: dotColor, width: 2),
            ),
            child: done
                ? const Icon(Icons.check, size: 12, color: Colors.white)
                : null,
          ),
          const SizedBox(height: 6),
          Text(
            m.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: done ? p.textMuted : p.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            Formatters.shortDate(m.dueDate),
            style: TextStyle(
              fontSize: 11,
              color: overdue ? p.danger : p.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneCard extends StatelessWidget {
  final int index;
  final Milestone milestone;
  final bool readOnly;
  final ValueChanged<MilestoneStatus> onStatusChange;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAddTask;
  final ValueChanged<ProjectTask> onToggleTask;
  final ValueChanged<ProjectTask> onDeleteTask;

  const _MilestoneCard({
    required this.index,
    required this.milestone,
    required this.readOnly,
    required this.onStatusChange,
    required this.onEdit,
    required this.onDelete,
    required this.onAddTask,
    required this.onToggleTask,
    required this.onDeleteTask,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final done = milestone.status == MilestoneStatus.done;
    final overdue = milestone.isOverdue;

    return HairlineCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done ? p.success : p.surfaceSubtle,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: done
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : Text(
                        '$index',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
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
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: done ? p.textMuted : p.textPrimary,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${Formatters.date(milestone.startDate)} → ${Formatters.date(milestone.dueDate)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          Formatters.relativeDeadline(
                            milestone.dueDate,
                            completed: done,
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: overdue
                                ? p.danger
                                : (done ? p.success : p.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!readOnly)
                PopupMenuButton<MilestoneStatus>(
                  tooltip: '切换节点状态',
                  onSelected: onStatusChange,
                  itemBuilder: (_) => [
                    for (final s in MilestoneStatus.values)
                      PopupMenuItem(value: s, child: Text(s.label)),
                  ],
                  child: StatusPill.milestone(context, milestone.status),
                )
              else
                StatusPill.milestone(context, milestone.status),
              if (!readOnly) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: '编辑节点',
                  icon: Icon(Icons.edit_outlined, size: 17, color: p.textMuted),
                  onPressed: onEdit,
                ),
                IconButton(
                  tooltip: '删除节点',
                  icon: Icon(Icons.delete_outline, size: 17, color: p.textMuted),
                  onPressed: onDelete,
                ),
              ],
            ],
          ),
          if (milestone.deliverableNote.isNotEmpty ||
              milestone.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (milestone.deliverableNote.isNotEmpty)
                    Text(
                      '阶段产出：${milestone.deliverableNote}',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                  if (milestone.description.isNotEmpty)
                    Text(
                      milestone.description,
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MinimalProgressBar(
                  value: milestone.progress,
                  color: done ? p.success : null,
                ),
                if (milestone.tasks.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final task in milestone.tasks)
                    Row(
                      children: [
                        Checkbox(
                          value: task.completed,
                          visualDensity: VisualDensity.compact,
                          onChanged: readOnly ? null : (_) => onToggleTask(task),
                        ),
                        Expanded(
                          child: Text(
                            task.title,
                            style: TextStyle(
                              fontSize: 13,
                              color: task.completed ? p.textMuted : p.textPrimary,
                              decoration: task.completed
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        if (task.priority == TaskPriority.high)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: p.danger.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              '高优',
                              style: TextStyle(fontSize: 10.5, color: p.danger),
                            ),
                          ),
                        if (!readOnly)
                          IconButton(
                            icon: Icon(Icons.close, size: 14, color: p.textMuted),
                            onPressed: () => onDeleteTask(task),
                          ),
                      ],
                    ),
                ],
                if (!readOnly) ...[
                  const SizedBox(height: 4),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                    ),
                    onPressed: onAddTask,
                    icon: const Icon(Icons.add, size: 15),
                    label: const Text('添加子任务', style: TextStyle(fontSize: 12.5)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
