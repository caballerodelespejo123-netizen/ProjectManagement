import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/industry_template.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/template_editor_dialog.dart';

class TemplatesScreen extends StatefulWidget {
  final ValueChanged<IndustryTemplate> onUseTemplate;

  const TemplatesScreen({
    super.key,
    required this.onUseTemplate,
  });

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  String _category = '全部';

  Future<void> _openEditor({IndustryTemplate? existing}) async {
    final result = await showDialog<IndustryTemplate>(
      context: context,
      builder: (_) => TemplateEditorDialog(existing: existing),
    );
    if (result != null && mounted) {
      await context.read<AppState>().saveCustomTemplate(result);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已保存行业模板「${result.name}」')),
        );
      }
    }
  }

  Future<void> _deleteTemplate(IndustryTemplate tpl) async {
    final ok = await showConfirmDialog(
      context,
      title: '删除自定义模板？',
      message: '删除模板「${tpl.name}」不会影响已创建的项目文件。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (ok && mounted) {
      await context.read<AppState>().deleteCustomTemplate(tpl.id);
    }
  }

  void _inspectTemplate(IndustryTemplate tpl) {
    final p = context.folio;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.9,
        minChildSize: 0.45,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: ListView(
            controller: scrollCtrl,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color(tpl.accentColorValue).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      industryIconData(tpl.iconKey),
                      size: 19,
                      color: Color(tpl.accentColorValue),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tpl.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                        Text(
                          '${tpl.category} · 编号前缀 ${tpl.shortCode}${tpl.isBuiltIn ? ' · 内置模板' : ' · 自定义模板'}',
                          style: TextStyle(fontSize: 12, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      widget.onUseTemplate(tpl);
                    },
                    child: const Text('使用此模板'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                tpl.description,
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
              const SizedBox(height: 18),
              _detailSection(
                p,
                '标准目录结构 (${tpl.defaultFolders.length})',
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in tpl.defaultFolders)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: p.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.folder_outlined,
                              size: 14,
                              color: p.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(f, style: const TextStyle(fontSize: 12.5)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _detailSection(
                p,
                '行业专属属性字段 (${tpl.fields.length})',
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in tpl.fields)
                      Chip(
                        label: Text(f.label),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _detailSection(
                p,
                '推荐时间节点 (${tpl.defaultMilestones.length})',
                Column(
                  children: [
                    for (final m in tpl.defaultMilestones)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Icon(Icons.flag_outlined, size: 15, color: p.textMuted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                m.title,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            Text(
                              '+${m.offsetDays} 天',
                              style: TextStyle(fontSize: 12, color: p.textMuted),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _detailSection(
                p,
                '归档核对清单 (${tpl.archiveChecklist.length})',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final item in tpl.archiveChecklist)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              size: 15,
                              color: p.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _openEditor(
                        existing: tpl.copyWith(
                          name: '${tpl.name} (自定义)',
                          isBuiltIn: false,
                          id: '',
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_outlined, size: 15),
                    label: const Text('复制并自定义'),
                  ),
                  if (!tpl.isBuiltIn) ...[
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _openEditor(existing: tpl);
                      },
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: const Text('编辑'),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _deleteTemplate(tpl);
                      },
                      icon: Icon(Icons.delete_outline, size: 15, color: p.danger),
                      label: Text('删除', style: TextStyle(color: p.danger)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailSection(FolioPalette p, String title, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final templates = state.allTemplates;
    final categories = <String>{'全部', ...templates.map((t) => t.category)}.toList();
    final visible = _category == '全部'
        ? templates
        : templates.where((t) => t.category == _category).toList();
    final isWide = MediaQuery.of(context).size.width >= 900;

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
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '行业模板库',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '内置 14 大常见行业规范目录、专属字段与归档清单，并支持无限扩展自定义行业',
                              style: TextStyle(fontSize: 12.5, color: p.textMuted),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _openEditor(),
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('自定义行业'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final cat in categories)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(cat),
                              selected: _category == cat,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) => setState(() => _category = cat),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Divider(height: 1, color: p.border),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isWide ? 32 : 16,
              vertical: 16,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: LayoutBuilder(
                  builder: (ctx, box) {
                    final cols = box.maxWidth >= 960
                        ? 3
                        : (box.maxWidth >= 580 ? 2 : 1);
                    const spacing = 14.0;
                    final w = (box.maxWidth - spacing * (cols - 1)) / cols;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final tpl in visible)
                          SizedBox(
                            width: w,
                            child: HairlineCard(
                              onTap: () => _inspectTemplate(tpl),
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: Color(tpl.accentColorValue)
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Icon(
                                          industryIconData(tpl.iconKey),
                                          size: 18,
                                          color: Color(tpl.accentColorValue),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              tpl.name,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                color: p.textPrimary,
                                              ),
                                            ),
                                            Text(
                                              '${tpl.category} · ${tpl.defaultFolders.length} 个目录 · ${tpl.defaultMilestones.length} 个节点',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                color: p.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    height: 38,
                                    child: Text(
                                      tpl.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          minimumSize: Size.zero,
                                        ),
                                        onPressed: () => _inspectTemplate(tpl),
                                        child: const Text('查看结构'),
                                      ),
                                      const Spacer(),
                                      OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          minimumSize: Size.zero,
                                        ),
                                        onPressed: () =>
                                            widget.onUseTemplate(tpl),
                                        child: const Text(
                                          '使用模板',
                                          style: TextStyle(fontSize: 12.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
