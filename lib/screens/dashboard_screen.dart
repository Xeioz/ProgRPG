import 'dart:async';

import 'package:flutter/material.dart';

import '../providers/task_provider.dart';
import '../providers/timer_provider.dart';
import '../providers/gamification_provider.dart';

import 'package:provider/provider.dart';

import '../providers/dashboard_provider.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../theme/pixel_theme.dart';
import 'quests_home_screen.dart';
import 'quest_board_screen.dart';
import 'timer_screen.dart';
import 'stats_screen.dart';
import 'menu_screen.dart';

// ──────────────────────────────────────────────────────────────────────────────
// ROOT SHELL — four destinations and a central Create action
// ──────────────────────────────────────────────────────────────────────────────
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  final Set<int> _visited = {0};
  bool _navigating = false;
  Timer? _refreshTimer;
  Timer? _midnightTimer;
  bool _refreshing = false;
  String _day = localDay(DateTime.now());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnight();
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _refresh();
      _scheduleMidnight();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TimerProvider>().setFocusPageVisible(false);
      _refresh();
      _scheduleMidnight();
      _reconcile();
    });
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
    _refreshTimer?.cancel();
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _navigate(int index) async {
    if (_navigating || index == _currentIndex) return;
    setState(() => _navigating = true);
    try {
      final timer = context.read<TimerProvider>();
      if (!await timer.setFocusPageVisible(index == 1)) {
        await timer.setFocusPageVisible(_currentIndex == 1);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Could not pause Focus. Please retry.')));
        }
        return;
      }
      if (!mounted) return;
      if (index == 2) {
        await Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const QuestBoardScreen()));
        if (!mounted) return;
        await timer.setFocusPageVisible(_currentIndex == 1);
        if (!mounted) return;
        await context.read<DashboardProvider>().fetchDashboard(quietly: true);
      } else {
        setState(() {
          _currentIndex = index;
          _visited.add(index);
        });
        if (index == 0) {
          context.read<DashboardProvider>().fetchDashboard(quietly: true);
        }
      }
    } finally {
      if (mounted) setState(() => _navigating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _navigate(0);
      },
      child: Scaffold(
        backgroundColor: PixelColors.bgCanvas,
        body: IndexedStack(
          index: _currentIndex,
          children: [
            const QuestsHomeScreen(),
            if (_visited.contains(1))
              const TimerScreen(embedded: true)
            else
              const SizedBox.shrink(),
            const SizedBox.shrink(),
            if (_visited.contains(3))
              StatsScreen(active: _currentIndex == 3 && !_navigating)
            else
              const SizedBox.shrink(),
            if (_visited.contains(4))
              const MenuScreen()
            else
              const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: PixelNavBar(
                  currentIndex: _currentIndex,
                  onTap: _navigate,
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

  const PixelNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = [
    _NavItem(icon: Icons.auto_awesome, label: 'QUESTS'),
    _NavItem(icon: Icons.timer_outlined, label: 'TIMER'),
    _NavItem(icon: Icons.add, label: 'CREATE'),
    _NavItem(icon: Icons.bar_chart_rounded, label: 'STATS'),
    _NavItem(icon: Icons.settings_outlined, label: 'MENU'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: PixelColors.navBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PixelColors.bevelGold, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          final active = i == currentIndex;
          return Expanded(
            child: Semantics(
              button: true,
              selected: active,
              label: i == 2 ? 'Create quest' : _items[i].label,
              child: Tooltip(
                message: i == 2 ? 'Create quest' : _items[i].label,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: ValueKey('nav-${_items[i].label.toLowerCase()}'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: active
                            ? PixelColors.bevelGold.withValues(alpha: 0.15)
                            : Colors.transparent,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.all(i == 2 ? 5 : 2),
                            decoration: i == 2
                                ? BoxDecoration(
                                    color: PixelColors.gold,
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: PixelColors.bevelDark,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  )
                                : null,
                            child: Icon(
                              _items[i].icon,
                              size: i == 2 ? 25 : 23,
                              color: i == 2
                                  ? PixelColors.bgCanvas
                                  : active
                                      ? PixelColors.gold
                                      : PixelColors.navInactive,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _items[i].label,
                                style: PixelFonts.label(
                                  size: 6,
                                  color: active
                                      ? PixelColors.navActive
                                      : PixelColors.navInactive,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}
