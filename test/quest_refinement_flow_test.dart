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
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/screens/quests_home_screen.dart';
import 'package:progress_tracker/screens/timer_screen.dart';
import 'package:progress_tracker/screens/history_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/widgets/dashboard_quest_card.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  testWidgets(
      'daily completion animates, folds into Completed today, reopens and resets tomorrow',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts(tester);
    late DatabaseService db;
    late GamificationProvider game;
    late DashboardProvider dash;
    late TaskProvider tasks;
    late AuthProvider auth;
    late Task daily;
    var now = DateTime(2026, 10, 23, 12);
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = DatabaseService(databasePath: inMemoryDatabasePath)
        ..clock = () => now;
      await db.saveLocalProfile('Darren');
      final goal = await db.createGoal(Goal(
          id: 0,
          userId: db.currentUserId,
          title: 'Learning',
          status: 'active'));
      daily = await db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal.id,
          title: 'Read today',
          questType: QuestType.daily));
      await db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal.id,
          title: 'Build the final project',
          description: 'Complete the research, draft and final review.',
          questType: QuestType.main,
          tracking: TrackingMethod.milestones));
      await db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal.id,
          title: 'Personal reading list',
          questType: QuestType.side));
      game = GamificationProvider(db);
      await game.ready;
      dash = DashboardProvider(db);
      await dash.fetchDashboard();
      auth = AuthProvider(db);
      await auth.tryAutoLogin();
      tasks = TaskProvider(db, game,
          scheduleReminder: (_) async {},
          cancelReminder: (_) async {},
          notifyTaskCreated: (_) async {});
    });
    addTearDown(() async {
      game.dispose();
      dash.dispose();
      tasks.dispose();
      auth.dispose();
      await (await db.database).close();
    });
    final boundary = GlobalKey();
    await tester.pumpWidget(MultiProvider(
        providers: [
          Provider<DatabaseService>.value(value: db),
          ChangeNotifierProvider.value(value: game),
          ChangeNotifierProvider.value(value: dash),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: tasks)
        ],
        child: MaterialApp(
            theme: PixelTheme.theme,
            home: RepaintBoundary(
                key: boundary, child: const QuestsHomeScreen()))));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-create-quest')), findsNothing);
    expect(find.byKey(const ValueKey('home-create-shortcut')), findsOneWidget);
    final scroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.byTooltip('Complete Read today'), 180,
        scrollable: scroll);
    await tester.tap(find.byTooltip('Complete Read today'));
    for (var i = 0; i < 35; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 10));
    }
    // The completed card stays mounted while its XP overlay animates.
    expect(find.byKey(ValueKey('quest-${daily.id}')), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('quest-${daily.id}')), findsNothing);
    expect(find.text('Completed today (1)'), findsOneWidget);
    await tester
        .ensureVisible(find.byKey(const ValueKey('completed-today-toggle')));
    await tester.tap(find.byKey(const ValueKey('completed-today-toggle')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Reopen Read today'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Reopen Read today'));
    await tester.tap(find.byTooltip('Reopen Read today'));
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byTooltip('Complete Read today'), findsOneWidget);
    expect(find.text('Completed today (1)'), findsNothing);
    await tester.runAsync(() async {
      await db.completeTask(daily.id);
      now = now.add(const Duration(days: 1));
      await dash.fetchDashboard(quietly: true);
    });
    await tester.pumpAndSettle();
    expect(find.byTooltip('Complete Read today'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('MAIN MISSION'), 180,
        scrollable: scroll);
    await tester.pumpAndSettle();
    final card = find.ancestor(
        of: find.text('MAIN MISSION'),
        matching: find.byType(DashboardQuestCard));
    expect(tester.getCenter(card).dx, closeTo(195, 1));
    await capture(tester, boundary, 'main-mission-refined', 390);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Continue activity starts a new linked session from remaining time and history separates categories',
      (tester) async {
    await fonts(tester);
    late DatabaseService db;
    late GamificationProvider game;
    late TimerProvider timer;
    late Task task;
    late int oldId;
    var now = DateTime(2026, 10, 23, 12);
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = DatabaseService(databasePath: inMemoryDatabasePath)
        ..clock = () => now;
      await db.saveLocalProfile('Darren');
      final goal = await db.createGoal(Goal(
          id: 0,
          userId: db.currentUserId,
          title: 'Practice',
          status: 'active'));
      task = await db.createTask(Task(
          id: 0,
          userId: db.currentUserId,
          goalId: goal.id,
          title: 'Study target',
          questType: QuestType.daily,
          tracking: TrackingMethod.quantity,
          target: 20,
          unit: 'minutes'));
      game = GamificationProvider(db);
      await game.ready;
      timer = TimerProvider(db, game,
          ticking: false, notices: (_) async {}, screenAwake: (_) async {});
      await timer.ready;
      await timer.start(TimerMode.busy,
          target: const Duration(minutes: 20), taskId: task.id);
      oldId = timer.session!.id;
      now = now.add(const Duration(minutes: 8));
      await timer.command('end');
    });
    addTearDown(() async {
      timer.dispose();
      game.dispose();
      await (await db.database).close();
    });
    Widget app(Widget home) => MultiProvider(providers: [
          Provider<DatabaseService>.value(value: db),
          ChangeNotifierProvider.value(value: timer)
        ], child: MaterialApp(theme: PixelTheme.theme, home: home));
    await tester.pumpWidget(app(const TimerScreen(embedded: true)));
    await tester.pumpAndSettle();
    expect(find.text('Continue activity'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('continue-activity')));
    await tester.tap(find.byKey(const ValueKey('continue-activity')));
    for (var i = 0; i < 35; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump();
    }
    expect(timer.session!.id, isNot(oldId));
    expect(timer.session!.targetMs, 720000);
    expect(timer.questLink!['task_id'], task.id);
    await tester.runAsync(() async {
      await timer.command('end');
    });
    await tester.pumpWidget(app(const HistoryScreen()));
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump();
    }
    expect(find.text('No completed daily quests yet.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('history-main')));
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump();
    }
    expect(find.text('No completed main quests yet.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
