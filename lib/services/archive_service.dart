import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../models/project.dart';
import '../utils/formatters.dart';
import 'project_file_service.dart';
import 'workspace_storage_service.dart';

class ArchiveFileRecord {
  final String relativePath;
  final int sizeBytes;
  final String sha256Hex;
  final DateTime modifiedAt;

  const ArchiveFileRecord({
    required this.relativePath,
    required this.sizeBytes,
    required this.sha256Hex,
    required this.modifiedAt,
  });

  Map<String, dynamic> toJson() => {
        'relativePath': relativePath,
        'sizeBytes': sizeBytes,
        'sha256': sha256Hex,
        'modifiedAt': modifiedAt.toIso8601String(),
      };
}

class ArchiveSealResult {
  final Project updatedProject;
  final String manifestMarkdownPath;
  final int fileCount;
  final int totalBytes;

  const ArchiveSealResult({
    required this.updatedProject,
    required this.manifestMarkdownPath,
    required this.fileCount,
    required this.totalBytes,
  });
}

/// Handles project completion sealing, SHA-256 manifest generation,
/// optional relocation into `<Workspace>/_归档库/<Year>`, and ZIP packaging.
class ArchiveService {
  static const String manifestMdName = 'ARCHIVE_MANIFEST.md';
  static const String manifestJsonName = 'archive_manifest.json';

  const ArchiveService._();

  /// Generates SHA-256 integrity records for every user file in [projectRoot].
  static Future<List<ArchiveFileRecord>> collectFileRecords(
    String projectRoot,
  ) async {
    final root = Directory(projectRoot);
    if (!root.existsSync()) return const [];
    final records = <ArchiveFileRecord>[];

    Future<void> walk(Directory current) async {
      await for (final entity in current.list(followLinks: false)) {
        final name = p.basename(entity.path);
        if (name == WorkspaceStorageService.metaDirName ||
            name == manifestMdName ||
            name == manifestJsonName ||
            name.startsWith('.')) {
          continue;
        }
        if (entity is Directory) {
          await walk(entity);
        } else if (entity is File) {
          final stat = await entity.stat();
          final digest = await sha256.bind(entity.openRead()).first;
          records.add(
            ArchiveFileRecord(
              relativePath:
                  ProjectFileService.toRelativePosix(projectRoot, entity.path),
              sizeBytes: stat.size,
              sha256Hex: digest.toString(),
              modifiedAt: stat.modified,
            ),
          );
        }
      }
    }

    await walk(root);
    records.sort((a, b) => a.relativePath.compareTo(b.relativePath));
    return records;
  }

  /// Seals and archives a project:
  /// 1. Optionally relocates managed projects into `<workspaceRoot>/_归档库/<Year>/`.
  /// 2. Computes SHA-256 checksums and writes `ARCHIVE_MANIFEST.md` & `archive_manifest.json`.
  /// 3. Updates project status to `archived` with `locked = true`.
  static Future<ArchiveSealResult> sealProject({
    required Project project,
    required String workspaceRoot,
    required String summaryNote,
    required bool moveManagedToArchiveFolder,
    required WorkspaceStorageService storage,
  }) async {
    final now = DateTime.now();
    var targetRoot = project.rootPath;

    // Relocate managed project into _归档库/<Year> when enabled and not already there.
    if (project.storageMode == StorageMode.managed &&
        moveManagedToArchiveFolder) {
      final archiveYearDir = p.join(
        workspaceRoot,
        WorkspaceStorageService.archiveRootFolderName,
        now.year.toString(),
      );
      final normalizedRoot = p.normalize(project.rootPath);
      final normalizedArchiveDir = p.normalize(archiveYearDir);
      if (!p.isWithin(normalizedArchiveDir, normalizedRoot)) {
        await Directory(archiveYearDir).create(recursive: true);
        final folderName = p.basename(project.rootPath);
        var destPath = p.join(archiveYearDir, folderName);
        var suffix = 2;
        while (Directory(destPath).existsSync()) {
          destPath = p.join(archiveYearDir, '${folderName}_$suffix');
          suffix++;
        }
        await _moveDirectory(Directory(project.rootPath), Directory(destPath));
        targetRoot = destPath;
      }
    }

    final records = await collectFileRecords(targetRoot);
    final totalBytes = records.fold<int>(0, (sum, r) => sum + r.sizeBytes);
    final archiveCode = project.archiveInfo.archiveCode.isNotEmpty
        ? project.archiveInfo.archiveCode
        : 'ARC-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}-${project.code}';

    final updated = project.copyWith(
      status: ProjectStatus.archived,
      rootPath: targetRoot,
      updatedAt: now,
      archiveInfo: project.archiveInfo.copyWith(
        archivedAt: now,
        archiveCode: archiveCode,
        summaryNote: summaryNote,
        archivedFileCount: records.length,
        archivedTotalBytes: totalBytes,
        locked: true,
      ),
      logs: [
        ProjectLogEntry(
          id: 'archive_${now.millisecondsSinceEpoch}',
          createdAt: now,
          category: '归档',
          content:
              '项目已封存归档（档号 $archiveCode，共 ${records.length} 个文件，${Formatters.fileSize(totalBytes)}）。',
        ),
        ...project.logs,
      ],
    );

    // Write human-readable Markdown manifest & machine-readable JSON manifest.
    final mdPath = p.join(targetRoot, manifestMdName);
    final jsonPath = p.join(targetRoot, manifestJsonName);
    await File(mdPath)
        .writeAsString(_buildManifestMarkdown(updated, records), flush: true);

    const encoder = JsonEncoder.withIndent('  ');
    await File(jsonPath).writeAsString(
      encoder.convert({
        'archiveCode': archiveCode,
        'archivedAt': now.toIso8601String(),
        'project': {
          'id': updated.id,
          'code': updated.code,
          'name': updated.name,
          'industryId': updated.industryId,
          'industryName': updated.industryName,
          'summary': updated.summary,
          'goals': updated.goals,
          'customFields': updated.customFields,
          'summaryNote': summaryNote,
        },
        'stats': {
          'fileCount': records.length,
          'totalBytes': totalBytes,
        },
        'files': records.map((r) => r.toJson()).toList(),
      }),
      flush: true,
    );

    await storage.saveProject(updated);

    return ArchiveSealResult(
      updatedProject: updated,
      manifestMarkdownPath: mdPath,
      fileCount: records.length,
      totalBytes: totalBytes,
    );
  }

  /// Exports the entire project folder (including `.folio/project.json` and
  /// `ARCHIVE_MANIFEST.md`) to a portable `.zip` file.
  static Future<String> exportProjectZip({
    required Project project,
    required String destinationZipPath,
  }) async {
    final rootDir = Directory(project.rootPath);
    if (!rootDir.existsSync()) {
      throw const FileSystemException('项目根目录不存在，无法打包');
    }

    final destFile = File(destinationZipPath);
    if (!destFile.parent.existsSync()) {
      await destFile.parent.create(recursive: true);
    }

    final encoder = ZipFileEncoder();
    encoder.create(destinationZipPath);
    try {
      final rootFolderName = Formatters.sanitizeFileName(
        '${project.code}_${project.name}',
      );
      await _addDirToZip(encoder, rootDir, project.rootPath, rootFolderName);
    } finally {
      await encoder.close();
    }
    return destinationZipPath;
  }

  static Future<void> _addDirToZip(
    ZipFileEncoder encoder,
    Directory current,
    String projectRoot,
    String zipPrefix,
  ) async {
    await for (final entity in current.list(followLinks: false)) {
      if (entity is Directory) {
        await _addDirToZip(encoder, entity, projectRoot, zipPrefix);
      } else if (entity is File) {
        final relPosix =
            ProjectFileService.toRelativePosix(projectRoot, entity.path);
        await encoder.addFile(entity, '$zipPrefix/$relPosix');
      }
    }
  }

  static String _buildManifestMarkdown(
    Project project,
    List<ArchiveFileRecord> records,
  ) {
    final buf = StringBuffer()
      ..writeln('# 项目归档清单 — ${project.name}')
      ..writeln()
      ..writeln('- **项目编号**：${project.code}')
      ..writeln('- **归档编号**：${project.archiveInfo.archiveCode}')
      ..writeln('- **所属行业**：${project.industryName}')
      ..writeln('- **归档时间**：${Formatters.dateTime(project.archiveInfo.archivedAt)}')
      ..writeln(
        '- **项目周期**：${Formatters.date(project.startDate)} ~ ${Formatters.date(project.targetDate)}',
      )
      ..writeln(
        '- **文件统计**：共 ${records.length} 个文件，总计 ${Formatters.fileSize(project.archiveInfo.archivedTotalBytes)}',
      )
      ..writeln();

    if (project.summary.trim().isNotEmpty) {
      buf
        ..writeln('## 项目简介')
        ..writeln(project.summary.trim())
        ..writeln();
    }

    if (project.goals.trim().isNotEmpty) {
      buf
        ..writeln('## 核心目标与规划')
        ..writeln(project.goals.trim())
        ..writeln();
    }

    if (project.customFields.isNotEmpty) {
      buf.writeln('## 行业属性信息');
      for (final entry in project.customFields.entries) {
        if (entry.value.trim().isNotEmpty) {
          buf.writeln('- **${entry.key}**：${entry.value}');
        }
      }
      buf.writeln();
    }

    if (project.milestones.isNotEmpty) {
      buf
        ..writeln('## 时间节点完成记录')
        ..writeln('| 节点名称 | 计划截止 | 状态 | 进度 |')
        ..writeln('| --- | --- | --- | --- |');
      for (final m in project.milestones) {
        buf.writeln(
          '| ${m.title} | ${Formatters.date(m.dueDate)} | ${m.status.label} | ${Formatters.percent(m.progress)} |',
        );
      }
      buf.writeln();
    }

    if (project.archiveInfo.summaryNote.trim().isNotEmpty) {
      buf
        ..writeln('## 结项总结与备注')
        ..writeln(project.archiveInfo.summaryNote.trim())
        ..writeln();
    }

    buf
      ..writeln('## 归档文件清单与校验码 (SHA-256)')
      ..writeln('| 相对路径 | 大小 | 修改时间 | SHA-256 (前16位) |')
      ..writeln('| --- | --- | --- | --- |');

    for (final r in records) {
      final shortHash =
          r.sha256Hex.length >= 16 ? r.sha256Hex.substring(0, 16) : r.sha256Hex;
      buf.writeln(
        '| `${r.relativePath}` | ${Formatters.fileSize(r.sizeBytes)} | ${Formatters.dateTime(r.modifiedAt)} | `$shortHash` |',
      );
    }
    return buf.toString();
  }

  static Future<void> _moveDirectory(Directory source, Directory dest) async {
    try {
      await source.rename(dest.path);
    } on FileSystemException {
      // Cross-device fallback: copy recursively then remove original.
      await _copyDirectory(source, dest);
      await source.delete(recursive: true);
    }
  }

  static Future<void> _copyDirectory(Directory source, Directory dest) async {
    await dest.create(recursive: true);
    await for (final entity in source.list(followLinks: false)) {
      final newPath = p.join(dest.path, p.basename(entity.path));
      if (entity is Directory) {
        await _copyDirectory(entity, Directory(newPath));
      } else if (entity is File) {
        await entity.copy(newPath);
      }
    }
  }
}
