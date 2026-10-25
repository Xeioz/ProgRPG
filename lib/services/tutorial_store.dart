import 'dart:convert';
import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;
import '../models/tutorial_progress.dart';
import 'database_service.dart';

/// Profile-owned, backup-compatible metadata. Missing records belong to
/// existing users and never trigger an unsolicited first-launch tour.
class TutorialStore {
  final DatabaseService db;
  final int userId;
  TutorialStore(this.db) : userId = db.currentUserId;
  Future<TutorialProgress?> load() async {
    final rows = await (await db.database).query('app_metadata',
        where: 'key = ?', whereArgs: [tutorialProgressKey(userId)]);
    if (rows.isEmpty) return null;
    return _decode(rows.single['value']);
  }

  TutorialProgress? _decode(Object? value) {
    try {
      return TutorialProgress.fromJson(
          jsonDecode(value as String) as Map<String, dynamic>);
    } catch (_) {
      // A damaged optional guide record must not block access to the app.
      return null;
    }
  }

  Future<void> update({String? status, String? step, String? lesson}) async {
    await (await db.database).transaction((txn) async {
      final rows = await txn.query('app_metadata',
          where: 'key = ?', whereArgs: [tutorialProgressKey(userId)]);
      final previous = (rows.isEmpty ? null : _decode(rows.single['value'])) ??
          const TutorialProgress(status: 'skipped');
      final next = TutorialProgress(
          status: status ?? previous.status,
          step: step ?? previous.step,
          lessons: {...previous.lessons, if (lesson != null) lesson});
      await txn.insert(
          'app_metadata',
          {
            'key': tutorialProgressKey(userId),
            'value': jsonEncode(next.toJson())
          },
          conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }
}
