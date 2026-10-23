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
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/screens/dashboard_screen.dart';
import 'package:progress_tracker/screens/quests_home_screen.dart';
import 'package:progress_tracker/screens/timer_screen.dart';
import 'package:progress_tracker/screens/tasks/quest_progress_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/services/notification_service.dart';
import 'package:progress_tracker/widgets/priority_quest_card.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  for (final config in [
    (390.0, 844.0, 1.0),
    (320.0, 844.0, 2.0),
    (844.0, 390.0, 1.3)
  ]) {
    testWidgets(
        'priority selection, compact nav targets, pin timer and safe unpin at $config',
        (tester) async {
      tester.view.physicalSize = Size(config.$1, config.$2);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts(tester);
      late DatabaseService db;
      late GamificationProvider game;
      late DashboardProvider dash;
      late AuthProvider auth;
      late GoalProvider goals;
      late TaskProvider tasks;
      late TimerProvider timer;
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        db = DatabaseService(databasePath: inMemoryDatabasePath);
        await db.saveLocalProfile('Darren');
        final goal = await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Projects',
            status: 'active'));
        await db.createTask(Task(
            id: 0,
            goalId: goal.id,
            userId: db.currentUserId,
            title: 'Research proposal',
            description: 'Revise the methodology and review the draft.',
            questType: QuestType.main));
        game = GamificationProvider(db);
        await game.ready;
        dash = DashboardProvider(db);
        await dash.fetchDashboard();
        auth = AuthProvider(db);
        await auth.tryAutoLogin();
        goals = GoalProvider(db);
        await goals.fetchGoals();
        tasks = TaskProvider(db, game,
            scheduleReminder: (_) async {},
            cancelReminder: (_) async {},
            notifyTaskCreated: (_) async {});
        timer = TimerProvider(db, game,
            ticking: false, notices: (_) async {}, screenAwake: (_) async {});
        await timer.ready;
      });
      addTearDown(() async {
        timer.dispose();
        game.dispose();
        dash.dispose();
        auth.dispose();
        goals.dispose();
        tasks.dispose();
        await (await db.database).close();
      });
      Future<void> drain() async {
        for (var i = 0; i < 25; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 15)));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      final key = GlobalKey();
      await tester.pumpWidget(MultiProvider(
          providers: [
            Provider<DatabaseService>.value(value: db),
            ChangeNotifierProvider.value(value: game),
            ChangeNotifierProvider.value(value: dash),
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: goals),
            ChangeNotifierProvider.value(value: tasks),
            ChangeNotifierProvider.value(value: timer)
          ],
          child: MaterialApp(
              theme: PixelTheme.theme,
              debugShowCheckedModeBanner: false,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(config.$3)),
                  child: RepaintBoundary(key: key, child: child!)),
              home: const DashboardScreen())));
      await drain();
      for (final page in ['timer', 'stats', 'home', 'calendar', 'menu']) {
        final box = tester.getSize(find.byKey(ValueKey('nav-$page')));
        expect(box.width, greaterThanOrEqualTo(48));
        expect(box.height, greaterThanOrEqualTo(48));
      }
      final scroll = find
          .descendant(
              of: find.byType(QuestsHomeScreen),
              matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(find.text('Choose priority quest'), 180,
          scrollable: scroll);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose priority quest'));
      await drain();
      await tester.tap(find.text('Research proposal'));
      await drain();
      expect(dash.priority?.task.title, 'Research proposal');
      await tester.drag(scroll, const Offset(0, 1200));
      await drain();
      await capture(tester, key, 'priority-dashboard', config.$1);
      final start = find.descendant(
          of: find.byType(PriorityQuestCard),
          matching: find.text('Start linked timer'));
      await tester.scrollUntilVisible(start, 180, scrollable: scroll);
      await tester.pumpAndSettle();
      await tester.tap(start);
      await drain();
      expect(find.byType(TimerScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await drain();
      final view = find.descendant(
          of: find.byType(PriorityQuestCard),
          matching: find.text('View quest'));
      await tester.ensureVisible(view);
      await tester.pumpAndSettle();
      await tester.tap(view);
      await drain();
      expect(find.byType(QuestProgressScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await drain();
      final unpin = find.text('Unpin');
      await tester.ensureVisible(unpin);
      await tester.pumpAndSettle();
      await tester.tap(unpin);
      await drain();
      expect(dash.priority, isNull);
      expect(timer.session?.isActive, isNot(true));
      await tester.tap(find.byKey(const ValueKey('nav-calendar')));
      await drain();
      expect(find.text('QUEST CALENDAR'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await drain();
      expect(
          find.byKey(const ValueKey('home-create-shortcut')), findsOneWidget);
      final task =
          await tester.runAsync(() async => (await db.getTasks()).single);
      NotificationService().questTap.value = {
        'kind': 'quest',
        'taskId': task!.id,
        'userId': db.currentUserId
      };
      await drain();
      expect(find.byType(QuestProgressScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await drain();
      NotificationService().questTap.value = {
        'kind': 'quest',
        'taskId': task.id,
        'userId': db.currentUserId + 1
      };
      await drain();
      expect(find.byType(QuestProgressScreen), findsNothing);
      expect(find.text('This quest is no longer available.'), findsOneWidget);
      expect((await tester.runAsync(() => db.getTask(task.id)))?.status,
          TaskStatus.pending);
      await tester.pumpWidget(const SizedBox());
      await drain();
    });
  }
}
