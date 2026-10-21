import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DatabaseService db;
  late Directory directory;
  late DateTime now;
  late int goal;
  Future<Task> create(
          {QuestType type = QuestType.main,
          TrackingMethod tracking = TrackingMethod.quantity,
          String unit = 'minutes',
          double target = 10}) =>
      db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal,
          title: 'Practice',
          questType: type,
          tracking: tracking,
          unit: unit,
          target: target));
  Future<int> xp() async => (await db.getPlayerState())['xp'] as int;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('progrpg-phases56-');
    now = DateTime(2026, 10, 19, 12);
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    await db.saveLocalProfile('Darren');
    goal = (await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Learning',
            status: 'active')))
        .id;
  });
  tearDown(() async {
    await (await db.database).close();
    await directory.delete(recursive: true);
  });
  test(
      'linked active minutes advance quantity once, with separate bounded rewards and no break time',
      () async {
    final task = await create();
    final session = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 30), taskId: task.id);
    await db.timerCommand(session.id, 'break', focusDeltaMs: 300000);
    now = now.add(const Duration(minutes: 15));
    await db.timerCommand(session.id, 'resume');
    final ended =
        await db.timerCommand(session.id, 'end', focusDeltaMs: 300000);
    expect(ended.activeMs, 600000);
    expect(ended.breakMs, 900000);
    expect((await db.getTask(task.id))!.quantity, 10);
    expect(await xp(), 100);
    await db.timerCommand(session.id, 'end', focusDeltaMs: 600000);
    expect(await xp(), 100);
    final contribution = (await db.questTimerContributions(task.id)).single;
    expect(contribution['milliseconds'], 600000);
    expect(contribution['amount'], 10);
    final entry = (await db.progressEntries(task.id)).single;
    await db.deleteProgress(task.id, entry['id'] as int);
    expect(await xp(), 25);
    await db.timerCommand(session.id, 'end');
    expect((await db.getTask(task.id))!.quantity, 0);
    await db.inspectBackup(await db.exportBackup());
  });
  test('Daily linked time splits by local midnight and restores with schema 9',
      () async {
    now = DateTime(2026, 10, 19, 23, 55);
    final task = await create(type: QuestType.daily, target: 5);
    final session = await db.startTimer(TimerMode.busy,
        target: const Duration(minutes: 30), taskId: task.id);
    now = now.add(const Duration(minutes: 10));
    await db.timerCommand(session.id, 'end');
    final contributions = await db.questTimerContributions(task.id);
    expect(contributions.length, 2);
    expect(contributions.map((r) => r['amount']), everyElement(5));
    expect((await db.getTask(task.id))!.quantity, 5);
    expect(await xp(), 150);
    final snapshot = await db.exportBackup();
    await db.inspectBackup(snapshot);
    await db.restoreBackup(snapshot);
    expect((await db.questTimerContributions(task.id)).length, 2);
    expect(await xp(), 150);
  });
  test(
      'hours convert correctly and unrelated units, checkbox and milestones only record effort',
      () async {
    final hour = await create(unit: 'hours', target: 1);
    var session = await db.startTimer(TimerMode.busy,
        target: const Duration(minutes: 90), taskId: hour.id);
    now = now.add(const Duration(minutes: 60));
    await db.timerCommand(session.id, 'end');
    expect((await db.getTask(hour.id))!.quantity, 1);
    for (final method in [
      TrackingMethod.quantity,
      TrackingMethod.checkbox,
      TrackingMethod.milestones
    ]) {
      final task = await create(
          tracking: method,
          unit: method == TrackingMethod.quantity ? 'pages' : '');
      session = await db.startTimer(TimerMode.open, taskId: task.id);
      now = now.add(const Duration(minutes: 10));
      await db.timerCommand(session.id, 'end');
      expect((await db.getTask(task.id))!.quantity, 0);
      expect((await db.getTask(task.id))!.status, TaskStatus.pending);
      expect((await db.questEffortSummary(task.id)).single['milliseconds'],
          600000);
    }
  });
  test(
      'deletion or changing unit mid-session preserves effort without writing incompatible quantity',
      () async {
    var task = await create();
    var session = await db.startTimer(TimerMode.open, taskId: task.id);
    await db.updateTask(task.id, task.copyWith(unit: 'pages'));
    now = now.add(const Duration(minutes: 5));
    await db.timerCommand(session.id, 'end');
    expect((await db.getTask(task.id))!.quantity, 0);
    task = await create();
    session = await db.startTimer(TimerMode.open, taskId: task.id);
    await expectLater(
        db.deleteTask(task.id), throwsA(isA<DatabaseException>()));
    // Recovery must still tolerate missing quests from legacy data/imports.
    await (await db.database)
        .delete('tasks', where: 'id = ?', whereArgs: [task.id]);
    now = now.add(const Duration(minutes: 5));
    await db.timerCommand(session.id, 'end');
    expect((await db.questTimerContributions(task.id)).length, 1);
    await db.inspectBackup(await db.exportBackup());
    await expectLater(db.startTimer(TimerMode.open, taskId: task.id),
        throwsA(isA<DatabaseException>()));
    expect(await db.activeTimer(), isNull);
  });
  test(
      'weekly targets derive corrected quantity, use week boundaries and have optimistic edits',
      () async {
    final task = await create(unit: 'pages', target: 100);
    await db.saveWeeklyTarget(now, 'quantity', 20, taskId: task.id);
    await db.saveProgress(
        taskId: task.id, amount: 12, date: now, requestKey: 'read');
    var week = await db.weeklyProgress(now);
    expect(week.start, DateTime(2026, 10, 19));
    expect(week.targets.single['actual'], 12);
    await expectLater(db.saveWeeklyTarget(now, 'quantity', 30, taskId: task.id),
        throwsA(isA<DatabaseException>()));
    await db.saveWeeklyTarget(now, 'quantity', 30,
        taskId: task.id, expectedRevision: 1);
    await expectLater(
        db.deleteWeeklyTarget(week.targets.single['id'] as int, 1),
        throwsA(isA<DatabaseException>()));
    await expectLater(
        db.updateTask(
            task.id, (await db.getTask(task.id))!.copyWith(unit: 'lessons')),
        throwsA(isA<DatabaseException>()));
    final entry = (await db.progressEntries(task.id)).single;
    await db.deleteProgress(task.id, entry['id'] as int);
    week = await db.weeklyProgress(now);
    expect(week.targets.single['actual'], 0);
    await expectLater(
        db.saveWeeklyTarget(now.subtract(const Duration(days: 7)), 'focus', 60),
        throwsA(isA<DatabaseException>()));
    expect(weekStart(DateTime(2027, 1, 3)), DateTime(2026, 12, 28));
  });
  test(
      'copying targets preserves existing plans, resets revisions and does not farm XP',
      () async {
    await db.saveWeeklyTarget(now, 'focus', 60);
    await db.saveWeeklyTarget(now, 'daily', 5);
    final next = now.add(const Duration(days: 7));
    await db.saveWeeklyTarget(next, 'focus', 120);
    expect(await db.copyPreviousWeeklyTargets(next), 1);
    expect(await db.copyPreviousWeeklyTargets(next), 0);
    final week = await db.weeklyProgress(next);
    expect(week.targets.length, 2);
    expect(week.targets.first['target'], 120);
    expect(await xp(), 0);
  });
  test('weekly reviews persist, guard stale revisions and never award XP',
      () async {
    await db.saveWeeklyReview(now,
        wins: 'Practiced',
        blockers: 'Distractions',
        nextStep: 'One short session');
    var week = await db.weeklyProgress(now);
    expect(week.review!['wins'], 'Practiced');
    await expectLater(
        db.saveWeeklyReview(now, wins: 'Overwrite', blockers: '', nextStep: ''),
        throwsA(isA<DatabaseException>()));
    await db.saveWeeklyReview(now,
        wins: 'Practiced twice',
        blockers: '',
        nextStep: 'Read',
        expectedRevision: 1);
    final backup = await db.exportBackup();
    await db.restoreBackup(backup);
    week = await db.weeklyProgress(now);
    expect(week.review!['revision'], 2);
    expect(await xp(), 0);
    await expectLater(
        db.saveWeeklyReview(now.add(const Duration(days: 7)),
            wins: 'Future', blockers: '', nextStep: ''),
        throwsA(isA<DatabaseException>()));
  });
  test(
      'badges unlock from recorded effort and completion, remain cosmetic and permanent',
      () async {
    final task = await create(unit: 'pages', target: 1);
    await db.saveProgress(
        taskId: task.id, amount: 1, date: now, requestKey: 'first');
    final timer = await db.startTimer(TimerMode.focus,
        target: const Duration(minutes: 60), strict: false);
    now = now.add(const Duration(minutes: 60));
    await db.timerCommand(timer.id, 'tick');
    await db.refreshProgressBadges();
    expect(await db.earnedProgressBadges(),
        containsAll(['first_step', 'project_finisher', 'focus_hour']));
    final before = await xp();
    await db.refreshProgressBadges();
    expect(await xp(), before);
    await db.deleteProgress(
        task.id, (await db.progressEntries(task.id)).single['id'] as int);
    await db.refreshProgressBadges();
    expect(await db.earnedProgressBadges(), contains('project_finisher'));
  });
  test(
      'schema 8 upgrade and older backup imports retain accepted data and initialize planning tables',
      () async {
    final task = await create(unit: 'pages');
    await db.saveProgress(
        taskId: task.id, amount: 2, date: now, requestKey: 'old');
    final envelope = jsonDecode(await db.exportBackup());
    final payload = jsonDecode(envelope['payload']);
    payload['schema'] = 8;
    final tables = [
      'timer_quest_links',
      'timer_contributions',
      'weekly_targets',
      'weekly_reviews',
      'progress_badges'
    ];
    for (final table in tables) {
      payload['tables'].remove(table);
    }
    final text = jsonEncode(payload);
    await db.restoreBackup(jsonEncode({
      'format': 'progrpg-backup',
      'version': 1,
      'payload': text,
      'sha256': sha256.convert(utf8.encode(text)).toString()
    }));
    final database = await db.database;
    for (final table in tables.reversed) {
      await database.execute('DROP TABLE $table');
    }
    await database.execute('PRAGMA user_version = 8');
    await database.close();
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    await db.saveLocalProfile('Darren');
    expect((await db.getTask(task.id))!.quantity, 2);
    expect((await db.weeklyProgress(now)).targets, isEmpty);
  });
  test('standalone timer owns Focus visibility until its route is released',
      () async {
    final game = GamificationProvider(db);
    await game.ready;
    final timer =
        TimerProvider(db, game, ticking: false, notices: (_) async {});
    await timer.ready;
    await timer.setFocusPageVisible(false);
    timer.retainFocusRoute();
    await timer.start(TimerMode.focus, target: const Duration(minutes: 30));
    await timer.setFocusPageVisible(false);
    expect(timer.session!.state, 'running');
    await timer.releaseFocusRoute();
    expect(timer.session!.state, 'paused');
    await timer.command('end');
    timer.dispose();
    game.dispose();
  });
  test('weekly quantity targets use canonical two-decimal totals', () async {
    final task = await create(unit: 'liters', target: 10);
    await db.saveWeeklyTarget(now, 'quantity', 0.8, taskId: task.id);
    await db.saveProgress(
        taskId: task.id, amount: 0.1, date: now, requestKey: 'fraction-a');
    await db.saveProgress(
        taskId: task.id, amount: 0.7, date: now, requestKey: 'fraction-b');
    expect((await db.weeklyProgress(now)).targets.single['actual'], 0.8);
  });
}
