import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/screens/tasks/task_form_screen.dart';
import 'package:progress_tracker/screens/tasks/quest_progress_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  for (final config in [
    (390.0, 844.0, 1.0),
    (320.0, 844.0, 2.0),
    (844.0, 390.0, 1.3)
  ]) {
    testWidgets('Daily template, quantity logging and undo at $config',
        (tester) async {
      tester.view.physicalSize = Size(config.$1, config.$2);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts(tester);
      late DatabaseService db;
      late GamificationProvider game;
      late GoalProvider goals;
      late TaskProvider tasks;
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        db = DatabaseService(databasePath: inMemoryDatabasePath);
        await db.saveLocalProfile('Darren');
        await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Quest log',
            status: 'active'));
        game = GamificationProvider(db);
        await game.ready;
        goals = GoalProvider(db);
        await goals.fetchGoals();
        tasks = TaskProvider(db, game,
            scheduleReminder: (_) async {},
            cancelReminder: (_) async {},
            notifyTaskCreated: (_) async {});
      });
      addTearDown(() async {
        tasks.dispose();
        goals.dispose();
        game.dispose();
        await (await db.database).close();
      });
      Future<void> drain() async {
        for (var i = 0; i < 60; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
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
            ChangeNotifierProvider.value(value: goals),
            ChangeNotifierProvider.value(value: tasks)
          ],
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: PixelTheme.theme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(config.$3)),
                  child: RepaintBoundary(key: key, child: child!)),
              home: Builder(
                  builder: (context) => Scaffold(
                      body: Center(
                          child: TextButton(
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const TaskFormScreen(
                                          initialType: QuestType.daily))),
                              child: const Text('Create daily'))))))));
      await tester.tap(find.text('Create daily'));
      await drain();
      await tester.ensureVisible(find.text('Read'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read'));
      await drain();
      expect(find.text('Read a little'), findsOneWidget);
      expect(find.text('pages'), findsOneWidget);
      await capture(tester, key, 'daily-template', config.$1);
      await tester.ensureVisible(find.text('Create quest'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create quest'));
      await drain();
      expect(find.text('Create daily'), findsOneWidget);
      late Task task;
      await tester.runAsync(() async {
        task = (await db.getTasks()).single;
      });
      expect(task.isQuantity, isTrue);
      expect(task.target, 10);
      expect(task.reminderAt, isNull);
      final context = tester.element(find.text('Create daily'));
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => QuestProgressScreen(task: task)));
      await drain();
      await capture(tester, key, 'quantity-empty', config.$1);
      await tester.scrollUntilVisible(find.text('Log progress'), 200,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log progress'));
      await drain();
      final sheet = find.byType(ProgressEntrySheet);
      await tester.enterText(
          find
              .descendant(of: sheet, matching: find.byType(TextFormField))
              .first,
          '4');
      await tester.ensureVisible(find.text('Save progress'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save progress'));
      await drain();
      await tester.scrollUntilVisible(find.text('4 / 10 pages'), -200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('4 / 10 pages'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('+4 pages'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('+4 pages'), findsOneWidget);
      await capture(tester, key, 'quantity-partial', config.$1);
      await tester.tap(find.text('Undo'));
      await drain();
      await tester.scrollUntilVisible(find.text('0 / 10 pages'), -200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('0 / 10 pages'), findsOneWidget);
      expect(find.text('+4 pages'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });
  }
}
