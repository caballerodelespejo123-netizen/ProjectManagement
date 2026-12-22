import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/industry_template.dart';
import '../models/project.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/create_project_dialog.dart';
import 'archive_vault_screen.dart';
import 'dashboard_screen.dart';
import 'global_timeline_screen.dart';
import 'project_detail/project_detail_screen.dart';
import 'projects_screen.dart';
import 'settings_screen.dart';
import 'templates_screen.dart';

class _OpenSearchIntent extends Intent {
  const _OpenSearchIntent();
}

/// Minimalist responsive navigation shell adapting smoothly across
/// Windows 11, Linux (sidebar layout) and Android (bottom nav layout).
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  // 0: 总览, 1: 全部项目, 2: 时间节点, 3: 归档库, 4: 行业模板, 5: 设置
  int _selectedNav = 0;
  String? _openProjectId;
  int _openProjectTab = 0;

  void _openProject(Project project, {int tab = 0}) {
    setState(() {
      _openProjectId = project.id;
      _openProjectTab = tab;
    });
  }

  void _closeProject() {
    setState(() {
      _openProjectId = null;
      _openProjectTab = 0;
    });
  }

  void _selectNav(int index) {
    setState(() {
      _selectedNav = index;
      _openProjectId = null;
    });
  }

  Future<void> _openCreateProject({IndustryTemplate? template}) async {
    final created = await showDialog<Project>(
      context: context,
      builder: (_) => CreateProjectDialog(initialTemplate: template),
    );
    if (created != null && mounted) {
      _openProject(created, tab: 0);
    }
  }

  Future<void> _openQuickSearch() async {
    final state = context.read<AppState>();
    await showDialog(
      context: context,
      builder: (_) => QuickSearchDialog(
        projects: state.projects,
        templates: state.allTemplates,
        onSelectProject: (proj) => _openProject(proj),
        onCreateFromTemplate: (tpl) => _openCreateProject(template: tpl),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final isDesktopLayout = MediaQuery.of(context).size.width >= 760;

    if (!state.initialized && state.loading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(strokeWidth: 2),
              const SizedBox(height: 14),
              Text(
                '正在加载工作区...',
                style: TextStyle(fontSize: 13, color: p.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    final content = _buildBody();

    return Shortcuts(
      shortcuts: {
        LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyK):
            const _OpenSearchIntent(),
        LogicalKeySet(LogicalKeyboardKey.meta, LogicalKeyboardKey.keyK):
            const _OpenSearchIntent(),
      },
      child: Actions(
        actions: {
          _OpenSearchIntent: CallbackAction<_OpenSearchIntent>(
            onInvoke: (_) {
              _openQuickSearch();
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: isDesktopLayout
              ? _buildDesktopScaffold(p, state, content)
              : _buildMobileScaffold(p, state, content),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_openProjectId != null) {
      return ProjectDetailScreen(
        projectId: _openProjectId!,
        initialTab: _openProjectTab,
        onBack: _closeProject,
      );
    }

    switch (_selectedNav) {
      case 0:
        return DashboardScreen(
          onOpenProject: (proj) => _openProject(proj),
          onOpenProjectTab: (proj, tab) => _openProject(proj, tab: tab),
          onCreateProject: _openCreateProject,
          onNavigateTab: _selectNav,
        );
      case 1:
        return ProjectsScreen(
          onOpenProject: (proj) => _openProject(proj),
          onCreateProject: _openCreateProject,
        );
      case 2:
        return GlobalTimelineScreen(
          onOpenProjectTab: (proj, tab) => _openProject(proj, tab: tab),
        );
      case 3:
        return ArchiveVaultScreen(
          onOpenProject: (proj) => _openProject(proj),
        );
      case 4:
        return TemplatesScreen(
          onUseTemplate: (tpl) => _openCreateProject(template: tpl),
        );
      case 5:
        return const SettingsScreen();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildDesktopScaffold(
    FolioPalette p,
    AppState state,
    Widget content,
  ) {
    return Scaffold(
      body: Row(
        children: [
          // Minimalist Left Sidebar
          Container(
            width: 232,
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(right: BorderSide(color: p.border, width: 1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Brand Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 14, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '序',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).brightness ==
                                    Brightness.dark
                                ? const Color(0xFF111113)
                                : Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          '序库 Folio',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Quick Search Button (Ctrl+K)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: InkWell(
                    onTap: _openQuickSearch,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: p.canvas,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search, size: 15, color: p.textMuted),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '快速搜索...',
                              style: TextStyle(fontSize: 12.5, color: p.textMuted),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceSubtle,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Ctrl K',
                              style: TextStyle(
                                fontSize: 10,
                                color: p.textMuted,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Primary Nav Items
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    children: [
                      _sidebarItem(
                        p,
                        index: 0,
                        icon: Icons.space_dashboard_outlined,
                        label: '总览',
                      ),
                      _sidebarItem(
                        p,
                        index: 1,
                        icon: Icons.folder_copy_outlined,
                        label: '全部项目',
                        badge: state.activeProjects.length,
                      ),
                      _sidebarItem(
                        p,
                        index: 2,
                        icon: Icons.timeline_outlined,
                        label: '时间节点',
                      ),
                      _sidebarItem(
                        p,
                        index: 3,
                        icon: Icons.inventory_2_outlined,
                        label: '归档库',
                        badge: state.archivedProjects.length,
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: p.border),
                      const SizedBox(height: 10),
                      _sidebarItem(
                        p,
                        index: 4,
                        icon: Icons.grid_view_outlined,
                        label: '行业模板',
                      ),

                      // Starred Projects Quick Jump
                      if (state.projects.any((proj) => proj.starred)) ...[
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                          child: Text(
                            '星标项目',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: p.textMuted,
                            ),
                          ),
                        ),
                        for (final proj
                            in state.projects.where((e) => e.starred).take(6))
                          InkWell(
                            onTap: () => _openProject(proj),
                            borderRadius: BorderRadius.circular(7),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: _openProjectId == proj.id
                                    ? p.accentSoft
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(
                                        state
                                            .templateForProject(proj)
                                            .accentColorValue,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      proj.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: _openProjectId == proj.id
                                            ? p.textPrimary
                                            : p.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),

                // Sidebar Footer
                Divider(height: 1, color: p.border),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    children: [
                      _sidebarItem(
                        p,
                        index: 5,
                        icon: Icons.tune_outlined,
                        label: '工作区设置',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main Content Canvas
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _sidebarItem(
    FolioPalette p, {
    required int index,
    required IconData icon,
    required String label,
    int? badge,
  }) {
    final selected = _openProjectId == null && _selectedNav == index;
    return InkWell(
      onTap: () => _selectNav(index),
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          color: selected ? p.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 17.5,
              color: selected ? p.textPrimary : p.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? p.textPrimary : p.textSecondary,
                ),
              ),
            ),
            if (badge != null && badge > 0)
              Text(
                '$badge',
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileScaffold(
    FolioPalette p,
    AppState state,
    Widget content,
  ) {
    final showMainAppBar = _openProjectId == null;
    final bottomIndex = _selectedNav <= 3 ? _selectedNav : 0;

    return Scaffold(
      appBar: showMainAppBar
          ? AppBar(
              title: const Text('序库 Folio'),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(height: 1, color: p.border),
              ),
              actions: [
                IconButton(
                  tooltip: '快速搜索',
                  icon: const Icon(Icons.search, size: 21),
                  onPressed: _openQuickSearch,
                ),
                IconButton(
                  tooltip: '行业模板',
                  icon: Icon(
                    Icons.grid_view_outlined,
                    size: 20,
                    color: _selectedNav == 4 ? p.textPrimary : p.textSecondary,
                  ),
                  onPressed: () => _selectNav(4),
                ),
                IconButton(
                  tooltip: '设置',
                  icon: Icon(
                    Icons.tune_outlined,
                    size: 20,
                    color: _selectedNav == 5 ? p.textPrimary : p.textSecondary,
                  ),
                  onPressed: () => _selectNav(5),
                ),
              ],
            )
          : null,
      body: SafeArea(top: !showMainAppBar, child: content),
      bottomNavigationBar: _openProjectId == null
          ? Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.border, width: 1)),
              ),
              child: NavigationBar(
                height: 62,
                backgroundColor: p.canvas,
                indicatorColor: p.accentSoft,
                selectedIndex: bottomIndex,
                onDestinationSelected: _selectNav,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.space_dashboard_outlined, size: 21),
                    label: '总览',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.folder_copy_outlined, size: 21),
                    label: '项目',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.timeline_outlined, size: 21),
                    label: '时间',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.inventory_2_outlined, size: 21),
                    label: '归档',
                  ),
                ],
              ),
            )
          : null,
    );
  }
}
