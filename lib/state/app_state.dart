import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../data/builtin_templates.dart';
import '../models/industry_template.dart';
import '../models/project.dart';
import '../models/workspace_config.dart';
import '../services/archive_service.dart';
import '../services/workspace_storage_service.dart';
import '../utils/formatters.dart';

/// Central application state managing workspace configuration, industry templates,
/// active & archived projects, milestones, file metadata, and archiving flows.
class AppState extends ChangeNotifier {
  final WorkspaceStorageService storage;
  final Uuid _uuid = const Uuid();

  AppState({WorkspaceStorageService? storage})
      : storage = storage ?? const WorkspaceStorageService();

  bool _initialized = false;
  bool _loading = false;
  String? _lastError;
  WorkspaceConfig _config = const WorkspaceConfig(workspaceRoot: '');
  List<IndustryTemplate> _customTemplates = const [];
  List<Project> _projects = const [];

  bool get initialized => _initialized;
  bool get loading => _loading;
  String? get lastError => _lastError;
  WorkspaceConfig get config => _config;
  String get workspaceRoot => _config.workspaceRoot;

  List<IndustryTemplate> get customTemplates => _customTemplates;
  List<IndustryTemplate> get allTemplates => [
        ...BuiltInTemplates.all,
        ..._customTemplates,
      ];

  List<Project> get projects => _projects;
  List<Project> get activeProjects =>
      _projects.where((p) => !p.isArchived).toList();
  List<Project> get archivedProjects =>
      _projects.where((p) => p.isArchived).toList();

  ThemeMode get themeMode {
    switch (_config.themePreference) {
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
      case AppThemePreference.system:
        return ThemeMode.system;
    }
  }

  IndustryTemplate templateForProject(Project project) =>
      BuiltInTemplates.byId(project.industryId, _customTemplates);

  IndustryTemplate templateById(String id) =>
      BuiltInTemplates.byId(id, _customTemplates);

  Project? projectById(String id) {
    for (final p in _projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> initialize() async {
    _loading = true;
    _lastError = null;
    notifyListeners();
    try {
      _config = await storage.loadConfig();
      _customTemplates = await storage.loadCustomTemplates(_config.workspaceRoot);
      _projects = await storage.discoverAllProjects(_config);
      _initialized = true;
    } catch (e) {
      _lastError = '初始化工作区失败: $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> rescanWorkspace() async {
    _loading = true;
    notifyListeners();
    try {
      await storage.ensureWorkspaceExists(_config.workspaceRoot);
      _customTemplates = await storage.loadCustomTemplates(_config.workspaceRoot);
      _projects = await storage.discoverAllProjects(_config);
    } catch (e) {
      _lastError = '扫描工作区失败: $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> setWorkspaceRoot(String newRoot) async {
    if (newRoot.trim().isEmpty) return;
    await storage.ensureWorkspaceExists(newRoot);
    _config = _config.copyWith(workspaceRoot: newRoot);
    await storage.saveConfig(_config);
    await rescanWorkspace();
  }

  Future<void> setThemePreference(AppThemePreference pref) async {
    _config = _config.copyWith(themePreference: pref);
    await storage.saveConfig(_config);
    notifyListeners();
  }

  Future<void> toggleCompactProjectList() async {
    _config = _config.copyWith(compactProjectList: !_config.compactProjectList);
    await storage.saveConfig(_config);
    notifyListeners();
  }

  Future<void> setMoveManagedToArchiveFolder(bool value) async {
    _config = _config.copyWith(moveManagedToArchiveFolder: value);
    await storage.saveConfig(_config);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Project CRUD & Binding
  // ---------------------------------------------------------------------------

  /// Creates either a managed project under the unified workspace OR binds an
  /// existing local directory without moving its files.
  Future<Project> createProject({
    required String name,
    required IndustryTemplate template,
    required StorageMode storageMode,
    String? existingFolderPath,
    bool scaffoldMissingFolders = true,
    String summary = '',
    String goals = '',
    DateTime? startDate,
    DateTime? targetDate,
    Map<String, String>? initialFields,
    bool generateDefaultMilestones = true,
    List<String> tags = const [],
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    final code = Formatters.generateProjectCode(template.shortCode, now);
    final effectiveStart = startDate ?? DateTime(now.year, now.month, now.day);

    String rootPath;
    if (storageMode == StorageMode.managed) {
      rootPath = await storage.createManagedProjectDirectory(
        workspaceRoot: _config.workspaceRoot,
        industryName: template.name,
        projectCode: code,
        projectName: name,
        defaultFolders: template.defaultFolders,
      );
    } else {
      if (existingFolderPath == null || existingFolderPath.trim().isEmpty) {
        throw ArgumentError('请选择要绑定的已有目录');
      }
      final dir = Directory(existingFolderPath);
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      rootPath = existingFolderPath;
      if (scaffoldMissingFolders) {
        await storage.scaffoldTemplateFolders(rootPath, template.defaultFolders);
      }
    }

    // Build custom fields map with defaults + user overrides
    final fields = <String, String>{};
    for (final f in template.fields) {
      fields[f.label] = f.defaultValue;
    }
    if (initialFields != null) {
      fields.addAll(initialFields);
    }

    // Build milestones from template
    final milestones = <Milestone>[];
    if (generateDefaultMilestones) {
      DateTime prevStart = effectiveStart;
      for (final m in template.defaultMilestones) {
        final due = effectiveStart.add(Duration(days: m.offsetDays));
        milestones.add(
          Milestone(
            id: _uuid.v4(),
            title: m.title,
            description: m.description,
            startDate: prevStart,
            dueDate: due,
            status: MilestoneStatus.pending,
          ),
        );
        prevStart = due;
      }
    }

    final effectiveTarget = targetDate ??
        (milestones.isNotEmpty
            ? milestones.last.dueDate
            : effectiveStart.add(const Duration(days: 30)));

    final archiveChecklist = template.archiveChecklist
        .map(
          (item) => ArchiveCheckItem(
            id: _uuid.v4(),
            label: item,
          ),
        )
        .toList();

    final project = Project(
      id: id,
      code: code,
      name: name.trim(),
      industryId: template.id,
      industryName: template.name,
      status: ProjectStatus.active,
      storageMode: storageMode,
      rootPath: rootPath,
      summary: summary.trim(),
      goals: goals.trim(),
      createdAt: now,
      updatedAt: now,
      startDate: effectiveStart,
      targetDate: effectiveTarget,
      tags: tags,
      customFields: fields,
      milestones: milestones,
      archiveInfo: ArchiveInfo(checklist: archiveChecklist),
      logs: [
        ProjectLogEntry(
          id: _uuid.v4(),
          createdAt: now,
          category: '规划',
          content: storageMode == StorageMode.managed
              ? '创建项目并初始化「${template.name}」标准目录结构。'
              : '绑定本地目录并应用「${template.name}」行业模板。',
        ),
      ],
    );

    await storage.saveProject(project);

    if (storageMode == StorageMode.bound) {
      final updatedBound = [
        ..._config.boundProjects.where((b) => b.rootPath != rootPath),
        BoundProjectRef(projectId: project.id, rootPath: rootPath),
      ];
      _config = _config.copyWith(boundProjects: updatedBound);
      await storage.saveConfig(_config);
    }

    _projects = [project, ..._projects];
    notifyListeners();
    return project;
  }

  /// Imports/re-binds a folder that already contains a `.folio/project.json`.
  Future<Project?> importExistingFolioFolder(String folderPath) async {
    final loaded = await storage.readProjectFromRoot(folderPath);
    if (loaded == null) return null;
    final boundProject = loaded.copyWith(
      storageMode: StorageMode.bound,
      rootPath: folderPath,
    );
    final updatedBound = [
      ..._config.boundProjects.where((b) => b.rootPath != folderPath),
      BoundProjectRef(projectId: boundProject.id, rootPath: folderPath),
    ];
    _config = _config.copyWith(boundProjects: updatedBound);
    await storage.saveConfig(_config);
    _upsertInMemory(boundProject);
    return boundProject;
  }

  Future<void> updateProject(Project updated) async {
    final stamped = updated.copyWith(updatedAt: DateTime.now());
    await storage.saveProject(stamped);
    _upsertInMemory(stamped);
  }

  Future<void> toggleStar(Project project) async {
    await updateProject(project.copyWith(starred: !project.starred));
  }

  Future<int> scaffoldMissingTemplateFolders(Project project) async {
    final template = templateForProject(project);
    return storage.scaffoldTemplateFolders(
      project.rootPath,
      template.defaultFolders,
    );
  }

  Future<void> deleteProject(
    Project project, {
    required bool deleteFilesOnDisk,
  }) async {
    await storage.deleteProject(project, deleteFilesOnDisk: deleteFilesOnDisk);
    if (project.storageMode == StorageMode.bound) {
      _config = _config.copyWith(
        boundProjects: _config.boundProjects
            .where((b) => b.projectId != project.id && b.rootPath != project.rootPath)
            .toList(),
      );
      await storage.saveConfig(_config);
    }
    _projects = _projects.where((p) => p.id != project.id).toList();
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // File Metadata Sync
  // ---------------------------------------------------------------------------

  Future<void> upsertFileMetadata(
    Project project,
    FileMetadata metadata,
  ) async {
    final map = Map<String, FileMetadata>.from(project.fileMetadata);
    if (metadata.isEmpty) {
      map.remove(metadata.relativePath);
    } else {
      map[metadata.relativePath] = metadata;
    }
    await updateProject(project.copyWith(fileMetadata: map));
  }

  Future<void> syncFileMetadataAfterRename(
    Project project,
    String oldRelativePath,
    String newRelativePath,
  ) async {
    final map = Map<String, FileMetadata>.from(project.fileMetadata);
    var changed = false;
    final keys = map.keys.toList();
    for (final key in keys) {
      if (key == oldRelativePath) {
        final existing = map.remove(key)!;
        map[newRelativePath] = existing.copyWith(relativePath: newRelativePath);
        changed = true;
      } else if (key.startsWith('$oldRelativePath/')) {
        final existing = map.remove(key)!;
        final nextKey =
            '$newRelativePath${key.substring(oldRelativePath.length)}';
        map[nextKey] = existing.copyWith(relativePath: nextKey);
        changed = true;
      }
    }
    if (changed) {
      await updateProject(project.copyWith(fileMetadata: map));
    }
  }

  Future<void> removeFileMetadataForPath(
    Project project,
    String relativePath,
  ) async {
    final map = Map<String, FileMetadata>.from(project.fileMetadata);
    final before = map.length;
    map.removeWhere(
      (k, _) => k == relativePath || k.startsWith('$relativePath/'),
    );
    if (map.length != before) {
      await updateProject(project.copyWith(fileMetadata: map));
    }
  }

  // ---------------------------------------------------------------------------
  // Archive & Restore
  // ---------------------------------------------------------------------------

  Future<ArchiveSealResult> sealAndArchiveProject(
    Project project, {
    required String summaryNote,
    bool? moveToArchiveFolder,
  }) async {
    final result = await ArchiveService.sealProject(
      project: project,
      workspaceRoot: _config.workspaceRoot,
      summaryNote: summaryNote,
      moveManagedToArchiveFolder:
          moveToArchiveFolder ?? _config.moveManagedToArchiveFolder,
      storage: storage,
    );
    _upsertInMemory(result.updatedProject);
    return result;
  }

  Future<void> unarchiveProject(Project project) async {
    final now = DateTime.now();
    final updated = project.copyWith(
      status: ProjectStatus.active,
      updatedAt: now,
      archiveInfo: project.archiveInfo.copyWith(locked: false),
      logs: [
        ProjectLogEntry(
          id: _uuid.v4(),
          createdAt: now,
          category: '归档',
          content: '项目已解除封存并恢复为进行中状态。',
        ),
        ...project.logs,
      ],
    );
    await storage.saveProject(updated);
    _upsertInMemory(updated);
  }

  Future<String> exportProjectZip(
    Project project,
    String destinationZipPath,
  ) async {
    final outPath = await ArchiveService.exportProjectZip(
      project: project,
      destinationZipPath: destinationZipPath,
    );
    final updated = project.copyWith(
      archiveInfo: project.archiveInfo.copyWith(lastZipExportPath: outPath),
    );
    await updateProject(updated);
    return outPath;
  }

  // ---------------------------------------------------------------------------
  // Custom Industry Templates
  // ---------------------------------------------------------------------------

  Future<void> saveCustomTemplate(IndustryTemplate template) async {
    final clean = template.copyWith(
      id: template.id.isEmpty ? 'custom_${_uuid.v4().substring(0, 8)}' : template.id,
      isBuiltIn: false,
    );
    final list = List<IndustryTemplate>.from(_customTemplates);
    final idx = list.indexWhere((t) => t.id == clean.id);
    if (idx >= 0) {
      list[idx] = clean;
    } else {
      list.add(clean);
    }
    _customTemplates = list;
    await storage.saveCustomTemplates(_config.workspaceRoot, _customTemplates);
    notifyListeners();
  }

  Future<void> deleteCustomTemplate(String templateId) async {
    _customTemplates =
        _customTemplates.where((t) => t.id != templateId).toList();
    await storage.saveCustomTemplates(_config.workspaceRoot, _customTemplates);
    notifyListeners();
  }

  void _upsertInMemory(Project project) {
    final list = List<Project>.from(_projects);
    final idx = list.indexWhere((p) => p.id == project.id);
    if (idx >= 0) {
      list[idx] = project;
    } else {
      list.insert(0, project);
    }
    list.sort((a, b) {
      if (a.starred != b.starred) return a.starred ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    _projects = list;
    notifyListeners();
  }
}
