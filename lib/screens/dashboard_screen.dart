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
import 'shop_screen.dart';
import 'menu_screen.dart';

// ──────────────────────────────────────────────────────────────────────────────
// ROOT SHELL — 4-Tab Retro Navigation
// ──────────────────────────────────────────────────────────────────────────────
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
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
      context.read<TimerProvider>(); // Restore timers after the local profile is ready.
      _refresh();
      _scheduleMidnight();
      _reconcile();
    });
  }

  void _scheduleMidnight() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    _midnightTimer =
        Timer(DateTime(now.year, now.month, now.day + 1).difference(now), () {
      _refresh();
      _scheduleMidnight();
    });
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
    } catch (_) {/* Reminders must not block the dashboard. */}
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

  static const _tabs = [
    QuestsHomeScreen(),
    QuestBoardScreen(),
    ShopScreen(),
    MenuScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PixelColors.bgCanvas,
      body: IndexedStack(index: _currentIndex, children: _tabs),
      bottomNavigationBar: _PixelNavBar(
        currentIndex: _currentIndex,
        onTap: (i) {
          setState(() => _currentIndex = i);
          if (i == 0) context.read<DashboardProvider>().fetchDashboard();
        },
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL NAV BAR
// ──────────────────────────────────────────────────────────────────────────────
class _PixelNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _PixelNavBar({required this.currentIndex, required this.onTap});

  static const _items = [
    _NavItem(icon: '⚔', label: 'QUESTS'),
    _NavItem(icon: '📜', label: 'BOARD'),
    _NavItem(icon: '🛒', label: 'SHOP'),
    _NavItem(icon: '⚙', label: 'MENU'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      decoration: const BoxDecoration(
        color: PixelColors.navBg,
        border: Border(top: BorderSide(color: PixelColors.bevelGold, width: 2)),
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          final active = i == currentIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onTap(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: active
                      ? PixelColors.bevelGold.withValues(alpha: 0.15)
                      : Colors.transparent,
                  border: active
                      ? const Border(
                          top: BorderSide(
                              color: PixelColors.navActive, width: 3))
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_items[i].icon,
                        style: TextStyle(
                          fontSize: active ? 22 : 18,
                        )),
                    const SizedBox(height: 3),
                    Text(
                      _items[i].label,
                      style: PixelFonts.label(
                        size: 6,
                        color: active
                            ? PixelColors.navActive
                            : PixelColors.navInactive,
                      ),
                    ),
                  ],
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
  final String icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}
