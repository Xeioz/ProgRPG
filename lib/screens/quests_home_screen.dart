import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/task_provider.dart';
import '../providers/gamification_provider.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/pixel_widgets.dart';
import 'auth/profile_setup_screen.dart';
import 'reminder_inbox_screen.dart';
import '../models/task.dart';
import 'quest_board_screen.dart';
import '../widgets/dashboard_quest_card.dart';
import '../widgets/player_avatar.dart';
import 'rewards_screen.dart';

// ──────────────────────────────────────────────────────────────────────────────
// QUESTS HOME SCREEN — Tab 1
// Player Header Card + Daily / Main / Side Quests
// ──────────────────────────────────────────────────────────────────────────────
class QuestsHomeScreen extends StatefulWidget {
  const QuestsHomeScreen({super.key});

  @override
  State<QuestsHomeScreen> createState() => _QuestsHomeScreenState();
}

class _QuestsHomeScreenState extends State<QuestsHomeScreen> {
  int? _expandedMain, _expandedDaily;
  int _lastCelebratedLevel = 0;
  final Set<int> _saving = {};
  Future<void> _celebrations = Future.value();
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

  Future<void> _toggleTask(Task task, bool completed) async {
    if (!_saving.add(task.id)) return;
    setState(() {});
    final tasks = context.read<TaskProvider>();
    final game = context.read<GamificationProvider>();
    final dash = context.read<DashboardProvider>();
    final oldLevel = game.level;
    final previousAvatars = game.ownedItems.toSet();
    final saved = await tasks.toggleTaskStatus(task);
    final newLevel = game.level;
    final unlocked = game.unlockedAvatars
        .where((reward) => !previousAvatars.contains(reward.id))
        .toList();
    if (!mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tasks.errorMessage ?? 'Could not save this quest.',
            style: PixelFonts.body(size: 20),
          ),
        ),
      );
    }
    await dash.fetchDashboard(quietly: true);
    if (!mounted) return;
    setState(() => _saving.remove(task.id));
    _syncGamification();
    if (saved &&
        !completed &&
        newLevel > oldLevel &&
        newLevel > _lastCelebratedLevel) {
      _lastCelebratedLevel = newLevel;
      _celebrations = _celebrations.then((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: PixelColors.bgCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: PixelColors.gold, width: 2),
            ),
            title: Text(
              'LEVEL UP!',
              style: PixelFonts.title(size: 14, color: PixelColors.gold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.85, end: 1),
                  duration: const Duration(milliseconds: 400),
                  builder: (_, v, __) => Transform.scale(
                    scale: v,
                    child: const Icon(
                      Icons.stars,
                      size: 64,
                      color: PixelColors.gold,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Level $oldLevel → Level $newLevel',
                  style: PixelFonts.body(size: 28),
                ),
                if (unlocked.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  PlayerAvatar(id: unlocked.first.id, size: 90),
                  const SizedBox(height: 8),
                  Text('${unlocked.first.name} unlocked!',
                      textAlign: TextAlign.center,
                      style:
                          PixelFonts.body(size: 23, color: PixelColors.gold)),
                  Text('Equip it from Rewards.',
                      style: PixelFonts.body(size: 20)),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Continue'),
              ),
            ],
          ),
        );
      });
    }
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

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<DashboardProvider>();
    final auth = context.watch<AuthProvider>();
    final gam = context.watch<GamificationProvider>();

    return Scaffold(
      backgroundColor: PixelColors.bgCanvas,
      body: SafeArea(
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
                    SliverToBoxAdapter(child: _buildTopBar(context, auth, gam)),
                    // ── Player Header Card ─────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: _buildPlayerCard(auth, gam, dashboard),
                      ),
                    ),
                    // ── Quests Title ──────────────────────────────────────
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Center(
                          child: Text(
                            '⚔  QUESTS  ⚔',
                            style: TextStyle(
                              fontFamily: 'PressStart2P',
                              fontSize: 14,
                              color: PixelColors.textBright,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // ── Daily Quests ──────────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: _buildDailyQuestsSection(dashboard),
                      ),
                    ),
                    // ── Main Quests ───────────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: _buildMainQuestsSection(context, dashboard),
                      ),
                    ),
                    // ── Side Quests ───────────────────────────────────────
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                        child: _buildSideQuestsSection(dashboard),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  // ── Top Status Bar ─────────────────────────────────────────────────────────
  Widget _buildTopBar(
    BuildContext context,
    AuthProvider auth,
    GamificationProvider gam,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: PixelColors.bgCardDark,
      child: Row(
        children: [
          Text(
            '✦ PIXEL RPG',
            style: PixelFonts.label(size: 8, color: PixelColors.bevelLight),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Reminders',
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ReminderInboxScreen()),
              );
              if (context.mounted) {
                context.read<DashboardProvider>().fetchDashboard(quietly: true);
              }
            },
            icon: Badge(
              isLabelVisible:
                  context.watch<DashboardProvider>().unreadReminders > 0,
              label: Text(
                '${context.watch<DashboardProvider>().unreadReminders}',
              ),
              child: const Icon(
                Icons.notifications_outlined,
                color: PixelColors.gold,
                size: 20,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Avatar rewards',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const RewardsScreen())),
            icon: const Icon(
              Icons.card_giftcard,
              color: PixelColors.gold,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () async {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ProfileSetupScreen(editing: true),
                ),
              );
            },
            child: Text(
              'NAME',
              style: PixelFonts.label(
                size: 7,
                color: PixelColors.crimsonBright,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Player Header Card ─────────────────────────────────────────────────────
  Widget _buildPlayerCard(
    AuthProvider auth,
    GamificationProvider gam,
    DashboardProvider dash,
  ) {
    final playerName = (auth.user?['name'] ?? 'HERO').toString().toUpperCase();

    return PixelCard(
      goldBorder: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Avatar + Identity + Equipment
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar box
              PlayerAvatar(id: gam.equippedAvatar),
              const SizedBox(width: 12),

              // Identity block
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playerName,
                      style: PixelFonts.label(
                        size: 9,
                        color: PixelColors.textBright,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: PixelColors.bevelGold.withValues(alpha: 0.2),
                        border: Border.all(
                          color: PixelColors.bevelGold,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'LVL ${gam.level}',
                        style: PixelFonts.label(
                          size: 8,
                          color: PixelColors.gold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Equipment Slots row
                    Row(
                      children: [
                        _equipSlot('⚔'),
                        const SizedBox(width: 6),
                        _equipSlot('🛡'),
                        const SizedBox(width: 6),
                        _equipSlot('👢'),
                        const SizedBox(width: 6),
                        _equipSlot('💍'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Progress Bar (daily task progress)
          Row(
            children: [
              Text(
                'PROGRESS',
                style: PixelFonts.label(size: 7, color: PixelColors.textMuted),
              ),
              const Spacer(),
              Text(
                '${dash.completedTasksCount}/${dash.completedTasksCount + dash.pendingTasksCount}',
                style: PixelFonts.label(
                  size: 7,
                  color: PixelColors.crimsonBright,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          AnimatedDashboardBar(
            value: dash.overallProgressPercentage / 100,
            fillColor: PixelColors.crimson,
            segments: 18,
            height: 14,
          ),

          const SizedBox(height: 10),

          // XP Bar
          Row(
            children: [
              Text(
                'XP',
                style: PixelFonts.label(size: 7, color: PixelColors.textMuted),
              ),
              const Spacer(),
              Text(
                '${gam.xpInCurrentLevel}/${gam.xpForCurrentLevel}',
                style: PixelFonts.label(
                  size: 7,
                  color: PixelColors.xpBlueBright,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          AnimatedDashboardBar(
            value: gam.levelProgress,
            fillColor: PixelColors.xpBlueBright,
            emptyColor: const Color(0xFF1a2a4a),
            segments: 18,
            height: 14,
          ),

          const SizedBox(height: 12),

          // Stats Grid
          Row(
            children: [
              PixelStatBox(
                label: 'STREAK',
                value: '${gam.streak}',
                icon: const Text('🔥', style: TextStyle(fontSize: 14)),
                valueColor: PixelColors.fire,
              ),
              const SizedBox(width: 6),
              PixelStatBox(
                label: 'TASKS',
                value:
                    '${dash.completedTasksCount}/${dash.completedTasksCount + dash.pendingTasksCount}',
                icon: const Text('✅', style: TextStyle(fontSize: 12)),
                valueColor: PixelColors.emerald,
              ),
              const SizedBox(width: 6),
              PixelStatBox(
                label: 'AVATARS',
                value: '${gam.unlockedAvatars.length}/5',
                icon: const Icon(
                  Icons.card_giftcard,
                  size: 15,
                  color: PixelColors.gold,
                ),
                valueColor: PixelColors.gold,
              ),
              const SizedBox(width: 6),
              PixelStatBox(
                label: 'XP',
                value: '${gam.xp}',
                icon: const Text('⭐', style: TextStyle(fontSize: 12)),
                valueColor: PixelColors.xpBlueBright,
              ),
            ],
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const RewardsScreen())),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  PlayerAvatar(
                    id: gam.nextAvatar?.id ?? gam.equippedAvatar,
                    size: 44,
                    locked: gam.nextAvatar != null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          gam.nextAvatar == null
                              ? 'COLLECTION COMPLETE'
                              : 'NEXT AVATAR · LVL ${gam.nextAvatar!.level}',
                          style: PixelFonts.label(
                            size: 7,
                            color: PixelColors.gold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          gam.nextAvatar == null
                              ? 'View your rewards'
                              : '${gam.nextAvatar!.requiredXp - gam.xp} XP to unlock',
                          style: PixelFonts.body(
                            size: 18,
                            color: PixelColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: PixelColors.gold),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _equipSlot(String emoji) => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: PixelColors.bgCanvas,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: PixelColors.bevelDark, width: 1.5),
        ),
        child: Center(child: Text(emoji, style: const TextStyle(fontSize: 14))),
      );

  // ── Daily Quests Section ───────────────────────────────────────────────────
  Widget _sectionTitle(String title, QuestType type) => Row(
        children: [
          const SizedBox(width: 48),
          Expanded(child: PixelSectionHeader(title: title)),
          IconButton(
            tooltip: 'Edit ${type.name} quests in Board',
            onPressed: () => _openBoard(type),
            icon: const Icon(
              Icons.edit_outlined,
              color: PixelColors.gold,
              size: 22,
            ),
          ),
        ],
      );

  Widget _details(Task t) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: PixelCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.title,
                style: PixelFonts.body(size: 26, color: PixelColors.gold),
              ),
              const SizedBox(height: 8),
              Text(
                (t.description ?? '').isEmpty
                    ? 'No description added.'
                    : t.description!,
                style: PixelFonts.body(size: 21),
              ),
              const SizedBox(height: 8),
              Text(questDeadline(t), style: PixelFonts.body(size: 20)),
              Text(
                '${questXp(t)} XP',
                style: PixelFonts.body(size: 20, color: PixelColors.emerald),
              ),
              TextButton.icon(
                onPressed: () => _openBoard(t.questType),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit in Quest Board'),
              ),
            ],
          ),
        ),
      );

  Widget _card(
    Task t, {
    bool compact = false,
    bool expanded = false,
    required VoidCallback details,
  }) =>
      DashboardQuestCard(
        key: ValueKey('quest-${t.id}'),
        task: t,
        compact: compact,
        expanded: expanded,
        busy: _saving.contains(t.id),
        onDetails: details,
        onToggle: () => _toggleTask(t, t.status == TaskStatus.completed),
      );

  Widget _buildDailyQuestsSection(DashboardProvider dash) {
    final tasks = dash.upcomingTasks
        .where((t) => t.questType == QuestType.daily)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('DAILY QUESTS', QuestType.daily),
        const SizedBox(height: 10),
        if (tasks.isEmpty)
          _emptyState('No daily quests yet. Add one on the Board.'),
        for (final t in tasks)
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
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildMainQuestsSection(BuildContext context, DashboardProvider dash) {
    final tasks =
        dash.upcomingTasks.where((t) => t.questType == QuestType.main).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('MAIN QUESTS', QuestType.main),
        const SizedBox(height: 10),
        if (tasks.isEmpty)
          _emptyState('No main quests yet. Add one on the Board.'),
        LayoutBuilder(
          builder: (context, c) {
            final columns = c.maxWidth < 340 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.2
                ? 1
                : 2;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tasks.length; i += columns) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var j = 0; j < columns; j++) ...[
                        if (j > 0) const SizedBox(width: 10),
                        Expanded(
                          child: i + j < tasks.length
                              ? _card(
                                  tasks[i + j],
                                  compact: true,
                                  expanded: _expandedMain == tasks[i + j].id,
                                  details: () => setState(
                                    () => _expandedMain =
                                        _expandedMain == tasks[i + j].id
                                            ? null
                                            : tasks[i + j].id,
                                  ),
                                )
                              : const SizedBox(),
                        ),
                      ],
                    ],
                  ),
                  for (var j = 0; j < columns && i + j < tasks.length; j++)
                    if (_expandedMain == tasks[i + j].id)
                      _details(tasks[i + j]),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildSideQuestsSection(DashboardProvider dash) {
    final tasks =
        dash.upcomingTasks.where((t) => t.questType == QuestType.side).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle('SIDE QUESTS', QuestType.side),
        const SizedBox(height: 10),
        if (tasks.isEmpty)
          _emptyState('No side quests yet. Add one on the Board.')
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
                      width: MediaQuery.sizeOf(context).width < 350 ? 240 : 220,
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
                                  _details(t),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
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
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _emptyState(String msg) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: PixelColors.bgCard,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: PixelColors.bevelDark, width: 1.5),
        ),
        child: Text(
          msg,
          style: PixelFonts.body(size: 15, color: PixelColors.textMuted),
          textAlign: TextAlign.center,
        ),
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
                fontFamily: 'PressStart2P',
                fontSize: 10,
                color: PixelColors.textMuted,
              ),
            ),
          ],
        ),
      );

  // ── Priority helpers ───────────────────────────────────────────────────────
}
