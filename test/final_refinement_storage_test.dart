import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/services/notification_service.dart';

void main() {
  late DatabaseService db;
  late Directory directory;
  late DateTime now;
  late int goal;
  Future<Task> daily({int? minute = 720}) => db.createTask(Task(
      id: 0,
      userId: db.currentUserId,
      goalId: goal,
      title: 'Eat lunch',
      questType: QuestType.daily,
      dailyReminderMinute: minute));
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory =
        await Directory.systemTemp.createTemp('progrpg-final-refinement-');
    now = DateTime(2026, 10, 23, 10);
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    await db.saveLocalProfile('Darren');
    goal = (await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Routine',
            status: 'active')))
        .id;
    tz_data.initializeTimeZones();
  });
  tearDown(() async {
    await (await db.database).close();
    await directory.delete(recursive: true);
  });
  test(
      'Daily reminder persists through editing, completion and reset; invalid times rejected',
      () async {
    final task = await daily();
    expect((await db.getTask(task.id))!.dailyReminderMinute, 720);
    await db.completeTask(task.id);
    now = now.add(const Duration(days: 1));
    final fresh = (await db.getTask(task.id))!;
    expect(fresh.status, TaskStatus.pending);
    expect(fresh.dailyReminderMinute, 720);
    expect(
        (await db.updateTask(task.id, fresh.copyWith(dailyReminderMinute: 780)))
            .dailyReminderMinute,
        780);
    expect(
        (await db.updateTask(
                task.id, fresh.copyWith(dailyReminderMinute: null)))
            .dailyReminderMinute,
        isNull);
    await expectLater(daily(minute: -1), throwsA(isA<DatabaseException>()));
    await expectLater(daily(minute: 1440), throwsA(isA<DatabaseException>()));
    await expectLater(db.createTask(task.copyWith(questType: QuestType.main)),
        throwsA(isA<DatabaseException>()));
  });
  test(
      'daily noon uses local calendar time, skips completion today, handles midnight and DST',
      () async {
    final task = await daily();
    final singapore = tz.getLocation('Asia/Singapore');
    expect(dailyReminderTime(task, DateTime.utc(2026, 10, 23, 3), singapore),
        tz.TZDateTime(singapore, 2026, 10, 23, 12));
    expect(dailyReminderTime(task, DateTime.utc(2026, 10, 23, 4), singapore),
        tz.TZDateTime(singapore, 2026, 10, 24, 12));
    expect(
        dailyReminderTime(task.copyWith(status: TaskStatus.completed),
            DateTime.utc(2026, 10, 23, 3), singapore),
        tz.TZDateTime(singapore, 2026, 10, 24, 12));
    final ny = tz.getLocation('America/New_York');
    final before = tz.TZDateTime(ny, 2027, 3, 13, 13);
    final next = dailyReminderTime(task, before, ny)!;
    expect(next.hour, 12);
    expect(next.day, 14);
    expect(next.timeZoneOffset, const Duration(hours: -4));
    final midnight = task.copyWith(dailyReminderMinute: 0);
    expect(
        dailyReminderTime(midnight,
            tz.TZDateTime(singapore, 2026, 12, 31, 23, 59), singapore),
        tz.TZDateTime(singapore, 2027, 1, 1));
  });
  test(
      'multiple saved activities survive restart, stop preserves totals and continuation atomically replaces its source',
      () async {
    final first = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 30), label: 'Thesis');
    await db.timerCommand(first.id, 'end', focusDeltaMs: 600000);
    final second = await db.startTimer(TimerMode.busy,
        target: const Duration(minutes: 20), label: 'Exercise');
    now = now.add(const Duration(minutes: 5));
    await db.timerCommand(second.id, 'end');
    final xp = (await db.getPlayerState())['xp'];
    final dailyTime = await (await db.database).query('timer_daily');
    expect(await db.savedActivityCount(), 2);
    await db.setActivitySaved(first.id, false);
    expect(await db.savedActivityCount(), 1);
    expect((await db.getPlayerState())['xp'], xp);
    expect(await (await db.database).query('timer_daily'), dailyTime);
    await db.setActivitySaved(first.id, true);
    final next = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 20),
        label: 'Thesis',
        continuationOf: first.id);
    expect((await db.timerRecord(first.id))!.activityOpen, isFalse);
    expect(await db.savedActivityCount(), 1);
    await expectLater(
        db.setActivitySaved(next.id, false), throwsA(isA<DatabaseException>()));
    await db.timerCommand(next.id, 'end');
    await expectLater(
        db.startTimer(TimerMode.focus,
            target: const Duration(minutes: 20), continuationOf: first.id),
        throwsA(isA<DatabaseException>()));
    expect(await db.activeTimer(), isNull);
    await (await db.database).close();
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    expect(await db.savedActivityCount(), 2);
    expect((await db.savedActivities()).map((r) => r['activity_title']),
        ['Thesis', 'Exercise']);
    expect((await db.getPlayerState())['xp'], xp);
    db.setCurrentUserId(999);
    expect(await db.savedActivities(), isEmpty);
    await expectLater(db.setActivitySaved(first.id, false),
        throwsA(isA<DatabaseException>()));
  });
  test(
      'backup preserves Daily reminder and stopped activities, schema nine backups gain safe defaults',
      () async {
    final task = await daily();
    final timer = await db.startTimer(TimerMode.open, label: 'Study');
    await db.timerCommand(timer.id, 'end');
    await db.setActivitySaved(timer.id, false);
    final backup = await db.exportBackup();
    await db.restoreBackup(backup);
    expect((await db.getTask(task.id))!.dailyReminderMinute, 720);
    expect(await db.savedActivityCount(), 0);
    final envelope = jsonDecode(backup) as Map<String, dynamic>;
    final payload = jsonDecode(envelope['payload']) as Map<String, dynamic>;
    payload['schema'] = 9;
    for (final row in payload['tables']['tasks'] as List) {
      row.remove('daily_reminder_minute');
    }
    for (final row in payload['tables']['timer_sessions'] as List) {
      row.remove('activity_open');
    }
    final text = jsonEncode(payload);
    envelope['payload'] = text;
    envelope['sha256'] = sha256.convert(utf8.encode(text)).toString();
    await db.restoreBackup(jsonEncode(envelope));
    expect((await db.getTask(task.id))!.dailyReminderMinute, isNull);
    expect(await db.savedActivityCount(), 1);
  });
  test('schema nine database upgrades without losing quests, time or rewards',
      () async {
    final task = await daily();
    final timer = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 20));
    await db.timerCommand(timer.id, 'end', focusDeltaMs: 600000);
    final xp = (await db.getPlayerState())['xp'];
    final sql = await db.database;
    await sql.execute('DROP INDEX idx_saved_activity');
    await sql.execute('ALTER TABLE tasks DROP COLUMN daily_reminder_minute');
    await sql.execute('ALTER TABLE timer_sessions DROP COLUMN activity_open');
    await sql.execute('PRAGMA user_version = 9');
    await sql.close();
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    expect((await db.getTask(task.id))!.title, 'Eat lunch');
    expect((await db.getPlayerState())['xp'], xp);
    expect((await db.timerRecord(timer.id))!.activeMs, 600000);
    expect(await db.savedActivityCount(), 1);
  });
}
