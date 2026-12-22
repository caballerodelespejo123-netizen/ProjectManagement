import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/industry_template.dart';
import '../models/project.dart';
import '../models/workspace_config.dart';
import '../utils/formatters.dart';

/// Persists device configuration, custom industry templates, and per-project
/// `.folio/project.json` manifests for seamless Syncthing / cloud / NAS sync
/// across Android, Windows 11, and Linux.
class WorkspaceStorageService {
  static const String metaDirName = '.folio';
  static const String projectMetaFileName = 'project.json';
  static const String customTemplatesFileName = '.folio_templates.json';
  static const String archiveRootFolderName = '_归档库';
  static const String configFileName = 'folio_config.json';

  final String? overrideConfigDir;
  final String? overrideDefaultWorkspace;

  const WorkspaceStorageService({
    this.overrideConfigDir,
    this.overrideDefaultWorkspace,
  });

  Future<Directory> _resolveConfigDir() async {
    if (overrideConfigDir != null) {
      final dir = Directory(overrideConfigDir!);
      if (!dir.existsSync()) dir.createSync(recursive: true);
      return dir;
    }
    final supportDir = await getApplicationSupportDirectory();
    if (!supportDir.existsSync()) supportDir.createSync(recursive: true);
    return supportDir;
  }

  Future<String> resolveDefaultWorkspaceRoot() async {
    if (overrideDefaultWorkspace != null) {
      return overrideDefaultWorkspace!;
    }
    if (Platform.isAndroid) {
      final externalDir = await getExternalStorageDirectory();
      final base = externalDir ?? await getApplicationDocumentsDirectory();
      return p.join(base.path, 'FolioWorkspace');
    }
    final docs = await getApplicationDocumentsDirectory();
    return p.join(docs.path, 'FolioWorkspace');
  }

  Future<WorkspaceConfig> loadConfig() async {
    final configDir = await _resolveConfigDir();
    final fallbackWorkspace = await resolveDefaultWorkspaceRoot();
    final file = File(p.join(configDir.path, configFileName));

    if (!file.existsSync()) {
      final initial = WorkspaceConfig(workspaceRoot: fallbackWorkspace);
      await ensureWorkspaceExists(initial.workspaceRoot);
      await saveConfig(initial);
      return initial;
    }

    try {
      final raw = await file.readAsString();
      final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
      final cfg = WorkspaceConfig.fromJson(
        jsonMap,
        fallbackWorkspaceRoot: fallbackWorkspace,
      );
      await ensureWorkspaceExists(cfg.workspaceRoot);
      return cfg;
    } catch (_) {
      final fallback = WorkspaceConfig(workspaceRoot: fallbackWorkspace);
      await ensureWorkspaceExists(fallback.workspaceRoot);
      return fallback;
    }
  }

  Future<void> saveConfig(WorkspaceConfig config) async {
    final configDir = await _resolveConfigDir();
    final file = File(p.join(configDir.path, configFileName));
    await _atomicWriteJson(file, config.toJson());
  }

  Future<void> ensureWorkspaceExists(String workspaceRoot) async {
    final dir = Directory(workspaceRoot);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
  }

  /// Loads custom templates stored at `<workspaceRoot>/.folio_templates.json`
  /// so custom industries travel with the synced workspace.
  Future<List<IndustryTemplate>> loadCustomTemplates(
    String workspaceRoot,
  ) async {
    final file = File(p.join(workspaceRoot, customTemplatesFileName));
    if (!file.existsSync()) return const [];
    try {
      final raw = await file.readAsString();
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(IndustryTemplate.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCustomTemplates(
    String workspaceRoot,
    List<IndustryTemplate> templates,
  ) async {
    await ensureWorkspaceExists(workspaceRoot);
    final file = File(p.join(workspaceRoot, customTemplatesFileName));
    final encoder = const JsonEncoder.withIndent('  ');
    await _atomicWriteString(
      file,
      encoder.convert(templates.map((t) => t.toJson()).toList()),
    );
  }

  /// Creates the physical folder tree for a managed project under
  /// `<workspaceRoot>/<industryName>/<code_safeName>`.
  Future<String> createManagedProjectDirectory({
    required String workspaceRoot,
    required String industryName,
    required String projectCode,
    required String projectName,
    required List<String> defaultFolders,
  }) async {
    final safeIndustry = Formatters.sanitizeFileName(industryName);
    final safeName = Formatters.sanitizeFileName(projectName);
    final folderBase = '${Formatters.sanitizeFileName(projectCode)}_$safeName';
    var projectDirPath = p.join(workspaceRoot, safeIndustry, folderBase);

    // Avoid overwriting if an identical path already exists.
    var suffix = 2;
    while (Directory(projectDirPath).existsSync()) {
      projectDirPath =
          p.join(workspaceRoot, safeIndustry, '${folderBase}_$suffix');
      suffix++;
    }

    await Directory(projectDirPath).create(recursive: true);
    await scaffoldTemplateFolders(projectDirPath, defaultFolders);
    return projectDirPath;
  }

  /// Creates any missing standard industry subfolders inside a project root
  /// (works for both managed projects and bound existing folders).
  Future<int> scaffoldTemplateFolders(
    String projectRootPath,
    List<String> folders,
  ) async {
    var createdCount = 0;
    for (final folder in folders) {
      final trimmed = folder.trim();
      if (trimmed.isEmpty) continue;
      final segments = trimmed
          .split(RegExp(r'[/\\]+'))
          .where((s) => s.isNotEmpty)
          .map(Formatters.sanitizeFileName)
          .toList();
      if (segments.isEmpty) continue;
      final subPath = p.joinAll([projectRootPath, ...segments]);
      final dir = Directory(subPath);
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
        createdCount++;
      }
    }
    return createdCount;
  }

  File projectManifestFile(String projectRootPath) =>
      File(p.join(projectRootPath, metaDirName, projectMetaFileName));

  Future<void> saveProject(Project project) async {
    final rootDir = Directory(project.rootPath);
    if (!rootDir.existsSync()) {
      await rootDir.create(recursive: true);
    }
    final metaDir = Directory(p.join(project.rootPath, metaDirName));
    if (!metaDir.existsSync()) {
      await metaDir.create(recursive: true);
    }
    final manifestFile = projectManifestFile(project.rootPath);
    await _atomicWriteJson(manifestFile, project.toJson());
  }

  Future<Project?> readProjectFromRoot(String projectRootPath) async {
    final manifestFile = projectManifestFile(projectRootPath);
    if (!manifestFile.existsSync()) return null;
    try {
      final raw = await manifestFile.readAsString();
      final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
      return Project.fromJson(jsonMap, resolvedRootPath: projectRootPath);
    } catch (_) {
      return null;
    }
  }

  /// Discovers all projects inside the unified workspace (up to 4 levels deep)
  /// AND loads all externally bound projects from [config.boundProjects].
  Future<List<Project>> discoverAllProjects(WorkspaceConfig config) async {
    final byId = <String, Project>{};

    // 1. Scan unified workspace root for `.folio/project.json`
    final workspaceDir = Directory(config.workspaceRoot);
    if (workspaceDir.existsSync()) {
      await _scanDirectoryForProjects(workspaceDir, 0, 4, byId);
    }

    // 2. Load bound external folders
    for (final bound in config.boundProjects) {
      final dir = Directory(bound.rootPath);
      if (!dir.existsSync()) continue;
      final loaded = await readProjectFromRoot(bound.rootPath);
      if (loaded != null) {
        byId[loaded.id] = loaded.copyWith(
          storageMode: StorageMode.bound,
          rootPath: bound.rootPath,
        );
      }
    }

    final projects = byId.values.toList()
      ..sort((a, b) {
        if (a.starred != b.starred) return a.starred ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    return projects;
  }

  Future<void> _scanDirectoryForProjects(
    Directory dir,
    int depth,
    int maxDepth,
    Map<String, Project> out,
  ) async {
    if (depth > maxDepth) return;

    // If this folder itself is a Folio project, load it and don't descend further.
    final manifest = projectManifestFile(dir.path);
    if (manifest.existsSync()) {
      final project = await readProjectFromRoot(dir.path);
      if (project != null) {
        out[project.id] = project.copyWith(rootPath: dir.path);
      }
      return;
    }

    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! Directory) continue;
        final base = p.basename(entity.path);
        if (base.startsWith('.')) continue;
        await _scanDirectoryForProjects(entity, depth + 1, maxDepth, out);
      }
    } catch (_) {
      // Skip inaccessible directories gracefully.
    }
  }

  /// Removes a project either by unlinking (keeps all files on disk, deletes `.folio`
  /// if requested) or permanently deleting managed project files.
  Future<void> deleteProject(
    Project project, {
    required bool deleteFilesOnDisk,
  }) async {
    final rootDir = Directory(project.rootPath);
    if (!rootDir.existsSync()) return;

    if (deleteFilesOnDisk && project.storageMode == StorageMode.managed) {
      await rootDir.delete(recursive: true);
    } else {
      final metaDir = Directory(p.join(project.rootPath, metaDirName));
      if (metaDir.existsSync()) {
        await metaDir.delete(recursive: true);
      }
    }
  }

  Future<void> _atomicWriteJson(File target, Map<String, dynamic> data) async {
    const encoder = JsonEncoder.withIndent('  ');
    await _atomicWriteString(target, encoder.convert(data));
  }

  Future<void> _atomicWriteString(File target, String content) async {
    final parent = target.parent;
    if (!parent.existsSync()) {
      await parent.create(recursive: true);
    }
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(content, flush: true);
    if (target.existsSync()) {
      await target.delete();
    }
    await tmp.rename(target.path);
  }
}
