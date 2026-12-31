import '../widgets/pixel/craft/rpg_craft.dart';
import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/rpg_frame.dart';
import 'weekly_progress_screen.dart';
import 'quest_calendar_screen.dart';
import 'package:flutter/material.dart';
import '../widgets/app_audio_settings.dart';
import '../providers/timer_provider.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/gamification_provider.dart';
import '../theme/pixel_theme.dart';
import 'auth/profile_setup_screen.dart';
import 'rewards_screen.dart';
import '../widgets/player_avatar.dart';
import '../services/app_session.dart';
import '../services/database_service.dart';
import '../services/device_files.dart';
import '../models/progression_policy.dart';
import '../models/realm_theme.dart';
import 'backup_screen.dart';
import 'hero_card_screen.dart';
import 'tutorial_library_screen.dart';

// ──────────────────────────────────────────────────────────────────────────────
// MENU SCREEN — Tab 4: Settings & Profile
// ──────────────────────────────────────────────────────────────────────────────
class MenuScreen extends StatefulWidget {
  final Future<void> Function()? onReplayTutorial;
  const MenuScreen({super.key, this.onReplayTutorial});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late final Future<String> _version = DeviceFiles.version();
  bool _loadingDemo = false;

  Future<void> _loadDemoRealm() async {
    if (_loadingDemo) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Load Demo Realm?'),
        content: const Text(
          'This replaces current local progress on this device with a populated Level 22 showcase profile (quests, 7-day streak, focus logs, and unlocked pixel avatars).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Load Demo'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _loadingDemo = true);
    try {
      final db = context.read<DatabaseService>();
      await db.resetAndSeedDemoRealm();
      appSession.value++;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is DatabaseException
                  ? e.message
                  : 'Could not load Demo Realm. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingDemo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final gam = context.watch<GamificationProvider>();
    final palette = context.realm;
    final craft = context.craft;
    final name = (auth.user?['name'] ?? 'HERO').toString().toUpperCase();

    final rows = <(String, Color, VoidCallback)>[
      (
        'TUTORIAL & GUIDE',
        palette.accent,
        () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    TutorialLibraryScreen(onReplay: widget.onReplayTutorial)))
      ),
      (
        'WEEKLY PROGRESS',
        palette.positive,
        () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const WeeklyProgressScreen()))
      ),
      (
        'QUEST CALENDAR',
        palette.secondary,
        () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const QuestCalendarScreen()))
      ),
      (
        'AVATAR REWARDS',
        palette.accent,
        () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RewardsScreen()),
            )
      ),
      (
        'HERO CARD',
        palette.positive,
        () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HeroCardScreen()),
            )
      ),
      (
        'BACKUP & RESTORE',
        palette.secondary,
        () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BackupScreen()))
      ),
      ('LOAD DEMO REALM', palette.accent, _loadDemoRealm),
      (
        'EDIT NAME',
        palette.textBright,
        () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ProfileSetupScreen(editing: true),
              ),
            )
      ),
    ];

    return Scaffold(
      backgroundColor: palette.bgCanvas,
      appBar: RpgAppBar.adaptive(context, title: const Text('MENU')),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                      16, 14, 16, 108 + MediaQuery.paddingOf(context).bottom),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // ── Carved Wood Hero Summary Plaque (matches Menu ref) ──
                      RpgCraftFrame(
                        style: RpgCraftStyle.carvedWood,
                        withVines: true,
                        hangingVines: true,
                        sapphireCorners: true,
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            PlayerAvatar(
                              id: gam.equippedAvatar,
                              size: MediaQuery.sizeOf(context).width < 360 ||
                                      MediaQuery.textScalerOf(context).scale(14) > 19
                                  ? 58
                                  : 76,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: PixelFonts.title(
                                      size: 18,
                                      color: craft.isLight
                                          ? const Color(0xFF241306)
                                          : craft.goldGlow,
                                    ).copyWith(
                                      fontWeight: FontWeight.w800,
                                      shadows: [
                                        Shadow(
                                          color: craft.woodTextShadow,
                                          offset: const Offset(0, 1.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    ProgressionPolicy.title(gam.level)
                                        .toUpperCase(),
                                    style: PixelFonts.label(
                                      size: 13.5,
                                      color: craft.woodTextMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(spacing: 12, runSpacing: 6, children: [
                                    _miniStat(
                                      'Level',
                                      '${gam.level}',
                                      craft.woodTextPrimary,
                                      craft.woodTextMuted,
                                    ),
                                    _miniStat(
                                      'Streak',
                                      '${gam.streak} days',
                                      craft.isLight
                                          ? const Color(0xFF9A3E0A)
                                          : palette.warning,
                                      craft.woodTextMuted,
                                    ),
                                    _miniStat(
                                      'Avatars',
                                      '${gam.unlockedAvatars.length}/5',
                                      craft.woodTextPrimary,
                                      craft.woodTextMuted,
                                    ),
                                  ]),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      Text(
                        '${gam.xp} lifetime XP',
                        style: PixelFonts.body(
                          size: 16,
                          color: palette.secondary,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 16),

                      // ── Data & Profile (leaf flourish header + ornamental dividers) ──
                      const RpgSectionHeader(title: 'DATA & PROFILE'),
                      const SizedBox(height: 8),
                      RpgCraftFrame(
                        style: RpgCraftStyle.indigoRope,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < rows.length; i++) ...[
                              if (i > 0) const RpgOrnamentalDivider(),
                              _menuRow(rows[i].$1, rows[i].$2, rows[i].$3),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),
                      const RpgSectionHeader(title: 'APP AUDIO'),
                      const SizedBox(height: 10),
                      AppAudioSettings(onFocusPreferenceChanged: () async {
                        await context
                            .read<TimerProvider?>()
                            ?.refreshNotificationPreferences();
                      }),
                      const SizedBox(height: 24),

                      Center(
                        child: FutureBuilder<String>(
                          future: _version,
                          builder: (_, snapshot) => Text(
                            'ProgRPG ${snapshot.data ?? ''}',
                            style: PixelFonts.label(
                              size: 14,
                              color: palette.textMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniStat(
    String label,
    String val,
    Color valColor,
    Color labelColor,
  ) =>
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            label,
            style: PixelFonts.label(size: 13.5, color: labelColor),
          ),
          const SizedBox(width: 4),
          Text(
            val,
            style: PixelFonts.label(size: 13.5, color: valColor).copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      );

  Widget _menuRow(String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            if (label == 'AVATAR REWARDS')
              const RpgIcon('rewards', size: 24)
            else
              PixelIcon(
                switch (label) {
                  'TUTORIAL & GUIDE' => Icons.menu_book,
                  'WEEKLY PROGRESS' => Icons.bar_chart_rounded,
                  'QUEST CALENDAR' => Icons.calendar_month,
                  'HERO CARD' => Icons.badge_outlined,
                  'LOAD DEMO REALM' => Icons.auto_awesome,
                  'EDIT NAME' => Icons.edit_outlined,
                  _ => Icons.history
                },
                color: switch (label) {
                  'HERO CARD' || 'BACKUP & RESTORE' => color,
                  _ => null,
                },
              ),
            const SizedBox(width: 12),
            Expanded(
                child: Text(label,
                    style: PixelFonts.label(size: 14, color: color)
                        .copyWith(fontWeight: FontWeight.w700))),
            const SizedBox(width: 12),
            PixelIcon(Icons.chevron_right, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}
