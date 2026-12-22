import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/workspace_config.dart';
import '../services/platform_file_opener.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _changeWorkspaceRoot(BuildContext context) async {
    final picked = await FilePicker.platform.getDirectoryPath(
      dialogTitle: '选择统一工作区根目录',
    );
    if (picked == null || !context.mounted) return;
    await context.read<AppState>().setWorkspaceRoot(picked);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('工作区已切换至：$picked')),
      );
    }
  }

  Future<void> _importExistingFolioProject(BuildContext context) async {
    final picked = await FilePicker.platform.getDirectoryPath(
      dialogTitle: '选择包含 .folio/project.json 的已有项目目录',
    );
    if (picked == null || !context.mounted) return;
    final imported =
        await context.read<AppState>().importExistingFolioFolder(picked);
    if (!context.mounted) return;
    if (imported == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('该目录下未检测到 .folio/project.json，可通过「新建项目 -> 绑定已有文件夹」直接纳管'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已导入项目「${imported.name}」')),
      );
    }
  }

  String _platformLabel() {
    if (Platform.isAndroid) return 'Android';
    if (Platform.isWindows) return 'Windows 11';
    if (Platform.isLinux) return 'Linux';
    if (Platform.isMacOS) return 'macOS';
    return Platform.operatingSystem;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    final state = context.watch<AppState>();
    final cfg = state.config;
    final isWide = MediaQuery.of(context).size.width >= 900;

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 32 : 16,
        vertical: isWide ? 24 : 16,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '工作区与偏好设置',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 3),
              Text(
                '当前运行平台：${_platformLabel()} · 序库 Folio v1.0.0',
                style: TextStyle(fontSize: 12.5, color: p.textMuted),
              ),
              const SizedBox(height: 20),

              // Workspace Storage Card
              HairlineCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: '统一工作区目录',
                      subtitle: '新建托管项目会按行业自动归类存放于此目录，并支持多端网盘/Syncthing 同步',
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.border),
                      ),
                      child: SelectableText(
                        cfg.workspaceRoot,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12.5,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _changeWorkspaceRoot(context),
                          icon: const Icon(Icons.drive_file_move_outline, size: 16),
                          label: const Text('更改工作区目录'),
                        ),
                        OutlinedButton.icon(
                          onPressed: state.loading
                              ? null
                              : () async {
                                  await state.rescanWorkspace();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '扫描完成，当前共发现 ${state.projects.length} 个项目',
                                        ),
                                      ),
                                    );
                                  }
                                },
                          icon: const Icon(Icons.refresh_outlined, size: 16),
                          label: const Text('重新扫描工作区'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _importExistingFolioProject(context),
                          icon: const Icon(Icons.link_outlined, size: 16),
                          label: const Text('导入已有 .folio 项目'),
                        ),
                        if (PlatformFileOpener.isDesktop)
                          TextButton.icon(
                            onPressed: () => PlatformFileOpener.revealInFolder(
                              cfg.workspaceRoot,
                            ),
                            icon: const Icon(Icons.folder_open_outlined, size: 16),
                            label: const Text('打开工作区文件夹'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Appearance Card
              HairlineCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: '界面与显示',
                      subtitle: '保持克制留白，自动适配浅色与深色模式',
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<AppThemePreference>(
                      segments: const [
                        ButtonSegment(
                          value: AppThemePreference.system,
                          label: Text('跟随系统'),
                          icon: Icon(Icons.brightness_auto_outlined, size: 16),
                        ),
                        ButtonSegment(
                          value: AppThemePreference.light,
                          label: Text('浅色极简'),
                          icon: Icon(Icons.light_mode_outlined, size: 16),
                        ),
                        ButtonSegment(
                          value: AppThemePreference.dark,
                          label: Text('深色极简'),
                          icon: Icon(Icons.dark_mode_outlined, size: 16),
                        ),
                      ],
                      selected: {cfg.themePreference},
                      onSelectionChanged: (s) =>
                          state.setThemePreference(s.first),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        '项目列表默认使用紧凑列表视图',
                        style: TextStyle(fontSize: 13.5),
                      ),
                      subtitle: Text(
                        '项目较多时提升单屏信息密度',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                      value: cfg.compactProjectList,
                      onChanged: (_) => state.toggleCompactProjectList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Archive Behavior Card
              HairlineCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: '归档策略',
                      subtitle: '项目完成封存时的目录整理规则',
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        '托管项目归档时自动移入 _归档库/<年份> 目录',
                        style: TextStyle(fontSize: 13.5),
                      ),
                      subtitle: Text(
                        '仅对统一工作区内的托管项目生效；绑定已有目录的项目始终保持原路径不动',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                      value: cfg.moveManagedToArchiveFolder,
                      onChanged: state.setMoveManagedToArchiveFolder,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Multi-device Sync Info Card
              HairlineCard(
                backgroundColor: p.surface,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.sync_outlined, size: 18, color: p.textSecondary),
                        const SizedBox(width: 8),
                        Text(
                          'Android / Windows 11 / Linux 三端同步说明',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '每个项目的规划、时间节点、文件标签、行业字段与归档清单均以明文 JSON 独立保存在各自项目文件夹内的 `.folio/project.json` 中，不依赖容易锁死的单一全局数据库。\n\n'
                      '只需通过 Syncthing、OneDrive、Nextcloud 或局域网 NAS 同步你的工作区目录，在 Android、Windows 11 和 Linux 三端指向同一同步文件夹并点击「重新扫描工作区」，即可无缝共享全部项目与文件。',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.55,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
