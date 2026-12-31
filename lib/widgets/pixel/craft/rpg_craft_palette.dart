import 'package:flutter/material.dart';
import '../../../models/realm_theme.dart';

/// Material color tokens for the handcrafted 16-bit pixel-grid RPG UI kit.
/// Midnight Guild matches the 9 reference mockups 1:1; Parchment Light,
/// Forest Shrine, and Ember Forge adapt harmoniously without hardcoded clash.
class RpgCraftPalette {
  final Color outline;
  final Color canvasBg;
  final Color cardIndigo;
  final Color cardIndigoTop;
  final Color cardIndigoDeep;

  // Carved oak / mahogany wood
  final Color woodDeep;
  final Color woodDark;
  final Color woodMid;
  final Color woodWarm;
  final Color woodHighlight;

  // Antique brass / gold trim & braided rope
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

  // Faceted corner gems (sapphire in Midnight Guild)
  final Color gemDark;
  final Color gemMid;
  final Color gemBright;
  final Color gemSpec;

  // Pixel vines & moss
  final Color vineOutline;
  final Color vineDark;
  final Color vineMid;
  final Color vineBright;

  // Weathered dungeon stone
  final Color stoneOutline;
  final Color stoneDark;
  final Color stoneMid;
  final Color stoneLight;
  final Color stoneHighlight;

  // Crimson velvet ambush & jeweled badges
  final Color crimsonDark;
  final Color crimsonMid;
  final Color crimsonLight;
  final Color crimsonBright;

  // 3D emerald CTA
  final Color emeraldOutline;
  final Color emeraldDark;
  final Color emeraldMid;
  final Color emeraldLight;
  final Color emeraldSpec;

  // Bounty parchment & speech bubble
  final Color bountyBase;
  final Color bountyLight;
  final Color bountyDark;
  final Color speechCream;
  final Color speechEdge;
  final Color speechShadow;

  // Wood/Gold text ink
  final Color woodTextGold;
  final Color woodTextMuted;
  final bool isLight;

  const RpgCraftPalette({
    required this.outline,
    required this.canvasBg,
    required this.cardIndigo,
    required this.cardIndigoTop,
    required this.cardIndigoDeep,
    required this.woodDeep,
    required this.woodDark,
    required this.woodMid,
    required this.woodWarm,
    required this.woodHighlight,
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
    required this.crimsonDark,
    required this.crimsonMid,
    required this.crimsonLight,
    required this.crimsonBright,
    required this.emeraldOutline,
    required this.emeraldDark,
    required this.emeraldMid,
    required this.emeraldLight,
    required this.emeraldSpec,
    required this.bountyBase,
    required this.bountyLight,
    required this.bountyDark,
    required this.speechCream,
    required this.speechEdge,
    required this.speechShadow,
    required this.woodTextGold,
    required this.woodTextMuted,
    required this.isLight,
  });

  static const midnightGuild = RpgCraftPalette(
    outline: Color(0xFF0B0A14),
    canvasBg: Color(0xFF131222),
    cardIndigo: Color(0xFF22203B),
    cardIndigoTop: Color(0xFF2A2748),
    cardIndigoDeep: Color(0xFF18162C),
    woodDeep: Color(0xFF2C180D),
    woodDark: Color(0xFF472A17),
    woodMid: Color(0xFF5E3920),
    woodWarm: Color(0xFF7B4F2C),
    woodHighlight: Color(0xFFA06E40),
    goldShadow: Color(0xFF573715),
    goldDark: Color(0xFF8C5D26),
    goldMid: Color(0xFFC9913F),
    goldBright: Color(0xFFEEC567),
    goldGlow: Color(0xFFFFDE73),
    activeGoldTop: Color(0xFFFAD05A),
    activeGoldMid: Color(0xFFE09A2B),
    activeGoldBottom: Color(0xFFA46314),
    activeGoldBorder: Color(0xFFFFE98F),
    activeGoldGlow: Color(0xFFFFB733),
    activeGoldInk: Color(0xFF2B1707),
    gemDark: Color(0xFF154E8A),
    gemMid: Color(0xFF2B92DF),
    gemBright: Color(0xFF74DCFF),
    gemSpec: Color(0xFFEAFBFF),
    vineOutline: Color(0xFF112615),
    vineDark: Color(0xFF285C2A),
    vineMid: Color(0xFF4A9238),
    vineBright: Color(0xFF7EC850),
    stoneOutline: Color(0xFF141513),
    stoneDark: Color(0xFF33342F),
    stoneMid: Color(0xFF4B4C45),
    stoneLight: Color(0xFF66685E),
    stoneHighlight: Color(0xFF84877B),
    crimsonDark: Color(0xFF461019),
    crimsonMid: Color(0xFF651825),
    crimsonLight: Color(0xFF822232),
    crimsonBright: Color(0xFFA62F42),
    emeraldOutline: Color(0xFF0A2413),
    emeraldDark: Color(0xFF146E31),
    emeraldMid: Color(0xFF22A84B),
    emeraldLight: Color(0xFF46D46C),
    emeraldSpec: Color(0xFF96F5AA),
    bountyBase: Color(0xFF8C6E4C),
    bountyLight: Color(0xFFA1825D),
    bountyDark: Color(0xFF6D5236),
    speechCream: Color(0xFFEAD7B0),
    speechEdge: Color(0xFFCBB081),
    speechShadow: Color(0xFF9C7F54),
    woodTextGold: Color(0xFFF5C65C),
    woodTextMuted: Color(0xFFD6C2A3),
    isLight: false,
  );

  static const parchmentLight = RpgCraftPalette(
    outline: Color(0xFF352417),
    canvasBg: Color(0xFFF2EAD7),
    cardIndigo: Color(0xFFFBF5E7),
    cardIndigoTop: Color(0xFFFFFBF2),
    cardIndigoDeep: Color(0xFFEBE0C8),
    woodDeep: Color(0xFF3E2616),
    woodDark: Color(0xFF5D3A21),
    woodMid: Color(0xFF764C2C),
    woodWarm: Color(0xFF94643B),
    woodHighlight: Color(0xFFB78452),
    goldShadow: Color(0xFF64431D),
    goldDark: Color(0xFF966931),
    goldMid: Color(0xFFC49248),
    goldBright: Color(0xFFE4BC6C),
    goldGlow: Color(0xFFF2CF77),
    activeGoldTop: Color(0xFFF5C854),
    activeGoldMid: Color(0xFFD89228),
    activeGoldBottom: Color(0xFF9F5E14),
    activeGoldBorder: Color(0xFFFFE58A),
    activeGoldGlow: Color(0xFFE69F24),
    activeGoldInk: Color(0xFF2B1707),
    gemDark: Color(0xFF175B78),
    gemMid: Color(0xFF2A91B5),
    gemBright: Color(0xFF6ACCE6),
    gemSpec: Color(0xFFE8FAFF),
    vineOutline: Color(0xFF1E3A1E),
    vineDark: Color(0xFF2E682E),
    vineMid: Color(0xFF4D9441),
    vineBright: Color(0xFF7EC258),
    stoneOutline: Color(0xFF2B2A28),
    stoneDark: Color(0xFF52504B),
    stoneMid: Color(0xFF6D6B65),
    stoneLight: Color(0xFF8A8780),
    stoneHighlight: Color(0xFFA9A59D),
    crimsonDark: Color(0xFF5B1722),
    crimsonMid: Color(0xFF7C202F),
    crimsonLight: Color(0xFF982B3D),
    crimsonBright: Color(0xFFB8394D),
    emeraldOutline: Color(0xFF12331D),
    emeraldDark: Color(0xFF1A7A3A),
    emeraldMid: Color(0xFF27AD52),
    emeraldLight: Color(0xFF4CD474),
    emeraldSpec: Color(0xFF9DF2B0),
    bountyBase: Color(0xFFE8D8B8),
    bountyLight: Color(0xFFF4E8CE),
    bountyDark: Color(0xFFCBB68E),
    speechCream: Color(0xFFFFF8E8),
    speechEdge: Color(0xFFD7BE90),
    speechShadow: Color(0xFFA98C5E),
    woodTextGold: Color(0xFFFFDE82),
    woodTextMuted: Color(0xFFEBDCC2),
    isLight: true,
  );

  static const forestShrine = RpgCraftPalette(
    outline: Color(0xFF07100B),
    canvasBg: Color(0xFF101D17),
    cardIndigo: Color(0xFF182A22),
    cardIndigoTop: Color(0xFF20372C),
    cardIndigoDeep: Color(0xFF111F19),
    woodDeep: Color(0xFF23170D),
    woodDark: Color(0xFF3E2918),
    woodMid: Color(0xFF543922),
    woodWarm: Color(0xFF6F4D2F),
    woodHighlight: Color(0xFF946C43),
    goldShadow: Color(0xFF4A3D18),
    goldDark: Color(0xFF7C662B),
    goldMid: Color(0xFFB89844),
    goldBright: Color(0xFFE2C46B),
    goldGlow: Color(0xFFF7DC7E),
    activeGoldTop: Color(0xFFF3CC5E),
    activeGoldMid: Color(0xFFD69B2E),
    activeGoldBottom: Color(0xFF996717),
    activeGoldBorder: Color(0xFFFFE796),
    activeGoldGlow: Color(0xFFEAB338),
    activeGoldInk: Color(0xFF211708),
    gemDark: Color(0xFF126347),
    gemMid: Color(0xFF29B379),
    gemBright: Color(0xFF6CE8AE),
    gemSpec: Color(0xFFE6FFF2),
    vineOutline: Color(0xFF0B2212),
    vineDark: Color(0xFF225C2B),
    vineMid: Color(0xFF429842),
    vineBright: Color(0xFF76D45C),
    stoneOutline: Color(0xFF101613),
    stoneDark: Color(0xFF2D3833),
    stoneMid: Color(0xFF44524B),
    stoneLight: Color(0xFF5F7067),
    stoneHighlight: Color(0xFF7E9287),
    crimsonDark: Color(0xFF47121A),
    crimsonMid: Color(0xFF661A26),
    crimsonLight: Color(0xFF832433),
    crimsonBright: Color(0xFFA63042),
    emeraldOutline: Color(0xFF092413),
    emeraldDark: Color(0xFF157235),
    emeraldMid: Color(0xFF25B052),
    emeraldLight: Color(0xFF4CD976),
    emeraldSpec: Color(0xFF9AF7B4),
    bountyBase: Color(0xFF7A6848),
    bountyLight: Color(0xFF8F7B58),
    bountyDark: Color(0xFF5F4F35),
    speechCream: Color(0xFFE7DAB6),
    speechEdge: Color(0xFFC5B386),
    speechShadow: Color(0xFF95835B),
    woodTextGold: Color(0xFFF3CE68),
    woodTextMuted: Color(0xFFC4D4C3),
    isLight: false,
  );

  static const emberForge = RpgCraftPalette(
    outline: Color(0xFF0E080A),
    canvasBg: Color(0xFF1A1115),
    cardIndigo: Color(0xFF2A1B20),
    cardIndigoTop: Color(0xFF352228),
    cardIndigoDeep: Color(0xFF1F1317),
    woodDeep: Color(0xFF24120F),
    woodDark: Color(0xFF422119),
    woodMid: Color(0xFF5A2E22),
    woodWarm: Color(0xFF79402E),
    woodHighlight: Color(0xFFA15C41),
    goldShadow: Color(0xFF5A2B16),
    goldDark: Color(0xFF8F4B26),
    goldMid: Color(0xFFCD783D),
    goldBright: Color(0xFFF0A65E),
    goldGlow: Color(0xFFFFC475),
    activeGoldTop: Color(0xFFFFBF57),
    activeGoldMid: Color(0xFFE38229),
    activeGoldBottom: Color(0xFFA34D14),
    activeGoldBorder: Color(0xFFFFDA8A),
    activeGoldGlow: Color(0xFFFF9A33),
    activeGoldInk: Color(0xFF2C1208),
    gemDark: Color(0xFF8F1C2A),
    gemMid: Color(0xFFE03D48),
    gemBright: Color(0xFFFF8275),
    gemSpec: Color(0xFFFFECE6),
    vineOutline: Color(0xFF1C2415),
    vineDark: Color(0xFF3D5A2A),
    vineMid: Color(0xFF608A38),
    vineBright: Color(0xFF8BB84E),
    stoneOutline: Color(0xFF141012),
    stoneDark: Color(0xFF362E31),
    stoneMid: Color(0xFF4F4448),
    stoneLight: Color(0xFF6B5E63),
    stoneHighlight: Color(0xFF8B7C82),
    crimsonDark: Color(0xFF4A0E17),
    crimsonMid: Color(0xFF6E1624),
    crimsonLight: Color(0xFF8C2031),
    crimsonBright: Color(0xFFB52E42),
    emeraldOutline: Color(0xFF0A2413),
    emeraldDark: Color(0xFF156E32),
    emeraldMid: Color(0xFF22A84B),
    emeraldLight: Color(0xFF46D46C),
    emeraldSpec: Color(0xFF96F5AA),
    bountyBase: Color(0xFF87644B),
    bountyLight: Color(0xFF9D785C),
    bountyDark: Color(0xFF694B37),
    speechCream: Color(0xFFEBD3B0),
    speechEdge: Color(0xFFCCA97E),
    speechShadow: Color(0xFF9E7B54),
    woodTextGold: Color(0xFFFFBE64),
    woodTextMuted: Color(0xFFD6B9B4),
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
