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
import 'goals/goal_detail_screen.dart';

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

  Future<void> _toggleTask(dynamic task, bool completed) async {
    final taskProvider = context.read<TaskProvider>();
    final gamProvider = context.read<GamificationProvider>();
    final dashProvider = context.read<DashboardProvider>();

    final oldLevel = gamProvider.level;
    final oldXp = gamProvider.xp;
    final oldGold = gamProvider.gold;
    final saved = await taskProvider.toggleTaskStatus(task);
    if (!mounted) return;
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(taskProvider.errorMessage ??
              'Refresh this quest and try again.')));
      await dashProvider.fetchDashboard(quietly: true);
      return;
    }

    if (!completed) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: PixelColors.bgCard,
        content: Text(
            'Quest completed! +${gamProvider.xp - oldXp} XP • +${gamProvider.gold - oldGold} gold',
            style: PixelFonts.body(size: 22, color: PixelColors.emerald)),
      ));
    }
    if (gamProvider.level > oldLevel) _showLevelUpBanner();
    await dashProvider.fetchDashboard();
    if (mounted) _syncGamification();
  }

  void _showLevelUpBanner() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: PixelColors.gold,
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            const Text('🏆', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Text(
              'LEVEL UP! ★ NEW POWER UNLOCKED!',
              style: PixelFonts.label(size: 8, color: PixelColors.bgCanvas),
            ),
          ],
        ),
      ),
    );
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
                    SliverToBoxAdapter(
                      child: _buildTopBar(context, auth, gam),
                    ),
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
                          child: Text('⚔  QUESTS  ⚔',
                              style: TextStyle(
                                fontFamily: 'PressStart2P',
                                fontSize: 14,
                                color: PixelColors.textBright,
                                letterSpacing: 2,
                              )),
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
      BuildContext context, AuthProvider auth, GamificationProvider gam) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      color: PixelColors.bgCardDark,
      child: Row(
        children: [
          Text('✦ PIXEL RPG',
              style: PixelFonts.label(size: 8, color: PixelColors.bevelLight)),
          const Spacer(),
          IconButton(
            tooltip: 'Reminders',
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const ReminderInboxScreen()));
              if (context.mounted) {
                context.read<DashboardProvider>().fetchDashboard(quietly: true);
              }
            },
            icon: Badge(
              isLabelVisible:
                  context.watch<DashboardProvider>().unreadReminders > 0,
              label:
                  Text('${context.watch<DashboardProvider>().unreadReminders}'),
              child: const Icon(Icons.notifications_outlined,
                  color: PixelColors.gold, size: 20),
            ),
          ),
          Text('🪙 ${gam.gold}',
              style: PixelFonts.label(size: 8, color: PixelColors.gold)),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () async {
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const ProfileSetupScreen(editing: true)));
            },
            child: Text('NAME',
                style: PixelFonts.label(
                    size: 7, color: PixelColors.crimsonBright)),
          ),
        ],
      ),
    );
  }

  // ── Player Header Card ─────────────────────────────────────────────────────
  Widget _buildPlayerCard(
      AuthProvider auth, GamificationProvider gam, DashboardProvider dash) {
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
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: PixelColors.bgCanvas,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: PixelColors.bevelGold, width: 2),
                ),
                child: const Center(
                    child: Text('🧑‍🦱', style: TextStyle(fontSize: 36))),
              ),
              const SizedBox(width: 12),

              // Identity block
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(playerName,
                        style: PixelFonts.label(
                            size: 9, color: PixelColors.textBright)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: PixelColors.bevelGold.withValues(alpha: 0.2),
                        border:
                            Border.all(color: PixelColors.bevelGold, width: 1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('LVL ${gam.level}',
                          style: PixelFonts.label(
                              size: 8, color: PixelColors.gold)),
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
              Text('PROGRESS',
                  style:
                      PixelFonts.label(size: 7, color: PixelColors.textMuted)),
              const Spacer(),
              Text(
                '${dash.completedTasksCount}/${dash.completedTasksCount + dash.pendingTasksCount}',
                style:
                    PixelFonts.label(size: 7, color: PixelColors.crimsonBright),
              ),
            ],
          ),
          const SizedBox(height: 4),
          PixelProgressBar(
            value: dash.overallProgressPercentage / 100,
            fillColor: PixelColors.crimson,
            segments: 18,
            height: 14,
          ),

          const SizedBox(height: 10),

          // XP Bar
          Row(
            children: [
              Text('XP',
                  style:
                      PixelFonts.label(size: 7, color: PixelColors.textMuted)),
              const Spacer(),
              Text(
                '${gam.xpInCurrentLevel}/${gam.xpForCurrentLevel}',
                style:
                    PixelFonts.label(size: 7, color: PixelColors.xpBlueBright),
              ),
            ],
          ),
          const SizedBox(height: 4),
          PixelProgressBar(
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
                label: 'GOLD',
                value: '${gam.gold}',
                icon: const Text('🪙', style: TextStyle(fontSize: 12)),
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
  Widget _buildDailyQuestsSection(DashboardProvider dash) {
    final tasks = dash.upcomingTasks
        .where((t) => t.questType == QuestType.daily)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelSectionHeader(title: '☀  DAILY QUESTS'),
        const SizedBox(height: 10),
        if (tasks.isEmpty)
          _emptyState('No daily quests yet.\nAdd a daily habit on the Board.')
        else
          ...tasks.map((task) {
            final done = task.status.name == 'completed';
            return PixelQuestTile(
              title: task.title,
              subtitle: task.description ?? _categoryLabel(task.priority.name),
              iconData: _iconForPriority(task.priority.name),
              iconColor: _colorForPriority(task.priority.name),
              completed: done,
              onToggle: () => _toggleTask(task, done),
              rewardPills: [
                PixelRewardPill(
                  text: '+${_xpForPriority(task.priority.name)} XP',
                  color: PixelColors.xpBlueBright,
                ),
                PixelRewardPill(
                  text: '+${_goldForPriority(task.priority.name)} G',
                  color: PixelColors.gold,
                ),
              ],
            );
          }),
        const SizedBox(height: 14),
      ],
    );
  }

  // ── Main Quests Section ────────────────────────────────────────────────────
  Widget _buildMainQuestsSection(BuildContext context, DashboardProvider dash) {
    final goals = dash.goals;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelSectionHeader(title: '🗡  MAIN QUESTS'),
        const SizedBox(height: 10),
        if (goals.isEmpty)
          _emptyState('No active main quests.\nCreate one in the Quest Board!')
        else
          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: goals.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final g = goals[i];
                final progress = (g['progress_percentage'] != null)
                    ? double.tryParse(g['progress_percentage'].toString()) ??
                        0.0
                    : 0.0;
                return GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => GoalDetailScreen(
                        goalId: g['id'],
                        goalTitle: g['title'] ?? '',
                      ),
                    ));
                  },
                  child: Container(
                    width: 170,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: PixelColors.bgCard,
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: PixelColors.bevelGold, width: 1.5),
                      boxShadow: const [
                        BoxShadow(
                            color: PixelColors.bevelDark,
                            offset: Offset(2, 2),
                            blurRadius: 0),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text('📁', style: TextStyle(fontSize: 18)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                (g['title'] ?? 'Quest')
                                    .toString()
                                    .toUpperCase(),
                                style: PixelFonts.label(
                                    size: 7, color: PixelColors.gold),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Level 1 Project',
                          style: PixelFonts.body(
                              size: 12, color: PixelColors.textMuted),
                        ),
                        const Spacer(),
                        PixelProgressBar(
                          value: (progress / 100).clamp(0, 1),
                          fillColor: PixelColors.emerald,
                          segments: 10,
                          height: 10,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${g['completed_tasks'] ?? 0}/${g['total_tasks'] ?? 0} tasks',
                          style: PixelFonts.label(
                              size: 6, color: PixelColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 14),
      ],
    );
  }

  // ── Side Quests Section ────────────────────────────────────────────────────
  Widget _buildSideQuestsSection(DashboardProvider dash) {
    // Repurpose completed tasks or goals as side quests for now
    final all =
        dash.upcomingTasks.where((t) => t.questType == QuestType.side).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelSectionHeader(title: '📜  SIDE QUESTS'),
        const SizedBox(height: 10),
        if (all.isEmpty)
          _emptyState('No side quests found.\nPost one from the Quest Board!')
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: all.map((g) {
              return InkWell(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => GoalDetailScreen(
                          goalId: g.goalId,
                          goalTitle: g.goalTitle ?? 'Quest Log'))),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: PixelColors.bgCard,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color:
                              PixelColors.xpBlueBright.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('💻', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 6),
                        Flexible(
                            child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              g.title.toUpperCase(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: PixelFonts.label(
                                  size: 7, color: PixelColors.textBright),
                            ),
                            Text(
                                g.status == TaskStatus.completed
                                    ? 'Completed'
                                    : 'Pending',
                                style: PixelFonts.body(
                                    size: 12, color: PixelColors.xpBlueBright)),
                          ],
                        )),
                      ],
                    ),
                  ));
            }).toList(),
          ),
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
            Text('LOADING QUEST LOG...',
                style: TextStyle(
                  fontFamily: 'PressStart2P',
                  fontSize: 10,
                  color: PixelColors.textMuted,
                )),
          ],
        ),
      );

  // ── Priority helpers ───────────────────────────────────────────────────────
  String _categoryLabel(String p) {
    if (p == 'high') return 'Epic Challenge';
    if (p == 'low') return 'Quick Win';
    return 'Daily Habit';
  }

  IconData _iconForPriority(String p) {
    if (p == 'high') return Icons.local_fire_department;
    if (p == 'low') return Icons.check_circle_outline;
    return Icons.star_outline;
  }

  Color _colorForPriority(String p) {
    if (p == 'high') return PixelColors.crimsonBright;
    if (p == 'low') return PixelColors.emerald;
    return PixelColors.xpBlueBright;
  }

  int _xpForPriority(String p) {
    if (p == 'high') return 150;
    if (p == 'low') return 30;
    return 75;
  }

  int _goldForPriority(String p) {
    if (p == 'high') return 300;
    if (p == 'low') return 50;
    return 120;
  }
}
