import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;

/// Cross-platform utility for opening files with default OS applications
/// and revealing directories/files in the system file manager
/// (Android, Windows 11, Linux).
class PlatformFileOpener {
  const PlatformFileOpener._();

  static bool get isDesktop =>
      Platform.isLinux || Platform.isWindows || Platform.isMacOS;

  /// Opens a file with the system default handler (CAD, Photoshop, Word, PDF, etc.).
  static Future<String?> openFile(String filePath) async {
    try {
      if (Platform.isLinux) {
        final result = await Process.run('xdg-open', [filePath]);
        if (result.exitCode != 0) {
          return '无法打开文件: ${result.stderr}'.trim();
        }
        return null;
      }
      if (Platform.isWindows) {
        final result = await Process.run(
          'cmd',
          ['/c', 'start', '', filePath],
          runInShell: false,
        );
        if (result.exitCode != 0) {
          return '无法打开文件: ${result.stderr}'.trim();
        }
        return null;
      }
      if (Platform.isMacOS) {
        final result = await Process.run('open', [filePath]);
        if (result.exitCode != 0) {
          return '无法打开文件: ${result.stderr}'.trim();
        }
        return null;
      }
      // Android / iOS
      final res = await OpenFilex.open(filePath);
      if (res.type != ResultType.done) {
        return res.message.isNotEmpty ? res.message : '未找到可打开此文件的应用';
      }
      return null;
    } catch (e) {
      return '打开失败: $e';
    }
  }

  /// Opens a folder or selects a file in the native desktop file manager.
  static Future<String?> revealInFolder(String targetPath) async {
    try {
      final isFile = File(targetPath).existsSync();
      final dirPath = isFile ? p.dirname(targetPath) : targetPath;
      if (Platform.isWindows) {
        if (isFile) {
          await Process.run('explorer', ['/select,', targetPath]);
        } else {
          await Process.run('explorer', [dirPath]);
        }
        return null;
      }
      if (Platform.isLinux) {
        final result = await Process.run('xdg-open', [dirPath]);
        if (result.exitCode != 0) {
          return '无法打开目录: ${result.stderr}'.trim();
        }
        return null;
      }
      if (Platform.isMacOS) {
        if (isFile) {
          await Process.run('open', ['-R', targetPath]);
        } else {
          await Process.run('open', [dirPath]);
        }
        return null;
      }
      return '当前移动端平台请直接在应用内浏览文件';
    } catch (e) {
      return '打开目录失败: $e';
    }
  }
}
