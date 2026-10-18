import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/level_gain.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/screens/quest_calendar_screen.dart';
import 'package:progress_tracker/screens/tasks/quest_progress_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/level_celebration.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  for (final config in [
    (390.0, 844.0, 1.0),
    (320.0, 844.0, 2.0),
    (844.0, 390.0, 1.3)
  ]) {
    testWidgets(
        'Phase 4 details, milestone controls, calendar and celebration at $config',
        (tester) async {
      tester.view.physicalSize = Size(config.$1, config.$2);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts(tester);
      late DatabaseService db;
      late GamificationProvider game;
      late TaskProvider tasks;
      late GoalProvider goals;
      late Task task;
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        db = DatabaseService(databasePath: inMemoryDatabasePath)
          ..clock = () => DateTime(2026, 10, 18, 12);
        await db.saveLocalProfile('Darren');
        final goal = await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Projects',
            status: 'active'));
        task = await db.createTask(Task(
            id: 0,
            userId: db.currentUserId,
            goalId: goal.id,
            title: 'Launch my learning portfolio',
            description:
                'Build a useful portfolio. Write clearly about the lessons learned, then review what still needs work.',
            tracking: TrackingMethod.milestones,
            dueDate: DateTime(2026, 10, 18, 18)));
        await db.milestoneCommand(task.id, 'add',
            title: 'Draft the portfolio',
            note: 'Include a summary and two examples.',
            requestKey: 'draft');
        game = GamificationProvider(db);
        await game.ready;
        goals = GoalProvider(db);
        await goals.fetchGoals();
        tasks = TaskProvider(db, game,
            scheduleReminder: (_) async {},
            cancelReminder: (_) async {},
            notifyTaskCreated: (_) async {},
            notifyDueSoon: (_) async {});
      });
      addTearDown(() async {
        tasks.dispose();
        goals.dispose();
        game.dispose();
        await (await db.database).close();
      });
      Future<void> drain() async {
        for (var i = 0; i < 25; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      final key = GlobalKey();
      Future<void> mount(Widget child) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await tester.pumpWidget(MultiProvider(
            providers: [
              Provider<DatabaseService>.value(value: db),
              ChangeNotifierProvider.value(value: game),
              ChangeNotifierProvider.value(value: tasks),
              ChangeNotifierProvider.value(value: goals)
            ],
            child: MaterialApp(
                theme: PixelTheme.theme,
                debugShowCheckedModeBanner: false,
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(config.$3),
                        disableAnimations: true),
                    child: RepaintBoundary(key: key, child: child!)),
                home: child)));
        await drain();
      }

      await mount(QuestProgressScreen(task: task));
      await capture(tester, key, 'phase4-details', config.$1);
      await tester.scrollUntilVisible(find.text('Add milestone'), 250,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('Add milestone'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add milestone'));
      await tester.pumpAndSettle();
      expect(find.text('Add milestone'), findsWidgets);
      await tester.enterText(
          find.byType(TextFormField).first, 'Review and publish');
      await tester.ensureVisible(find.text('Save stage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save stage'));
      await drain();
      expect(
          await tester
              .runAsync(() => db.milestones(task.id).then((v) => v.length)),
          2);
      await tester.scrollUntilVisible(find.text('1. Draft the portfolio'), -200,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox).first);
      await drain();
      expect(
          await tester
              .runAsync(() => db.getTask(task.id).then((t) => t!.quantity)),
          1);
      await capture(tester, key, 'phase4-milestones', config.$1);
      await mount(const QuestCalendarScreen());
      await capture(tester, key, 'phase4-calendar', config.$1);
      await tester.scrollUntilVisible(find.text('Open quest →'), 200,
          scrollable: find
              .descendant(
                  of: find.byType(ListView).last,
                  matching: find.byType(Scrollable))
              .first);
      expect(find.text(task.title), findsOneWidget);
      await tester.ensureVisible(find.text('Open quest →'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open quest →'));
      await drain();
      expect(find.byType(QuestProgressScreen), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Add journal note'), 250,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('Add journal note'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add journal note'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField),
          'My next step is a clearer introduction.');
      await tester.ensureVisible(find.text('Save note'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save note'));
      await drain();
      expect(
          await tester.runAsync(() => db
              .questTimeline(task.id)
              .then((v) => v.where((e) => e['kind'] == 'note').length)),
          1);
      await mount(Builder(
          builder: (context) => Scaffold(
              body: Center(
                  child: TextButton(
                      onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => const LevelCelebrationDialog(
                              gain: LevelGain(1, 490, 565, 'default', []))),
                      child: const Text('Celebrate'))))));
      await tester.tap(find.text('Celebrate'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await capture(tester, key, 'phase4-level-up', config.$1);
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.byType(LevelCelebrationDialog), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
