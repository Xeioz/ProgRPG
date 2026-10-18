import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Diagnostics {
  static String latest = '';
  static String describe(Object error) {
    if (error is MissingPluginException) return 'STORAGE_PLUGIN';
    final text = error.toString().toLowerCase();
    if (text.contains('full')) return 'STORAGE_FULL';
    if (text.contains('locked') || text.contains('busy')) return 'STORAGE_BUSY';
    if (text.contains('corrupt') || text.contains('malformed')) {
      return 'STORAGE_DAMAGED';
    }
    if (text.contains('no such') || text.contains('version')) {
      return 'STORAGE_SCHEMA';
    }
    return 'STORAGE_OPEN';
  }

  /// Avoid SQL arguments, task titles, names and filesystem paths in reports.
  static Future<String> record(Object error, StackTrace stack) async {
    final code = describe(error);
    final frames = stack
        .toString()
        .split('\n')
        .where((line) => line.contains('package:progress_tracker/'))
        .take(8)
        .join('\n');
    latest =
        '${DateTime.now().toUtc().toIso8601String()}\n$code\n${error.runtimeType}\n$frames';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_startup_diagnostic', latest);
    } catch (_) {
      /* Keep in memory when the preferences plugin is unavailable. */
    }
    return code;
  }

  static Future<void> copy(String version) async {
    var report = latest;
    if (report.isEmpty) {
      try {
        report = (await SharedPreferences.getInstance())
                .getString('last_startup_diagnostic') ??
            '';
      } catch (_) {}
    }
    await Clipboard.setData(ClipboardData(text: 'ProgRPG $version\n$report'));
  }
}
