import '../widgets/pixel/pixel_icon.dart';
import 'package:flutter/material.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';

import '../models/avatar_reward.dart';
import '../models/weekly_progress.dart';
import '../models/progression_policy.dart';
import '../providers/gamification_provider.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/player_avatar.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});
  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  bool _saving = false;
  Future<void> _equip(String id) async {
    setState(() => _saving = true);
    try {
      await context.read<GamificationProvider>().equipAvatar(id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not equip avatar. Please retry.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GamificationProvider>();
    final next = game.nextAvatar;
    return Scaffold(
      appBar: RpgAppBar.adaptive(context,
          title: Text('REWARDS', style: PixelFonts.title(size: 12))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PixelCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                Text('PROGRESS BADGES',
                    style: PixelFonts.title(color: PixelColors.gold)),
                const SizedBox(height: 16),
                for (final badge in progressBadges)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '${game.progressBadgeIds.contains(badge.id) ? '★' : '◇'} ${badge.title}',
                                style: PixelFonts.body(
                                    color:
                                        game.progressBadgeIds.contains(badge.id)
                                            ? PixelColors.gold
                                            : PixelColors.textMuted)),
                            const SizedBox(height: 8),
                            Text(badge.description),
                            const SizedBox(height: 8),
                            if (game.progressBadgeIds.contains(badge.id))
                              Text('Unlocked · yours to keep',
                                  style:
                                      PixelFonts.body(color: PixelColors.gold))
                            else ...[
                              Text(
                                  '${(game.badgeProgress[badge.id] ?? 0).floor().clamp(0, badge.id == 'seven_days' ? 7 : badge.id == 'focus_hour' ? 60 : 1)} / ${badge.id == 'seven_days' ? '7 distinct dates' : badge.id == 'focus_hour' ? '60 active Focus minutes' : '1 qualifying record'}'),
                              const SizedBox(height: 8),
                              PixelProgressBar(
                                  value: (game.badgeProgress[badge.id] ?? 0) /
                                      (badge.id == 'seven_days'
                                          ? 7
                                          : badge.id == 'focus_hour'
                                              ? 60
                                              : 1),
                                  fillColor: PixelColors.gold),
                            ]
                          ])),
              ])),
          const SizedBox(height: 24),
          PixelCard(
            goldBorder: true,
            child: Column(
              children: [
                Text(
                  'YOUR ADVENTURE, YOUR HERO',
                  textAlign: TextAlign.center,
                  style: PixelFonts.label(size: 14, color: PixelColors.gold),
                ),
                const SizedBox(height: 12),
                Text(
                  'Earn titles at levels 2 and 5, then avatars every 10 levels through level 50. A 30-minute Focus session earns 75 XP.',
                  textAlign: TextAlign.center,
                  style: PixelFonts.body(size: 17),
                ),
                const SizedBox(height: 12),
                Text(ProgressionPolicy.title(game.level),
                    style: PixelFonts.body(size: 21, color: PixelColors.gold)),
                if (game.level < 10)
                  Text(ProgressionPolicy.nextTitle(game.level),
                      style: PixelFonts.body(size: 16)),
                Text(
                  '${game.unlockedAvatars.length} / ${avatarRewards.length} COLLECTED',
                  style: PixelFonts.label(size: 14, color: PixelColors.emerald),
                ),
                const SizedBox(height: 12),
                if (next != null) ...[
                  PixelProgressBar(
                    value: game.xp / next.requiredXp,
                    fillColor: PixelColors.gold,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${next.requiredXp - game.xp} XP to your level ${next.level} reward',
                    textAlign: TextAlign.center,
                    style: PixelFonts.body(size: 16),
                  ),
                ] else
                  Text(
                    'Collection complete. Keep building your streak!',
                    style: PixelFonts.body(size: 17),
                    textAlign: TextAlign.center,
                  ),
                Text(
                  'Unlocked avatars are yours to keep.',
                  style: PixelFonts.body(
                    size: 16,
                    color: PixelColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _card(
            game,
            'default',
            'Original Hero',
            'Your adventure starts here.',
            true,
          ),
          for (final reward in avatarRewards)
            _card(
              game,
              reward.id,
              reward.name,
              reward.description,
              game.owns(reward.id),
              level: reward.level,
            ),
          for (final id in game.ownedItems.where(
            (id) => const [
              'wizard_duck',
              'cyber_knight',
              'golden_slime',
              'dragon_master',
            ].contains(id),
          ))
            _card(
              game,
              id,
              id.replaceAll('_', ' '),
              'Previously collected avatar.',
              true,
            ),
        ],
      ),
    );
  }

  Widget _card(
    GamificationProvider game,
    String id,
    String name,
    String description,
    bool unlocked, {
    int? level,
  }) {
    final equipped = game.equippedAvatar == id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: PixelCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PlayerAvatar(id: id, size: 84, locked: !unlocked),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (level != null)
                        Text(
                          'LEVEL $level',
                          style: PixelFonts.label(
                            size: 14,
                            color: PixelColors.gold,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(name, style: PixelFonts.body(size: 21)),
                      Text(
                        description,
                        style: PixelFonts.body(
                          size: 16,
                          color: PixelColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (unlocked)
              PixelButton(
                label: equipped ? 'EQUIPPED' : 'EQUIP AVATAR',
                fontSize: 8,
                color: equipped ? PixelColors.bgCanvas : PixelColors.gold,
                textColor:
                    equipped ? PixelColors.emerald : PixelColors.bgCanvas,
                onPressed: equipped || _saving ? null : () => _equip(id),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const PixelIcon(
                    Icons.lock_outline,
                    size: 18,
                    color: PixelColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Reach level $level to unlock',
                      style: PixelFonts.body(
                        size: 16,
                        color: PixelColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
