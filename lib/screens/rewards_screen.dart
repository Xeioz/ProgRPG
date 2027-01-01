import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/avatar_reward.dart';
import '../models/progression_policy.dart';
import '../models/realm_theme.dart';
import '../models/weekly_progress.dart';
import '../providers/gamification_provider.dart';
import '../services/app_sounds.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/craft/rpg_craft.dart';
import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import '../widgets/player_avatar.dart';

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});
  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  bool _saving = false;
  int _tab = 0; // 0 = Avatars & Badges, 1 = Realm Themes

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

  Future<void> _selectBorder(AvatarAuraTier? tier) async {
    if (_saving) return;
    final game = context.read<GamificationProvider>();
    if (tier != null && game.level < tier.minLevel) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Reach Level ${tier.minLevel} to unlock ${tier.name} border.',
          ),
        ),
      );
      return;
    }
    AppSounds.click();
    setState(() => _saving = true);
    try {
      await game.equipAvatarBorder(tier?.tier);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tier == null
                  ? 'Avatar border set to Auto (highest unlocked).'
                  : '${tier.name} border equipped.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update avatar border. Please retry.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _selectTheme(RealmPalette palette) async {
    setState(() => _saving = true);
    try {
      final game = context.read<GamificationProvider>();
      final ok = await game.purchaseTheme(palette);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? '${palette.name} realm active.'
                  : 'Reach Level ${palette.requiredLevel} to unlock ${palette.name}.',
            ),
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
    final palette = context.realm;
    final wide = MediaQuery.sizeOf(context).width >= 820;

    return Scaffold(
      backgroundColor: palette.bgCanvas,
      appBar: RpgAppBar.adaptive(
        context,
        title: Text(
          'REWARDS',
          style: PixelFonts.title(size: 12, color: palette.accent),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          wide ? 24 : 16,
          16,
          wide ? 24 : 16,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          PixelFlexTabs<int>(
            items: const [
              (0, 'Avatars & Badges'),
              (1, 'Realm Themes'),
            ],
            selected: _tab,
            onSelected: (tab) => setState(() => _tab = tab),
          ),
          const SizedBox(height: 18),
          if (_tab == 0) ..._buildAvatarsTab(game, wide),
          if (_tab == 1) ..._buildThemesTab(game, wide),
        ],
      ),
    );
  }

  List<Widget> _buildAvatarsTab(GamificationProvider game, bool wide) {
    final next = game.nextAvatar;
    final palette = context.realm;

    final badgesCard = PixelCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'PROGRESS BADGES',
            style: PixelFonts.title(color: palette.accent),
          ),
          const SizedBox(height: 14),
          for (final badge in progressBadges)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${game.progressBadgeIds.contains(badge.id) ? '★' : '◇'} ${badge.title}',
                    style: PixelFonts.body(
                      color: game.progressBadgeIds.contains(badge.id)
                          ? palette.accent
                          : palette.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    badge.description,
                    style: PixelFonts.body(size: 15, color: palette.textBright),
                  ),
                  const SizedBox(height: 6),
                  if (game.progressBadgeIds.contains(badge.id))
                    Text(
                      'Unlocked · yours to keep',
                      style: PixelFonts.body(size: 14, color: palette.accent),
                    )
                  else ...[
                    Text(
                      '${(game.badgeProgress[badge.id] ?? 0).floor().clamp(0, badge.id == 'seven_days' ? 7 : badge.id == 'focus_hour' ? 60 : 1)} / ${badge.id == 'seven_days' ? '7 distinct dates' : badge.id == 'focus_hour' ? '60 active Focus minutes' : '1 qualifying record'}',
                      style: PixelFonts.body(
                        size: 14,
                        color: palette.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    PixelProgressBar(
                      value: (game.badgeProgress[badge.id] ?? 0) /
                          (badge.id == 'seven_days'
                              ? 7
                              : badge.id == 'focus_hour'
                                  ? 60
                                  : 1),
                      fillColor: palette.accent,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );

    final heroProgressCard = PixelCard(
      goldBorder: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            'YOUR ADVENTURE, YOUR HERO',
            textAlign: TextAlign.center,
            style: PixelFonts.label(size: 14, color: palette.accent),
          ),
          const SizedBox(height: 12),
          Text(
            'Earn titles at levels 2 and 5, then avatars every 10 levels through level 50. A 30-minute Focus session earns 75 XP.',
            textAlign: TextAlign.center,
            style: PixelFonts.body(size: 16, color: palette.textBright),
          ),
          const SizedBox(height: 12),
          Text(
            ProgressionPolicy.title(game.level),
            style: PixelFonts.body(size: 21, color: palette.accent),
          ),
          if (game.level < 10)
            Text(
              ProgressionPolicy.nextTitle(game.level),
              style: PixelFonts.body(size: 16, color: palette.textBright),
            ),
          const SizedBox(height: 4),
          Text(
            '${game.unlockedAvatars.length} / ${avatarRewards.length} COLLECTED',
            style: PixelFonts.label(size: 14, color: PixelColors.emerald),
          ),
          const SizedBox(height: 12),
          if (next != null) ...[
            PixelProgressBar(
              value: game.xp / next.requiredXp,
              fillColor: palette.accent,
            ),
            const SizedBox(height: 8),
            Text(
              '${next.requiredXp - game.xp} XP to your level ${next.level} reward',
              textAlign: TextAlign.center,
              style: PixelFonts.body(size: 15, color: palette.textBright),
            ),
          ] else
            Text(
              'Collection complete. Keep building your streak!',
              style: PixelFonts.body(size: 16, color: palette.textBright),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 6),
          Text(
            'Unlocked avatars are yours to keep.',
            style: PixelFonts.body(size: 14, color: palette.textMuted),
          ),
        ],
      ),
    );

    final craft = context.craft;
    final currentAura = avatarAuraForLevel(
      game.level,
      selectedTier: game.equippedBorderTier,
    );
    final isAutoBorder = game.equippedBorderTier == null;
    final nextAura = nextAvatarAuraForLevel(game.level);
    final auraCard = PixelCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                'AVATAR AURA BORDERS',
                style: PixelFonts.title(color: palette.accent),
              ),
              Text(
                isAutoBorder
                    ? '${currentAura.name.toUpperCase()} (AUTO)'
                    : currentAura.name.toUpperCase(),
                style: PixelFonts.label(size: 13, color: currentAura.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            nextAura == null
                ? 'All borders unlocked! Tap any border below to equip it, or keep Auto for your highest.'
                : 'Tap any unlocked border to wear it anytime. Next unlock: ${nextAura.name} at Level ${nextAura.minLevel}.',
            style: PixelFonts.body(size: 14, color: palette.textMuted),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: RpgCraftButton(
              key: const ValueKey('avatar-border-auto'),
              label: isAutoBorder ? 'Auto (Highest) ✓' : 'Use Auto (Highest)',
              style: isAutoBorder
                  ? RpgButtonStyle.goldActive
                  : RpgButtonStyle.indigoChip,
              compact: true,
              fontSize: 12.5,
              onPressed: _saving || isAutoBorder ? null : () => _selectBorder(null),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final tier in avatarAuraTiers) ...[
                  Builder(builder: (context) {
                    final unlocked = game.level >= tier.minLevel;
                    final equipped = currentAura.tier == tier.tier;
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Semantics(
                        button: true,
                        selected: equipped,
                        label:
                            '${tier.name} border, Level ${tier.minLevel}, ${equipped ? 'equipped' : unlocked ? 'tap to equip' : 'locked'}',
                        child: InkWell(
                          key: ValueKey('avatar-border-tier-${tier.tier}'),
                          borderRadius: BorderRadius.circular(8),
                          onTap: _saving ? null : () => _selectBorder(tier),
                          child: Container(
                            width: 126,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: equipped
                                  ? craft.activeGoldMid.withValues(alpha: 0.18)
                                  : craft.cardIndigoDeep.withValues(alpha: 0.35),
                              border: Border.all(
                                color: equipped
                                    ? craft.goldBright
                                    : unlocked
                                        ? craft.goldDark.withValues(alpha: 0.65)
                                        : palette.border.withValues(alpha: 0.4),
                                width: equipped ? 2.0 : 1.2,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PlayerAvatar(
                                  id: game.equippedAvatar,
                                  size: 72,
                                  locked: !unlocked,
                                  levelOverride: tier.minLevel,
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  height: 16,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      tier.name,
                                      maxLines: 1,
                                      textAlign: TextAlign.center,
                                      style: PixelFonts.label(
                                        size: 11,
                                        color: equipped
                                            ? palette.accent
                                            : unlocked
                                                ? palette.textBright
                                                : palette.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  equipped
                                      ? 'EQUIPPED'
                                      : unlocked
                                          ? 'USE BORDER'
                                          : 'LOCKED · L${tier.minLevel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: PixelFonts.label(
                                    size: 10.5,
                                    color: equipped
                                        ? craft.emeraldLight
                                        : unlocked
                                            ? tier.primary
                                            : palette.textMuted,
                                  ).copyWith(fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    final avatarCards = <Widget>[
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
    ];

    return [
      if (wide)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: heroProgressCard),
            const SizedBox(width: 20),
            Expanded(child: badgesCard),
          ],
        )
      else ...[
        badgesCard,
        const SizedBox(height: 20),
        heroProgressCard,
      ],
      const SizedBox(height: 18),
      auraCard,
      const SizedBox(height: 20),
      LayoutBuilder(
        builder: (context, constraints) {
          final twoCol = constraints.maxWidth >= 700;
          final w = twoCol
              ? (constraints.maxWidth - 18) / 2
              : constraints.maxWidth;
          return Wrap(
            spacing: 18,
            runSpacing: 16,
            children: [
              for (final card in avatarCards) SizedBox(width: w, child: card),
            ],
          );
        },
      ),
    ];
  }

  List<Widget> _buildThemesTab(GamificationProvider game, bool wide) {
    final active = context.realm;
    return [
      Text(
        'REALM THEMES',
        style: PixelFonts.label(size: 14, color: active.accent),
      ),
      const SizedBox(height: 6),
      Text(
        'Switch freely between dark and daytime Parchment palettes. Additional realms unlock naturally as you level up.',
        style: PixelFonts.body(size: 15, color: active.textMuted),
      ),
      const SizedBox(height: 16),
      LayoutBuilder(
        builder: (context, constraints) {
          final twoCol = constraints.maxWidth >= 700;
          final w = twoCol
              ? (constraints.maxWidth - 18) / 2
              : constraints.maxWidth;
          return Wrap(
            spacing: 18,
            runSpacing: 16,
            children: [
              for (final p in realmPalettes)
                SizedBox(
                  width: w,
                  child: _themeCard(game, p, active),
                ),
            ],
          );
        },
      ),
    ];
  }

  Widget _themeCard(
    GamificationProvider game,
    RealmPalette p,
    RealmPalette active,
  ) {
    final unlocked = game.ownsTheme(p);
    final equipped = game.equippedTheme == p.id;
    return PixelCard(
      goldBorder: equipped,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.bgCanvas,
                  border: Border.all(color: p.border, width: 2),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(width: 16, height: 16, color: p.bgCard),
                        const SizedBox(width: 2),
                        Container(width: 16, height: 16, color: p.accent),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(width: 16, height: 16, color: p.secondary),
                        const SizedBox(width: 2),
                        Container(width: 16, height: 16, color: p.textBright),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.requiredLevel == 1
                          ? (p.isLight ? 'DAY MODE' : 'DEFAULT')
                          : 'LEVEL ${p.requiredLevel} UNLOCK',
                      style: PixelFonts.label(size: 14, color: active.accent),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.name,
                      style: PixelFonts.body(
                        size: 19,
                        color: active.textBright,
                      ),
                    ),
                    Text(
                      p.subtitle,
                      style: PixelFonts.body(
                        size: 14,
                        color: active.textMuted,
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
              label: equipped ? 'ACTIVE THEME' : 'APPLY THEME',
              color: equipped ? PixelColors.emerald : active.accent,
              textColor: equipped ? PixelColors.emerald : active.textBright,
              onPressed: _saving || equipped ? null : () => _selectTheme(p),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PixelIcon(
                  Icons.lock_outline,
                  size: 18,
                  color: active.textMuted,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Reach Level ${p.requiredLevel} to unlock',
                    style: PixelFonts.body(size: 15, color: active.textMuted),
                  ),
                ),
              ],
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
    final palette = context.realm;
    return PixelCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PlayerAvatar(
                id: id,
                size: 84,
                locked: !unlocked,
                levelOverride: unlocked ? null : level,
              ),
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
                          color: palette.accent,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      name,
                      style: PixelFonts.body(
                        size: 20,
                        color: palette.textBright,
                      ),
                    ),
                    Text(
                      description,
                      style: PixelFonts.body(
                        size: 15,
                        color: palette.textMuted,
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
              color: equipped ? PixelColors.emerald : palette.accent,
              textColor: equipped ? PixelColors.emerald : palette.textBright,
              onPressed: equipped || _saving ? null : () => _equip(id),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PixelIcon(
                  Icons.lock_outline,
                  size: 18,
                  color: palette.textMuted,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Reach level $level to unlock',
                    style: PixelFonts.body(size: 15, color: palette.textMuted),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
