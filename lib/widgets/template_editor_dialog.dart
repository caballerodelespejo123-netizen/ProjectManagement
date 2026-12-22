import 'package:material_ui/material_ui.dart';

import '../models/industry_template.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';

/// Dialog for creating or editing a custom industry template.
class TemplateEditorDialog extends StatefulWidget {
  final IndustryTemplate? existing;

  const TemplateEditorDialog({super.key, this.existing});

  @override
  State<TemplateEditorDialog> createState() => _TemplateEditorDialogState();
}

class _TemplateEditorDialogState extends State<TemplateEditorDialog> {
  static const _iconKeys = [
    'folder',
    'architecture',
    'science',
    'account_balance',
    'people',
    'newspaper',
    'medical_services',
    'inventory_2',
    'gavel',
    'menu_book',
    'auto_stories',
    'palette',
    'movie',
    'sports_esports',
  ];

  static const _accentColors = [
    0xFF52525B,
    0xFF3B82F6,
    0xFF6366F1,
    0xFF10B981,
    0xFF0EA5E9,
    0xFFF59E0B,
    0xFFEF4444,
    0xFF8B5CF6,
    0xFF14B8A6,
    0xFFEC4899,
  ];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _foldersCtrl;
  late final TextEditingController _fieldsCtrl;
  late final TextEditingController _milestonesCtrl;
  late final TextEditingController _checklistCtrl;

  late String _iconKey;
  late int _accentColor;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _categoryCtrl = TextEditingController(text: e?.category ?? '自定义行业');
    _codeCtrl = TextEditingController(text: e?.shortCode ?? 'CUS');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _foldersCtrl = TextEditingController(
      text: (e?.defaultFolders ??
              ['01_规划与资料', '02_核心文档', '03_过程文件', '04_成果与交付'])
          .join('\n'),
    );
    _fieldsCtrl = TextEditingController(
      text: (e?.fields.map((f) => f.label).toList() ?? ['负责人', '合作方', '阶段'])
          .join('\n'),
    );
    _milestonesCtrl = TextEditingController(
      text: (e?.defaultMilestones
                  .map((m) => '${m.title} | ${m.offsetDays}')
                  .toList() ??
              ['项目启动与规划 | 7', '阶段评审 | 21', '完成交付与归档 | 35'])
          .join('\n'),
    );
    _checklistCtrl = TextEditingController(
      text: (e?.archiveChecklist ?? ['最终成果文件齐全', '过程记录已整理', '已完成验收确认'])
          .join('\n'),
    );
    _iconKey = e?.iconKey ?? 'folder';
    _accentColor = e?.accentColorValue ?? 0xFF3B82F6;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _categoryCtrl.dispose();
    _codeCtrl.dispose();
    _descCtrl.dispose();
    _foldersCtrl.dispose();
    _fieldsCtrl.dispose();
    _milestonesCtrl.dispose();
    _checklistCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '请输入模板名称');
      return;
    }

    final folders = _foldersCtrl.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final fields = _fieldsCtrl.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .map((label) => IndustryFieldDef(key: label, label: label))
        .toList();

    final milestones = <MilestoneTemplate>[];
    var fallbackOffset = 7;
    for (final line in _milestonesCtrl.text.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final parts = trimmed.split('|');
      final title = parts.first.trim();
      final days = parts.length > 1
          ? int.tryParse(parts[1].trim()) ?? fallbackOffset
          : fallbackOffset;
      milestones.add(MilestoneTemplate(title: title, offsetDays: days));
      fallbackOffset = days + 14;
    }

    final checklist = _checklistCtrl.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final shortCode = _codeCtrl.text.trim().isEmpty
        ? 'CUS'
        : _codeCtrl.text.trim().toUpperCase().substring(
              0,
              _codeCtrl.text.trim().length.clamp(1, 5),
            );

    final tpl = IndustryTemplate(
      id: (widget.existing != null && !widget.existing!.isBuiltIn)
          ? widget.existing!.id
          : '',
      name: name,
      category: _categoryCtrl.text.trim().isEmpty
          ? '自定义行业'
          : _categoryCtrl.text.trim(),
      shortCode: shortCode,
      description: _descCtrl.text.trim().isEmpty
          ? '自定义行业项目模板'
          : _descCtrl.text.trim(),
      iconKey: _iconKey,
      accentColorValue: _accentColor,
      defaultFolders: folders.isEmpty ? ['01_资料', '02_交付'] : folders,
      fields: fields,
      defaultMilestones: milestones,
      archiveChecklist: checklist,
      isBuiltIn: false,
    );

    Navigator.of(context).pop(tpl);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null || widget.existing!.isBuiltIn
                          ? '创建自定义行业模板'
                          : '编辑行业模板',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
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
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: '行业名称 *',
                              hintText: '如：建筑室内设计 / 音乐制作 / 电商大促',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _categoryCtrl,
                            decoration: const InputDecoration(
                              labelText: '分类',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 84,
                          child: TextField(
                            controller: _codeCtrl,
                            decoration: const InputDecoration(
                              labelText: '编号前缀',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _descCtrl,
                      decoration: const InputDecoration(
                        labelText: '模板简介',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '图标与色标',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final key in _iconKeys)
                          InkWell(
                            onTap: () => setState(() => _iconKey = key),
                            borderRadius: BorderRadius.circular(7),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: _iconKey == key ? p.accentSoft : p.canvas,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: _iconKey == key
                                      ? p.textPrimary
                                      : p.border,
                                ),
                              ),
                              child: Icon(
                                industryIconData(key),
                                size: 17,
                                color: Color(_accentColor),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final colorVal in _accentColors)
                          GestureDetector(
                            onTap: () => setState(() => _accentColor = colorVal),
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: Color(colorVal),
                                shape: BoxShape.circle,
                                border: _accentColor == colorVal
                                    ? Border.all(
                                        color: p.textPrimary,
                                        width: 2.2,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _foldersCtrl,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: '默认子目录结构（每行一个目录）',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _fieldsCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: '行业专属属性字段（每行一个字段名）',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _milestonesCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: '推荐时间节点（每行格式：节点名 | 距启动天数）',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _checklistCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: '归档核对清单（每行一条）',
                        alignLabelWithHint: true,
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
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
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _save,
                    child: const Text('保存模板'),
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
