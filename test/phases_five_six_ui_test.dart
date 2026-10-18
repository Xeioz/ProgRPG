import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/screens/weekly_progress_screen.dart';
import 'package:progress_tracker/screens/timer_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  for (final config in [
    (390.0, 844.0, 1.0),
    (320.0, 844.0, 2.0),
    (844.0, 390.0, 1.3)
  ]) {
    testWidgets(
        'weekly target, quest picker, reflection and linked timer at $config',
        (tester) async {
      tester.view.physicalSize = Size(config.$1, config.$2);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts(tester);
      late DatabaseService db;
      late GamificationProvider game;
      late TaskProvider tasks;
      late TimerProvider timer;
      late Task quest;
      var now = DateTime(2026, 10, 19, 12);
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
        quest = await db.createTask(Task(
            id: 0,
            userId: db.currentUserId,
            goalId: goal.id,
            title: 'Practice with intention',
            tracking: TrackingMethod.quantity,
            target: 10,
            unit: 'minutes'));
        game = GamificationProvider(db);
        await game.ready;
        tasks = TaskProvider(db, game,
            scheduleReminder: (_) async {},
            cancelReminder: (_) async {},
            notifyTaskCreated: (_) async {},
            notifyDueSoon: (_) async {});
        timer = TimerProvider(db, game,
            ticking: false,
            notices: (_) async {},
            questChanged: tasks.refreshLinkedTask);
        await timer.ready;
        await timer.setFocusPageVisible(false);
        await db.saveWeeklyTarget(now, 'focus', 60);
      });
      addTearDown(() async {
        timer.dispose();
        tasks.dispose();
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
              ChangeNotifierProvider.value(value: timer)
            ],
            child: MaterialApp(
                theme: PixelTheme.theme,
                debugShowCheckedModeBanner: false,
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(config.$3)),
                    child: RepaintBoundary(key: key, child: child!)),
                home: child)));
        await drain();
      }

      Future<void> reveal(Finder target, {double delta = 200}) async {
        if (target.evaluate().isEmpty) {
          await tester.scrollUntilVisible(target, delta,
              maxScrolls: 50, scrollable: find.byType(Scrollable).first);
        }
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
      }

      await mount(const WeeklyProgressScreen());
      await capture(tester, key, 'phases56-weekly', config.$1);
      await reveal(find.text('Add weekly target'));
      await tester.tap(find.text('Add weekly target'));
      await tester.pumpAndSettle();
      await reveal(find.text('Quantity'));
      await tester.tap(find.text('Quantity'));
      await tester.pumpAndSettle();
      await reveal(find.text('Choose quantity quest'));
      await tester.tap(find.text('Choose quantity quest'));
      await drain();
      await tester.tap(find.text(quest.title));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '20');
      await reveal(find.text('Save target'));
      await tester.tap(find.text('Save target'));
      await drain();
      expect(
          await tester.runAsync(
              () => db.weeklyProgress(now).then((w) => w.targets.length)),
          2);
      await reveal(find.text('Write weekly review'));
      await tester.tap(find.text('Write weekly review'));
      await tester.pumpAndSettle();
      if (config.$1 == 390) {
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
      }
      await tester.enterText(
          find.byType(TextField).first, 'I showed up and practiced.');
      await reveal(find.text('Save review'));
      await tester.tap(find.text('Save review'));
      tester.view.resetViewInsets();
      await drain();
      expect(
          await tester.runAsync(
              () => db.weeklyProgress(now).then((w) => w.review!['wins'])),
          'I showed up and practiced.');
      await capture(tester, key, 'phases56-reflection', config.$1);
      await mount(TimerScreen(initialTask: quest));
      await capture(tester, key, 'phases56-linked-timer', config.$1);
      if (config.$1 == 390) {
        await reveal(find.text('START FOCUS'));
        await tester.tap(find.text('START FOCUS'));
        await drain();
        expect(timer.session!.state, 'running');
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await reveal(find.text('END SESSION'));
        await tester.tap(find.text('END SESSION'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('End & save'));
        await drain();
      }
      await reveal(find.text('BUSY'));
      await tester.tap(find.text('BUSY'));
      await tester.pumpAndSettle();
      await reveal(find.text('START BUSY'));
      await tester.tap(find.text('START BUSY'));
      await drain();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      final before = await tester
          .runAsync(() => db.getTask(quest.id).then((t) => t!.quantity));
      now = now.add(const Duration(minutes: 5));
      await tester.pump();
      await reveal(find.text('END SESSION'));
      await tester.tap(find.text('END SESSION'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('End & save'));
      await drain();
      expect(
          await tester
              .runAsync(() => db.getTask(quest.id).then((t) => t!.quantity)),
          before! + 5);
      expect(timer.contributionSummary!['amount'], 5);
      await capture(tester, key, 'phases56-linked-saved', config.$1);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
}
