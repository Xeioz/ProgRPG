import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late DatabaseService db;
  late Task quest;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('progrpg-backup-test-');
    db = DatabaseService(databasePath: '${directory.path}/progress.db');
    db.clock = () => DateTime(2026, 10, 17, 12);
    await db.saveLocalProfile('Original hero');
    final goal = await db.createGoal(Goal(
        id: 0, userId: db.currentUserId, title: 'Quest log', status: 'active'));
    quest = await db.createTask(Task(
        id: 0,
        userId: db.currentUserId,
        goalId: goal.id,
        title: 'Original quest',
        questType: QuestType.daily));
    await db.setTaskCompletion(quest.id, true);
    await (await db.database).rawUpdate(
        "UPDATE player_state SET xp = 4500, owned = '[\"milestone_adventurer\"]', avatar = 'milestone_adventurer'");
  });
  tearDown(() async {
    await (await db.database).close();
    await directory.delete(recursive: true);
  });

  String alter(String text, void Function(Map<String, dynamic>) change) {
    final envelope = jsonDecode(text) as Map<String, dynamic>;
    final payload =
        jsonDecode(envelope['payload'] as String) as Map<String, dynamic>;
    change(payload);
    envelope['payload'] = jsonEncode(payload);
    envelope['sha256'] =
        sha256.convert(utf8.encode(envelope['payload'] as String)).toString();
    return jsonEncode(envelope);
  }

  test(
      'round trip preserves quests, history, avatars, timers and profile after reopen',
      () async {
    final timer = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 30), strict: true);
    await db.timerCommand(timer.id, 'end', focusDeltaMs: 300000);
    final backup = await db.exportBackup();
    final original = jsonDecode(jsonDecode(backup)['payload'])['tables'];
    await db.saveLocalProfile('Changed hero');
    await db.deleteTask(quest.id);
    final recovery = await db.restoreBackup(backup);
    expect(await File(recovery).exists(), isTrue);
    final recoveryPayload =
        jsonDecode(jsonDecode(await File(recovery).readAsString())['payload']);
    expect(recoveryPayload['tables']['users'][0]['name'], 'Changed hero');
    expect(recoveryPayload['tables']['tasks'], isEmpty);
    await (await db.database).close();
    db = DatabaseService(databasePath: '${directory.path}/progress.db');
    db.clock = () => DateTime(2026, 10, 17, 12);
    expect((await db.restoreLocalProfile())?['name'], 'Original hero');
    final restored =
        jsonDecode(jsonDecode(await db.exportBackup())['payload'])['tables'];
    for (final table in [
      'tasks',
      'player_state',
      'daily_entries',
      'timer_sessions',
      'timer_daily',
      'task_rewards'
    ]) {
      expect(restored[table], original[table], reason: table);
    }
  });

  test(
      'malformed, wrong version, checksum and missing tables cannot change progress',
      () async {
    final backup = await db.exportBackup();
    final envelope = jsonDecode(backup) as Map<String, dynamic>;
    for (final bad in [
      '{broken',
      jsonEncode({...envelope, 'version': 99}),
      jsonEncode({...envelope, 'sha256': 'invalid'}),
      alter(backup, (p) => p['tables'].remove('tasks')),
      alter(backup, (p) => p['tables']['player_state'][0]['xp'] = -1),
      alter(backup, (p) => p['tables']['tasks'][0]['title'] = 123),
    ]) {
      await expectLater(
          db.restoreBackup(bad), throwsA(isA<DatabaseException>()));
      expect(await db.exportBackup(), backup);
    }
  });

  test('foreign key failure rolls back deletion and retains recovery copy',
      () async {
    final backup = await db.exportBackup();
    final invalid =
        alter(backup, (p) => p['tables']['tasks'][0]['goal_id'] = 999999);
    await expectLater(db.restoreBackup(invalid), throwsA(anything));
    expect(await db.exportBackup(), backup);
    expect(await db.recoveryBackup(), backup);
  });

  test('failed recovery write prevents replacement', () async {
    final backup = await db.exportBackup();
    await db.saveLocalProfile('Do not lose me');
    await Directory('${directory.path}/progress.db.before-restore.json')
        .create();
    await expectLater(
        db.restoreBackup(backup), throwsA(isA<FileSystemException>()));
    expect((await db.getCurrentUser())['name'], 'Do not lose me');
  });

  test('active timers block export and restore without changing session',
      () async {
    final backup = await db.exportBackup();
    final timer = await db.startTimer(TimerMode.busy,
        target: const Duration(minutes: 30), strict: true);
    await expectLater(db.exportBackup(), throwsA(isA<DatabaseException>()));
    await expectLater(
        db.restoreBackup(backup), throwsA(isA<DatabaseException>()));
    expect((await db.activeTimer())?.id, timer.id);
  });
}
