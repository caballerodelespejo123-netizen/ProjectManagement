import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/industry_template.dart';
import '../models/project.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common_widgets.dart';

/// Minimalist dialog for creating a managed project in the Unified Workspace
/// or binding an existing local directory.
class CreateProjectDialog extends StatefulWidget {
  final IndustryTemplate? initialTemplate;

  const CreateProjectDialog({super.key, this.initialTemplate});

  @override
  State<CreateProjectDialog> createState() => _CreateProjectDialogState();
}

class _CreateProjectDialogState extends State<CreateProjectDialog> {
  final _nameCtrl = TextEditingController();
  final _summaryCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  final _boundPathCtrl = TextEditingController();

  late IndustryTemplate _selectedTemplate;
  StorageMode _storageMode = StorageMode.managed;
  bool _scaffoldMissingFolders = true;
  bool _generateDefaultMilestones = true;
  DateTime _startDate = DateTime.now();
  DateTime? _targetDate;
  String _templateCategoryFilter = '全部';
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _selectedTemplate = widget.initialTemplate ?? state.allTemplates.first;
    _startDate = DateTime(_startDate.year, _startDate.month, _startDate.day);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _summaryCtrl.dispose();
    _tagsCtrl.dispose();
    _boundPathCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickExistingFolder() async {
    final path = await FilePicker.platform.getDirectoryPath(
      dialogTitle: '选择要绑定的本地项目文件夹',
    );
    if (path != null && mounted) {
      setState(() {
        _boundPathCtrl.text = path;
        if (_nameCtrl.text.trim().isEmpty) {
          final segments = path.split(RegExp(r'[/\\]+')).where((s) => s.isNotEmpty);
          if (segments.isNotEmpty) {
            _nameCtrl.text = segments.last;
          }
        }
      });
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? _startDate
        : (_targetDate ?? _startDate.add(const Duration(days: 30)));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _targetDate = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '请输入项目名称');
      return;
    }
    if (_storageMode == StorageMode.bound && _boundPathCtrl.text.trim().isEmpty) {
      setState(() => _error = '请选择要绑定的本地文件夹');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final tags = _tagsCtrl.text
          .split(RegExp(r'[,，\s]+'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final project = await context.read<AppState>().createProject(
            name: name,
            template: _selectedTemplate,
            storageMode: _storageMode,
            existingFolderPath: _storageMode == StorageMode.bound
                ? _boundPathCtrl.text.trim()
                : null,
            scaffoldMissingFolders: _scaffoldMissingFolders,
            summary: _summaryCtrl.text.trim(),
            startDate: _startDate,
            targetDate: _targetDate,
            generateDefaultMilestones: _generateDefaultMilestones,
            tags: tags,
          );
      if (mounted) Navigator.of(context).pop(project);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = '创建失败: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final templates = state.allTemplates;
    final categories = <String>{'全部', ...templates.map((t) => t.category)}.toList();
    final visibleTemplates = _templateCategoryFilter == '全部'
        ? templates
        : templates.where((t) => t.category == _templateCategoryFilter).toList();

    final isWide = MediaQuery.of(context).size.width >= 680;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isWide ? 32 : 12,
        vertical: isWide ? 28 : 16,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 740),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '新建项目',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '选择行业模板与文件存放方式，一键生成规范目录与规划节点',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 19),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.border),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Storage Mode
                    Text(
                      '文件存放方式',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _StorageModeCard(
                            selected: _storageMode == StorageMode.managed,
                            icon: Icons.workspaces_outlined,
                            title: '统一工作区',
                            subtitle: '在工作区内按行业自动创建标准目录',
                            onTap: () => setState(
                              () => _storageMode = StorageMode.managed,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StorageModeCard(
                            selected: _storageMode == StorageMode.bound,
                            icon: Icons.link_outlined,
                            title: '绑定已有文件夹',
                            subtitle: '原地管理现有大文件，无需移动复制',
                            onTap: () => setState(
                              () => _storageMode = StorageMode.bound,
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (_storageMode == StorageMode.bound) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _boundPathCtrl,
                              decoration: const InputDecoration(
                                labelText: '本地文件夹路径',
                                hintText: '点击右侧选择已有项目目录',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: _pickExistingFolder,
                            icon: const Icon(Icons.folder_open_outlined, size: 16),
                            label: const Text('选择目录'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _scaffoldMissingFolders,
                        onChanged: (v) => setState(
                          () => _scaffoldMissingFolders = v ?? true,
                        ),
                        title: Text(
                          '自动补全模板中尚未存在的标准子目录',
                          style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),

                    // 2. Industry Template Selection
                    Row(
                      children: [
                        Text(
                          '行业模板',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final cat in categories)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: Text(cat),
                                      selected: _templateCategoryFilter == cat,
                                      visualDensity: VisualDensity.compact,
                                      onSelected: (_) => setState(
                                        () => _templateCategoryFilter = cat,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tpl in visibleTemplates)
                          _TemplateChoicePill(
                            template: tpl,
                            selected: tpl.id == _selectedTemplate.id,
                            onTap: () => setState(() => _selectedTemplate = tpl),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedTemplate.description,
                            style: TextStyle(fontSize: 12, color: p.textSecondary),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final folder in _selectedTemplate.defaultFolders)
                                Text(
                                  '/$folder',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.textMuted,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 3. Basic Info
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: '项目名称 *',
                        hintText: '如：2026年Q4财务决算、XX大桥施工图设计、《星海》分镜动画',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _summaryCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: '项目简介（可选）',
                        hintText: '一句话概括项目范围或背景',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => _pickDate(isStart: true),
                            borderRadius: BorderRadius.circular(8),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: '开始日期',
                                suffixIcon: Icon(Icons.calendar_today_outlined, size: 15),
                              ),
                              child: Text(
                                Formatters.date(_startDate),
                                style: const TextStyle(fontSize: 13.5),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: () => _pickDate(isStart: false),
                            borderRadius: BorderRadius.circular(8),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: '目标截止（可选）',
                                suffixIcon: Icon(Icons.event_outlined, size: 15),
                              ),
                              child: Text(
                                _targetDate == null
                                    ? '按模板节点自动推算'
                                    : Formatters.date(_targetDate),
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: _targetDate == null
                                      ? p.textMuted
                                      : p.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _tagsCtrl,
                      decoration: const InputDecoration(
                        labelText: '项目标签（可选，空格或逗号分隔）',
                        hintText: '如：重点 2026 外部合作',
                      ),
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _generateDefaultMilestones,
                      onChanged: (v) => setState(
                        () => _generateDefaultMilestones = v ?? true,
                      ),
                      title: Text(
                        '自动导入「${_selectedTemplate.name}」的 ${_selectedTemplate.defaultMilestones.length} 个推荐时间节点',
                        style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                      ),
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: TextStyle(fontSize: 12.5, color: p.danger),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            Divider(height: 1, color: p.border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _submitting ? null : () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _submitting ? null : _submit,
                    child: Text(_submitting ? '创建中...' : '创建项目'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorageModeCard extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _StorageModeCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: selected ? p.accentSoft : p.canvas,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? p.textPrimary : p.border,
            width: selected ? 1.3 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: p.textPrimary),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TemplateChoicePill extends StatelessWidget {
  final IndustryTemplate template;
  final bool selected;
  final VoidCallback onTap;

  const _TemplateChoicePill({
    required this.template,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final dotColor = Color(template.accentColorValue);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? p.accentSoft : p.canvas,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? p.textPrimary : p.border,
            width: selected ? 1.3 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              industryIconData(template.iconKey),
              size: 15,
              color: dotColor,
            ),
            const SizedBox(width: 6),
            Text(
              template.name,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: p.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
