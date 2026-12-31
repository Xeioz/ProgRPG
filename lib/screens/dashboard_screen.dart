import 'dart:async';
import '../services/app_sounds.dart';

import 'package:flutter/material.dart';

import '../providers/task_provider.dart';
import '../providers/timer_provider.dart';
import '../providers/gamification_provider.dart';

import 'package:provider/provider.dart';

import '../models/realm_theme.dart';
import '../models/task.dart';
import '../providers/dashboard_provider.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../theme/pixel_theme.dart';
import '../widgets/boss_ambush_dialog.dart';
import '../widgets/pip_overlay.dart';
import '../widgets/pixel/rpg_frame.dart';
import 'quests_home_screen.dart';
import 'quest_calendar_screen.dart';
import 'timer_screen.dart';
import 'stats_screen.dart';
import 'menu_screen.dart';
import 'quest_board_screen.dart';
import '../widgets/tutorial/guided_tour_host.dart';
import 'tasks/quest_progress_screen.dart';

// ──────────────────────────────────────────────────────────────────────────────
// ROOT SHELL — five destinations; Home is the central navigation item.
// ──────────────────────────────────────────────────────────────────────────────
class DashboardScreen extends StatefulWidget {
  final bool offerTutorial;
  const DashboardScreen({super.key, this.offerTutorial = false});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final _guide = GlobalKey<GuidedTourHostState>();
  final Map<String, GlobalKey> _guideTargets = {
    for (final id in ['player', 'create', 'timer', 'stats', 'calendar', 'menu'])
      id: GlobalKey()
  };
  int _statsRevision = 0;
  int _currentIndex = 0;
  int _previousIndex = 0;
  int _tabDirection = 1;
  final Set<int> _visited = {0};
  bool _navigating = false;
  late final AnimationController _tabTransition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 165),
    value: 1.0,
  );
  int? _pendingRefreshTab;
  Timer? _refreshTimer;
  Timer? _midnightTimer;
  bool _refreshing = false;
  static bool _ambushShownThisLaunch = false;
  String _day = localDay(DateTime.now());

  static const _navOrder = [1, 3, 0, 2, 4];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabTransition.addStatusListener(_onTabTransitionStatus);
    NotificationService().questTap.addListener(_notificationTap);
    _scheduleMidnight();
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _refresh();
      _scheduleMidnight();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final timer = context.read<TimerProvider>();
      await timer.ready;
      if (!mounted) return;
      if (timer.session?.isActive == true) {
        setState(() {
          _currentIndex = 1;
          _visited.add(1);
        });
      }
      await timer.setFocusPageVisible(_currentIndex == 1);
      if (!mounted) return;
      _refresh();
      _scheduleMidnight();
      _reconcile();
      await _notificationTap();
      if (mounted && widget.offerTutorial) {
        await _guide.currentState?.offerIfEligible();
      }
      if (mounted &&
          !WidgetsBinding.instance.runtimeType.toString().contains('Test')) {
        unawaited(_maybeShowBossAmbush());
      }
    });
  }

  Future<void> _maybeShowBossAmbush() async {
    if (_ambushShownThisLaunch ||
        !mounted ||
        _currentIndex == 1 ||
        _guide.currentState?.isOpen == true) {
      return;
    }
    try {
      final db = context.read<DatabaseService>();
      final now = db.clock();
      final tasks = await db.getTasks(status: 'pending');
      if (!mounted) return;
      final pendingMains = tasks
          .where((t) =>
              t.questType == QuestType.main && t.status == TaskStatus.pending)
          .toList();
      if (pendingMains.isEmpty) return;

      // Prioritize overdue / soonest deadline Main Quests first!
      pendingMains.sort((a, b) {
        if (a.dueDate != null && b.dueDate != null) {
          return a.dueDate!.compareTo(b.dueDate!);
        }
        if (a.dueDate != null) return -1;
        if (b.dueDate != null) return 1;
        return a.id.compareTo(b.id);
      });
      final target = pendingMains.first;
      final overdue = target.dueDate != null && target.dueDate!.isBefore(now);
      final bossStatus = await db.weeklyBossStatus();
      if (!mounted || bossStatus.defeated || _guide.currentState?.isOpen == true) {
        return;
      }
      _ambushShownThisLaunch = true;
      await Future<void>.delayed(const Duration(milliseconds: 520));
      if (!mounted) return;
      final action = await BossAmbushDialog.show(
        context,
        boss: bossStatus.boss,
        mainQuest: target,
        unfinishedCount: pendingMains.length,
        overdue: overdue,
      );
      if (!mounted || action != BossAmbushAction.counter) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => QuestProgressScreen(task: target)),
      );
      if (mounted) await _refresh();
    } catch (_) {
      // Ambush popup is purely additive; never block dashboard startup.
    }
  }

  bool _openingNotification = false;
  Future<void> _notificationTap() async {
    final service = NotificationService();
    if (!mounted || _openingNotification || service.questTap.value == null) {
      return;
    }
    _guide.currentState?.suspend();
    final data = service.questTap.value!;
    service.questTap.value = null;
    _openingNotification = true;
    try {
      final db = context.read<DatabaseService>();
      final task = data['userId'] == db.currentUserId
          ? await db.getTask(data['taskId'] as int)
          : null;
      if (!mounted) return;
      if (task == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('This quest is no longer available.')));
        return;
      }
      final timer = context.read<TimerProvider>();
      await timer.ready;
      if (!mounted) return;
      if (timer.session?.isRunning == true && !await timer.command('pause')) {
        throw StateError('Could not pause the current timer.');
      }
      if (!mounted) return;
      await Navigator.push(context,
          MaterialPageRoute(builder: (_) => QuestProgressScreen(task: task)));
      if (mounted) await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Could not open the reminder. Open the quest from Quests.')));
      }
    } finally {
      _openingNotification = false;
      if (mounted && service.questTap.value != null) _notificationTap();
    }
  }

  void _scheduleMidnight() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    _midnightTimer = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        _refresh();
        _scheduleMidnight();
      },
    );
  }

  Future<void> _refresh() async {
    if (!mounted || _refreshing) return;
    _refreshing = true;
    try {
      final db = context.read<DatabaseService>();
      final dash = context.read<DashboardProvider>();
      final tasks = context.read<TaskProvider>();
      final gam = context.read<GamificationProvider>();
      await db.reconcileDailyQuests();
      if (!mounted) return;
      await dash.fetchDashboard(quietly: true);
      if (_day != localDay(DateTime.now())) {
        _day = localDay(DateTime.now());
        await tasks.refreshCurrentTasks();
        await gam.reload();
      }
    } catch (_) {
      // A transient database failure is retried on the next refresh/resume.
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _reconcile() async {
    try {
      final tasks = await context.read<DatabaseService>().getTasks();
      await NotificationService().reconcile(tasks);
    } catch (_) {
      /* Reminders must not block the dashboard. */
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
      _scheduleMidnight();
      _reconcile();
    }
  }

  @override
  void dispose() {
    NotificationService().questTap.removeListener(_notificationTap);
    _tabTransition.removeStatusListener(_onTabTransitionStatus);
    _tabTransition.dispose();
    _refreshTimer?.cancel();
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onTabTransitionStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    final tab = _pendingRefreshTab;
    _pendingRefreshTab = null;
    if (tab == 0 && _currentIndex == 0) {
      context.read<DashboardProvider>().fetchDashboard(quietly: true);
    } else if (tab == 3 && _currentIndex == 3) {
      setState(() => _statsRevision++);
    }
  }

  Future<void> _navigate(int index) async {
    if (_navigating || index == _currentIndex) return;
    setState(() => _navigating = true);
    try {
      final timer = context.read<TimerProvider>();
      if (_currentIndex == 1 &&
          index != 1 &&
          timer.session?.isRunning == true) {
        if (!await timer.command('pause')) return;
      }
      if (!await timer.setFocusPageVisible(index == 1)) {
        await timer.setFocusPageVisible(_currentIndex == 1);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Could not pause Focus. Please retry.')));
        }
        return;
      }
      if (!mounted) return;
      final oldPos = _navOrder.indexOf(_currentIndex);
      final newPos = _navOrder.indexOf(index);
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      setState(() {
        _previousIndex = _currentIndex;
        _tabDirection = newPos >= oldPos ? 1 : -1;
        _currentIndex = index;
        _visited.add(index);
        if (reduceMotion && index == 3) _statsRevision++;
      });
      if (reduceMotion) {
        _tabTransition.value = 1.0;
        if (index == 0) {
          context.read<DashboardProvider>().fetchDashboard(quietly: true);
        }
      } else {
        // Defer background SQLite refresh until the 165ms slide finishes so
        // the incoming tab never stutters or jumps mid-transition.
        _pendingRefreshTab = (index == 0 || index == 3) ? index : null;
        _tabTransition.forward(from: 0.0);
      }
    } finally {
      if (mounted) {
        setState(() {
          _navigating = false;
        });
      }
    }
  }

  Widget _page(int index, Widget child) {
    final isCurrent = _currentIndex == index;
    final isExiting =
        _previousIndex == index && _previousIndex != _currentIndex;
    final bounded = RepaintBoundary(
      child: TickerMode(enabled: isCurrent, child: child),
    );
    return AnimatedBuilder(
      animation: _tabTransition,
      child: bounded,
      builder: (context, content) {
        final transitioning = _tabTransition.isAnimating;
        final visible = isCurrent || (isExiting && transitioning);
        final raw = _tabTransition.value;
        final t = Curves.easeOutCubic.transform(raw);
        // Outgoing tab fades out swiftly in the first 40% while incoming tab
        // glides cleanly 14px into place — zero overlapping double-image smear.
        final dx = !transitioning
            ? 0.0
            : isCurrent
                ? (1 - t) * 14.0 * _tabDirection
                : -t * 8.0 * _tabDirection;
        final opacity = !transitioning
            ? 1.0
            : isCurrent
                ? ((raw - 0.12) / 0.88).clamp(0.0, 1.0)
                : (1.0 - raw / 0.42).clamp(0.0, 1.0);
        // Keep identical widget tree shape across offstage/transition/idle so
        // tab State (CalendarScreen, StatsScreen, TimerScreen) is never remounted.
        return Offstage(
          offstage: !visible,
          child: IgnorePointer(
            ignoring: !isCurrent,
            child: Transform.translate(
              offset: Offset(dx, 0),
              child: FadeTransition(
                opacity: AlwaysStoppedAnimation<double>(opacity),
                child: content,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final running = context
        .select<TimerProvider, bool>((p) => p.session?.isRunning == true);
    final active =
        context.select<TimerProvider, bool>((p) => p.session?.isActive == true);
    final timerOnly = _currentIndex == 1 &&
        (running ||
            (active &&
                MediaQuery.orientationOf(context) == Orientation.landscape));
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          if (_guide.currentState?.isOpen == true) return;
          if (timerOnly && running) {
            context.read<TimerProvider>().command('pause');
          } else {
            _navigate(0);
          }
        }
      },
      child: GuidedTourHost(
        key: _guide,
        targets: _guideTargets,
        onPage: _navigate,
        currentPage: () => _currentIndex,
        onCreate: () async {
          if (!mounted) return;
          await Navigator.push(context,
              MaterialPageRoute(builder: (_) => const QuestBoardScreen()));
          if (mounted) await _refresh();
        },
        child: Scaffold(
          extendBody: true,
          backgroundColor: context.realm.bgCanvas,
          body: Stack(
            children: [
              _page(
                  0,
                  QuestsHomeScreen(
                      guidePlayerKey: _guideTargets['player'],
                      guideCreateKey: _guideTargets['create'],
                      onOpenBossBattle: () => _navigate(1))),
              if (_visited.contains(1))
                _page(
                    1,
                    TimerScreen(
                        embedded: true,
                        visible: _currentIndex == 1 && !_navigating,
                        onNavigate: _navigate)),
              if (_visited.contains(2))
                _page(
                    2,
                    QuestCalendarScreen(
                        active: _currentIndex == 2 && !_navigating)),
              if (_visited.contains(3))
                _page(
                    3,
                    StatsScreen(
                        active: _currentIndex == 3 && !_navigating,
                        revision: _statsRevision)),
              if (_visited.contains(4))
                _page(
                    4,
                    MenuScreen(
                        onReplayTutorial: () async =>
                            _guide.currentState?.replay())),
              // Theme-aligned accent sweep bar during tab entry/exit transitions
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _tabTransition,
                    builder: (context, _) {
                      if (!_tabTransition.isAnimating) {
                        return const SizedBox.shrink();
                      }
                      final p = _tabTransition.value;
                      return Align(
                        alignment: _tabDirection > 0
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: FractionallySizedBox(
                          widthFactor: p.clamp(0.0, 1.0),
                          child: Container(
                            height: 2.5,
                            color: context.realm.accent
                                .withValues(alpha: (1 - p) * 0.9),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // Floating cross-tab Pip Companion (zero card space wasted!)
              PipFloatingOverlay(
                currentTab: _currentIndex,
                hidden: timerOnly || MediaQuery.viewInsetsOf(context).bottom > 0,
              ),
            ],
          ),
          bottomNavigationBar:
              timerOnly || MediaQuery.viewInsetsOf(context).bottom > 0
                  ? null
                  : SafeArea(
                      top: false,
                      minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      child: PixelNavBar(
                        currentIndex: _currentIndex,
                        guideKeys: {
                          1: _guideTargets['timer']!,
                          3: _guideTargets['stats']!,
                          2: _guideTargets['calendar']!,
                          4: _guideTargets['menu']!
                        },
                        onTap: _navigate,
                      ),
                    ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL NAV BAR
// ──────────────────────────────────────────────────────────────────────────────
class PixelNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Map<int, GlobalKey>? guideKeys;

  const PixelNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.guideKeys,
  });

  static const _items = [
    _NavItem(index: 1, icon: 'timer', label: 'TIMER'),
    _NavItem(index: 3, icon: 'stats', label: 'STATS'),
    _NavItem(index: 0, icon: 'home', label: 'HOME'),
    _NavItem(index: 2, icon: 'calendar', label: 'CALENDAR'),
    _NavItem(index: 4, icon: 'gear', label: 'MENU'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Center(
        heightFactor: 1,
        child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: wide ? 440 : 340),
            child: RpgFrame(
                style: RpgFrameStyle.woodNavBar,
                ornate: true,
                trim: palette.border,
                gemColor: palette.accent,
                bottomRailColor: palette.positive,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  if (large) ...[
                    Text(
                        _items
                            .firstWhere((item) => item.index == currentIndex)
                            .label,
                        style: PixelFonts.label(color: const Color(0xFFFFD86B)),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 8)
                  ],
                  Row(
                      children: List.generate(_items.length, (i) {
                    final active = _items[i].index == currentIndex;
                    return Expanded(
                        child: KeyedSubtree(
                            key: guideKeys?[_items[i].index],
                            child: Semantics(
                                button: true,
                                selected: active,
                                label: _items[i].label,
                                child: Tooltip(
                                    message: _items[i].label,
                                    child: Container(
                                        decoration: active
                                            ? BoxDecoration(
                                                color: const Color(0x33FFC94A),
                                                border: Border.all(
                                                  color:
                                                      const Color(0xFFFFCA4B),
                                                  width: 2,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                                boxShadow: const [
                                                  BoxShadow(
                                                    color: Color(0x55FFBE33),
                                                    blurRadius: 8,
                                                    spreadRadius: 0.5,
                                                  ),
                                                ],
                                              )
                                            : null,
                                        child: Material(
                                            color: Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(5),
                                            child: InkWell(
                                                key: ValueKey(
                                                    'nav-${_items[i].label.toLowerCase()}'),
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                                onTap: () {
                                                  AppSounds.click();
                                                  onTap(_items[i].index);
                                                },
                                                child: ConstrainedBox(
                                                    constraints:
                                                        const BoxConstraints(
                                                            minHeight: 48,
                                                            minWidth: 48),
                                                    child: Padding(
                                                        padding: const EdgeInsets
                                                            .symmetric(
                                                            vertical: 4),
                                                        child: Column(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            mainAxisAlignment:
                                                                MainAxisAlignment
                                                                    .center,
                                                            children: [
                                                              ExcludeSemantics(
                                                                  child: RpgIcon(
                                                                      _items[i]
                                                                          .icon,
                                                                      size: i ==
                                                                              2
                                                                          ? 28
                                                                          : 22,
                                                                      color: active
                                                                          ? null
                                                                          : const Color(
                                                                              0xFFC4B8AA))),
                                                              if (!large) ...[
                                                                const SizedBox(
                                                                    height: 4),
                                                                ExcludeSemantics(
                                                                    child: FittedBox(
                                                                        fit: BoxFit
                                                                            .scaleDown,
                                                                        child: Text(
                                                                            _items[i].label[0] +
                                                                                _items[i]
                                                                                    .label
                                                                                    .substring(1)
                                                                                    .toLowerCase(),
                                                                            textAlign: TextAlign.center,
                                                                            style: TextStyle(
                                                                                fontFamily: 'Monocraft',
                                                                                fontSize: 12,
                                                                                height: 1.2,
                                                                                color: active ? const Color(0xFFFFD86B) : const Color(0xFFD0C4B4)))))
                                                              ],
                                                            ]))))))))));
                  })),
                ]))));
  }
}

class _NavItem {
  final String icon;
  final String label;
  final int index;
  const _NavItem(
      {required this.index, required this.icon, required this.label});
}
