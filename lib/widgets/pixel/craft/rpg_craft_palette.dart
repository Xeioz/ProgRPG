import 'package:flutter/material.dart';
import '../../../models/realm_theme.dart';

/// Material color tokens for the handcrafted 16-bit pixel-grid RPG UI kit.
/// Every Realm Theme defines its own harmonized luminance & material system
/// (outer frame + interior weave + inset box + boss stone + ink + flora/gems)
/// so no theme ever suffers dark-on-light or material clash.
class RpgCraftPalette {
  final Color outline;
  final Color canvasBg;
  final Color cardIndigo;
  final Color cardIndigoTop;
  final Color cardIndigoDeep;
  final Color cardWeave;

  // Carved wood / forged frame material
  final Color woodDeep;
  final Color woodDark;
  final Color woodMid;
  final Color woodWarm;
  final Color woodHighlight;

  // Inset sub-box ("Next action:") matched to interior luminance
  final Color insetBg;
  final Color insetShadow;
  final Color insetText;

  // Antique brass / gold / bronze trim & braided rope
  final Color goldShadow;
  final Color goldDark;
  final Color goldMid;
  final Color goldBright;
  final Color goldGlow;

  // Luminous active gold plaque
  final Color activeGoldTop;
  final Color activeGoldMid;
  final Color activeGoldBottom;
  final Color activeGoldBorder;
  final Color activeGoldGlow;
  final Color activeGoldInk;

  // Faceted corner gems
  final Color gemDark;
  final Color gemMid;
  final Color gemBright;
  final Color gemSpec;

  // Pixel plants / vines / moss (or molten ember tendrils on Ember Forge)
  final Color vineOutline;
  final Color vineDark;
  final Color vineMid;
  final Color vineBright;

  // Weathered dungeon stone / sunlit limestone / temple stone / basalt
  final Color stoneOutline;
  final Color stoneDark;
  final Color stoneMid;
  final Color stoneLight;
  final Color stoneHighlight;
  final Color stoneText;
  final Color stoneBarEmpty;

  // Crimson velvet ambush & jeweled badges
  final Color crimsonDark;
  final Color crimsonMid;
  final Color crimsonLight;
  final Color crimsonBright;

  // 3D primary CTA (harmonized per realm)
  final Color emeraldOutline;
  final Color emeraldDark;
  final Color emeraldMid;
  final Color emeraldLight;
  final Color emeraldSpec;
  final Color ctaText;

  // Bounty parchment & speech bubble
  final Color bountyBase;
  final Color bountyLight;
  final Color bountyDark;
  final Color speechCream;
  final Color speechEdge;
  final Color speechShadow;

  // Text ink on wood headers, buttons & dock
  final Color woodTextPrimary;
  final Color woodTextMuted;
  final Color dockActiveText;
  final Color woodTextShadow;
  final bool isLight;

  /// Backwards-compatible alias for golden/primary wood ink.
  Color get woodTextGold => woodTextPrimary;

  const RpgCraftPalette({
    required this.outline,
    required this.canvasBg,
    required this.cardIndigo,
    required this.cardIndigoTop,
    required this.cardIndigoDeep,
    required this.cardWeave,
    required this.woodDeep,
    required this.woodDark,
    required this.woodMid,
    required this.woodWarm,
    required this.woodHighlight,
    required this.insetBg,
    required this.insetShadow,
    required this.insetText,
    required this.goldShadow,
    required this.goldDark,
    required this.goldMid,
    required this.goldBright,
    required this.goldGlow,
    required this.activeGoldTop,
    required this.activeGoldMid,
    required this.activeGoldBottom,
    required this.activeGoldBorder,
    required this.activeGoldGlow,
    required this.activeGoldInk,
    required this.gemDark,
    required this.gemMid,
    required this.gemBright,
    required this.gemSpec,
    required this.vineOutline,
    required this.vineDark,
    required this.vineMid,
    required this.vineBright,
    required this.stoneOutline,
    required this.stoneDark,
    required this.stoneMid,
    required this.stoneLight,
    required this.stoneHighlight,
    required this.stoneText,
    required this.stoneBarEmpty,
    required this.crimsonDark,
    required this.crimsonMid,
    required this.crimsonLight,
    required this.crimsonBright,
    required this.emeraldOutline,
    required this.emeraldDark,
    required this.emeraldMid,
    required this.emeraldLight,
    required this.emeraldSpec,
    required this.ctaText,
    required this.bountyBase,
    required this.bountyLight,
    required this.bountyDark,
    required this.speechCream,
    required this.speechEdge,
    required this.speechShadow,
    required this.woodTextPrimary,
    required this.woodTextMuted,
    required this.dockActiveText,
    required this.woodTextShadow,
    required this.isLight,
  });

  /// 1. MIDNIGHT GUILD — Deep twilight indigo, warm carved oak, antique gold,
  ///    sapphire corner gems & lush medieval vines (matches your 9 references).
  static const midnightGuild = RpgCraftPalette(
    outline: Color(0xFF0B0A14),
    canvasBg: Color(0xFF131222),
    cardIndigo: Color(0xFF211F3A),
    cardIndigoTop: Color(0xFF2A2748),
    cardIndigoDeep: Color(0xFF16142A),
    cardWeave: Color(0xFF282545),
    woodDeep: Color(0xFF2B170C),
    woodDark: Color(0xFF472A17),
    woodMid: Color(0xFF603A21),
    woodWarm: Color(0xFF82532F),
    woodHighlight: Color(0xFFA87446),
    insetBg: Color(0xFF392112),
    insetShadow: Color(0xFF241309),
    insetText: Color(0xFFF6C85E),
    goldShadow: Color(0xFF4A2E14),
    goldDark: Color(0xFF7D5224),
    goldMid: Color(0xFFB8843C),
    goldBright: Color(0xFFE0B660),
    goldGlow: Color(0xFFF6D678),
    activeGoldTop: Color(0xFFF6C856),
    activeGoldMid: Color(0xFFD9932B),
    activeGoldBottom: Color(0xFF9E5F16),
    activeGoldBorder: Color(0xFFFFE58A),
    activeGoldGlow: Color(0xFFF2AE35),
    activeGoldInk: Color(0xFF2B1707),
    gemDark: Color(0xFF154E8A),
    gemMid: Color(0xFF2B92DF),
    gemBright: Color(0xFF74DCFF),
    gemSpec: Color(0xFFEAFBFF),
    vineOutline: Color(0xFF0E1E12),
    vineDark: Color(0xFF234D26),
    vineMid: Color(0xFF3F7D37),
    vineBright: Color(0xFF6BA84B),
    stoneOutline: Color(0xFF141513),
    stoneDark: Color(0xFF33342F),
    stoneMid: Color(0xFF4B4C45),
    stoneLight: Color(0xFF66685E),
    stoneHighlight: Color(0xFF84877B),
    stoneText: Color(0xFFF6F2E8),
    stoneBarEmpty: Color(0xFF262724),
    crimsonDark: Color(0xFF461019),
    crimsonMid: Color(0xFF651825),
    crimsonLight: Color(0xFF822232),
    crimsonBright: Color(0xFFA62F42),
    emeraldOutline: Color(0xFF0A2413),
    emeraldDark: Color(0xFF13642D),
    emeraldMid: Color(0xFF1E9B45),
    emeraldLight: Color(0xFF40C964),
    emeraldSpec: Color(0xFF8BED9F),
    ctaText: Color(0xFFFFFDF7),
    bountyBase: Color(0xFF8C6E4C),
    bountyLight: Color(0xFFA1825D),
    bountyDark: Color(0xFF6D5236),
    speechCream: Color(0xFFEAD7B0),
    speechEdge: Color(0xFFCBB081),
    speechShadow: Color(0xFF9C7F54),
    woodTextPrimary: Color(0xFFF6C85E),
    woodTextMuted: Color(0xFFD6C2A3),
    dockActiveText: Color(0xFFFFE27D),
    woodTextShadow: Color(0xCC180D06),
    isLight: false,
  );

  /// 2. PARCHMENT LIGHT — Sunlit guild tome! Light honey-birch & aged sandstone
  ///    frames paired with warm ivory vellum interiors, soft tan insets, and
  ///    sunlit limestone stone — zero heavy dark-chocolate clash!
  static const parchmentLight = RpgCraftPalette(
    outline: Color(0xFF4D351F),
    canvasBg: Color(0xFFEDE2CA),
    cardIndigo: Color(0xFFFAF3E3),
    cardIndigoTop: Color(0xFFFFFAF0),
    cardIndigoDeep: Color(0xFFE8DAC0),
    cardWeave: Color(0xFFF2E8D2),
    woodDeep: Color(0xFF8C6539),
    woodDark: Color(0xFFC59E69),
    woodMid: Color(0xFFD6B27D),
    woodWarm: Color(0xFFE5C794),
    woodHighlight: Color(0xFFF5E1B8),
    insetBg: Color(0xFFEBDCBC),
    insetShadow: Color(0xFFD7C29B),
    insetText: Color(0xFF3E2611),
    goldShadow: Color(0xFF7B5628),
    goldDark: Color(0xFFA6793D),
    goldMid: Color(0xFFCFA056),
    goldBright: Color(0xFFECD08B),
    goldGlow: Color(0xFFF8E19E),
    activeGoldTop: Color(0xFFF9D466),
    activeGoldMid: Color(0xFFE3A638),
    activeGoldBottom: Color(0xFFB3741E),
    activeGoldBorder: Color(0xFFFFF0AC),
    activeGoldGlow: Color(0xFFE5A42A),
    activeGoldInk: Color(0xFF2B1707),
    gemDark: Color(0xFF1A687F),
    gemMid: Color(0xFF30A0BD),
    gemBright: Color(0xFF72D4EA),
    gemSpec: Color(0xFFECFCFF),
    vineOutline: Color(0xFF264724),
    vineDark: Color(0xFF387434),
    vineMid: Color(0xFF59A246),
    vineBright: Color(0xFF8BD062),
    stoneOutline: Color(0xFF585245),
    stoneDark: Color(0xFF9C9586),
    stoneMid: Color(0xFFB8B1A2),
    stoneLight: Color(0xFFCFC9BA),
    stoneHighlight: Color(0xFFE4DFD2),
    stoneText: Color(0xFF2B241B),
    stoneBarEmpty: Color(0xFF8A8374),
    crimsonDark: Color(0xFF5B1722),
    crimsonMid: Color(0xFF7C202F),
    crimsonLight: Color(0xFF982B3D),
    crimsonBright: Color(0xFFB8394D),
    // Warm sunlit olive-emerald CTA (illuminated manuscript ink, zero neon!)
    emeraldOutline: Color(0xFF263B1E),
    emeraldDark: Color(0xFF335C2B),
    emeraldMid: Color(0xFF4C803F),
    emeraldLight: Color(0xFF6EA35B),
    emeraldSpec: Color(0xFFB6DE9D),
    ctaText: Color(0xFFFFF8E6),
    bountyBase: Color(0xFFE9D8B8),
    bountyLight: Color(0xFFF5E9CF),
    bountyDark: Color(0xFFCDB78F),
    speechCream: Color(0xFFFFF8E8),
    speechEdge: Color(0xFFD7BE90),
    speechShadow: Color(0xFFA98C5E),
    woodTextPrimary: Color(0xFF331F0D),
    woodTextMuted: Color(0xFF5C4026),
    dockActiveText: Color(0xFF2B1707),
    woodTextShadow: Color(0x55FFF5D6),
    isLight: true,
  );

  /// 3. FOREST SHRINE — Ancient mossy cedar & temple-wood sanctuary, deep pine
  ///    interiors, glowing jade gems, and rich botanical vines.
  static const forestShrine = RpgCraftPalette(
    outline: Color(0xFF07100B),
    canvasBg: Color(0xFF0E1A14),
    cardIndigo: Color(0xFF162820),
    cardIndigoTop: Color(0xFF1F362B),
    cardIndigoDeep: Color(0xFF0F1D17),
    cardWeave: Color(0xFF1C3227),
    woodDeep: Color(0xFF1D1A11),
    woodDark: Color(0xFF342E1D),
    woodMid: Color(0xFF494128),
    woodWarm: Color(0xFF635634),
    woodHighlight: Color(0xFF8A794C),
    insetBg: Color(0xFF1F3124),
    insetShadow: Color(0xFF132017),
    insetText: Color(0xFFF2D26B),
    goldShadow: Color(0xFF46421B),
    goldDark: Color(0xFF756E2E),
    goldMid: Color(0xFFB3A249),
    goldBright: Color(0xFFE0CE72),
    goldGlow: Color(0xFFF8E58B),
    activeGoldTop: Color(0xFFF0D266),
    activeGoldMid: Color(0xFFCDA233),
    activeGoldBottom: Color(0xFF8E6C18),
    activeGoldBorder: Color(0xFFFFEC9E),
    activeGoldGlow: Color(0xFFE6BD42),
    activeGoldInk: Color(0xFF1E1A08),
    gemDark: Color(0xFF106444),
    gemMid: Color(0xFF28B579),
    gemBright: Color(0xFF6CEEB2),
    gemSpec: Color(0xFFE8FFF4),
    vineOutline: Color(0xFF092011),
    vineDark: Color(0xFF21602B),
    vineMid: Color(0xFF42A044),
    vineBright: Color(0xFF7AE060),
    stoneOutline: Color(0xFF0E1612),
    stoneDark: Color(0xFF29362F),
    stoneMid: Color(0xFF3E5046),
    stoneLight: Color(0xFF586F62),
    stoneHighlight: Color(0xFF769182),
    stoneText: Color(0xFFF1F7EE),
    stoneBarEmpty: Color(0xFF1F2B24),
    crimsonDark: Color(0xFF47121A),
    crimsonMid: Color(0xFF661A26),
    crimsonLight: Color(0xFF832433),
    crimsonBright: Color(0xFFA63042),
    emeraldOutline: Color(0xFF092116),
    emeraldDark: Color(0xFF135E3A),
    emeraldMid: Color(0xFF21925C),
    emeraldLight: Color(0xFF42BF80),
    emeraldSpec: Color(0xFF93F2BE),
    ctaText: Color(0xFFF4FFF8),
    bountyBase: Color(0xFF766949),
    bountyLight: Color(0xFF8D7E5A),
    bountyDark: Color(0xFF5B5036),
    speechCream: Color(0xFFE7DAB6),
    speechEdge: Color(0xFFC5B386),
    speechShadow: Color(0xFF95835B),
    woodTextPrimary: Color(0xFFF3D46D),
    woodTextMuted: Color(0xFFC3D5C1),
    dockActiveText: Color(0xFFF8E58B),
    woodTextShadow: Color(0xCC0D160E),
    isLight: false,
  );

  /// 4. EMBER FORGE — Hammered dark iron & forged bronze foundry, volcanic
  ///    charcoal-plum interiors, ruby-ember corner gems, and glowing cinders.
  static const emberForge = RpgCraftPalette(
    outline: Color(0xFF0D080A),
    canvasBg: Color(0xFF170F13),
    cardIndigo: Color(0xFF27191E),
    cardIndigoTop: Color(0xFF332128),
    cardIndigoDeep: Color(0xFF1B1115),
    cardWeave: Color(0xFF301F25),
    woodDeep: Color(0xFF221312),
    woodDark: Color(0xFF3B221E),
    woodMid: Color(0xFF522F28),
    woodWarm: Color(0xFF734033),
    woodHighlight: Color(0xFF9C5D47),
    insetBg: Color(0xFF341C19),
    insetShadow: Color(0xFF20100E),
    insetText: Color(0xFFFFC168),
    goldShadow: Color(0xFF5A2A16),
    goldDark: Color(0xFF944C26),
    goldMid: Color(0xFFD47B3D),
    goldBright: Color(0xFFF5AB64),
    goldGlow: Color(0xFFFFCA7E),
    activeGoldTop: Color(0xFFFFC05A),
    activeGoldMid: Color(0xFFE38028),
    activeGoldBottom: Color(0xFFA34B14),
    activeGoldBorder: Color(0xFFFFDC8F),
    activeGoldGlow: Color(0xFFFF9630),
    activeGoldInk: Color(0xFF2C1208),
    gemDark: Color(0xFF941B29),
    gemMid: Color(0xFFE33D48),
    gemBright: Color(0xFFFF8575),
    gemSpec: Color(0xFFFFEEE8),
    // Glowing volcanic ember tendrils & sparks harmonizing with Ember Forge!
    vineOutline: Color(0xFF2B100C),
    vineDark: Color(0xFF8C2B16),
    vineMid: Color(0xFFD65420),
    vineBright: Color(0xFFFF9F38),
    stoneOutline: Color(0xFF140F11),
    stoneDark: Color(0xFF342B2E),
    stoneMid: Color(0xFF4C4044),
    stoneLight: Color(0xFF68585E),
    stoneHighlight: Color(0xFF88757C),
    stoneText: Color(0xFFFAF0EB),
    stoneBarEmpty: Color(0xFF251D20),
    crimsonDark: Color(0xFF4A0E17),
    crimsonMid: Color(0xFF6E1624),
    crimsonLight: Color(0xFF8C2031),
    crimsonBright: Color(0xFFB52E42),
    // Molten forged ember CTA harmonizing with Ember Forge!
    emeraldOutline: Color(0xFF290D07),
    emeraldDark: Color(0xFF872B12),
    emeraldMid: Color(0xFFC74B1E),
    emeraldLight: Color(0xFFEA723A),
    emeraldSpec: Color(0xFFFFB870),
    ctaText: Color(0xFFFFF6EC),
    bountyBase: Color(0xFF85614A),
    bountyLight: Color(0xFF9B745B),
    bountyDark: Color(0xFF664835),
    speechCream: Color(0xFFEBD3B0),
    speechEdge: Color(0xFFCCA97E),
    speechShadow: Color(0xFF9E7B54),
    woodTextPrimary: Color(0xFFFFC168),
    woodTextMuted: Color(0xFFD6B9B4),
    dockActiveText: Color(0xFFFFCA7E),
    woodTextShadow: Color(0xCC1C0C08),
    isLight: false,
  );

  static RpgCraftPalette forRealm(RealmPalette realm) => switch (realm.id) {
        'parchment_guild' => parchmentLight,
        'forest_shrine' => forestShrine,
        'ember_forge' => emberForge,
        _ => midnightGuild,
      };
}

extension RpgCraftContext on BuildContext {
  RpgCraftPalette get craft => RpgCraftPalette.forRealm(realm);
}
