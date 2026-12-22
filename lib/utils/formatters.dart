/// Formatting helpers for dates, durations, file sizes, and safe filenames.
class Formatters {
  const Formatters._();

  static String date(DateTime? dt) {
    if (dt == null) return '未设置';
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String shortDate(DateTime? dt) {
    if (dt == null) return '—';
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$m/$d';
  }

  static String dateTime(DateTime? dt) {
    if (dt == null) return '—';
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '${date(dt)} $h:$min';
  }

  static String relativeDeadline(DateTime? dueDate, {bool completed = false}) {
    if (dueDate == null) return '无截止日';
    if (completed) return '已完成';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final diff = target.difference(today).inDays;
    if (diff < 0) return '逾期 ${-diff} 天';
    if (diff == 0) return '今天到期';
    if (diff == 1) return '明天到期';
    if (diff <= 7) return '剩 $diff 天';
    if (diff <= 30) return '剩 $diff 天';
    return date(dueDate);
  }

  static String fileSize(int bytes) {
    if (bytes < 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(kb < 10 ? 1 : 0)} KB';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(mb < 10 ? 2 : 1)} MB';
    final gb = mb / 1024;
    return '${gb.toStringAsFixed(2)} GB';
  }

  static String percent(double value) {
    final clamped = value.clamp(0.0, 1.0);
    return '${(clamped * 100).round()}%';
  }

  /// Sanitizes a string for safe cross-platform directory/file names
  /// (Windows 11, Linux, Android).
  static String sanitizeFileName(String input) {
    final cleaned = input
        .trim()
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^\.+|\.+$'), '');
    if (cleaned.isEmpty) return 'untitled';
    return cleaned.length > 80 ? cleaned.substring(0, 80).trim() : cleaned;
  }

  /// Generates a clean short code prefix like `202612-01` or `PRJ-20261219`.
  static String generateProjectCode(String industryShortCode, DateTime now) {
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final s = (now.millisecondsSinceEpoch % 1000).toString().padLeft(3, '0');
    return '$industryShortCode-$y$m$d-$s';
  }
}
