import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/tutorial_progress.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/services/tutorial_store.dart';

void main() {
  late DatabaseService db;
  late Directory directory;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('progrpg-guide-');
    db = DatabaseService(databasePath: '${directory.path}/progress.db');
  });
  tearDown(() async {
    await (await db.database).close();
    await directory.delete(recursive: true);
  });

  test(
      'Only a valid new profile gets an automatic tour; rename preserves status',
      () async {
    await expectLater(
        db.saveLocalProfile('  '), throwsA(isA<DatabaseException>()));
    expect(await (await db.database).query('users'), isEmpty);
    await db.saveLocalProfile('Darren');
    final store = TutorialStore(db);
    expect((await store.load())!.status, 'pending');
    await store.update(status: 'skipped');
    await db.saveLocalProfile('Xeioz');
    expect((await store.load())!.shouldOffer, isFalse);
  });

  test('Old profiles reading lessons do not become first-time users', () async {
    await db.saveLocalProfile('Darren');
    await (await db.database).delete('app_metadata',
        where: 'key = ?', whereArgs: [tutorialProgressKey(db.currentUserId)]);
    final store = TutorialStore(db);
    expect(await store.load(), isNull);
    await store.update(lesson: 'quests');
    expect((await store.load())!.shouldOffer, isFalse);
    expect((await store.load())!.lessons, {'quests'});
  });

  test(
      'Tour resume, lesson merging and backup preserve profile-owned progress without rewards',
      () async {
    await db.saveLocalProfile('Darren');
    final store = TutorialStore(db);
    final before = await (await db.database).query('users');
    await store.update(status: 'active', step: 'timer');
    await Future.wait(
        [store.update(lesson: 'quests'), store.update(lesson: 'timers')]);
    expect((await TutorialStore(db).load())!.step, 'timer');
    final backup = await db.exportBackup();
    await store.update(status: 'completed');
    await db.restoreBackup(backup);
    final restored = (await TutorialStore(db).load())!;
    expect(restored.status, 'active');
    expect(restored.lessons, {'quests', 'timers'});
    expect(await (await db.database).query('users'), before);
    expect(await (await db.database).query('tasks'), isEmpty);
    expect(await (await db.database).query('timer_sessions'), isEmpty);
    final other = await (await db.database).insert('users', {
      'name': 'Other',
      'email': 'other@local',
      'password_hash': '',
      'created_at': '2026-10-25'
    });
    db.setCurrentUserId(other);
    expect(await TutorialStore(db).load(), isNull);
  });

  test(
      'Damaged optional metadata never blocks app access and Replay repairs it',
      () async {
    await db.saveLocalProfile('Darren');
    final store = TutorialStore(db);
    for (final bad in ['broken', '{"version":99}', '[]']) {
      await (await db.database).update('app_metadata', {'value': bad},
          where: 'key = ?', whereArgs: [tutorialProgressKey(db.currentUserId)]);
      expect(await store.load(), isNull);
      await store.update(status: 'active', step: 'home');
      expect((await store.load())!.status, 'active');
    }
  });
}
