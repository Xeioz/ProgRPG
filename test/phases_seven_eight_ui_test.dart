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
import 'package:progress_tracker/screens/tasks/quest_progress_screen.dart';
import 'package:progress_tracker/screens/timer_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/pixel/rpg_app_bar.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  testWidgets(
      'manual progress message ends at route boundary; time quest uses linked timer with accessible landscape controls',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts(tester);
    late DatabaseService db;
    late GamificationProvider game;
    late TaskProvider tasks;
    late TimerProvider timer;
    late Task pages, minutes;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = DatabaseService(databasePath: inMemoryDatabasePath);
      await db.saveLocalProfile('Darren');
      final goal = await db.createGoal(Goal(
          id: 0,
          userId: db.currentUserId,
          title: 'Practice',
          status: 'active'));
      pages = await db.createTask(Task(
          id: 0,
          goalId: goal.id,
          userId: db.currentUserId,
          title: 'Read',
          tracking: TrackingMethod.quantity,
          target: 10,
          unit: 'pages'));
      minutes = await db.createTask(Task(
          id: 0,
          goalId: goal.id,
          userId: db.currentUserId,
          title: 'Study',
          tracking: TrackingMethod.quantity,
          target: 25,
          unit: 'minutes'));
      game = GamificationProvider(db);
      await game.ready;
      tasks = TaskProvider(db, game,
          scheduleReminder: (_) async {}, cancelReminder: (_) async {});
      timer = TimerProvider(db, game,
          ticking: false, notices: (_) async {}, screenAwake: (_) async {});
      await timer.ready;
      await timer.setFocusPageVisible(false);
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
    Future<void> mount(Task task) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(MultiProvider(
          providers: [
            Provider<DatabaseService>.value(value: db),
            ChangeNotifierProvider.value(value: game),
            ChangeNotifierProvider.value(value: tasks),
            ChangeNotifierProvider.value(value: timer),
          ],
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: PixelTheme.theme,
              builder: (context, child) =>
                  RepaintBoundary(key: key, child: child!),
              home: QuestProgressScreen(task: task))));
      await drain();
    }

    await mount(pages);
    await tester.tap(find.text('Log progress'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '2');
    await tester.ensureVisible(find.text('Save progress'));
    await tester.tap(find.text('Save progress'));
    await drain();
    expect(find.text('Progress recorded.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Work on this quest'), 200,
        scrollable: find.byType(Scrollable).first);
    await Scrollable.ensureVisible(
        tester.element(find.text('Work on this quest')),
        alignment: .4);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Work on this quest'));
    await drain();
    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.text('Progress recorded.'), findsNothing);
    await tester.pageBack();
    await drain();
    expect(find.text('Progress recorded.'), findsNothing);
    await mount(minutes);
    expect(find.text('Log progress'), findsNothing);
    expect(find.text('Start linked timer'), findsOneWidget);
    await capture(tester, key, 'phases78-time-quest', 390);
    await tester.tap(find.text('Start linked timer'));
    await drain();
    await tester.scrollUntilVisible(find.text('START FOCUS'), 220,
        scrollable: find.byType(Scrollable).first, maxScrolls: 50);
    await tester.tap(find.text('START FOCUS'));
    await drain();
    expect(timer.questLink!['task_id'], minutes.id);
    tester.view.physicalSize = const Size(844, 390);
    await tester.pumpAndSettle();
    await tester.runAsync(() => timer.command('pause'));
    await drain();
    expect(find.byType(RpgAppBar), findsNothing);
    for (final label in ['RESUME', 'END SESSION']) {
      expect(find.text(label).hitTestable(), findsOneWidget);
      expect(tester.getRect(find.text(label)).bottom, lessThan(390));
    }
    await capture(tester, key, 'phases78-paused-landscape', 390);
    await tester.runAsync(() => timer.command('break'));
    await drain();
    expect(find.text('RESUME').hitTestable(), findsOneWidget);
    expect(find.text('END SESSION').hitTestable(), findsOneWidget);
    await capture(tester, key, 'phases78-break-landscape', 390);
    await tester.pumpWidget(const SizedBox());
    await drain();
  });
}
