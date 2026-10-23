import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:progress_tracker/models/goal.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/models/avatar_reward.dart';
import 'package:progress_tracker/providers/auth_provider.dart';
import 'package:progress_tracker/providers/dashboard_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/screens/dashboard_screen.dart';
import 'package:progress_tracker/screens/quests_home_screen.dart';
import 'package:progress_tracker/screens/stats_screen.dart';
import 'package:progress_tracker/screens/timer_screen.dart';
import 'package:progress_tracker/screens/menu_screen.dart';
import 'package:progress_tracker/screens/rewards_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/player_avatar.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  for (final config in [
    (width: 320.0, height: 844.0, scale: 1.3),
    (width: 390.0, height: 844.0, scale: 1.0),
    (width: 320.0, height: 844.0, scale: 2.0),
    (width: 844.0, height: 390.0, scale: 1.3),
  ]) {
    final width = config.width;
    testWidgets(
        'navigation, timer continuity, centered headings and avatar equip at ${config.width}x${config.height} with ${config.scale} text',
        (tester) async {
      tester.view.physicalSize = Size(width, config.height);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await fonts(tester);
      final key = GlobalKey();
      late DatabaseService db;
      late GamificationProvider game;
      late TimerProvider timer;
      late DashboardProvider dash;
      late TaskProvider tasks;
      late AuthProvider auth;
      late GoalProvider goals;
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        db = DatabaseService(databasePath: inMemoryDatabasePath);
        await db.saveLocalProfile('Darren');
        final goal = await db.createGoal(Goal(
            id: 0,
            userId: db.currentUserId,
            title: 'Quest Log',
            status: 'active'));
        for (final type in QuestType.values) {
          await db.createTask(Task(
              id: 0,
              goalId: goal.id,
              userId: db.currentUserId,
              title: '${type.name} practice',
              questType: type));
        }
        await (await db.database)
            .rawUpdate('UPDATE player_state SET xp = 4500');
        game = GamificationProvider(db);
        await game.ready;
        timer = TimerProvider(db, game, ticking: false, notices: (_) async {});
        await timer.ready;
        dash = DashboardProvider(db);
        await dash.fetchDashboard();
        tasks = TaskProvider(db, game,
            scheduleReminder: (_) async {}, cancelReminder: (_) async {});
        auth = AuthProvider(db);
        goals = GoalProvider(db);
        await goals.fetchGoals();
      });
      addTearDown(() async {
        timer.dispose();
        game.dispose();
        dash.dispose();
        tasks.dispose();
        auth.dispose();
        goals.dispose();
        await (await db.database).close();
      });
      Finder scrollIn(Type screen) => find
          .descendant(
              of: find.byType(screen), matching: find.byType(Scrollable))
          .first;
      Future<void> drain() async {
        for (var i = 0; i < 12; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        // Returning routes can start database reads during their final rebuild.
        for (var i = 0; i < 12; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump();
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      Future<void> navigate(String page) async {
        if (page == 'create') {
          await navigate('home');
          final create = find.byKey(const ValueKey('home-create-shortcut'));
          await tester.ensureVisible(create);
          await tester.pumpAndSettle();
          await tester.tap(create);
          await drain();
          return;
        }
        final button = find.byKey(ValueKey('nav-$page'));
        if (button.evaluate().isNotEmpty) {
          await tester.tap(button);
        } else {
          final pages = find.text('Pages');
          if (pages.hitTestable().evaluate().isEmpty) {
            await tester.scrollUntilVisible(pages, 150,
                scrollable: scrollIn(TimerScreen).last);
          }
          await tester.tap(pages);
          await tester.pumpAndSettle();
          await tester.tap(find.text(page == 'create'
              ? 'Create quest'
              : page[0].toUpperCase() + page.substring(1)));
        }
        await drain();
      }

      await tester.pumpWidget(MultiProvider(
          providers: [
            Provider<DatabaseService>.value(value: db),
            ChangeNotifierProvider.value(value: game),
            ChangeNotifierProvider.value(value: timer),
            ChangeNotifierProvider.value(value: dash),
            ChangeNotifierProvider.value(value: tasks),
            ChangeNotifierProvider.value(value: auth),
            ChangeNotifierProvider.value(value: goals),
          ],
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: PixelTheme.theme,
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(config.scale),
                      padding: const EdgeInsets.only(bottom: 24)),
                  child: RepaintBoundary(key: key, child: child!)),
              home: const DashboardScreen())));
      await drain();
      expect(find.text('SHOP'), findsNothing);
      // Only today's daily quests contribute to the daily completion display.
      expect(find.text('0/1'), findsOneWidget);
      await tester.ensureVisible(find.text('Player stats'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Player stats'));
      await drain();
      expect(find.text('0/1'), findsNWidgets(2));
      await tester.tap(find.text('Hide player stats'));
      await drain();
      final brand = find.byKey(const ValueKey('app-brand'));
      final brandY = tester.getCenter(brand).dy;
      expect(tester.getCenter(brand).dx, closeTo(width / 2, 1));
      await capture(tester, key, 'progression-home', width);
      await tester.scrollUntilVisible(find.text('DAILY QUESTS'), 150,
          scrollable: scrollIn(QuestsHomeScreen));
      await tester.pumpAndSettle();
      expect(tester.getCenter(brand).dy, closeTo(brandY, 1));
      expect(tester.getCenter(find.text('DAILY QUESTS')).dx,
          closeTo(width / 2, 1));
      expect(tester.getCenter(find.byKey(const ValueKey('nav-home'))).dx,
          closeTo(width / 2, 1));

      await tester.ensureVisible(find.byTooltip('Edit daily quests in Board'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit daily quests in Board'));
      await drain();
      expect(find.text('Create a quest'), findsOneWidget);
      await capture(tester, key, 'progression-manage', width);
      await tester.pageBack();
      await drain();
      await tester.tap(find.byKey(const ValueKey('nav-timer')));
      await drain();
      await tester.runAsync(() => timer.start(TimerMode.focus,
          target: const Duration(minutes: 30), strict: true));
      await drain();
      final focusId = timer.session!.id;
      expect(find.byType(PixelNavBar), findsNothing);
      // Rotation changes presentation, not session state or identity.
      tester.view.physicalSize = Size(config.height, width);
      await tester.pumpAndSettle();
      expect(timer.session!.state, 'running');
      expect(timer.session!.id, focusId);
      expect(find.byType(PixelNavBar), findsNothing);
      expect(tester.takeException(), isNull);
      if (width == 390) {
        await capture(tester, key, 'timer-fullscreen-landscape', width);
      }
      tester.view.physicalSize = Size(width, config.height);
      await tester.pumpAndSettle();
      if (find.text('PAUSE').hitTestable().evaluate().isEmpty) {
        await tester.scrollUntilVisible(find.text('PAUSE'), 150,
            scrollable: scrollIn(TimerScreen));
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('PAUSE'));
      await drain();
      expect(find.byType(PixelNavBar),
          config.width > config.height ? findsNothing : findsOneWidget);
      await navigate('stats');
      expect(timer.session!.state, 'paused');
      expect(timer.session!.id, focusId);
      expect(find.text('PLAYER STATS'), findsOneWidget);
      await capture(tester, key, 'progression-stats', width);
      if (config.scale == 2 || config.height == 390) {
        final scroll = scrollIn(StatsScreen);
        for (var i = 0; i < 8; i++) {
          await tester.drag(scroll, const Offset(0, -300));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
      await tester.tap(find.byTooltip('Completion history'));
      await drain();
      expect(find.text('Completion history'), findsOneWidget);
      await tester.pageBack();
      await drain();
      await navigate('create');
      // Stats must refresh after progress changes on another destination.
      await tester.runAsync(() async {
        final mainQuest = (await db.getTasks())
            .firstWhere((task) => task.questType == QuestType.main);
        await db.setTaskCompletion(mainQuest.id, true);
        await game.reload();
      });
      await tester.pageBack();
      await drain();
      await navigate('stats');
      await tester.scrollUntilVisible(find.text('4575 TOTAL XP'), -250,
          scrollable: scrollIn(StatsScreen));
      await tester.pumpAndSettle();
      expect(find.text('4575 TOTAL XP'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('nav-timer')));
      await drain();
      if (find.text('RESUME').hitTestable().evaluate().isEmpty) {
        await tester.scrollUntilVisible(find.text('RESUME'), 150,
            scrollable: scrollIn(TimerScreen).last);
      }
      await tester.pumpAndSettle();
      expect(find.text('RESUME').hitTestable(), findsOneWidget);
      expect(timer.session!.state, 'paused');
      await capture(tester, key, 'progression-timer', width);
      await tester.runAsync(() async {
        await timer.command('end');
        await timer.start(TimerMode.busy, target: const Duration(minutes: 30));
      });
      await drain();
      final busyId = timer.session!.id;
      expect(find.byType(PixelNavBar), findsNothing);
      await tester.tap(find.text('TAKE A BREAK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5-minute break'));
      await drain();
      expect(find.byType(PixelNavBar),
          config.width > config.height ? findsNothing : findsOneWidget);
      await navigate('create');
      expect(find.text('CREATE QUEST'), findsOneWidget);
      expect(timer.session!.state, 'break');
      expect(timer.session!.id, busyId);
      await tester.pageBack();
      await drain();
      await navigate('menu');
      await tester.scrollUntilVisible(find.text('AVATAR REWARDS'), 150,
          scrollable: scrollIn(MenuScreen));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AVATAR REWARDS'));
      await drain();
      expect(find.byType(RewardsScreen), findsOneWidget);
      await capture(tester, key, 'progression-rewards', width);
      await tester.scrollUntilVisible(find.text('EQUIP AVATAR'), 200,
          scrollable: scrollIn(RewardsScreen));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      await tester.tap(find.text('EQUIP AVATAR').first);
      await drain();
      expect(game.equippedAvatar, avatarRewards.first.id);
      await tester.pageBack();
      await drain();
      await tester.scrollUntilVisible(
          find.descendant(
              of: find.byType(MenuScreen), matching: find.byType(PlayerAvatar)),
          -150,
          scrollable: scrollIn(MenuScreen));
      await tester.pumpAndSettle();
      expect(tester.widget<PlayerAvatar>(find.byType(PlayerAvatar).first).id,
          avatarRewards.first.id);
      await tester.tap(find.byKey(const ValueKey('nav-home')));
      await drain();
      expect(
          find.byKey(const ValueKey('nav-home')).hitTestable(), findsOneWidget);
      expect(tester.getRect(find.byType(PixelNavBar)).bottom,
          lessThanOrEqualTo(config.height - 24));
      await tester.scrollUntilVisible(
          find.descendant(
              of: find.byType(QuestsHomeScreen),
              matching: find.byType(PlayerAvatar)),
          -250,
          scrollable: scrollIn(QuestsHomeScreen));
      await tester.pumpAndSettle();
      expect(tester.widget<PlayerAvatar>(find.byType(PlayerAvatar).first).id,
          avatarRewards.first.id);
      await capture(tester, key, 'progression-equipped', width);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
