import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/widgets/quest_month_grid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late DatabaseService db;
  late int goal;
  final now = DateTime(2026, 10, 18, 12);
  Future<Task> create(
          {QuestType type = QuestType.main,
          TrackingMethod tracking = TrackingMethod.milestones,
          DateTime? due}) =>
      db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal,
          title: 'Ship project',
          questType: type,
          tracking: tracking,
          unit: tracking == TrackingMethod.quantity ? 'pages' : '',
          dueDate: due));
  Future<int> xp() async => (await db.getPlayerState())['xp'] as int;
  Future<void> toggle(Task t, Map<String, Object?> m, bool done) =>
      db.milestoneCommand(t.id, 'toggle',
          id: m['id'] as int, revision: m['revision'] as int, done: done);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('progrpg-phase4-');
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
      'milestone parent reconciles once, reverses on reopening or adding stages, and preserves award',
      () async {
    final t = await create();
    expect((await db.getTask(t.id))!.target, 0);
    expect((await db.getTask(t.id))!.status, TaskStatus.pending);
    await db.milestoneCommand(t.id, 'add',
        title: 'Design', requestKey: 'design');
    await db.milestoneCommand(t.id, 'add',
        title: 'Design', requestKey: 'design');
    await db.milestoneCommand(t.id, 'add', title: 'Test', requestKey: 'test');
    var stages = await db.milestones(t.id);
    expect(stages.length, 2);
    await toggle(t, stages.first, true);
    expect(await xp(), 0);
    expect(
        (await db.getTask(t.id))!.progressLabel, '1 of 2 milestones completed');
    await toggle(t, stages.last, true);
    expect(await xp(), 75);
    expect((await db.getTask(t.id))!.status, TaskStatus.completed);
    await db.milestoneCommand(t.id, 'add',
        title: 'Release', requestKey: 'release');
    expect(await xp(), 0);
    var current = (await db.getTask(t.id))!;
    await db.updateTask(t.id, current.copyWith(priority: TaskPriority.high));
    stages = await db.milestones(t.id);
    await toggle(t, stages.last, true);
    expect(await xp(), 75);
    stages = await db.milestones(t.id);
    await toggle(t, stages.first, false);
    expect(await xp(), 0);
    stages = await db.milestones(t.id);
    await toggle(t, stages.first, true);
    expect(await xp(), 75);
    await expectLater(
        db.setTaskCompletion(t.id, true), throwsA(isA<DatabaseException>()));
  });
  test('stage order, stale revisions, duplicate keys and ownership are guarded',
      () async {
    final t = await create();
    await db.milestoneCommand(t.id, 'add', title: 'First', requestKey: 'one');
    await db.milestoneCommand(t.id, 'add', title: 'Second', requestKey: 'two');
    var stages = await db.milestones(t.id);
    await db.milestoneCommand(t.id, 'move',
        id: stages.last['id'] as int, revision: 1, direction: -1);
    expect((await db.milestones(t.id)).first['title'], 'Second');
    await expectLater(
        toggle(t, stages.last, true), throwsA(isA<DatabaseException>()));
    await expectLater(
        db.milestoneCommand(t.id, 'add', title: 'Different', requestKey: 'one'),
        throwsA(isA<DatabaseException>()));
    await expectLater(
        db.milestoneCommand(t.id + 100, 'add',
            title: 'Invalid', requestKey: 'bad'),
        throwsA(isA<DatabaseException>()));
    await expectLater(
        create(type: QuestType.side), throwsA(isA<DatabaseException>()));
    stages = await db.milestones(t.id);
    for (final m in stages) {
      await db.milestoneCommand(t.id, 'delete',
          id: m['id'] as int, revision: m['revision'] as int);
    }
    expect((await db.getTask(t.id))!.target, 0);
    expect(await xp(), 0);
  });
  test(
      'journal idempotency and schema 8 backup round trip retain timeline and milestone state',
      () async {
    final t = await create();
    await db.milestoneCommand(t.id, 'add',
        title: 'Design', requestKey: 'design');
    await toggle(t, (await db.milestones(t.id)).single, true);
    await db.addQuestNote(t.id, 'Learned something useful', 'note');
    await db.addQuestNote(t.id, 'Learned something useful', 'note');
    final events = await db.questTimeline(t.id);
    expect(events.where((e) => e['kind'] == 'note').length, 1);
    expect(events.any((e) => e['kind'] == 'created'), true);
    final backup = await db.exportBackup();
    await db.inspectBackup(backup);
    await db.milestoneCommand(t.id, 'add', title: 'Extra', requestKey: 'extra');
    await db.restoreBackup(backup);
    expect((await db.milestones(t.id)).length, 1);
    expect(await xp(), 75);
    expect((await db.questTimeline(t.id)).length, events.length);
    final payload = jsonDecode(jsonDecode(backup)['payload']);
    payload['tables']['task_milestones'][0]['user_id'] = 999;
    final text = jsonEncode(payload);
    await expectLater(
        db.inspectBackup(jsonEncode({
          'format': 'progrpg-backup',
          'version': 1,
          'payload': text,
          'sha256': sha256.convert(utf8.encode(text)).toString()
        })),
        throwsA(isA<DatabaseException>()));
  });
  test('schema 7 database and backup preserve accepted quantity progress',
      () async {
    final t = await create(tracking: TrackingMethod.quantity);
    await db.saveProgress(
        taskId: t.id, amount: 1, date: now, requestKey: 'log');
    final envelope = jsonDecode(await db.exportBackup());
    final payload = jsonDecode(envelope['payload']);
    payload['schema'] = 7;
    payload['tables'].remove('task_milestones');
    payload['tables'].remove('quest_events');
    final text = jsonEncode(payload);
    await db.restoreBackup(jsonEncode({
      'format': 'progrpg-backup',
      'version': 1,
      'payload': text,
      'sha256': sha256.convert(utf8.encode(text)).toString()
    }));
    expect((await db.getTask(t.id))!.quantity, 1);
    final database = await db.database;
    await database.execute('DROP TABLE task_milestones');
    await database.execute('DROP TABLE quest_events');
    await database.execute('PRAGMA user_version = 7');
    await database.close();
    db = DatabaseService(databasePath: '${directory.path}/progress.db')
      ..clock = () => now;
    await db.saveLocalProfile('Darren');
    expect((await db.getTask(t.id))!.quantity, 1);
    expect(await db.milestones(t.id), isEmpty);
    expect(await xp(), 75);
  });
  test(
      'calendar limits Main and Side to local month, filters completed, and lists unscheduled separately',
      () async {
    final start = DateTime(2026, 10, 1), end = DateTime(2026, 11, 1);
    final main = await create(tracking: TrackingMethod.checkbox, due: start);
    final side = await create(
        type: QuestType.side,
        tracking: TrackingMethod.checkbox,
        due: end.subtract(const Duration(seconds: 1)));
    await create(tracking: TrackingMethod.checkbox, due: end);
    await create(
        tracking: TrackingMethod.checkbox,
        due: start.subtract(const Duration(seconds: 1)));
    await create(type: QuestType.daily, tracking: TrackingMethod.checkbox);
    final unscheduled = await create(tracking: TrackingMethod.checkbox);
    expect(
        (await db.calendarQuests(start)).map((t) => t.id), [main.id, side.id]);
    await db.setTaskCompletion(main.id, true);
    expect((await db.calendarQuests(start)).map((t) => t.id), [side.id]);
    expect(
        (await db.calendarQuests(start, completed: true, type: QuestType.main))
            .map((t) => t.id),
        [main.id]);
    expect((await db.unscheduledQuests()).map((t) => t.id), [unscheduled.id]);
  });
  test(
      'checkbox, quantity, milestone and Focus rewards all publish level celebrations',
      () async {
    for (final method in TrackingMethod.values) {
      await (await db.database).update('player_state', {'xp': 490},
          where: 'user_id = ?', whereArgs: [db.currentUserId]);
      final game = GamificationProvider(db);
      await game.ready;
      final tasks = TaskProvider(db, game,
          scheduleReminder: (_) async {},
          cancelReminder: (_) async {},
          notifyTaskCreated: (_) async {},
          notifyDueSoon: (_) async {});
      final task = await create(tracking: method);
      if (method == TrackingMethod.checkbox) {
        expect(await tasks.toggleTaskStatus(task), true);
      } else if (method == TrackingMethod.quantity) {
        expect(
            await tasks.saveProgress(task,
                amount: 1, date: now, requestKey: 'quantity-event'),
            isNotNull);
      } else {
        await db.milestoneCommand(task.id, 'add',
            title: 'Finish', requestKey: 'milestone-event');
        await toggle(task, (await db.milestones(task.id)).single, true);
        await tasks.refreshTrackedTask(task.id);
      }
      expect(game.levelGain!.toLevel, 2, reason: method.name);
      tasks.dispose();
      game.dispose();
    }
    await (await db.database).update('player_state', {'xp': 490},
        where: 'user_id = ?', whereArgs: [db.currentUserId]);
    var timerNow = now;
    db.clock = () => timerNow;
    final game = GamificationProvider(db);
    await game.ready;
    final timer =
        TimerProvider(db, game, ticking: false, notices: (_) async {});
    await timer.ready;
    expect(
        await timer.start(TimerMode.focus,
            target: const Duration(minutes: 30), strict: false),
        true);
    timerNow = now.add(const Duration(minutes: 10));
    expect(await timer.command('end'), true);
    expect(game.levelGain!.toLevel, 2);
    timer.dispose();
    game.dispose();
  });
  test('calendar grid accounts for Monday start, leap days and year rollover',
      () {
    final feb = monthCells(DateTime(2028, 2));
    expect(feb.whereType<DateTime>().length, 29);
    expect(feb[1]!.day, 1);
    expect(monthCells(DateTime(2026, 11)).length, 42);
    expect(monthCells(DateTime(2026, 13)).whereType<DateTime>().first,
        DateTime(2027, 1, 1));
  });
  test(
      'quiet reload emits no celebration, active level crossing emits one snapshot',
      () async {
    final game = GamificationProvider(db);
    await game.ready;
    await (await db.database).update('player_state', {'xp': 490},
        where: 'user_id = ?', whereArgs: [db.currentUserId]);
    await game.reload();
    expect(game.levelGain, isNull);
    await (await db.database).update('player_state', {'xp': 565},
        where: 'user_id = ?', whereArgs: [db.currentUserId]);
    await game.reloadWithCelebration();
    expect(game.levelGain!.fromLevel, 1);
    expect(game.levelGain!.toLevel, 2);
    final revision = game.levelGain!.revision;
    await game.reloadWithCelebration();
    expect(game.levelGain!.revision, revision);
    game.dispose();
  });
}
