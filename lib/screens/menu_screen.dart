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
import '../services/device_files.dart';
import '../models/progression_policy.dart';
import 'backup_screen.dart';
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

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final gam = context.watch<GamificationProvider>();
    final name = (auth.user?['name'] ?? 'HERO').toString().toUpperCase();

    return Scaffold(
      backgroundColor: PixelColors.bgCanvas,
      appBar: RpgAppBar.adaptive(context, title: const Text('MENU')),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                  14, 14, 14, 24 + MediaQuery.paddingOf(context).bottom),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // ── Player Profile Card ─────────────────────────────────
                  PixelCard(
                    goldBorder: true,
                    padding: const EdgeInsets.all(16),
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
                                  size: 14,
                                  color: PixelColors.gold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                ProgressionPolicy.title(gam.level)
                                    .toUpperCase(),
                                style: PixelFonts.body(
                                  size: 16,
                                  color: PixelColors.bevelLight,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(spacing: 12, runSpacing: 8, children: [
                                _miniStat(
                                    'Level', '${gam.level}', PixelColors.gold),
                                _miniStat('Streak', '${gam.streak} days',
                                    PixelColors.fire),
                                _miniStat(
                                    'Avatars',
                                    '${gam.unlockedAvatars.length}/5',
                                    PixelColors.gold),
                              ]),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text('${gam.xp} lifetime XP',
                      style: PixelFonts.body(color: PixelColors.xpBlueBright)),
                  const SizedBox(height: 20),
                  // ── Data ────────────────────────────────────────────────
                  _sectionLabel('DATA & PROFILE'),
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
                            PixelColors.gold,
                            () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => TutorialLibraryScreen(
                                        onReplay: widget.onReplayTutorial)))),
                        _menuRow(
                            'WEEKLY PROGRESS',
                            PixelColors.emerald,
                            () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        const WeeklyProgressScreen()))),
                        _menuRow(
                            'QUEST CALENDAR',
                            PixelColors.xpBlueBright,
                            () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        const QuestCalendarScreen()))),
                        _menuRow('AVATAR REWARDS', PixelColors.gold, () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RewardsScreen(),
                            ),
                          );
                        }),
                        _menuRow(
                          'BACKUP & RESTORE',
                          PixelColors.xpBlueBright,
                          () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => const BackupScreen())),
                        ),
                        const Divider(color: PixelColors.bevelDark, height: 1),
                        _menuRow(
                          'EDIT NAME',
                          PixelColors.textBright,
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
                  _sectionLabel('APP AUDIO'),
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
                          color: PixelColors.textMuted,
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
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: PixelFonts.label(size: 14, color: PixelColors.bevelLight),
      );

  Widget _miniStat(String label, String val, Color color) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            label,
            style: PixelFonts.label(size: 14, color: PixelColors.textMuted),
          ),
          const SizedBox(width: 3),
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
              PixelIcon(switch (label) {
                'TUTORIAL & GUIDE' => Icons.menu_book,
                'WEEKLY PROGRESS' => Icons.bar_chart_rounded,
                'QUEST CALENDAR' => Icons.calendar_month,
                'EDIT NAME' => Icons.edit_outlined,
                _ => Icons.history
              }),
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
