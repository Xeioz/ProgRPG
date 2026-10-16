import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/gamification_provider.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/pixel_widgets.dart';
import 'auth/profile_setup_screen.dart';
import 'rewards_screen.dart';
import '../widgets/player_avatar.dart';

// ──────────────────────────────────────────────────────────────────────────────
// MENU SCREEN — Tab 4: Settings & Profile
// ──────────────────────────────────────────────────────────────────────────────
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  bool _soundFx = true;
  bool _haptic = true;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final gam = context.watch<GamificationProvider>();
    final name = (auth.user?['name'] ?? 'HERO').toString().toUpperCase();

    return Scaffold(
      backgroundColor: PixelColors.bgCanvas,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── Header ──────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: const BoxDecoration(
                  color: PixelColors.bgCardDark,
                  border: Border(
                    bottom: BorderSide(color: PixelColors.bevelGold, width: 2),
                  ),
                ),
                child: Text(
                  '⚙ MENU',
                  style: PixelFonts.title(size: 13, color: PixelColors.gold),
                ),
              ),
            ),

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
                                  size: 8,
                                  color: PixelColors.gold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'HABIT KNIGHT',
                                style: PixelFonts.body(
                                  size: 14,
                                  color: PixelColors.bevelLight,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  _miniStat(
                                    'LVL',
                                    '${gam.level}',
                                    PixelColors.gold,
                                  ),
                                  const SizedBox(width: 10),
                                  _miniStat(
                                    '🔥',
                                    '${gam.streak}',
                                    PixelColors.fire,
                                  ),
                                  const SizedBox(width: 10),
                                  _miniStat(
                                    '🎁',
                                    '${gam.unlockedAvatars.length}/5',
                                    PixelColors.gold,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Stats Summary ───────────────────────────────────────
                  _sectionLabel('📊 LIFETIME STATS'),
                  const SizedBox(height: 8),
                  PixelCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        PixelStatBox(
                          label: 'TOTAL XP',
                          value: '${gam.xp}',
                          icon: const Text('⭐', style: TextStyle(fontSize: 14)),
                          valueColor: PixelColors.xpBlueBright,
                        ),
                        const SizedBox(width: 8),
                        PixelStatBox(
                          label: 'LEVEL',
                          value: '${gam.level}',
                          icon: const Text(
                            '🏆',
                            style: TextStyle(fontSize: 14),
                          ),
                          valueColor: PixelColors.gold,
                        ),
                        const SizedBox(width: 8),
                        PixelStatBox(
                          label: 'STREAK',
                          value: '${gam.streak}',
                          icon: const Text(
                            '🔥',
                            style: TextStyle(fontSize: 14),
                          ),
                          valueColor: PixelColors.fire,
                        ),
                        const SizedBox(width: 8),
                        PixelStatBox(
                          label: 'AVATARS',
                          value: '${gam.unlockedAvatars.length}/5',
                          icon: const Icon(
                            Icons.card_giftcard,
                            size: 16,
                            color: PixelColors.gold,
                          ),
                          valueColor: PixelColors.gold,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Audio & Feedback ────────────────────────────────────
                  _sectionLabel('🔊 AUDIO & FEEDBACK'),
                  const SizedBox(height: 8),
                  PixelCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        _toggleRow(
                          '8-BIT SOUND FX',
                          'Quest chimes & coin sounds',
                          _soundFx,
                          (v) => setState(() => _soundFx = v),
                        ),
                        const Divider(color: PixelColors.bevelDark, height: 1),
                        _toggleRow(
                          'HAPTIC VIBRATION',
                          'Vibrate on task complete',
                          _haptic,
                          (v) => setState(() => _haptic = v),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Active Theme ────────────────────────────────────────
                  _sectionLabel('🎨 ACTIVE THEME'),
                  const SizedBox(height: 8),
                  PixelCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Text('🌙', style: TextStyle(fontSize: 24)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MIDNIGHT RPG',
                                style: PixelFonts.label(
                                  size: 8,
                                  color: PixelColors.gold,
                                ),
                              ),
                              Text(
                                'Default dark RPG theme',
                                style: PixelFonts.body(
                                  size: 13,
                                  color: PixelColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: PixelColors.emerald.withValues(alpha: 0.2),
                            border: Border.all(color: PixelColors.emerald),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'ACTIVE',
                            style: PixelFonts.label(
                              size: 6,
                              color: PixelColors.emerald,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Data ────────────────────────────────────────────────
                  _sectionLabel('💾 DATA & PROFILE'),
                  const SizedBox(height: 8),
                  PixelCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: Column(
                      children: [
                        _menuRow('AVATAR REWARDS', PixelColors.gold, () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RewardsScreen(),
                            ),
                          );
                        }),
                        _menuRow(
                          '📤 Export Progress History',
                          PixelColors.xpBlueBright,
                          () {},
                        ),
                        const Divider(color: PixelColors.bevelDark, height: 1),
                        _menuRow(
                          '🔴 EDIT NAME',
                          PixelColors.crimsonBright,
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

                  const SizedBox(height: 28),

                  Center(
                    child: Text(
                      '⚔ PIXEL RPG v1.1.0 ⚔',
                      style: PixelFonts.label(
                        size: 7,
                        color: PixelColors.textMuted,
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
        style: PixelFonts.label(size: 8, color: PixelColors.bevelLight),
      );

  Widget _miniStat(String label, String val, Color color) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: PixelFonts.label(size: 7, color: PixelColors.textMuted),
          ),
          const SizedBox(width: 3),
          Text(val, style: PixelFonts.label(size: 7, color: color)),
        ],
      );

  Widget _toggleRow(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChange,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: PixelFonts.label(
                    size: 7,
                    color: PixelColors.textBright,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: PixelFonts.body(
                    size: 13,
                    color: PixelColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChange,
            activeThumbColor: PixelColors.gold,
            activeTrackColor: PixelColors.bevelGold.withValues(alpha: 0.5),
            inactiveThumbColor: PixelColors.textMuted,
            inactiveTrackColor: PixelColors.bgCanvas,
          ),
        ],
      ),
    );
  }

  Widget _menuRow(String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Text(label, style: PixelFonts.label(size: 7, color: color)),
            const Spacer(),
            Icon(Icons.chevron_right, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}
