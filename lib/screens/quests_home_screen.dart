import '../widgets/pixel/pixel_icon.dart';
import '../widgets/priority_quest_card.dart';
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
  const QuestsHomeScreen({super.key, this.guidePlayerKey, this.guideCreateKey});

  @override
  State<QuestsHomeScreen> createState() => _QuestsHomeScreenState();
}

class _QuestsHomeScreenState extends State<QuestsHomeScreen> {
  int? _expandedMain, _expandedDaily;
  bool _playerExpanded = false;
  bool _creating = false;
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

    return LevelCelebrationHost(
        child: Scaffold(
      backgroundColor: const Color(0xff181825),
      appBar: PreferredSize(
          preferredSize: Size.fromHeight(_topBarHeight(context)),
          child: ColoredBox(
              color: PixelColors.bgCanvas,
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
                color: PixelColors.gold,
                backgroundColor: PixelColors.bgCard,
                onRefresh: () async {
                  await dashboard.fetchDashboard();
                  _syncGamification();
                },
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // ── Top status bar ────────────────────────────────────

                    // ── Player Header Card ─────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        child: KeyedSubtree(
                            key: widget.guidePlayerKey,
                            child: _buildPlayerCard(auth, gam, dashboard)),
                      ),
                    ),
                    SliverToBoxAdapter(
                        child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            child: ValueListenableBuilder<String?>(
                                valueListenable:
                                    NotificationService().reminderWarning,
                                builder: (context, warning, _) => Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (warning != null)
                                            TextButton.icon(
                                                onPressed: () => Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                        builder: (_) =>
                                                            const ReminderInboxScreen())),
                                                icon: const PixelIcon(Icons
                                                    .notifications_off_outlined),
                                                label: const Text(
                                                    'Phone reminders need attention')),
                                          const PriorityQuestCard(),
                                        ])))),
                    // ── Quests Title ──────────────────────────────────────
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: Text(
                            'QUESTS',
                            style: TextStyle(
                              fontFamily: 'Monocraft',
                              fontSize: 14,
                              color: PixelColors.textBright,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // ── Daily Quests ──────────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildDailyQuestsSection(dashboard),
                      ),
                    ),
                    // ── Main Quests ───────────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildMainQuestsSection(context, dashboard),
                      ),
                    ),
                    // ── Side Quests ───────────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(12, 0, 12,
                            24 + MediaQuery.paddingOf(context).bottom),
                        child: _buildSideQuestsSection(dashboard),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    ));
  }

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
                  color: PixelColors.gold))),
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
              color: PixelColors.textBright)),
    ];
    final brand = Text('ProgRPG',
        key: const ValueKey('app-brand'),
        textAlign: TextAlign.center,
        style: PixelFonts.title(size: 11, color: const Color(0xffe8c895)));
    return RpgFrame(
        trim: const Color(0xffc99d63),
        background: PixelColors.navBg,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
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
    final daily =
        dash.upcomingTasks.where((t) => t.questType == QuestType.daily);
    final total = daily.length;
    final done = daily.where((t) => t.status == TaskStatus.completed).length;
    return RpgFrame(
        ornate: true,
        trim: const Color(0xffc99d63),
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
                      style: PixelFonts.body(size: 20)
                          .copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                      'LVL ${gam.level} · ${ProgressionPolicy.title(gam.level)}',
                      style: PixelFonts.label(color: const Color(0xffe8c895))),
                ])),
            IconButton(
                tooltip: 'Avatar rewards',
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const RewardsScreen())),
                icon: const RpgIcon('rewards', size: 28)),
          ]),
          const SizedBox(height: 14),
          _statusBar('TODAY', total == 0 ? 0 : done / total, '$done/$total',
              PixelColors.crimsonBright),
          const SizedBox(height: 8),
          _statusBar('XP', gam.levelProgress, '${gam.xpInCurrentLevel}/500',
              PixelColors.xpBlueBright),
          const SizedBox(height: 14),
          TextButton.icon(
              onPressed: () =>
                  setState(() => _playerExpanded = !_playerExpanded),
              icon: PixelIcon(
                  _playerExpanded ? Icons.expand_less : Icons.expand_more),
              label:
                  Text(_playerExpanded ? 'Hide player stats' : 'Player stats')),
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
                              color: const Color(0xff1b182b),
                              border:
                                  Border.all(color: const Color(0xff806446)),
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
                                            color: const Color(0xffc4b6cd))))),
                            const SizedBox(height: 5),
                            Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 4,
                                children: [
                                  RpgIcon(stat.$3, size: 16),
                                  Text(stat.$2,
                                      style: PixelFonts.body(
                                              size: 18,
                                              color: const Color(0xffe8c895))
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

  Widget _sectionTitle(String title, QuestType type) => Row(
        children: [
          const SizedBox(width: 48),
          Expanded(
              child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(title,
                      textAlign: TextAlign.center,
                      style: PixelFonts.title(
                          size: 11, color: const Color(0xffe8c895))))),
          IconButton(
            tooltip: 'Edit ${type.name} quests in Board',
            onPressed: () => _openBoard(type),
            icon: const PixelIcon(
              Icons.edit_outlined,
              color: PixelColors.gold,
              size: 22,
            ),
          ),
        ],
      );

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
      TextButton.icon(
        key: ValueKey(type == QuestType.daily
            ? 'completed-today-toggle'
            : 'completed-today-toggle-${type.name}'),
        onPressed: () => setState(() {
          if (type == QuestType.daily) {
            _completedTodayExpanded = !expanded;
          } else if (expanded) {
            _completedGroups.remove(type);
          } else {
            _completedGroups.add(type);
          }
        }),
        icon: PixelIcon(expanded ? Icons.expand_less : Icons.expand_more),
        label: Text(type == QuestType.daily
            ? 'Completed today (${tasks.length})'
            : 'Completed today · ${type == QuestType.main ? 'Main' : 'Side'} (${tasks.length})'),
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
                                    backgroundColor: PixelColors.bgCanvas,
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

  Widget _emptyState(String msg, QuestType type) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: PixelColors.bgCard,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: PixelColors.bevelDark, width: 1.5),
        ),
        child: Column(children: [
          Text(
            msg,
            style: PixelFonts.body(size: 16, color: PixelColors.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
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
