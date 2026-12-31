import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:progress_tracker/providers/auth_provider.dart';
import 'package:progress_tracker/providers/dashboard_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/screens/auth/profile_setup_screen.dart';
import 'package:progress_tracker/screens/quest_board_screen.dart';
import 'package:progress_tracker/screens/quests_home_screen.dart';
import 'package:progress_tracker/screens/rewards_screen.dart';
import 'package:progress_tracker/screens/stats_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/services/tutorial_store.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/pixel/sprite_atlas.dart';

Future<void> _loadFonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    await PixelSprites.preload();
    for (final font in ['PressStart2P', 'VT323', 'AppSans', 'Monocraft']) {
      await (FontLoader(font)
            ..addFont(rootBundle.load('assets/fonts/$font-Regular.ttf')))
          .load();
    }
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
}

Future<void> _saveShot(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/demo-preview/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  test('seedDemoRealm creates a rich Level 22 showcase profile in SQLite',
      () async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(databasePath: inMemoryDatabasePath);
    addTearDown(() async => (await db.database).close());

    final user = await db.seedDemoRealm(name: 'Demo Hero');
    expect(user['name'], 'Demo Hero');

    final gam = GamificationProvider(db, feedback: (_) async {});
    await gam.ready;
    addTearDown(gam.dispose);

    expect(gam.level, 22);
    expect(gam.xp, 10750);
    expect(gam.gold, 1850);
    expect(gam.equippedAvatar, 'milestone_ranger');
    expect(gam.owns('milestone_adventurer'), isTrue);
    expect(gam.owns('milestone_ranger'), isTrue);
    expect(gam.owns('milestone_mage'), isFalse);
    expect(gam.streak, 7);
    expect(
      gam.progressBadgeIds,
      containsAll(['first_step', 'project_finisher', 'focus_hour', 'seven_days']),
    );

    final goals = await db.getGoals();
    expect(goals.length, 3);

    final tasks = await db.getTasks();
    expect(tasks.length, 9);

    final priority = await db.priorityQuest();
    expect(priority, isNotNull);
    expect(priority!.task.title, 'Launch ProgRPG Showcase Build');
    expect(priority.milestoneTitle, 'Record Demo Realm walkthrough');

    final timerSessions = await db.timerSessionRecords();
    expect(timerSessions.length, 5);

    final tutorial = await TutorialStore(db).load();
    expect(tutorial?.shouldOffer, isFalse);

    final dashboard = await db.getDashboard();
    expect(dashboard['active_goals_count'], 3);
    expect(dashboard['completed_tasks_count'], greaterThanOrEqualTo(4));
    expect(dashboard['pending_tasks_count'], greaterThanOrEqualTo(5));
  });

  testWidgets('ProfileSetupScreen launches Demo Realm without name error',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(databasePath: inMemoryDatabasePath);
    addTearDown(() async => (await db.database).close());
    final auth = AuthProvider(db);
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          theme: PixelTheme.theme,
          home: const ProfileSetupScreen(),
        ),
      ),
    );

    expect(find.text('Try Demo Realm (Lvl 22)'), findsOneWidget);
    await tester.ensureVisible(find.text('Try Demo Realm (Lvl 22)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try Demo Realm (Lvl 22)'));
    await tester.pump();
    for (var i = 0; i < 200 && !auth.isAuthenticated; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.user?['name'], 'Adventurer');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Demo Realm renders core screens cleanly at mobile 390x844',
      (tester) async {
    const capture = bool.fromEnvironment('CAPTURE_DEMO');
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _loadFonts(tester);

    late DatabaseService db;
    late AuthProvider auth;
    late GamificationProvider gam;
    late DashboardProvider dash;
    late GoalProvider goals;
    late TaskProvider tasks;
    late TimerProvider timer;

    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      db = DatabaseService(databasePath: inMemoryDatabasePath);
      await db.seedDemoRealm(name: 'Adventurer');
      auth = AuthProvider(db);
      await auth.tryAutoLogin();
      gam = GamificationProvider(db, feedback: (_) async {});
      await gam.ready;
      dash = DashboardProvider(db);
      await dash.fetchDashboard();
      goals = GoalProvider(db);
      await goals.fetchGoals();
      tasks = TaskProvider(db, gam);
      await tasks.fetchTasks();
      timer = TimerProvider(db, gam, ticking: false, notices: (_) async {});
      await timer.ready;
    });
    addTearDown(() async {
      timer.dispose();
      tasks.dispose();
      goals.dispose();
      dash.dispose();
      gam.dispose();
      auth.dispose();
      await (await db.database).close();
    });

    final screens = <String, Widget>{
      '01-onboarding': const ProfileSetupScreen(),
      '02-quests-home': const QuestsHomeScreen(),
      '03-quest-board': const QuestBoardScreen(),
      '04-stats': const StatsScreen(),
      '05-avatars': const RewardsScreen(),
    };

    for (final entry in screens.entries) {
      final key = GlobalKey();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<DatabaseService>.value(value: db),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<GamificationProvider>.value(value: gam),
            ChangeNotifierProvider<DashboardProvider>.value(value: dash),
            ChangeNotifierProvider<GoalProvider>.value(value: goals),
            ChangeNotifierProvider<TaskProvider>.value(value: tasks),
            ChangeNotifierProvider<TimerProvider>.value(value: timer),
          ],
          child: RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: PixelTheme.theme,
              home: entry.value,
            ),
          ),
        ),
      );
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(tester.takeException(), isNull, reason: entry.key);
      if (capture) {
        await _saveShot(tester, key, entry.key);
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
