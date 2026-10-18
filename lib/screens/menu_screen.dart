import 'weekly_progress_screen.dart';
import 'quest_calendar_screen.dart';
import '../services/notification_service.dart';
import 'package:flutter/material.dart';
import '../services/app_sounds.dart';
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

// ──────────────────────────────────────────────────────────────────────────────
// MENU SCREEN — Tab 4: Settings & Profile
// ──────────────────────────────────────────────────────────────────────────────
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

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
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(14),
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
                  PixelCard(
                      child: Column(children: [
                    ValueListenableBuilder<bool>(
                        valueListenable: AppSounds.clicks,
                        builder: (context, enabled, _) => SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Button click sounds'),
                            subtitle: const Text(
                                'Optional soft clicks for primary actions, navigation and quest categories.'),
                            value: enabled,
                            onChanged: (value) async {
                              try {
                                await AppSounds.setClicks(value);
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Could not save sound preference. Try again.')));
                                }
                              }
                            })),
                    const SizedBox(height: 12),
                    OutlinedButton(
                        onPressed: () async {
                          final played = await AppSounds.previewClick();
                          if (!played && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(AppSounds.lastError.value ??
                                    'Click audio is unavailable.')));
                          }
                        },
                        child: const Text('Test button click')),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                        onPressed: () async {
                          final played = await AppSounds.previewReminder();
                          if (!played && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(AppSounds.lastError.value ??
                                    'Could not start audio. Check media volume and retry.')));
                          }
                        },
                        icon: const Icon(Icons.volume_up_outlined),
                        label: const Text('Preview reminder chime')),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                        onPressed: () async {
                          try {
                            await NotificationService().testReminderSound();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Test notification sent. Check its sound and channel settings.')));
                            }
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(error.toString())));
                            }
                          }
                        },
                        icon: const Icon(Icons.notifications_active_outlined),
                        label: const Text('Test notification sound')),
                    TextButton(
                        onPressed: () async {
                          try {
                            await AppSounds.openNotificationSettings();
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Open your phone settings → Apps → ProgRPG → Notifications.')));
                            }
                          }
                        },
                        child: const Text('Android notification settings')),
                    const SizedBox(height: 12),
                    const Text(
                        'Preview uses media volume. Notifications use notification volume and Android channel settings. Clicks are off until enabled above. Silent mode and Do Not Disturb still apply.'),
                  ])),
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
            Expanded(
                child: Text(label,
                    style: PixelFonts.label(size: 14, color: color))),
            const SizedBox(width: 12),
            Icon(Icons.chevron_right, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}
