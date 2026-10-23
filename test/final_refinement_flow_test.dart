import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/providers/auth_provider.dart';
import 'package:progress_tracker/providers/dashboard_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/screens/quests_home_screen.dart';
import 'package:progress_tracker/screens/history_screen.dart';
import 'package:progress_tracker/screens/timer_screen.dart';
import 'package:progress_tracker/screens/saved_activities_screen.dart';
import 'package:progress_tracker/screens/tasks/task_form_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/pixel/pixel_widgets.dart';
import 'timer_layout_test.dart' show fonts, capture;

class Fixture {
  late DatabaseService db;
  late GamificationProvider game;
  late DashboardProvider dash;
  late TaskProvider tasks;
  late GoalProvider goals;
  late AuthProvider auth;
  late TimerProvider timer;
  late Task daily, main, side;
  final List<Task> reminders = [];
  var now = DateTime(2026, 10, 23, 10);
  Future<void> init() async {
    SharedPreferences.setMockInitialValues({});
    db = DatabaseService(databasePath: inMemoryDatabasePath)..clock = () => now;
    await db.saveLocalProfile('Darren');
    final goal = await db.createGoal(Goal(
        id: 0, userId: db.currentUserId, title: 'Projects', status: 'active'));
    Future<Task> create(String title, QuestType type) => db.createTask(Task(
        id: 0,
        userId: db.currentUserId,
        goalId: goal.id,
        title: title,
        questType: type));
    daily = await create('Lunch', QuestType.daily);
    main = await create('Main mission', QuestType.main);
    side = await create('Side adventure', QuestType.side);
    game = GamificationProvider(db);
    await game.ready;
    dash = DashboardProvider(db);
    await dash.fetchDashboard();
    tasks = TaskProvider(db, game,
        scheduleReminder: (task) async => reminders.add(task),
        cancelReminder: (_) async {},
        notifyTaskCreated: (_) async {});
    goals = GoalProvider(db);
    await goals.fetchGoals();
    auth = AuthProvider(db);
    await auth.tryAutoLogin();
    timer = TimerProvider(db, game,
        ticking: false, notices: (_) async {}, screenAwake: (_) async {});
    await timer.ready;
  }

  Widget app(Widget home, {GlobalKey? boundary}) => MultiProvider(
          providers: [
            Provider<DatabaseService>.value(value: db),
            ChangeNotifierProvider.value(value: game),
            ChangeNotifierProvider.value(value: dash),
            ChangeNotifierProvider.value(value: tasks),
            ChangeNotifierProvider.value(value: goals),
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: timer),
          ],
          child: MaterialApp(
              theme: PixelTheme.theme,
              builder: (context, child) =>
                  RepaintBoundary(key: boundary, child: child!),
              home: home));
  Future<void> dispose() async {
    timer.dispose();
    game.dispose();
    dash.dispose();
    tasks.dispose();
    goals.dispose();
    auth.dispose();
    await (await db.database).close();
  }
}

Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
    await tester.pump();
  }
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  late Fixture fixture;
  setUp(() => fixture = Fixture());
  Future<void> prepare(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts(tester);
    await tester.runAsync(fixture.init);
    addTearDown(fixture.dispose);
  }

  testWidgets(
      'Daily reminder time can be enabled, saved, shown on edit and disabled',
      (tester) async {
    await prepare(tester);
    final boundary = GlobalKey();
    await tester.pumpWidget(fixture.app(
        Builder(
            builder: (context) => Scaffold(
                body: Center(
                    child: TextButton(
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => TaskFormScreen(
                                    existingTask: fixture.daily))),
                        child: const Text('Edit lunch'))))),
        boundary: boundary));
    await tester.tap(find.text('Edit lunch'));
    await drain(tester);
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('set-daily-reminder')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const ValueKey('set-daily-reminder')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Every day at'), findsOneWidget);
    await capture(tester, boundary, 'daily-clock-reminder', 390);
    await tester.scrollUntilVisible(find.text('Save changes'), 120,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Save changes'));
    await drain(tester);
    await tester.runAsync(() async {
      fixture.daily = (await fixture.db.getTask(fixture.daily.id))!;
    });
    expect(fixture.daily.dailyReminderMinute, 720);
    expect(fixture.reminders.last.dailyReminderMinute, 720);
    await tester.tap(find.text('Edit lunch'));
    await drain(tester);
    await tester.scrollUntilVisible(find.text('Turn reminder off'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Turn reminder off'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Save changes'), 120,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Save changes'));
    await drain(tester);
    await tester.runAsync(() async {
      expect((await fixture.db.getTask(fixture.daily.id))!.dailyReminderMinute,
          isNull);
    });
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
      'Main and Side animate into their completed sections; review and undo remain available',
      (tester) async {
    await prepare(tester);
    await tester.pumpWidget(fixture.app(const QuestsHomeScreen()));
    await tester.pumpAndSettle();
    final scroll = find.byType(Scrollable).first;
    Future<void> complete(String title) async {
      await tester.scrollUntilVisible(find.byTooltip('Complete $title'), 180,
          scrollable: scroll);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Complete $title'));
      await drain(tester);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }

    await complete('Main mission');
    await complete('Side adventure');
    expect(find.byTooltip('Complete Main mission'), findsNothing);
    expect(find.byTooltip('Complete Side adventure'), findsNothing);
    final group = find.byKey(const ValueKey('completed-today-toggle-main'));
    await tester.ensureVisible(group);
    await tester.pumpAndSettle();
    await tester.tap(group);
    await tester.pumpAndSettle();
    final reopen = find.byTooltip('Reopen Main mission');
    await tester.ensureVisible(reopen);
    await tester.pumpAndSettle();
    await tester.tap(reopen);
    await drain(tester);
    expect(find.byTooltip('Complete Main mission'), findsOneWidget);
    await complete('Main mission');
    await tester.runAsync(() async {
      fixture.now = fixture.now.add(const Duration(days: 1));
      await fixture.dash.fetchDashboard(quietly: true);
    });
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('completed-today-toggle-main')),
        findsNothing);
    expect(find.byKey(const ValueKey('completed-today-toggle-side')),
        findsNothing);
    expect(find.byTooltip('Complete Main mission'), findsNothing);
    await tester.runAsync(() async {
      expect(
          (await fixture.db.completionHistoryPage(QuestType.main))
              .single['title'],
          'Main mission');
      expect(
          (await fixture.db.completionHistoryPage(QuestType.side))
              .single['title'],
          'Side adventure');
    });
    await tester.pumpWidget(fixture.app(const HistoryScreen()));
    await drain(tester);
    await tester.tap(find.byKey(const ValueKey('history-main')));
    await drain(tester);
    await tester.tap(find.text('Main mission'));
    await drain(tester);
    await tester.scrollUntilVisible(find.text('Reopen quest'), 180,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Reopen quest'));
    await drain(tester);
    await tester.pageBack();
    await drain(tester);
    expect(find.text('No completed main quests yet.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
      'Stop activity supports undo; saved list continues the chosen older linked activity',
      (tester) async {
    await prepare(tester);
    late int older;
    await tester.runAsync(() async {
      final study = await fixture.db.createTask(Task(
          id: 0,
          userId: fixture.db.currentUserId,
          goalId: fixture.daily.goalId,
          title: 'Study',
          tracking: TrackingMethod.quantity,
          target: 30,
          unit: 'minutes'));
      await fixture.timer.start(TimerMode.busy,
          label: 'Thesis',
          taskId: study.id,
          target: const Duration(minutes: 30));
      older = fixture.timer.session!.id;
      fixture.now = fixture.now.add(const Duration(minutes: 7));
      await fixture.timer.command('end');
      await fixture.timer.start(TimerMode.busy,
          label: 'Exercise', target: const Duration(minutes: 10));
      fixture.now = fixture.now.add(const Duration(minutes: 3));
      await fixture.timer.command('end');
    });
    final boundary = GlobalKey();
    await tester.pumpWidget(
        fixture.app(const TimerScreen(embedded: true), boundary: boundary));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('stop-activity')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('stop-activity')));
    await drain(tester);
    expect(fixture.timer.savedActivityCount, 1);
    await tester.tap(find.text('Undo'));
    await drain(tester);
    expect(fixture.timer.savedActivityCount, 2);
    await tester.ensureVisible(find.byKey(const ValueKey('saved-activities')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('saved-activities')));
    await drain(tester);
    expect(find.byType(SavedActivitiesScreen), findsOneWidget);
    expect(find.text('Thesis'), findsOneWidget);
    expect(find.text('Exercise'), findsOneWidget);
    await capture(tester, boundary, 'saved-activity-list', 390);
    final card = find.ancestor(
        of: find.text('Thesis'), matching: find.byType(PixelCard));
    final continueButton =
        find.descendant(of: card, matching: find.text('Continue activity'));
    await tester.ensureVisible(continueButton);
    await tester.pumpAndSettle();
    await tester.tap(continueButton);
    await drain(tester);
    expect(fixture.timer.session!.label, 'Thesis');
    expect(fixture.timer.session!.targetMs,
        const Duration(minutes: 23).inMilliseconds);
    expect(fixture.timer.session!.id, isNot(older));
    expect(find.byType(SnackBar), findsNothing);
    await tester.runAsync(() async {
      expect((await fixture.db.timerRecord(older))!.activityOpen, isFalse);
    });
    final ending = fixture.timer.command('end');
    await drain(tester);
    await ending;
    await tester.pumpWidget(const SizedBox());
  });
}
