import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../models/project.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common_widgets.dart';

class PlanTab extends StatefulWidget {
  final Project project;

  const PlanTab({super.key, required this.project});

  @override
  State<PlanTab> createState() => _PlanTabState();
}

class _PlanTabState extends State<PlanTab> {
  final _uuid = const Uuid();
  late final TextEditingController _summaryCtrl;
  late final TextEditingController _goalsCtrl;
  late final TextEditingController _tagsCtrl;
  final _deliverableCtrl = TextEditingController();
  final _logCtrl = TextEditingController();
  String _logCategory = '进展';

  @override
  void initState() {
    super.initState();
    _summaryCtrl = TextEditingController(text: widget.project.summary);
    _goalsCtrl = TextEditingController(text: widget.project.goals);
    _tagsCtrl = TextEditingController(text: widget.project.tags.join(' '));
  }

  @override
  void didUpdateWidget(covariant PlanTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.project.id != widget.project.id) {
      _summaryCtrl.text = widget.project.summary;
      _goalsCtrl.text = widget.project.goals;
      _tagsCtrl.text = widget.project.tags.join(' ');
    }
  }

  @override
  void dispose() {
    _summaryCtrl.dispose();
    _goalsCtrl.dispose();
    _tagsCtrl.dispose();
    _deliverableCtrl.dispose();
    _logCtrl.dispose();
    super.dispose();
  }

  Project _latest(BuildContext context) =>
      context.read<AppState>().projectById(widget.project.id) ?? widget.project;

  Future<void> _saveOverview() async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;
    final tags = _tagsCtrl.text
        .split(RegExp(r'[,，\s]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    await context.read<AppState>().updateProject(
          proj.copyWith(
            summary: _summaryCtrl.text.trim(),
            goals: _goalsCtrl.text.trim(),
            tags: tags,
          ),
        );
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('项目整体规划已保存')));
    }
  }

  Future<void> _pickProjectDate({required bool isStart}) async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;
    final current = isStart
        ? (proj.startDate ?? DateTime.now())
        : (proj.targetDate ?? DateTime.now().add(const Duration(days: 30)));
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    await context.read<AppState>().updateProject(
          isStart
              ? proj.copyWith(startDate: picked)
              : proj.copyWith(targetDate: picked),
        );
  }

  Future<void> _editField(String key, String currentValue, List<String> options) async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;
    final ctrl = TextEditingController(text: currentValue);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(key, style: const TextStyle(fontSize: 15.5)),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: InputDecoration(hintText: '输入$key'),
                onSubmitted: (v) => Navigator.of(ctx).pop(v),
              ),
              if (options.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final opt in options)
                      ActionChip(
                        label: Text(opt),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => ctrl.text = opt,
                      ),
                  ],
                ),
              ],
            ],
          ),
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
    if (result == null || !mounted) return;
    final updatedFields = Map<String, String>.from(proj.customFields);
    updatedFields[key] = result.trim();
    await context
        .read<AppState>()
        .updateProject(proj.copyWith(customFields: updatedFields));
  }

  Future<void> _addCustomField() async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;
    final keyCtrl = TextEditingController();
    final valCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加自定义属性', style: TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: keyCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: '属性名称',
                hintText: '如：预算上限 / 合同编号 / 审校人',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: valCtrl,
              decoration: const InputDecoration(labelText: '属性值'),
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
    );
    final k = keyCtrl.text.trim();
    final v = valCtrl.text.trim();
    keyCtrl.dispose();
    valCtrl.dispose();
    if (ok == true && k.isNotEmpty && mounted) {
      final updatedFields = Map<String, String>.from(proj.customFields);
      updatedFields[k] = v;
      await context
          .read<AppState>()
          .updateProject(proj.copyWith(customFields: updatedFields));
    }
  }

  Future<void> _addDeliverable() async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;
    final text = _deliverableCtrl.text.trim();
    if (text.isEmpty) return;
    _deliverableCtrl.clear();
    final list = [
      ...proj.deliverables,
      DeliverableItem(id: _uuid.v4(), title: text),
    ];
    await context.read<AppState>().updateProject(proj.copyWith(deliverables: list));
  }

  Future<void> _addMember() async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;
    final nameCtrl = TextEditingController();
    final roleCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加项目成员/干系人', style: TextStyle(fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(labelText: '姓名 / 机构 *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: roleCtrl,
              decoration: const InputDecoration(
                labelText: '角色',
                hintText: '如：主策 / 原画 / 主办律师 / 甲方对接',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: contactCtrl,
              decoration: const InputDecoration(labelText: '联系方式（可选）'),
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
    );
    final name = nameCtrl.text.trim();
    final role = roleCtrl.text.trim();
    final contact = contactCtrl.text.trim();
    nameCtrl.dispose();
    roleCtrl.dispose();
    contactCtrl.dispose();

    if (ok == true && name.isNotEmpty && mounted) {
      final list = [
        ...proj.members,
        ProjectMember(
          id: _uuid.v4(),
          name: name,
          role: role.isEmpty ? '成员' : role,
          contact: contact,
        ),
      ];
      await context.read<AppState>().updateProject(proj.copyWith(members: list));
    }
  }

  Future<void> _addLog() async {
    final proj = _latest(context);
    if (proj.isReadOnly) return;
    final text = _logCtrl.text.trim();
    if (text.isEmpty) return;
    _logCtrl.clear();
    final entry = ProjectLogEntry(
      id: _uuid.v4(),
      createdAt: DateTime.now(),
      category: _logCategory,
      content: text,
    );
    await context
        .read<AppState>()
        .updateProject(proj.copyWith(logs: [entry, ...proj.logs]));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final project = state.projectById(widget.project.id) ?? widget.project;
    final template = state.templateForProject(project);
    final readOnly = project.isReadOnly;
    final isWide = MediaQuery.of(context).size.width >= 920;

    final leftColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Overview & Goals
        HairlineCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: '整体规划与核心目标',
                subtitle: '明确项目范围、背景说明与关键实施策略',
                trailing: !readOnly
                    ? FilledButton(
                        onPressed: _saveOverview,
                        child: const Text('保存规划'),
                      )
                    : null,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: readOnly ? null : () => _pickProjectDate(isStart: true),
                      borderRadius: BorderRadius.circular(8),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: '立项/开始日期',
                          suffixIcon: Icon(Icons.calendar_today_outlined, size: 15),
                        ),
                        child: Text(Formatters.date(project.startDate)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: readOnly ? null : () => _pickProjectDate(isStart: false),
                      borderRadius: BorderRadius.circular(8),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: '目标完成日期',
                          suffixIcon: Icon(Icons.event_outlined, size: 15),
                        ),
                        child: Text(Formatters.date(project.targetDate)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _summaryCtrl,
                enabled: !readOnly,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: '项目简介',
                  hintText: '简明扼要描述项目背景与核心范围',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _goalsCtrl,
                enabled: !readOnly,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: '整体规划 / 实施方案 / 核心目标',
                  hintText: '可分条记录阶段策略、关键约束、验收标准、技术路线或创作大纲要点...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _tagsCtrl,
                enabled: !readOnly,
                decoration: const InputDecoration(
                  labelText: '项目标签（空格或逗号分隔）',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Deliverables Checklist
        HairlineCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: '预期交付物清单',
                subtitle:
                    '已完成 ${project.deliverables.where((d) => d.completed).length} / ${project.deliverables.length}',
              ),
              const SizedBox(height: 10),
              if (project.deliverables.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    '尚未添加预期交付物（如终版施工图、结题报告、分镜表、上线安装包等）。',
                    style: TextStyle(fontSize: 12.5, color: p.textMuted),
                  ),
                )
              else
                for (final item in project.deliverables)
                  Row(
                    children: [
                      Checkbox(
                        value: item.completed,
                        visualDensity: VisualDensity.compact,
                        onChanged: readOnly
                            ? null
                            : (v) async {
                                final updated = project.deliverables
                                    .map(
                                      (d) => d.id == item.id
                                          ? d.copyWith(completed: v ?? false)
                                          : d,
                                    )
                                    .toList();
                                await state.updateProject(
                                  project.copyWith(deliverables: updated),
                                );
                              },
                      ),
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: item.completed ? p.textMuted : p.textPrimary,
                            decoration: item.completed
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      if (!readOnly)
                        IconButton(
                          icon: Icon(Icons.close, size: 15, color: p.textMuted),
                          onPressed: () async {
                            final updated = project.deliverables
                                .where((d) => d.id != item.id)
                                .toList();
                            await state.updateProject(
                              project.copyWith(deliverables: updated),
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
                        controller: _deliverableCtrl,
                        decoration: const InputDecoration(
                          hintText: '输入交付物名称后按回车添加...',
                        ),
                        onSubmitted: (_) => _addDeliverable(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: _addDeliverable,
                      child: const Text('添加'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );

    final rightColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Industry Metadata Fields
        HairlineCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: '${project.industryName} · 行业属性',
                subtitle: '点击任意项即可编辑，支持自由扩展字段',
                trailing: !readOnly
                    ? TextButton.icon(
                        onPressed: _addCustomField,
                        icon: const Icon(Icons.add, size: 15),
                        label: const Text('加字段'),
                      )
                    : null,
              ),
              const SizedBox(height: 10),
              if (project.customFields.isEmpty)
                Text(
                  '暂无属性字段',
                  style: TextStyle(fontSize: 12.5, color: p.textMuted),
                )
              else
                Column(
                  children: [
                    for (final entry in project.customFields.entries)
                      _buildFieldRow(
                        p,
                        entry.key,
                        entry.value,
                        template.fields
                            .where((f) => f.label == entry.key)
                            .expand((f) => f.options)
                            .toList(),
                        readOnly,
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Members
        HairlineCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: '参与人员与协作者',
                trailing: !readOnly
                    ? TextButton.icon(
                        onPressed: _addMember,
                        icon: const Icon(Icons.person_add_outlined, size: 15),
                        label: const Text('添加'),
                      )
                    : null,
              ),
              const SizedBox(height: 8),
              if (project.members.isEmpty)
                Text(
                  '可记录负责人、合作方、审校人、甲方联系人等。',
                  style: TextStyle(fontSize: 12.5, color: p.textMuted),
                )
              else
                for (final m in project.members)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: p.surfaceSubtle,
                          child: Text(
                            m.name.isNotEmpty ? m.name.substring(0, 1) : '?',
                            style: TextStyle(fontSize: 12, color: p.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${m.name} · ${m.role}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (m.contact.isNotEmpty)
                                Text(
                                  m.contact,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (!readOnly)
                          IconButton(
                            icon: Icon(Icons.close, size: 15, color: p.textMuted),
                            onPressed: () async {
                              final updated = project.members
                                  .where((e) => e.id != m.id)
                                  .toList();
                              await state.updateProject(
                                project.copyWith(members: updated),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Planning & Decision Log
        HairlineCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: '规划变更与进展记录',
                subtitle: '保留关键决策、会议结论与变更轨迹',
              ),
              if (!readOnly) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    DropdownButton<String>(
                      value: _logCategory,
                      underline: const SizedBox.shrink(),
                      style: TextStyle(fontSize: 12.5, color: p.textPrimary),
                      items: const [
                        DropdownMenuItem(value: '进展', child: Text('进展')),
                        DropdownMenuItem(value: '规划', child: Text('规划')),
                        DropdownMenuItem(value: '变更', child: Text('变更')),
                        DropdownMenuItem(value: '会议', child: Text('会议')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _logCategory = v);
                      },
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _logCtrl,
                        decoration: const InputDecoration(
                          hintText: '记录一条决策或进展...',
                        ),
                        onSubmitted: (_) => _addLog(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(onPressed: _addLog, child: const Text('记录')),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              if (project.logs.isEmpty)
                Text(
                  '暂无记录',
                  style: TextStyle(fontSize: 12.5, color: p.textMuted),
                )
              else
                for (final log in project.logs.take(12))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceSubtle,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            log.category,
                            style: TextStyle(fontSize: 11, color: p.textSecondary),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                log.content,
                                style: const TextStyle(fontSize: 13),
                              ),
                              Text(
                                Formatters.dateTime(log.createdAt),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: p.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 28 : 16,
        vertical: 18,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: leftColumn),
                    const SizedBox(width: 16),
                    Expanded(flex: 5, child: rightColumn),
                  ],
                )
              : Column(
                  children: [
                    leftColumn,
                    const SizedBox(height: 14),
                    rightColumn,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildFieldRow(
    FolioPalette p,
    String key,
    String value,
    List<String> options,
    bool readOnly,
  ) {
    return InkWell(
      onTap: readOnly ? null : () => _editField(key, value, options),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 112,
              child: Text(
                key,
                style: TextStyle(fontSize: 12.5, color: p.textMuted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              child: Text(
                value.isNotEmpty ? value : '点击填写',
                style: TextStyle(
                  fontSize: 13,
                  color: value.isNotEmpty ? p.textPrimary : p.textMuted,
                ),
              ),
            ),
            if (!readOnly)
              Icon(Icons.edit_outlined, size: 14, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}
