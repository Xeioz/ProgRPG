import 'dart:async';
import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pip_overlay.dart';
import '../widgets/priority_quest_card.dart';
import '../widgets/weekly_boss_card.dart';
import '../models/realm_theme.dart';
import '../services/notification_service.dart';
import '../widgets/level_celebration.dart';
import '../widgets/quest_details_panel.dart';
import 'tasks/quest_progress_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/task_provider.dart';
import '../providers/gamification_provider.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/pixel/rpg_frame.dart';
import 'auth/profile_setup_screen.dart';
import 'reminder_inbox_screen.dart';
import '../models/task.dart';
import 'quest_board_screen.dart';
import '../widgets/dashboard_quest_card.dart';
import '../widgets/player_avatar.dart';
import 'rewards_screen.dart';
import 'tasks/task_form_screen.dart';
import '../models/progression_policy.dart';

// ──────────────────────────────────────────────────────────────────────────────
// QUESTS HOME SCREEN — Tab 1
// Player Header Card + Daily / Main / Side Quests
// ──────────────────────────────────────────────────────────────────────────────
class QuestsHomeScreen extends StatefulWidget {
  final GlobalKey? guidePlayerKey, guideCreateKey;
  final VoidCallback? onOpenBossBattle;
  const QuestsHomeScreen({
    super.key,
    this.guidePlayerKey,
    this.guideCreateKey,
    this.onOpenBossBattle,
  });

  @override
  State<QuestsHomeScreen> createState() => _QuestsHomeScreenState();
}

class _QuestsHomeScreenState extends State<QuestsHomeScreen> {
  int? _expandedMain, _expandedDaily;
  bool _playerExpanded = false;
  bool _creating = false;
  String? _upgradeFlash;
  Timer? _upgradeFlashTimer;
  final Set<int> _saving = {};
  final Set<String> _celebrating = {};
  bool _completedTodayExpanded = false;
  final Set<QuestType> _completedGroups = {};
  String _occurrence(Task task) => '${task.id}:${task.occurrenceDay}';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncGamification();
    });
  }

  @override
  void dispose() {
    _upgradeFlashTimer?.cancel();
    super.dispose();
  }

  void _syncGamification() {
    final dash = context.read<DashboardProvider>();
    final gam = context.read<GamificationProvider>();
    final total = dash.pendingTasksCount + dash.completedTasksCount;
    gam.setDailyTaskCount(total, dash.completedTasksCount);
  }

  Future<void> _openProgress(Task task) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => QuestProgressScreen(task: task)));
    if (!mounted) return;
    await context.read<DashboardProvider>().fetchDashboard(quietly: true);
    if (mounted) _syncGamification();
  }

  Future<void> _toggleTask(Task task, bool completed) async {
    if (!_saving.add(task.id)) return;
    setState(() {
      if (task.status != TaskStatus.completed) {
        _celebrating.add(_occurrence(task));
      }
    });
    final tasks = context.read<TaskProvider>();
    final dash = context.read<DashboardProvider>();
    final saved = await tasks.toggleTaskStatus(task);
    if (!mounted) return;
    if (!saved) {
      _celebrating.remove(_occurrence(task));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tasks.errorMessage ?? 'Could not save this quest.',
            style: PixelFonts.body(size: 16),
          ),
        ),
      );
    } else if (completed) {
      final xpGain = questXp(task);
      final dmg = task.questType == QuestType.daily ? 35 : 80;
      notifyPipCelebration('Nice clear! +$xpGain XP · Boss -$dmg HP!');
      setState(() {
        _upgradeFlash = '+$xpGain XP · BOSS -$dmg HP';
      });
      _upgradeFlashTimer?.cancel();
      _upgradeFlashTimer = Timer(const Duration(milliseconds: 2400), () {
        if (mounted) setState(() => _upgradeFlash = null);
      });
    }
    await dash.fetchDashboard(quietly: true);
    if (!mounted) return;
    setState(() => _saving.remove(task.id));
    _syncGamification();
  }

  Future<void> _openBoard(QuestType type) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            QuestBoardScreen(initialType: type, manageInitially: true),
      ),
    );
    if (!mounted) return;
    await context.read<DashboardProvider>().fetchDashboard(quietly: true);
    if (mounted) _syncGamification();
  }

  Future<void> _createQuest() async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      await Navigator.push(
          context, MaterialPageRoute(builder: (_) => const QuestBoardScreen()));
      if (!mounted) return;
      await context.read<DashboardProvider>().fetchDashboard(quietly: true);
      if (mounted) _syncGamification();
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final auth = context.watch<AuthProvider>();
    final gam = context.watch<GamificationProvider>();
    final palette = context.realm;

    return LevelCelebrationHost(
        child: Scaffold(
      backgroundColor: palette.bgCanvas,
      appBar: PreferredSize(
          preferredSize: Size.fromHeight(_topBarHeight(context)),
          child: ColoredBox(
              color: palette.bgCanvas,
              child: SafeArea(
                  bottom: false,
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                      child: SizedBox(
                          height: _topBarHeight(context) - 8,
                          child: _buildTopBar(context, auth, gam)))))),
      body: SafeArea(
        bottom: false,
        child: dashboard.isLoading
            ? _buildPixelLoader()
            : RefreshIndicator(
                color: palette.accent,
                backgroundColor: palette.bgCard,
                onRefresh: () async {
                  await dashboard.fetchDashboard();
                  _syncGamification();
                },
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (_upgradeFlash != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                          child: _upgradeBanner(palette),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: KeyedSubtree(
                            key: widget.guidePlayerKey,
                            child: _buildPlayerCard(auth, gam, dashboard)),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                        child: WeeklyBossCard(
                          miniStrip: true,
                          onTapBattle: widget.onOpenBossBattle,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                        child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                            child: ValueListenableBuilder<String?>(
                                valueListenable:
                                    NotificationService().reminderWarning,
                                builder: (context, warning, _) => Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (warning != null)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: 12),
                                              child: RpgFrame(
                                                style: RpgFrameStyle.woodBanner,
                                                ornate: true,
                                                trim: palette.border,
                                                gemColor: palette.warning,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 18,
                                                  vertical: 12,
                                                ),
                                                child: InkWell(
                                                  onTap: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          const ReminderInboxScreen(),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      const PixelIcon(
                                                        Icons
                                                            .notifications_off_outlined,
                                                        size: 22,
                                                      ),
                                                      const SizedBox(width: 10),
                                                      Expanded(
                                                        child: Text(
                                                          'Phone reminders need attention',
                                                          style:
                                                              PixelFonts.label(
                                                            size: 14,
                                                            color: const Color(
                                                                0xFFFFD86B),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          const PriorityQuestCard(),
                                        ])))),
                    SliverToBoxAdapter(
                      child: _questsDivider(palette),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: _buildDailyQuestsSection(dashboard),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: _buildMainQuestsSection(context, dashboard),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(14, 0, 14,
                            110 + MediaQuery.paddingOf(context).bottom),
                        child: _buildSideQuestsSection(dashboard),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    ));
  }

  Widget _upgradeBanner(RealmPalette palette) => AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: _upgradeFlash == null ? 0 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: palette.bgCard,
            border: Border.all(color: PixelColors.emerald, width: 2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const PixelIcon(Icons.auto_awesome,
                  size: 18, color: PixelColors.emerald),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _upgradeFlash ?? '',
                  style: PixelFonts.label(
                      size: 14, color: PixelColors.emerald),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _questsDivider(RealmPalette palette) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Divider(
                color: palette.border.withValues(alpha: 0.45),
                thickness: 1,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'QUESTS',
                style: TextStyle(
                  fontFamily: 'Monocraft',
                  fontSize: 14,
                  color: palette.accent,
                  letterSpacing: 1.5,
                ),
              ),
            ),
            Expanded(
              child: Divider(
                color: palette.border.withValues(alpha: 0.45),
                thickness: 1,
              ),
            ),
          ],
        ),
      );

  // ── Top Status Bar ─────────────────────────────────────────────────────────
  double _topBarHeight(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 360 ||
              MediaQuery.textScalerOf(context).scale(11) > 15
          ? 116
          : 72;

  Widget _buildTopBar(
      BuildContext context, AuthProvider auth, GamificationProvider gam) {
    final actions = [
      IconButton(
          tooltip: 'Reminders',
          onPressed: () async {
            await Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ReminderInboxScreen()));
            if (context.mounted) {
              context.read<DashboardProvider>().fetchDashboard(quietly: true);
            }
          },
          icon: Badge(
              isLabelVisible:
                  context.watch<DashboardProvider>().unreadReminders > 0,
              label:
                  Text('${context.watch<DashboardProvider>().unreadReminders}'),
              child: const PixelIcon(Icons.notifications_outlined,
                  color: Color(0xFFFFD15C)))),
      KeyedSubtree(
          key: widget.guideCreateKey,
          child: IconButton(
              key: const ValueKey('home-create-shortcut'),
              tooltip: 'Create quest',
              onPressed: _creating ? null : _createQuest,
              icon: const RpgIcon('plus', size: 24))),
      IconButton(
          tooltip: 'Avatar rewards',
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const RewardsScreen())),
          icon: const RpgIcon('rewards', size: 26)),
      IconButton(
          tooltip: 'Edit profile',
          onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const ProfileSetupScreen(editing: true))),
          icon: const PixelIcon(Icons.person_outline,
              color: Color(0xFFFFE49E))),
    ];
    final palette = context.realm;
    final brand = Text('ProgRPG',
        key: const ValueKey('app-brand'),
        textAlign: TextAlign.center,
        style: PixelFonts.title(size: 11, color: const Color(0xFFFFD86B)));
    return RpgFrame(
        style: RpgFrameStyle.woodTopBar,
        ornate: true,
        trim: palette.border,
        gemColor: palette.secondary,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: _topBarHeight(context) > 72
            ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                brand,
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: actions)
              ])
            : Stack(alignment: Alignment.center, children: [
                Row(children: [
                  actions[0],
                  actions[1],
                  const Spacer(),
                  actions[2],
                  actions[3],
                ]),
                IgnorePointer(child: brand),
              ]));
  }

  // ── Player Header Card ─────────────────────────────────────────────────────
  Widget _buildPlayerCard(
      AuthProvider auth, GamificationProvider gam, DashboardProvider dash) {
    final palette = context.realm;
    final daily =
        dash.upcomingTasks.where((t) => t.questType == QuestType.daily);
    final total = daily.length;
    final done = daily.where((t) => t.status == TaskStatus.completed).length;
    return RpgFrame(
        ornate: true,
        trim: palette.border,
        padding: const EdgeInsets.all(16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            PlayerAvatar(id: gam.equippedAvatar, size: 56),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text((auth.user?['name'] ?? 'Hero').toString().toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: PixelFonts.body(
                              size: 20, color: palette.textBright)
                          .copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                            'LVL ${gam.level} · ${ProgressionPolicy.title(gam.level)}',
                            style: PixelFonts.label(color: palette.accent)),
                        if (gam.streak > 0)
                          Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                  color: palette.bgCanvas,
                                  border: Border.all(
                                      color: palette.warning, width: 1),
                                  borderRadius: BorderRadius.circular(3)),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const RpgIcon('streak', size: 14),
                                    const SizedBox(width: 4),
                                    Text('${gam.streak}d',
                                        style: PixelFonts.label(
                                            size: 14, color: palette.warning)),
                                  ])),
                        if (gam.streakShields > 0)
                          Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                  color: palette.bgCanvas,
                                  border: Border.all(
                                      color: palette.secondary, width: 1),
                                  borderRadius: BorderRadius.circular(3)),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PixelIcon(Icons.shield_outlined,
                                        size: 14, color: palette.secondary),
                                    const SizedBox(width: 4),
                                    Text('${gam.streakShields}',
                                        style: PixelFonts.label(
                                            size: 14,
                                            color: palette.secondary)),
                                  ])),
                      ]),
                ])),
            IconButton(
                tooltip: 'Avatar rewards',
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const RewardsScreen())),
                icon: const RpgIcon('rewards', size: 28)),
          ]),
          const SizedBox(height: 14),
          _statusBar('TODAY', total == 0 ? 0 : done / total, '$done/$total',
              palette.danger),
          const SizedBox(height: 8),
          _statusBar('XP', gam.levelProgress, '${gam.xpInCurrentLevel}/500',
              palette.secondary),
          const SizedBox(height: 14),
          RpgFrame(
            style: RpgFrameStyle.woodButton,
            ornate: false,
            trim: palette.border,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: InkWell(
              onTap: () => setState(() => _playerExpanded = !_playerExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PixelIcon(
                      _playerExpanded ? Icons.expand_less : Icons.expand_more,
                      size: 18,
                      color: const Color(0xFFFFD86B),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _playerExpanded ? 'Hide player stats' : 'Player stats',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PixelFonts.label(
                          size: 14,
                          color: const Color(0xFFFFD86B),
                        ).copyWith(
                          shadows: const [
                            Shadow(
                              color: Color(0xFF231308),
                              offset: Offset(0, 1.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_playerExpanded)
            LayoutBuilder(builder: (context, constraints) {
              final columns = constraints.maxWidth < 300 ||
                      MediaQuery.textScalerOf(context).scale(14) > 18
                  ? 2
                  : 4;
              final stats = [
                ('STREAK', '${gam.streak}', 'streak'),
                ('DAILY DONE', '$done/$total', 'book'),
                ('TOTAL XP', '${gam.xp}', 'crystal'),
                ('AVATARS', '${gam.unlockedAvatars.length}/5', 'stats'),
              ];
              return Wrap(spacing: 6, runSpacing: 6, children: [
                for (final stat in stats)
                  SizedBox(
                      width:
                          (constraints.maxWidth - (columns - 1) * 6) / columns,
                      child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 8),
                          decoration: BoxDecoration(
                              color: palette.bgCanvas,
                              border: Border.all(
                                  color: palette.border.withValues(alpha: 0.7)),
                              borderRadius: BorderRadius.circular(4)),
                          child: Column(children: [
                            SizedBox(
                                height:
                                    MediaQuery.textScalerOf(context).scale(14) *
                                        2.8,
                                child: Center(
                                    child: Text(stat.$1,
                                        textAlign: TextAlign.center,
                                        style: PixelFonts.label(
                                            color: palette.textMuted)))),
                            const SizedBox(height: 5),
                            Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 4,
                                children: [
                                  RpgIcon(stat.$3, size: 16),
                                  Text(stat.$2,
                                      style: PixelFonts.body(
                                              size: 18, color: palette.accent)
                                          .copyWith(
                                              fontWeight: FontWeight.w800))
                                ]),
                          ]))),
              ]);
            }),
        ]));
  }

  Widget _statusBar(String label, double value, String count, Color color) =>
      Semantics(
          label: label == 'TODAY' ? 'Daily completion' : 'Level XP',
          value: '$count, ${(value * 100).round()} percent',
          child: ExcludeSemantics(child: LayoutBuilder(builder: (context, c) {
            final large = MediaQuery.textScalerOf(context).scale(14) > 21;
            final bar =
                PixelProgressBar(value: value, fillColor: color, height: 15);
            if (large) {
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(alignment: WrapAlignment.spaceBetween, children: [
                      Text(label, style: PixelFonts.label(color: color)),
                      Text(count, style: PixelFonts.label()),
                    ]),
                    const SizedBox(height: 4),
                    bar,
                  ]);
            }
            return Row(children: [
              SizedBox(
                  width: 52,
                  child: Text(label, style: PixelFonts.label(color: color))),
              Expanded(child: bar),
              const SizedBox(width: 8),
              Text(count, style: PixelFonts.label()),
            ]);
          })));

  Future<void> _edit(Task task) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => TaskFormScreen(existingTask: task)));
    if (mounted) {
      await context.read<DashboardProvider>().fetchDashboard(quietly: true);
      if (mounted) _syncGamification();
    }
  }

  Widget _sectionTitle(String title, QuestType type) {
    final palette = context.realm;
    final isMain = type == QuestType.main;
    return Row(
      children: [
        const SizedBox(width: 48),
        Expanded(
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: isMain
                        ? Image.asset(
                            'assets/ui/header_major_crown.png',
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.none,
                            gaplessPlayback: true,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          )
                        : const RpgNineSlice(
                            asset: 'assets/ui/header_section_vine.png',
                            imgWidth: 192,
                            imgHeight: 38,
                            left: 42,
                            top: 8,
                            right: 42,
                            bottom: 8,
                          ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    38,
                    isMain ? 18 : 10,
                    38,
                    isMain ? 8 : 10,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      title,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: PixelFonts.title(
                        size: 11,
                        color: const Color(0xFFFFD86B),
                      ).copyWith(
                        shadows: const [
                          Shadow(
                            color: Color(0xDD1A0E06),
                            offset: Offset(0, 1.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Edit ${type.name} quests in Board',
          onPressed: () => _openBoard(type),
          icon: PixelIcon(
            Icons.edit_outlined,
            color: palette.accent,
            size: 22,
          ),
        ),
      ],
    );
  }

  Widget _details(Task t, {VoidCallback? edit}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: QuestDetailsPanel(
          task: t,
          onEdit: edit ?? () => _edit(t),
          onOpen: () => _openProgress(t)));

  Widget _card(
    Task t, {
    bool compact = false,
    bool expanded = false,
    required VoidCallback details,
  }) =>
      DashboardQuestCard(
        key: ValueKey('quest-${t.id}'),
        task: t,
        onCompletionAnimationEnd: () {
          if (mounted && _celebrating.contains(_occurrence(t))) {
            setState(() => _celebrating.remove(_occurrence(t)));
          }
        },
        compact: compact,
        expanded: expanded,
        busy: _saving.contains(t.id),
        onDetails: t.hasProgressTracking ? () => _openProgress(t) : details,
        onToggle: t.hasProgressTracking
            ? () => _openProgress(t)
            : () => _toggleTask(t, t.status == TaskStatus.completed),
      );

  bool _isActive(Task task) =>
      task.status != TaskStatus.completed ||
      _celebrating.contains(_occurrence(task));

  Widget _completedGroup(List<Task> tasks, QuestType type) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final expanded = type == QuestType.daily
        ? _completedTodayExpanded
        : _completedGroups.contains(type);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: RpgFrame(
          style: RpgFrameStyle.woodBanner,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: InkWell(
            key: ValueKey(type == QuestType.daily
                ? 'completed-today-toggle'
                : 'completed-today-toggle-${type.name}'),
            onTap: () => setState(() {
              if (type == QuestType.daily) {
                _completedTodayExpanded = !expanded;
              } else if (expanded) {
                _completedGroups.remove(type);
              } else {
                _completedGroups.add(type);
              }
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PixelIcon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: const Color(0xFFFFD86B),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      type == QuestType.daily
                          ? 'Completed today (${tasks.length})'
                          : 'Completed today · ${type == QuestType.main ? 'Main' : 'Side'} (${tasks.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PixelFonts.label(
                        size: 14,
                        color: const Color(0xFFFFD86B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      if (expanded)
        for (final t in tasks)
          Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _card(t,
                        compact: type != QuestType.daily,
                        expanded: _expandedDaily == t.id,
                        details: () => setState(() => _expandedDaily =
                            _expandedDaily == t.id ? null : t.id)),
                    if (_expandedDaily == t.id) _details(t),
                  ])),
    ]);
  }

  Widget _buildDailyQuestsSection(DashboardProvider dash) {
    final tasks = dash.upcomingTasks
        .where((t) => t.questType == QuestType.daily)
        .toList();
    final active = tasks
        .where((t) =>
            t.status != TaskStatus.completed ||
            _celebrating.contains(_occurrence(t)))
        .toList();
    final completed = tasks
        .where((t) =>
            t.status == TaskStatus.completed &&
            !_celebrating.contains(_occurrence(t)))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('DAILY QUESTS', QuestType.daily),
        const SizedBox(height: 10),
        if (tasks.isEmpty) _emptyState('No daily habits yet.', QuestType.daily),
        if (tasks.isNotEmpty && active.isEmpty)
          const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('Daily quests complete. New day, fresh start.',
                  textAlign: TextAlign.center)),
        for (final t in active)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _card(
                  t,
                  expanded: _expandedDaily == t.id,
                  details: () => setState(
                    () => _expandedDaily = _expandedDaily == t.id ? null : t.id,
                  ),
                ),
                if (_expandedDaily == t.id) _details(t),
              ],
            ),
          ),
        _completedGroup(completed, QuestType.daily),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildMainQuestsSection(BuildContext context, DashboardProvider dash) {
    final allTasks =
        dash.upcomingTasks.where((t) => t.questType == QuestType.main).toList();
    final tasks = allTasks.where(_isActive).toList();
    final completed = allTasks.where((t) => !_isActive(t)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('MAIN QUESTS', QuestType.main),
        const SizedBox(height: 10),
        if (allTasks.isEmpty)
          _emptyState('No project tasks yet.', QuestType.main),
        if (allTasks.isNotEmpty && tasks.isEmpty)
          const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Main quests completed today.',
                  textAlign: TextAlign.center)),
        LayoutBuilder(builder: (context, c) {
          Widget card(Task t) => _card(t,
              compact: true,
              expanded: _expandedMain == t.id,
              details: () => setState(
                  () => _expandedMain = _expandedMain == t.id ? null : t.id));
          final large = MediaQuery.textScalerOf(context).scale(14) > 18;
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (tasks.length == 1)
                  Center(
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 500),
                          child: SizedBox(
                              width: double.infinity,
                              child: card(tasks.single))))
                else if (large)
                  for (final t in tasks)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: card(t))
                else
                  SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final t in tasks)
                              Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: SizedBox(
                                      width: (c.maxWidth * .86).clamp(240, 340),
                                      child: card(t))),
                          ])),
                for (final t in tasks)
                  if (_expandedMain == t.id) _details(t),
              ]);
        }),
        _completedGroup(completed, QuestType.main),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildSideQuestsSection(DashboardProvider dash) {
    final allTasks =
        dash.upcomingTasks.where((t) => t.questType == QuestType.side).toList();
    final tasks = allTasks.where(_isActive).toList();
    final completed = allTasks.where((t) => !_isActive(t)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('SIDE QUESTS', QuestType.side),
        const SizedBox(height: 10),
        if (allTasks.isEmpty)
          _emptyState('No personal goals yet.', QuestType.side)
        else if (tasks.isEmpty)
          const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Side quests completed today.',
                  textAlign: TextAlign.center))
        else
          LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: tasks.length == 1 ? constraints.maxWidth : null,
                      child: Row(
                        mainAxisAlignment: tasks.length == 1
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final t in tasks)
                            Padding(
                              padding: EdgeInsets.only(
                                  right: tasks.length == 1 ? 0 : 10),
                              child: SizedBox(
                                width: tasks.length == 1
                                    ? constraints.maxWidth.clamp(0, 400)
                                    : MediaQuery.sizeOf(context).width < 350
                                        ? 240
                                        : 220,
                                child: _card(
                                  t,
                                  compact: true,
                                  details: () => showModalBottomSheet<void>(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: context.realm.bgCanvas,
                                    builder: (ctx) => SafeArea(
                                      child: SingleChildScrollView(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _details(t, edit: () {
                                              Navigator.pop(ctx);
                                              _edit(t);
                                            }),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx),
                                              child: const Text('Close'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  )),
        _completedGroup(completed, QuestType.side),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _emptyState(String msg, QuestType type) {
    final palette = context.realm;
    return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: palette.bgCard,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: palette.border.withValues(alpha: 0.65), width: 1.5),
        ),
        child: Column(children: [
          Text(
            msg,
            style: PixelFonts.body(size: 15, color: palette.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          PixelButton(
              label: 'Create quest',
              icon: const PixelIcon(Icons.add),
              onPressed: () async {
                await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => TaskFormScreen(initialType: type)));
                if (!mounted) return;
                await context
                    .read<DashboardProvider>()
                    .fetchDashboard(quietly: true);
                if (mounted) _syncGamification();
              })
        ]),
      );
  }

  Widget _buildPixelLoader() => const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('⏳', style: TextStyle(fontSize: 40)),
            SizedBox(height: 16),
            Text(
              'LOADING QUEST LOG...',
              style: TextStyle(
                fontFamily: 'Monocraft',
                fontSize: 10,
                color: PixelColors.textMuted,
              ),
            ),
          ],
        ),
      );

  // ── Priority helpers ───────────────────────────────────────────────────────
}
