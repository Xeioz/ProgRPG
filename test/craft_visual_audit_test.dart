import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:progress_tracker/models/task.dart';
import 'package:progress_tracker/models/weekly_boss.dart';
import 'package:progress_tracker/providers/auth_provider.dart';
import 'package:progress_tracker/providers/dashboard_provider.dart';
import 'package:progress_tracker/providers/gamification_provider.dart';
import 'package:progress_tracker/providers/goal_provider.dart';
import 'package:progress_tracker/providers/task_provider.dart';
import 'package:progress_tracker/providers/timer_provider.dart';
import 'package:progress_tracker/screens/dashboard_screen.dart';
import 'package:progress_tracker/screens/menu_screen.dart';
import 'package:progress_tracker/screens/quest_calendar_screen.dart';
import 'package:progress_tracker/screens/stats_screen.dart';
import 'package:progress_tracker/screens/timer_screen.dart';
import 'package:progress_tracker/services/database_service.dart';
import 'package:progress_tracker/services/notification_service.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/boss_ambush_dialog.dart';
import 'package:progress_tracker/widgets/pixel/craft/rpg_craft.dart';
import 'package:progress_tracker/widgets/pixel/pixel_icon.dart';
import 'package:progress_tracker/widgets/pixel/rpg_frame.dart';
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

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/craft-audit/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets('Craft UI Kit visual showcase renders cleanly with zero distortion',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _loadFonts(tester);

    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: PixelTheme.themeFor('midnight_rpg'),
          home: Scaffold(
            backgroundColor: RpgCraftPalette.midnightGuild.canvasBg,
            body: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 62,
                    child: RpgHomeTopBar(
                      bellAction: const RpgIcon('bell', size: 24),
                      createIcon: const RpgIcon('plus', size: 22),
                      onCreate: () {},
                      rewardsIcon: const RpgIcon('rewards', size: 24),
                      onRewards: () {},
                      profileAction: const RpgIcon('hero', size: 24),
                    ),
                  ),
                  const SizedBox(height: 12),
                  RpgCraftFrame(
                    style: RpgCraftStyle.indigoRope,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('INDIGO ROPE + SAPPHIRE CORNERS',
                            style: PixelFonts.label(
                                color: RpgCraftPalette.midnightGuild.woodTextGold)),
                        const SizedBox(height: 8),
                        const RpgCraftProgressBar(
                          value: 0.55,
                          fillColor: Color(0xFFFF5C77),
                        ),
                        const SizedBox(height: 6),
                        const RpgCraftProgressBar(
                          value: 0.5,
                          fillColor: Color(0xFF38B7E8),
                        ),
                        const SizedBox(height: 10),
                        RpgCraftButton(
                          label: 'Player stats',
                          icon: const PixelIcon(Icons.expand_more),
                          style: RpgButtonStyle.carvedOak,
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  RpgCraftFrame(
                    style: RpgCraftStyle.mossyStone,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    child: Text('IRON MOSS GOLEM — 90 HP',
                        style: PixelFonts.label(color: Colors.white)),
                  ),
                  const SizedBox(height: 12),
                  RpgPriorityFrame(
                    header: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('PRIORITY QUEST',
                            style: PixelFonts.title(
                                size: 15,
                                color: RpgCraftPalette.midnightGuild.woodTextGold)),
                        RpgJeweledBadge.main(RpgCraftPalette.midnightGuild),
                      ],
                    ),
                    body: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Launch ProgRPG Showcase Build',
                            style: PixelFonts.body(
                                size: 18, color: Colors.white)),
                        const SizedBox(height: 8),
                        RpgCraftFrame(
                          style: RpgCraftStyle.woodInset,
                          padding: const EdgeInsets.all(10),
                          child: Text('Next action: Record Demo Realm walkthrough',
                              style: PixelFonts.body(
                                  size: 14,
                                  color: RpgCraftPalette.midnightGuild.woodTextGold)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const RpgSectionHeader(title: 'QUESTS'),
                  const RpgSectionHeader(
                      title: 'DAILY QUESTS', woodBanner: true),
                  const SizedBox(height: 8),
                  RpgCraftFrame(
                    style: RpgCraftStyle.indigoRope,
                    withVines: true,
                    padding: const EdgeInsets.all(16),
                    child: Text('Daily Quest with Vines',
                        style: PixelFonts.body(color: Colors.white)),
                  ),
                  const SizedBox(height: 10),
                  const RpgSectionHeader(
                      title: 'MAJOR QUEST', woodBanner: true, crowned: true),
                  const SizedBox(height: 6),
                  RpgCraftFrame(
                    style: RpgCraftStyle.royalScroll,
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    child: Text('Royal Scroll Major Quest',
                        style: PixelFonts.body(color: Colors.white)),
                  ),
                  const SizedBox(height: 10),
                  RpgCraftFrame(
                    style: RpgCraftStyle.bountyParchment,
                    padding: const EdgeInsets.all(16),
                    child: Text('Stitched Bounty Parchment Side Quest',
                        style: PixelFonts.body(color: Colors.white)),
                  ),
                  const SizedBox(height: 10),
                  RpgCraftFrame(
                    style: RpgCraftStyle.ambushCrimson,
                    padding: const EdgeInsets.all(14),
                    child: Text('AMBUSH!! Crimson Velvet Dialog',
                        textAlign: TextAlign.center,
                        style: PixelFonts.body(color: Colors.white)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: RpgCraftButton(
                          label: 'DODGE',
                          style: RpgButtonStyle.chiseledStone,
                          onPressed: () {},
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RpgCraftButton(
                          label: 'STRIKE BACK',
                          style: RpgButtonStyle.emerald3D,
                          onPressed: () {},
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  RpgBottomDock(
                    currentIndex: 0,
                    onTap: (_) {},
                    items: const [
                      RpgDockItem(index: 1, icon: 'timer', label: 'TIMER'),
                      RpgDockItem(index: 3, icon: 'stats', label: 'STATS'),
                      RpgDockItem(index: 0, icon: 'home', label: 'HOME'),
                      RpgDockItem(
                          index: 2, icon: 'calendar', label: 'CALENDAR'),
                      RpgDockItem(index: 4, icon: 'gear', label: 'MENU'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _capture(tester, key, 'kit_showcase');
  });

  testWidgets('Phase 2 Visual Gate: Home & Boss Ambush screenshots',
      (tester) async {
    tester.view.physicalSize = const Size(412, 892);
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
      await db.equipItem('midnight_rpg', theme: true);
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

    // Show the reminder banner just like the Home reference
    NotificationService().reminderWarning.value = 'Check phone reminder permission';
    addTearDown(() async {
      NotificationService().reminderWarning.value = null;
      timer.dispose();
      tasks.dispose();
      goals.dispose();
      dash.dispose();
      gam.dispose();
      auth.dispose();
      await (await db.database).close();
    });

    Widget wrap(Widget child, GlobalKey key, {String themeId = 'midnight_rpg'}) =>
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
              home: child,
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

    // 1. Home Screen (Midnight Guild) + Scrolled Daily & Major/Side Quests
    final homeKey = GlobalKey();
    await tester.pumpWidget(wrap(const DashboardScreen(), homeKey));
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, homeKey, 'home_midnight');

    // 1b. Scrolled to DAILY QUESTS section
    final homeScroll = find.byType(Scrollable).first;
    await tester.drag(homeScroll, const Offset(0, -680));
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, homeKey, 'quests_daily_midnight');

    // 1c. Scrolled to MAIN QUESTS (Royal Scroll) & SIDE QUESTS (Bounty Parchment)
    await tester.drag(homeScroll, const Offset(0, -650));
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, homeKey, 'quests_major_side_midnight');

    // 2. Boss Ambush overlaid on Home Screen (Midnight Guild)
    final ambushKey = GlobalKey();
    await tester.pumpWidget(
      wrap(
        Stack(
          children: [
            const DashboardScreen(),
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.48),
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
            ),
          ],
        ),
        ambushKey,
      ),
    );
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, ambushKey, 'boss_ambush_midnight');

    // 3. Stats Screen (Midnight Guild)
    final statsKey = GlobalKey();
    await tester.pumpWidget(wrap(const StatsScreen(), statsKey));
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, statsKey, 'stats_midnight');

    // 4. Timer Screen (Midnight Guild — Carved Wood + Parchment Boss Taunt)
    final timerKey = GlobalKey();
    await tester.pumpWidget(
      wrap(const TimerScreen(embedded: true), timerKey),
    );
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, timerKey, 'timer_midnight');

    // 5. Calendar Screen (Midnight Guild — Living Magic Day Tiles!)
    // Seed a completed + an overdue + upcoming quests in current month so all
    // 4 magic tile states (normal, golden due, cyan runic done, crimson overdue) show!
    await tester.runAsync(() async {
      final now = db.clock();
      final goalId = (await db.getGoals()).first.id;
      await db.createTask(Task(
        id: 0,
        userId: db.currentUserId!,
        goalId: goalId,
        title: 'Overdue Boss Deadline',
        questType: QuestType.main,
        priority: TaskPriority.high,
        status: TaskStatus.pending,
        dueDate: DateTime(
            now.year, now.month, now.day > 3 ? now.day - 2 : 1, 18),
      ));
      final doneTask = await db.createTask(Task(
        id: 0,
        userId: db.currentUserId!,
        goalId: goalId,
        title: 'Cleared Magic Quest',
        questType: QuestType.side,
        priority: TaskPriority.medium,
        status: TaskStatus.pending,
        dueDate: DateTime(
            now.year, now.month, now.day > 5 ? now.day - 4 : 2, 12),
      ));
      await db.completeTask(doneTask.id);
      await db.createTask(Task(
        id: 0,
        userId: db.currentUserId!,
        goalId: goalId,
        title: 'Upcoming Golden Quest',
        questType: QuestType.main,
        priority: TaskPriority.medium,
        status: TaskStatus.pending,
        dueDate: DateTime(
            now.year, now.month, now.day < 25 ? now.day + 3 : 28, 18),
      ));
    });
    final calKey = GlobalKey();
    await tester.pumpWidget(wrap(const QuestCalendarScreen(), calKey));
    await settle();
    // Toggle Show completed on so the glowing cyan runic circles are visible too!
    await tester.tap(find.text('Show completed'));
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, calKey, 'calendar_midnight');

    // 6. Menu Screen (Midnight Guild — Carved Wood Plaque + Ornamental Dividers)
    final menuKey = GlobalKey();
    await tester.pumpWidget(wrap(const MenuScreen(), menuKey));
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, menuKey, 'menu_midnight');

    // 7. Home Screen (Parchment Light)
    final lightKey = GlobalKey();
    await tester.pumpWidget(
      wrap(const DashboardScreen(), lightKey, themeId: 'parchment_guild'),
    );
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, lightKey, 'home_parchment');

    // 8. Home Screen (Forest Shrine)
    final forestKey = GlobalKey();
    await tester.pumpWidget(
      wrap(const DashboardScreen(), forestKey, themeId: 'forest_shrine'),
    );
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, forestKey, 'home_forest');

    // 9. Home Screen (Ember Forge)
    final emberKey = GlobalKey();
    await tester.pumpWidget(
      wrap(const DashboardScreen(), emberKey, themeId: 'ember_forge'),
    );
    await settle();
    expect(tester.takeException(), isNull);
    await _capture(tester, emberKey, 'home_ember');

    // 6. All 6 Button Styles x All 4 Realms Harmony Matrix!
    tester.view.physicalSize = const Size(440, 1080);
    final btnKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: btnKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            backgroundColor: const Color(0xFF0E0D16),
            body: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final entry in const [
                    ('midnight_rpg', 'MIDNIGHT GUILD'),
                    ('parchment_guild', 'PARCHMENT LIGHT'),
                    ('forest_shrine', 'FOREST SHRINE'),
                    ('ember_forge', 'EMBER FORGE'),
                  ]) ...[
                    Theme(
                      data: PixelTheme.themeFor(entry.$1),
                      child: Builder(
                        builder: (ctx) {
                          final pal = ctx.craft;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: pal.cardIndigo,
                              border: Border.all(color: pal.goldMid, width: 2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  entry.$2,
                                  style: PixelFonts.label(
                                    size: 13,
                                    color: pal.isLight
                                        ? pal.woodTextPrimary
                                        : pal.goldGlow,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: RpgCraftButton(
                                        label: 'Primary CTA',
                                        style: RpgButtonStyle.emerald3D,
                                        compact: true,
                                        fontSize: 13,
                                        onPressed: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: RpgCraftButton(
                                        label: 'Carved Oak',
                                        style: RpgButtonStyle.carvedOak,
                                        compact: true,
                                        fontSize: 13,
                                        onPressed: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: RpgCraftButton(
                                        label: 'Active',
                                        style: RpgButtonStyle.goldActive,
                                        compact: true,
                                        fontSize: 13,
                                        onPressed: () {},
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Expanded(
                                      child: RpgCraftButton(
                                        label: 'Stone',
                                        style: RpgButtonStyle.chiseledStone,
                                        compact: true,
                                        fontSize: 13,
                                        onPressed: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: RpgCraftButton(
                                        label: 'Chip',
                                        style: RpgButtonStyle.indigoChip,
                                        compact: true,
                                        fontSize: 13,
                                        onPressed: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: RpgCraftButton(
                                        label: 'Inactive',
                                        style: RpgButtonStyle.woodInactive,
                                        compact: true,
                                        fontSize: 13,
                                        onPressed: () {},
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _capture(tester, btnKey, 'buttons_4realms');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
