import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/gamification_provider.dart';
import '../theme/pixel_theme.dart';

// ──────────────────────────────────────────────────────────────────────────────
// SHOP SCREEN — Tab 3: The Bazaar
// ──────────────────────────────────────────────────────────────────────────────
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  String _activeCategory = 'avatars';

  static const _categories = [
    {'id': 'avatars', 'label': '👤 AVATARS'},
    {'id': 'themes', 'label': '🎨 THEMES'},
    {'id': 'boosters', 'label': '🧪 BOOSTERS'},
    {'id': 'realworld', 'label': '🎟 REAL-WORLD'},
  ];

  // ── Shop Catalogue ────────────────────────────────────────────────────────
  static const _items = {
    'avatars': [
      {
        'id': 'wizard_duck',
        'name': 'Wizard Duck',
        'emoji': '🦆',
        'price': 500,
        'rarity': 'Common',
        'desc': 'A duck in a wizard hat'
      },
      {
        'id': 'cyber_knight',
        'name': 'Cyberpunk Knight',
        'emoji': '🤖',
        'price': 800,
        'rarity': 'Rare',
        'desc': 'Neon armor for champions'
      },
      {
        'id': 'golden_slime',
        'name': 'Golden Slime',
        'emoji': '💛',
        'price': 1200,
        'rarity': 'Rare',
        'desc': 'Rare slime companion'
      },
      {
        'id': 'dragon_master',
        'name': 'Dragon Master',
        'emoji': '🐉',
        'price': 2500,
        'rarity': 'Legendary',
        'desc': 'Ultimate hero form'
      },
    ],
    'themes': [
      {
        'id': 'gameboy_classic',
        'name': 'Game Boy Classic',
        'emoji': '🟩',
        'price': 600,
        'rarity': 'Common',
        'desc': 'Monochrome green retro'
      },
      {
        'id': 'cyberpunk_neon',
        'name': 'Cyberpunk Neon',
        'emoji': '💜',
        'price': 1000,
        'rarity': 'Rare',
        'desc': 'Purple / cyan neon skin'
      },
      {
        'id': 'minecraft_wood',
        'name': 'Minecraft Wood',
        'emoji': '🪵',
        'price': 1200,
        'rarity': 'Rare',
        'desc': 'Parchment & oak panels'
      },
    ],
    'boosters': [
      {
        'id': 'streak_freeze',
        'name': 'Streak Freeze',
        'emoji': '🧪',
        'price': 300,
        'rarity': 'Common',
        'desc': 'Protects streak for 1 day'
      },
      {
        'id': 'double_xp',
        'name': 'Double XP Scroll',
        'emoji': '📜',
        'price': 500,
        'rarity': 'Rare',
        'desc': 'Double XP for 24 hours'
      },
      {
        'id': 'rest_day',
        'name': 'Rest Day Pass',
        'emoji': '☕',
        'price': 700,
        'rarity': 'Common',
        'desc': 'Skip dailies without penalty'
      },
    ],
    'realworld': [
      {
        'id': 'gaming_pass',
        'name': '1-Hr Gaming Pass',
        'emoji': '🎮',
        'price': 400,
        'rarity': 'Common',
        'desc': '1 full hour of gaming'
      },
      {
        'id': 'boba_tea',
        'name': 'Boba / Cheat Meal',
        'emoji': '🧋',
        'price': 800,
        'rarity': 'Common',
        'desc': 'Guilt-free treat!'
      },
      {
        'id': 'buy_gadget',
        'name': 'New Gadget Budget',
        'emoji': '💻',
        'price': 2000,
        'rarity': 'Rare',
        'desc': 'Buy yourself something nice'
      },
    ],
  };

  @override
  Widget build(BuildContext context) {
    final gam = context.watch<GamificationProvider>();
    final items = _items[_activeCategory] ?? [];

    return Scaffold(
      backgroundColor: PixelColors.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header: Gold Purse ───────────────────────────────────────
            _buildPurseHeader(gam.gold),

            // ── Category Pills ───────────────────────────────────────────
            _buildCategoryPills(),

            // ── Item Grid ────────────────────────────────────────────────
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: MediaQuery.sizeOf(context).width < 360 ? 0.60 : 0.78,
                ),
                itemCount: items.length,
                itemBuilder: (_, i) => _buildItemCard(context, items[i], gam),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPurseHeader(int gold) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: PixelColors.bgCardDark,
        border:
            Border(bottom: BorderSide(color: PixelColors.bevelGold, width: 2)),
      ),
      child: Row(
        children: [
          Expanded(child: Text('🛒 THE BAZAAR',
              style: PixelFonts.title(size: 11, color: PixelColors.gold))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: PixelColors.gold.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: PixelColors.gold, width: 1.5),
            ),
            child: Row(
              children: [
                const Text('🪙', style: TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text('$gold GOLD',
                    style: PixelFonts.label(size: 9, color: PixelColors.gold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPills() {
    return Container(
      height: 52,
      color: PixelColors.bgCardDark,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final cat = _categories[i];
          final active = _activeCategory == cat['id'];
          return GestureDetector(
            onTap: () => setState(() => _activeCategory = cat['id']!),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: active
                    ? PixelColors.gold.withValues(alpha: 0.2)
                    : PixelColors.bgCanvas,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? PixelColors.gold : PixelColors.bevelDark,
                  width: active ? 2 : 1.5,
                ),
              ),
              child: Text(
                cat['label']!,
                style: PixelFonts.label(
                  size: 7,
                  color: active ? PixelColors.gold : PixelColors.textMuted,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildItemCard(BuildContext context, Map<String, dynamic> item,
      GamificationProvider gam) {
    final id = item['id'] as String;
    final price = item['price'] as int;
    final rarity = item['rarity'] as String;
    final owned = gam.owns(id);
    final canAfford = gam.gold >= price;

    final rarityColor = rarity == 'Legendary'
        ? PixelColors.gold
        : rarity == 'Rare'
            ? PixelColors.xpBlueBright
            : PixelColors.rarityCommon;

    return Container(
      decoration: BoxDecoration(
        color: PixelColors.bgCard,
        borderRadius: BorderRadius.circular(8),
        border:
            Border.all(color: rarityColor.withValues(alpha: 0.6), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: rarityColor.withValues(alpha: 0.15),
              blurRadius: 8,
              spreadRadius: 1),
          const BoxShadow(
              color: PixelColors.bevelDark,
              offset: Offset(2, 2),
              blurRadius: 0),
        ],
      ),
      child: Column(
        children: [
          // Icon frame
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: rarityColor.withValues(alpha: 0.08),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(7)),
            ),
            child: Column(
              children: [
                Text(item['emoji'] as String,
                    style: const TextStyle(fontSize: 36)),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: rarityColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: rarityColor, width: 1),
                  ),
                  child: Text(rarity.toUpperCase(),
                      style: PixelFonts.label(size: 5, color: rarityColor)),
                ),
              ],
            ),
          ),

          // Info
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  (item['name'] as String).toUpperCase(),
                  style:
                      PixelFonts.label(size: 6, color: PixelColors.textBright),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                ),
                const SizedBox(height: 4),
                Text(
                  item['desc'] as String,
                  style:
                      PixelFonts.body(size: 12, color: PixelColors.textMuted),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                // Action button
                _buildBuyButton(
                    context, id, price, owned, canAfford, gam, rarity),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBuyButton(BuildContext context, String id, int price, bool owned,
      bool canAfford, GamificationProvider gam, String rarity) {
    if (owned) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: PixelColors.emerald.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: PixelColors.emerald),
        ),
        child: Text('✓ OWNED',
            style: PixelFonts.label(size: 6, color: PixelColors.emerald),
            textAlign: TextAlign.center),
      );
    }

    if (!canAfford) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: PixelColors.bgCanvas,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: PixelColors.bevelDark),
        ),
        child: Text('🔒 $price G',
            style: PixelFonts.label(size: 6, color: PixelColors.textMuted),
            textAlign: TextAlign.center),
      );
    }

    return GestureDetector(
      onTap: () async {
        final ok = await gam.purchase(id, price);
        if (!context.mounted) return;
        if (ok) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            backgroundColor: PixelColors.emerald,
            content:
                Text('🪙 Item purchased!', style: PixelFonts.label(size: 9)),
          ));
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: PixelColors.gold.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: PixelColors.gold, width: 1.5),
        ),
        child: Text('🪙 BUY $price G',
            style: PixelFonts.label(size: 6, color: PixelColors.gold),
            textAlign: TextAlign.center),
      ),
    );
  }
}
