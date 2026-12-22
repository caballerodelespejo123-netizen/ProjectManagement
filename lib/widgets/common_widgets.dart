import 'package:material_ui/material_ui.dart';

import '../models/industry_template.dart';
import '../models/project.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Maps template `iconKey` strings to minimalist outline icons.
IconData industryIconData(String iconKey) {
  switch (iconKey) {
    case 'architecture':
      return Icons.architecture_outlined;
    case 'science':
      return Icons.science_outlined;
    case 'account_balance':
      return Icons.account_balance_outlined;
    case 'people':
      return Icons.people_outline;
    case 'newspaper':
      return Icons.newspaper_outlined;
    case 'medical_services':
      return Icons.medical_services_outlined;
    case 'inventory_2':
      return Icons.inventory_2_outlined;
    case 'gavel':
      return Icons.gavel_outlined;
    case 'menu_book':
      return Icons.menu_book_outlined;
    case 'auto_stories':
      return Icons.auto_stories_outlined;
    case 'palette':
      return Icons.palette_outlined;
    case 'movie':
      return Icons.movie_outlined;
    case 'sports_esports':
      return Icons.sports_esports_outlined;
    default:
      return Icons.folder_outlined;
  }
}

/// Crisp hairline bordered container (flat, zero heavy shadows).
class HairlineCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final double borderRadius;

  const HairlineCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.backgroundColor,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final radius = BorderRadius.circular(borderRadius);
    final bg = backgroundColor ?? p.canvas;

    if (onTap == null) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: radius,
          border: Border.all(color: p.border, width: 1),
        ),
        child: child,
      );
    }

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: p.border, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        hoverColor: p.surface,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Subtle pill displaying a status dot and compact label.
class StatusPill extends StatelessWidget {
  final String label;
  final Color dotColor;
  final bool subtle;

  const StatusPill({
    super.key,
    required this.label,
    required this.dotColor,
    this.subtle = true,
  });

  factory StatusPill.project(BuildContext context, ProjectStatus status) {
    final p = context.folio;
    switch (status) {
      case ProjectStatus.planning:
        return StatusPill(label: status.label, dotColor: const Color(0xFF6366F1));
      case ProjectStatus.active:
        return StatusPill(label: status.label, dotColor: p.success);
      case ProjectStatus.onHold:
        return StatusPill(label: status.label, dotColor: p.warning);
      case ProjectStatus.completed:
        return StatusPill(label: status.label, dotColor: const Color(0xFF0EA5E9));
      case ProjectStatus.archived:
        return StatusPill(label: status.label, dotColor: p.textMuted);
    }
  }

  factory StatusPill.milestone(BuildContext context, MilestoneStatus status) {
    final p = context.folio;
    switch (status) {
      case MilestoneStatus.pending:
        return StatusPill(label: status.label, dotColor: p.textMuted);
      case MilestoneStatus.inProgress:
        return StatusPill(label: status.label, dotColor: const Color(0xFF3B82F6));
      case MilestoneStatus.done:
        return StatusPill(label: status.label, dotColor: p.success);
      case MilestoneStatus.delayed:
        return StatusPill(label: status.label, dotColor: p.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: subtle ? p.surface : dotColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6.5,
            height: 6.5,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Minimalist industry label with subtle colored dot and optional icon.
class IndustryBadge extends StatelessWidget {
  final IndustryTemplate template;
  final bool showIcon;

  const IndustryBadge({
    super.key,
    required this.template,
    this.showIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final dotColor = Color(template.accentColorValue);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 3),
      decoration: BoxDecoration(
        color: p.surfaceSubtle,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(industryIconData(template.iconKey), size: 13, color: dotColor),
            const SizedBox(width: 5),
          ] else ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            template.name,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Razor-thin minimalist progress bar.
class MinimalProgressBar extends StatelessWidget {
  final double value;
  final Color? color;
  final double height;

  const MinimalProgressBar({
    super.key,
    required this.value,
    this.color,
    this.height = 4,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final clamped = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        color: p.surfaceSubtle,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: clamped,
          child: Container(
            color: color ?? p.textPrimary,
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(fontSize: 12, color: p.textMuted),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: p.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              child: Icon(icon, size: 22, color: p.textMuted),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                subtitle,
                style: TextStyle(fontSize: 13, color: p.textMuted),
                textAlign: TextAlign.center,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 18),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = '确认',
  bool destructive = false,
}) async {
  final p = context.folio;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: const TextStyle(fontSize: 16)),
      content: Text(message, style: TextStyle(color: p.textSecondary)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: p.danger,
                  foregroundColor: Colors.white,
                )
              : null,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Global quick-search palette (Ctrl+K / search button) searching across
/// projects, milestones, tags, and industry templates.
class QuickSearchDialog extends StatefulWidget {
  final List<Project> projects;
  final List<IndustryTemplate> templates;
  final ValueChanged<Project> onSelectProject;
  final ValueChanged<IndustryTemplate> onCreateFromTemplate;

  const QuickSearchDialog({
    super.key,
    required this.projects,
    required this.templates,
    required this.onSelectProject,
    required this.onCreateFromTemplate,
  });

  @override
  State<QuickSearchDialog> createState() => _QuickSearchDialogState();
}

class _QuickSearchDialogState extends State<QuickSearchDialog> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final q = _query.trim().toLowerCase();

    final matchedProjects = widget.projects.where((proj) {
      if (q.isEmpty) return true;
      return proj.name.toLowerCase().contains(q) ||
          proj.code.toLowerCase().contains(q) ||
          proj.industryName.toLowerCase().contains(q) ||
          proj.summary.toLowerCase().contains(q) ||
          proj.tags.any((t) => t.toLowerCase().contains(q)) ||
          proj.customFields.values.any((v) => v.toLowerCase().contains(q));
    }).take(8).toList();

    final matchedMilestones = <(Project, Milestone)>[];
    if (q.isNotEmpty) {
      for (final proj in widget.projects) {
        for (final m in proj.milestones) {
          if (m.title.toLowerCase().contains(q) ||
              m.description.toLowerCase().contains(q)) {
            matchedMilestones.add((proj, m));
          }
        }
      }
    }

    final matchedTemplates = widget.templates.where((t) {
      if (q.isEmpty) return false;
      return t.name.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q);
    }).take(5).toList();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580, maxHeight: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Row(
                children: [
                  Icon(Icons.search, size: 19, color: p.textMuted),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: '搜索项目名称、编号、行业、时间节点或标签...',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                  if (_query.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close, size: 17),
                      onPressed: () {
                        _controller.clear();
                        setState(() => _query = '');
                      },
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: p.border),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  if (matchedProjects.isNotEmpty) ...[
                    _groupLabel(p, '项目 (${matchedProjects.length})'),
                    for (final proj in matchedProjects)
                      ListTile(
                        dense: true,
                        leading: Icon(
                          proj.isArchived
                              ? Icons.inventory_2_outlined
                              : Icons.folder_outlined,
                          size: 18,
                          color: p.textSecondary,
                        ),
                        title: Text(
                          proj.name,
                          style: const TextStyle(fontSize: 13.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${proj.industryName} · ${proj.code}',
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                        ),
                        trailing: StatusPill.project(context, proj.status),
                        onTap: () {
                          Navigator.of(context).pop();
                          widget.onSelectProject(proj);
                        },
                      ),
                  ],
                  if (matchedMilestones.isNotEmpty) ...[
                    _groupLabel(p, '时间节点 (${matchedMilestones.length})'),
                    for (final pair in matchedMilestones.take(6))
                      ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.flag_outlined,
                          size: 18,
                          color: p.textSecondary,
                        ),
                        title: Text(
                          pair.$2.title,
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        subtitle: Text(
                          '${pair.$1.name} · 截止 ${Formatters.date(pair.$2.dueDate)}',
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                        ),
                        onTap: () {
                          Navigator.of(context).pop();
                          widget.onSelectProject(pair.$1);
                        },
                      ),
                  ],
                  if (matchedTemplates.isNotEmpty) ...[
                    _groupLabel(p, '使用行业模板新建'),
                    for (final tpl in matchedTemplates)
                      ListTile(
                        dense: true,
                        leading: Icon(
                          industryIconData(tpl.iconKey),
                          size: 18,
                          color: Color(tpl.accentColorValue),
                        ),
                        title: Text(
                          '新建「${tpl.name}」项目',
                          style: const TextStyle(fontSize: 13.5),
                        ),
                        subtitle: Text(
                          tpl.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                        ),
                        onTap: () {
                          Navigator.of(context).pop();
                          widget.onCreateFromTemplate(tpl);
                        },
                      ),
                  ],
                  if (matchedProjects.isEmpty &&
                      matchedMilestones.isEmpty &&
                      matchedTemplates.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(28),
                      child: Center(
                        child: Text(
                          '没有找到匹配的结果',
                          style: TextStyle(fontSize: 13, color: p.textMuted),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groupLabel(FolioPalette p, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: p.textMuted,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
