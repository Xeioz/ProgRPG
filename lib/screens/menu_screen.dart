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
import '../widgets/pixel/pixel_widgets.dart';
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
    final name = (auth.user?['name'] ?? 'HERO').toString().toUpperCase();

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
                      16, 16, 16, 96 + MediaQuery.paddingOf(context).bottom),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // ── Player Profile Card (Carved Mahogany + Rope + Sapphire Gems!) ──
                      PixelCard(
                        style: RpgFrameStyle.panelWoodRope,
                        goldBorder: true,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            PlayerAvatar(id: gam.equippedAvatar, size: 64),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: PixelFonts.label(
                                      size: 16,
                                      color: const Color(0xFFFFD86B),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    ProgressionPolicy.title(gam.level)
                                        .toUpperCase(),
                                    style: PixelFonts.body(
                                      size: 14,
                                      color: const Color(0xFFE6D4B8),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(spacing: 12, runSpacing: 6, children: [
                                    _miniStat('Level', '${gam.level}',
                                        const Color(0xFFFFD86B)),
                                    _miniStat('Streak', '${gam.streak} days',
                                        const Color(0xFFFFA544)),
                                    _miniStat(
                                        'Avatars',
                                        '${gam.unlockedAvatars.length}/5',
                                        const Color(0xFFFFD86B)),
                                  ]),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      Text('${gam.xp} lifetime XP',
                          style: PixelFonts.body(color: palette.secondary)),
                      const SizedBox(height: 20),
                      // ── Data ────────────────────────────────────────────
                      _sectionLabel('DATA & PROFILE', palette),
                      const SizedBox(height: 8),
                      PixelCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        child: Column(
                          children: [
                            _menuRow(
                                'TUTORIAL & GUIDE',
                                palette.accent,
                                () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => TutorialLibraryScreen(
                                            onReplay:
                                                widget.onReplayTutorial)))),
                            _goldDivider(palette),
                            _menuRow(
                                'WEEKLY PROGRESS',
                                palette.positive,
                                () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const WeeklyProgressScreen()))),
                            _goldDivider(palette),
                            _menuRow(
                                'QUEST CALENDAR',
                                palette.secondary,
                                () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const QuestCalendarScreen()))),
                            _goldDivider(palette),
                            _menuRow('AVATAR REWARDS', palette.accent, () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const RewardsScreen(),
                                ),
                              );
                            }),
                            _goldDivider(palette),
                            _menuRow('HERO CARD', palette.positive, () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const HeroCardScreen(),
                                ),
                              );
                            }),
                            _goldDivider(palette),
                            _menuRow(
                              'BACKUP & RESTORE',
                              palette.secondary,
                              () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) => const BackupScreen())),
                            ),
                            _goldDivider(palette),
                            _menuRow(
                              'LOAD DEMO REALM',
                              palette.accent,
                              _loadDemoRealm,
                            ),
                            _goldDivider(palette),
                            _menuRow(
                              'EDIT NAME',
                              palette.textBright,
                              () async {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const ProfileSetupScreen(editing: true),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),
                      _sectionLabel('APP AUDIO', palette),
                      const SizedBox(height: 12),
                      AppAudioSettings(onFocusPreferenceChanged: () async {
                        await context
                            .read<TimerProvider?>()
                            ?.refreshNotificationPreferences();
                      }),
                      const SizedBox(height: 28),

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

  Widget _goldDivider(RealmPalette palette) => Divider(
        color: palette.border.withValues(alpha: 0.45),
        height: 1,
        thickness: 1,
      );

  Widget _sectionLabel(String text, RealmPalette palette) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 22,
            height: 2,
            color: palette.border.withValues(alpha: 0.85),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: PixelFonts.label(size: 14, color: palette.accent),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 22,
            height: 2,
            color: palette.border.withValues(alpha: 0.85),
          ),
        ],
      );

  Widget _miniStat(String label, String val, Color color) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            label,
            style: PixelFonts.label(
                size: 14, color: const Color(0xFFE6D4B8)),
          ),
          const SizedBox(width: 4),
          Text(val, style: PixelFonts.label(size: 14, color: color)),
        ],
      );

  Widget _menuRow(String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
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
                // Preserve natural pixel-art palette for multi-color sprites;
                // tint monochrome control icons to match the row accent.
                color: switch (label) {
                  'HERO CARD' || 'BACKUP & RESTORE' => color,
                  _ => null,
                },
              ),
            const SizedBox(width: 12),
            Expanded(
                child: Text(label,
                    style: PixelFonts.label(size: 14, color: color))),
            const SizedBox(width: 12),
            PixelIcon(Icons.chevron_right, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}
