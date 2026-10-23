import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/providers/auth_provider.dart';
import 'package:progress_tracker/providers/dashboard_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/screens/quests_home_screen.dart';
import 'package:progress_tracker/screens/goals/goal_detail_screen.dart';
import 'package:progress_tracker/widgets/dashboard_quest_card.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  testWidgets(
      'main quests expand inline, complete, celebrate level once edit directly and manage via Board',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts(tester);
    final previewKey = GlobalKey();
    late DatabaseService db;
    late GamificationProvider game;
    late TaskProvider tasks;
    late DashboardProvider dash;
    late AuthProvider auth;
    late GoalProvider goals;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = DatabaseService(databasePath: inMemoryDatabasePath);
      await db.saveLocalProfile('Darren');
      final goal = await db.createGoal(Goal(
          id: 0,
          userId: db.currentUserId,
          title: 'Hidden folder',
          status: 'active'));
      for (final type in QuestType.values) {
        await db.createTask(Task(
            id: 0,
            goalId: goal.id,
            userId: db.currentUserId,
            title: '${type.name} quest',
            description: '${type.name} full details',
            questType: type));
      }
      await db.ensurePlayerState();
      await (await db.database).rawUpdate('UPDATE player_state SET xp=490');
      game = GamificationProvider(db);
      await game.ready;
      tasks = TaskProvider(db, game,
          scheduleReminder: (_) async {}, cancelReminder: (_) async {});
      dash = DashboardProvider(db);
      await dash.fetchDashboard();
      auth = AuthProvider(db);
      goals = GoalProvider(db);
      await goals.fetchGoals();
    });
    Future<void> drain(bool Function() done) async {
      for (var i = 0; i < 80 && !done(); i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
      expect(done(), true);
    }

    await tester.pumpWidget(MultiProvider(
        providers: [
          Provider<DatabaseService>.value(value: db),
          ChangeNotifierProvider.value(value: game),
          ChangeNotifierProvider.value(value: tasks),
          ChangeNotifierProvider.value(value: dash),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: goals)
        ],
        child: MaterialApp(
            builder: (context, child) =>
                RepaintBoundary(key: previewKey, child: child!),
            theme: PixelTheme.theme,
            home: const QuestsHomeScreen())));
    await tester.pumpAndSettle();
    // Main missions now expose their parent goal as project context.
    expect(find.text('Hidden folder'), findsOneWidget);
    await tester.ensureVisible(find.text('main quest'));
    await tester.tap(find.text('main quest'));
    await tester.pumpAndSettle();
    expect(find.text('main full details'), findsNWidgets(2));
    expect(find.byType(GoalDetailScreen), findsNothing);
    await capture(tester, previewKey, 'dashboard-main-expanded', 390);
    await tester.ensureVisible(find.byTooltip('Complete main quest'));
    await tester.tap(find.byTooltip('Complete main quest'));
    await drain(() =>
        dash.upcomingTasks
            .firstWhere((t) => t.questType == QuestType.main)
            .status ==
        TaskStatus.completed);
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(find.text('LEVEL UP!'), findsOneWidget);
    expect(find.text('Level 1 → Level 2'), findsOneWidget);
    await capture(tester, previewKey, 'dashboard-level-up', 390);
    expect(find.byType(SnackBar), findsNothing);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
        find.byKey(const ValueKey('completed-today-toggle-main')));
    await tester.tap(find.byKey(const ValueKey('completed-today-toggle-main')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('main quest'));
    await tester.tap(find.text('main quest'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Edit quest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit quest'));
    await tester.pumpAndSettle();
    expect(find.text('EDIT QUEST'), findsOneWidget);
    await tester.enterText(
        find.byType(TextFormField).first, 'Edited project task');
    await tester.scrollUntilVisible(find.text('Save changes'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Save changes'));
    await drain(() => !tasks.isMutating);
    await tester.pumpAndSettle();
    await drain(
        () => dash.upcomingTasks.any((t) => t.title == 'Edited project task'));
    expect(game.xp, 565);
    await tester.ensureVisible(find.byTooltip('Edit main quests in Board'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit main quests in Board'));
    await drain(() => !tasks.isLoading && tasks.tasks.isNotEmpty);
    await tester.pumpAndSettle();
    expect(find.text('QUEST BOARD'), findsOneWidget);
    expect(find.text('Edited project task'), findsOneWidget);
    expect(find.text('side quest'), findsNothing);
    await capture(tester, previewKey, 'dashboard-board', 390);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    tasks.dispose();
    dash.dispose();
    game.dispose();
    goals.dispose();
    auth.dispose();
    await tester.runAsync(() async => (await db.database).close());
  });
  testWidgets('completed cards loaded initially do not replay reward animation',
      (tester) async {
    final task = Task(
        id: 1,
        goalId: 1,
        userId: 1,
        title: 'Already done',
        status: TaskStatus.completed);
    await tester.pumpWidget(MaterialApp(
        theme: PixelTheme.theme,
        home: Scaffold(
            body: DashboardQuestCard(
                task: task, onDetails: () {}, onToggle: () {}))));
    await tester.pumpAndSettle();
    final animated =
        find.ancestor(of: find.text('+75 XP'), matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(animated).opacity, 0);
    expect(tester.widget<Text>(find.text('Already done')).style!.decoration,
        TextDecoration.lineThrough);
  });
}
