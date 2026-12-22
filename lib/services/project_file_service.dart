import 'dart:io';

import 'package:path/path.dart' as p;

import '../models/project.dart';
import '../utils/formatters.dart';
import 'workspace_storage_service.dart';

class ProjectFsEntry {
  final String name;
  final String fullPath;
  final String relativePath; // POSIX `/` normalized relative to project root
  final bool isDirectory;
  final int sizeBytes;
  final DateTime modifiedAt;
  final String extension;

  const ProjectFsEntry({
    required this.name,
    required this.fullPath,
    required this.relativePath,
    required this.isDirectory,
    required this.sizeBytes,
    required this.modifiedAt,
    required this.extension,
  });
}

class ProjectFolderStats {
  final int fileCount;
  final int directoryCount;
  final int totalBytes;

  const ProjectFolderStats({
    required this.fileCount,
    required this.directoryCount,
    required this.totalBytes,
  });
}

class ProjectFileService {
  const ProjectFileService._();

  static const Set<String> imageExtensions = {
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
    '.gif',
    '.bmp',
  };

  static const Set<String> textExtensions = {
    '.md',
    '.markdown',
    '.txt',
    '.json',
    '.yaml',
    '.yml',
    '.csv',
    '.xml',
    '.html',
    '.css',
    '.js',
    '.ts',
    '.dart',
    '.py',
    '.c',
    '.cpp',
    '.h',
    '.java',
    '.kt',
    '.sql',
    '.ini',
    '.toml',
    '.log',
    '.tex',
    '.srt',
  };

  static bool isImageExtension(String ext) =>
      imageExtensions.contains(ext.toLowerCase());

  static bool isTextExtension(String ext) =>
      textExtensions.contains(ext.toLowerCase());

  /// Converts a full path inside [projectRoot] into a portable POSIX relative path.
  static String toRelativePosix(String projectRoot, String fullPath) {
    final rel = p.relative(fullPath, from: projectRoot);
    return p.posix.joinAll(p.split(rel));
  }

  /// Resolves a POSIX relative path back to the OS-native absolute path.
  static String fromRelativePosix(String projectRoot, String relativePosix) {
    if (relativePosix.isEmpty || relativePosix == '.') return projectRoot;
    final parts = relativePosix.split('/').where((s) => s.isNotEmpty).toList();
    return p.joinAll([projectRoot, ...parts]);
  }

  /// Lists immediate children of [relativeDir] inside [projectRoot].
  /// Directories are sorted first, followed by files alphabetically.
  static Future<List<ProjectFsEntry>> listDirectory(
    String projectRoot, {
    String relativeDir = '',
  }) async {
    return Future(() {
      final targetPath = fromRelativePosix(projectRoot, relativeDir);
      final dir = Directory(targetPath);
      if (!dir.existsSync()) return const <ProjectFsEntry>[];

      final entries = <ProjectFsEntry>[];
      for (final entity in dir.listSync(followLinks: false)) {
        final name = p.basename(entity.path);
        if (name == WorkspaceStorageService.metaDirName ||
            name.startsWith('.')) {
          continue;
        }
        try {
          final stat = entity.statSync();
          final isDir = stat.type == FileSystemEntityType.directory;
          entries.add(
            ProjectFsEntry(
              name: name,
              fullPath: entity.path,
              relativePath: toRelativePosix(projectRoot, entity.path),
              isDirectory: isDir,
              sizeBytes: isDir ? 0 : stat.size,
              modifiedAt: stat.modified,
              extension: isDir ? '' : p.extension(name).toLowerCase(),
            ),
          );
        } catch (_) {
          // Ignore transient or unreadable entries.
        }
      }

      entries.sort((a, b) {
        if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
      return entries;
    });
  }

  /// Returns all top-level and nested subdirectories inside [projectRoot]
  /// for folder-tree sidebar and Move-To pickers.
  static Future<List<String>> listAllSubdirectories(String projectRoot) async {
    return Future(() {
      final root = Directory(projectRoot);
      if (!root.existsSync()) return const <String>[];
      final dirs = <String>[];

      void walk(Directory current, int depth) {
        if (depth > 4) return;
        try {
          for (final entity in current.listSync(followLinks: false)) {
            if (entity is! Directory) continue;
            final name = p.basename(entity.path);
            if (name == WorkspaceStorageService.metaDirName ||
                name.startsWith('.')) {
              continue;
            }
            dirs.add(toRelativePosix(projectRoot, entity.path));
            walk(entity, depth + 1);
          }
        } catch (_) {}
      }

      walk(root, 0);
      dirs.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return dirs;
    });
  }

  /// Recursively searches files inside [projectRoot] matching query or tag.
  static Future<List<ProjectFsEntry>> searchFiles(
    Project project, {
    String query = '',
    String? tagFilter,
    bool pinnedOnly = false,
  }) async {
    final root = Directory(project.rootPath);
    if (!root.existsSync()) return const [];

    final q = query.trim().toLowerCase();
    final results = <ProjectFsEntry>[];

    Future<void> walk(Directory dir) async {
      try {
        await for (final entity in dir.list(followLinks: false)) {
          final name = p.basename(entity.path);
          if (name == WorkspaceStorageService.metaDirName ||
              name.startsWith('.')) {
            continue;
          }
          if (entity is Directory) {
            await walk(entity);
          } else if (entity is File) {
            final rel = toRelativePosix(project.rootPath, entity.path);
            final meta = project.fileMetadata[rel];
            if (pinnedOnly && (meta == null || !meta.pinned)) continue;
            if (tagFilter != null &&
                tagFilter.isNotEmpty &&
                (meta == null || !meta.tags.contains(tagFilter))) {
              continue;
            }
            if (q.isNotEmpty) {
              final matchesName = name.toLowerCase().contains(q) ||
                  rel.toLowerCase().contains(q);
              final matchesMeta = meta != null &&
                  (meta.note.toLowerCase().contains(q) ||
                      meta.version.toLowerCase().contains(q) ||
                      meta.tags.any((t) => t.toLowerCase().contains(q)));
              if (!matchesName && !matchesMeta) continue;
            }
            final stat = await entity.stat();
            results.add(
              ProjectFsEntry(
                name: name,
                fullPath: entity.path,
                relativePath: rel,
                isDirectory: false,
                sizeBytes: stat.size,
                modifiedAt: stat.modified,
                extension: p.extension(name).toLowerCase(),
              ),
            );
          }
        }
      } catch (_) {}
    }

    await walk(root);
    results.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return results;
  }

  /// Copies external files into `[projectRoot]/[relativeTargetDir]`.
  /// Automatically deduplicates filenames if a collision occurs.
  static Future<List<String>> importFiles({
    required String projectRoot,
    required String relativeTargetDir,
    required List<String> sourceFilePaths,
  }) async {
    final targetDirPath = fromRelativePosix(projectRoot, relativeTargetDir);
    final targetDir = Directory(targetDirPath);
    if (!targetDir.existsSync()) {
      await targetDir.create(recursive: true);
    }

    final importedRelativePaths = <String>[];
    for (final srcPath in sourceFilePaths) {
      final srcFile = File(srcPath);
      if (!srcFile.existsSync()) continue;
      final baseName = p.basenameWithoutExtension(srcPath);
      final ext = p.extension(srcPath);
      var destPath = p.join(targetDirPath, '$baseName$ext');
      var counter = 2;
      while (File(destPath).existsSync()) {
        destPath = p.join(targetDirPath, '${baseName}_$counter$ext');
        counter++;
      }
      await srcFile.copy(destPath);
      importedRelativePaths.add(toRelativePosix(projectRoot, destPath));
    }
    return importedRelativePaths;
  }

  static Future<String> createFolder({
    required String projectRoot,
    required String relativeParentDir,
    required String folderName,
  }) async {
    final safe = Formatters.sanitizeFileName(folderName);
    final parentPath = fromRelativePosix(projectRoot, relativeParentDir);
    final newPath = p.join(parentPath, safe);
    final dir = Directory(newPath);
    if (dir.existsSync()) {
      throw const FileSystemException('同名文件夹已存在');
    }
    await dir.create(recursive: true);
    return toRelativePosix(projectRoot, newPath);
  }

  /// Creates a quick Markdown note file directly inside the current folder.
  static Future<String> createMarkdownNote({
    required String projectRoot,
    required String relativeParentDir,
    required String fileName,
    String initialContent = '',
  }) async {
    var safe = Formatters.sanitizeFileName(fileName);
    if (!safe.toLowerCase().endsWith('.md')) {
      safe = '$safe.md';
    }
    final parentPath = fromRelativePosix(projectRoot, relativeParentDir);
    final newPath = p.join(parentPath, safe);
    final file = File(newPath);
    if (file.existsSync()) {
      throw const FileSystemException('同名文件已存在');
    }
    await file.create(recursive: true);
    await file.writeAsString(initialContent);
    return toRelativePosix(projectRoot, newPath);
  }

  static Future<String> renameEntry({
    required String projectRoot,
    required ProjectFsEntry entry,
    required String newName,
  }) async {
    final safe = Formatters.sanitizeFileName(newName);
    final parentPath = p.dirname(entry.fullPath);
    final destPath = p.join(parentPath, safe);
    if (destPath == entry.fullPath) return entry.relativePath;
    if (File(destPath).existsSync() || Directory(destPath).existsSync()) {
      throw const FileSystemException('目标名称已存在');
    }
    if (entry.isDirectory) {
      await Directory(entry.fullPath).rename(destPath);
    } else {
      await File(entry.fullPath).rename(destPath);
    }
    return toRelativePosix(projectRoot, destPath);
  }

  static Future<String> moveFile({
    required String projectRoot,
    required ProjectFsEntry entry,
    required String targetRelativeDir,
  }) async {
    final targetDir = fromRelativePosix(projectRoot, targetRelativeDir);
    final destPath = p.join(targetDir, entry.name);
    if (destPath == entry.fullPath) return entry.relativePath;
    if (File(destPath).existsSync() || Directory(destPath).existsSync()) {
      throw const FileSystemException('目标文件夹已存在同名项');
    }
    if (!Directory(targetDir).existsSync()) {
      await Directory(targetDir).create(recursive: true);
    }
    if (entry.isDirectory) {
      await Directory(entry.fullPath).rename(destPath);
    } else {
      await File(entry.fullPath).rename(destPath);
    }
    return toRelativePosix(projectRoot, destPath);
  }

  static Future<void> deleteEntry(ProjectFsEntry entry) async {
    if (entry.isDirectory) {
      await Directory(entry.fullPath).delete(recursive: true);
    } else {
      await File(entry.fullPath).delete();
    }
  }

  static Future<ProjectFolderStats> computeStats(String projectRoot) async {
    return Future(() {
      final root = Directory(projectRoot);
      if (!root.existsSync()) {
        return const ProjectFolderStats(
          fileCount: 0,
          directoryCount: 0,
          totalBytes: 0,
        );
      }
      var files = 0;
      var dirs = 0;
      var bytes = 0;

      void walk(Directory current) {
        try {
          for (final entity in current.listSync(followLinks: false)) {
            final name = p.basename(entity.path);
            if (name == WorkspaceStorageService.metaDirName ||
                name.startsWith('.')) {
              continue;
            }
            if (entity is Directory) {
              dirs++;
              walk(entity);
            } else if (entity is File) {
              files++;
              bytes += entity.lengthSync();
            }
          }
        } catch (_) {}
      }

      walk(root);
      return ProjectFolderStats(
        fileCount: files,
        directoryCount: dirs,
        totalBytes: bytes,
      );
    });
  }

  /// Reads up to [maxBytes] of a text file for safe in-app preview.
  static Future<String> readTextPreview(
    String filePath, {
    int maxBytes = 256 * 1024,
  }) async {
    final file = File(filePath);
    if (!file.existsSync()) return '';
    final len = await file.length();
    if (len <= maxBytes) {
      return file.readAsString();
    }
    final bytes = await file.openRead(0, maxBytes).fold<List<int>>(
      <int>[],
      (prev, chunk) => prev..addAll(chunk),
    );
    return '${String.fromCharCodes(bytes)}\n\n--- 文件较大 (${Formatters.fileSize(len)})，仅预览前 ${Formatters.fileSize(maxBytes)}，请使用外部应用查看完整内容 ---';
  }
}
