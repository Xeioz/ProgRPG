import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:progress_tracker/models/realm_theme.dart';
import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/timer_session.dart';
import 'package:progress_tracker/models/weekly_boss.dart';
import 'package:progress_tracker/widgets/boss_ambush_dialog.dart';
import 'package:progress_tracker/widgets/player_avatar.dart';
import 'package:progress_tracker/widgets/quest_month_grid.dart';
import 'package:progress_tracker/providers/auth_provider.dart';
import 'package:progress_tracker/providers/dashboard_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/screens/dashboard_screen.dart';
import 'package:progress_tracker/screens/hero_card_screen.dart';
import 'package:progress_tracker/screens/menu_screen.dart';
import 'package:progress_tracker/screens/quest_calendar_screen.dart';
import 'package:progress_tracker/screens/rewards_screen.dart';
import 'package:progress_tracker/screens/stats_screen.dart';
import 'package:progress_tracker/screens/timer_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/pip_overlay.dart';
import 'package:progress_tracker/widgets/pixel/pixel_icon.dart';
import 'package:progress_tracker/widgets/pixel/sprite_atlas.dart';
import 'package:progress_tracker/widgets/weekly_boss_card.dart';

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

Future<void> _snap(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/v2-audit/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  test('Realm Themes unlock by level, Boss, Heatmap & Pip inactivity work',
      () async {
    SharedPreferences.setMockInitialValues({});
    final db = DatabaseService(databasePath: inMemoryDatabasePath);
    addTearDown(() async => (await db.database).close());

    await db.seedDemoRealm(name: 'Guild Hero');
    final gam = GamificationProvider(db, feedback: (_) async {});
    await gam.ready;
    addTearDown(gam.dispose);

    for (final p in realmPalettes) {
      expect(gam.ownsTheme(p), isTrue);
    }

    final parchment = realmPaletteFor('parchment_guild');
    expect(await gam.purchaseTheme(parchment), isTrue);
    expect(gam.equippedTheme, 'parchment_guild');
    expect(PixelTheme.themeFor(gam.equippedTheme).brightness, Brightness.light);

    final boss = await db.weeklyBossStatus();
    expect(boss.totalDamage, greaterThan(0));
    expect(boss.hpRemaining, lessThan(boss.boss.maxHp));
    for (final spec in weeklyBossRoster) {
      expect(spec.attackAsset, startsWith('assets/bosses/'));
      expect(spec.taunts.length, greaterThanOrEqualTo(8));
      expect(spec.pausedLines.length, greaterThanOrEqualTo(8));
      expect(spec.stoppedLines.length, greaterThanOrEqualTo(6));
      expect(spec.enragedLines.length, greaterThanOrEqualTo(8));
      expect(spec.criticalLines.length, greaterThanOrEqualTo(8));
    }
    expect(pipEncouragements.length, greaterThanOrEqualTo(8));
    expect(avatarAuraForLevel(1).tier, 0);
    expect(avatarAuraForLevel(5).tier, 1);
    expect(avatarAuraForLevel(10).tier, 2);
    expect(avatarAuraForLevel(20).tier, 3);
    expect(avatarAuraForLevel(30).tier, 4);
    expect(avatarAuraForLevel(45).tier, 5);
    final now = DateTime(2026, 12, 31, 10);
    expect(
      isBurningDeadline(
        Task(
          id: 1,
          goalId: 1,
          userId: 1,
          title: 'Urgent Main',
          dueDate: now.add(const Duration(hours: 12)),
        ),
        now,
      ),
      isTrue,
    );
    expect(
      isBurningDeadline(
        Task(
          id: 2,
          goalId: 1,
          userId: 1,
          title: 'Far Main',
          dueDate: now.add(const Duration(days: 5)),
        ),
        now,
      ),
      isFalse,
    );
    expect(PixelIcon.kinds[Icons.chevron_left], 'left');
    expect(PixelIcon.kinds[Icons.chevron_right], 'right');

    final heatmap = await db.activityHeatmap(weeks: 12);
    expect(heatmap.length, greaterThanOrEqualTo(30));

    expect(await db.daysSinceLastActivity(), 0);
    expect(
      await db.daysSinceLastActivity(
        now: DateTime.now().add(const Duration(days: 3)),
      ),
      3,
    );
  });

  testWidgets(
      'ProgRPG 2.0 Parchment Light, Floating Pip, Live Boss & Stats render cleanly',
      (tester) async {
    const capture = bool.fromEnvironment('CAPTURE_V2');
    tester.view.physicalSize = const Size(412, 860);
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
      await db.seedDemoRealm(name: 'Shane');
      await db.equipItem('parchment_guild', theme: true);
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

    Widget wrap(Widget home, GlobalKey key, {String themeId = 'parchment_guild'}) =>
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
              theme: PixelTheme.themeFor(themeId),
              home: home,
            ),
          ),
        );

    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.pumpAndSettle();
    }

    // 1. Full DashboardShell on Parchment Light (Home + Floating Pip + Compact Boss strip!)
    final homeKey = GlobalKey();
    await tester.pumpWidget(wrap(const DashboardScreen(), homeKey));
    await settle();
    // Expand player stats to verify Parchment Light alignment on stat boxes too!
    await tester.tap(find.text('Player stats'));
    await tester.pumpAndSettle();
    // Tap floating Pip to open her speech bubble!
    await tester.tap(find.byType(PipFloatingOverlay));
    await tester.pumpAndSettle();
    expect(find.byType(PipFloatingOverlay), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (capture) await _snap(tester, homeKey, 'parchment-home-pip');

    if (capture) {
      final midHomeKey = GlobalKey();
      await tester.pumpWidget(
        wrap(const DashboardScreen(), midHomeKey, themeId: 'midnight_rpg'),
      );
      await settle();
      await _snap(tester, midHomeKey, 'midnight-home-rpg');
    }

    // 2. Stats Screen on Parchment Light (Potion Tubes + 12-Week Heatmap!)
    final statsKey = GlobalKey();
    await tester.pumpWidget(wrap(const StatsScreen(), statsKey));
    await settle();
    expect(find.text('HABIT POTIONS (%)'), findsOneWidget);
    if (capture) await _snap(tester, statsKey, 'parchment-stats-top');
    await tester.scrollUntilVisible(
      find.text('12-WEEK QUEST HEATMAP'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('12-WEEK QUEST HEATMAP'), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (capture) await _snap(tester, statsKey, 'parchment-stats-heatmap');

    // 3. Timer Screen on Midnight Guild with Frameless Floating Boss!
    final timerKey = GlobalKey();
    await tester.pumpWidget(
      wrap(const TimerScreen(embedded: true), timerKey, themeId: 'midnight_rpg'),
    );
    await settle();
    expect(find.byType(WeeklyBossCard), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (capture) await _snap(tester, timerKey, 'midnight-timer-boss');

    // 3b. Landscape Timer Battle Mode (844x390) with Frameless Boss!
    tester.view.physicalSize = const Size(844, 390);
    await tester.runAsync(() async {
      await timer.setFocusPageVisible(true);
      await timer.start(TimerMode.focus,
          target: const Duration(minutes: 25), strict: false);
    });
    final landKey = GlobalKey();
    await tester.pumpWidget(
      wrap(const TimerScreen(embedded: true), landKey, themeId: 'midnight_rpg'),
    );
    await settle();
    expect(find.byType(WeeklyBossCard), findsOneWidget);
    expect(find.text('PAUSE'), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (capture) await _snap(tester, landKey, 'landscape-timer-boss');
    // Pause timer and confirm boss throws a funny pause taunt!
    await tester.runAsync(() => timer.command('pause'));
    await settle();
    final bossStatus = await tester.runAsync(() => db.weeklyBossStatus());
    expect(
      bossStatus!.boss.pausedLines
          .any((l) => find.text('“$l”').evaluate().isNotEmpty),
      isTrue,
    );
    expect(tester.takeException(), isNull);
    await tester.runAsync(() => timer.command('end'));
    tester.view.physicalSize = const Size(412, 860);

    // 4. Hero Card & Rewards Themes
    final cardKey = GlobalKey();
    await tester.pumpWidget(wrap(const HeroCardScreen(), cardKey));
    await settle();
    expect(find.text('SHANE'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final rewardsKey = GlobalKey();
    await tester.pumpWidget(wrap(const RewardsScreen(), rewardsKey));
    await settle();
    await tester.scrollUntilVisible(
      find.text('AVATAR AURA BORDERS'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('AVATAR AURA BORDERS'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Realm Themes'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Realm Themes'));
    await tester.pumpAndSettle();
    expect(find.text('Parchment Light'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 5. Interactive Boss Ambush Dialog
    final ambushKey = GlobalKey();
    await tester.pumpWidget(
      wrap(
        BossAmbushDialog(
          boss: weeklyBossRoster.first,
          mainQuest: Task(
            id: 99,
            goalId: 1,
            userId: 1,
            title: 'Finish Main Boss Quest',
          ),
          unfinishedCount: 2,
          overdue: true,
        ),
        ambushKey,
        themeId: 'midnight_rpg',
      ),
    );
    await settle();
    expect(find.textContaining('AMBUSH!!'), findsOneWidget);
    expect(find.text('STRIKE BACK'), findsOneWidget);
    expect(find.text('DODGE'), findsOneWidget);
    expect(tester.takeException(), isNull);
    if (capture) await _snap(tester, ambushKey, 'midnight-boss-ambush');

    const captureV3 = bool.fromEnvironment('CAPTURE_V3');
    if (captureV3) {
      // Real Android phone 3x DPR audit across ALL 6 screens!
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;

      final k1 = GlobalKey();
      await tester.pumpWidget(
        wrap(const DashboardScreen(), k1, themeId: 'midnight_rpg'),
      );
      await settle();
      await _snap(tester, k1, 'v3-home-top');

      // Scroll Home down to inspect Daily Quests, Main Scroll, Side Parchment!
      await tester.drag(
          find.byType(CustomScrollView).first, const Offset(0, -680));
      await settle();
      await _snap(tester, k1, 'v3-home-daily');

      await tester.drag(
          find.byType(CustomScrollView).first, const Offset(0, -560));
      await settle();
      await _snap(tester, k1, 'v3-home-main-side');

      final kAmb = GlobalKey();
      await tester.pumpWidget(
        wrap(
          Stack(
            children: [
              const DashboardScreen(),
              ColoredBox(
                color: const Color(0x660A0912),
                child: BossAmbushDialog(
                  boss: weeklyBossRoster.first,
                  mainQuest: Task(
                    id: 99,
                    goalId: 1,
                    userId: 1,
                    title: 'Launch ProgRPG Showcase Build',
                  ),
                  unfinishedCount: 2,
                  overdue: false,
                ),
              ),
            ],
          ),
          kAmb,
          themeId: 'midnight_rpg',
        ),
      );
      await settle();
      await _snap(tester, kAmb, 'v3-boss-ambush');

      final kTimer = GlobalKey();
      await tester.pumpWidget(
        wrap(const TimerScreen(embedded: true), kTimer, themeId: 'midnight_rpg'),
      );
      await settle();
      await _snap(tester, kTimer, 'v3-timer');

      final kStats = GlobalKey();
      await tester.pumpWidget(
        wrap(const StatsScreen(), kStats, themeId: 'midnight_rpg'),
      );
      await settle();
      await _snap(tester, kStats, 'v3-stats');

      final kCal = GlobalKey();
      await tester.pumpWidget(
        wrap(const QuestCalendarScreen(), kCal, themeId: 'midnight_rpg'),
      );
      await settle();
      await _snap(tester, kCal, 'v3-calendar');

      final kMenu = GlobalKey();
      await tester.pumpWidget(
        wrap(const MenuScreen(), kMenu, themeId: 'midnight_rpg'),
      );
      await settle();
      await _snap(tester, kMenu, 'v3-menu');
    }

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
