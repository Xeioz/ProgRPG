import 'package:flutter/material.dart';

class RealmPalette {
  final String id;
  final String name;
  final String subtitle;
  final int requiredLevel;
  final Brightness brightness;
  final Color bgCanvas;
  final Color bgCard;
  final Color bgCardDark;
  final Color navBg;
  final Color accent;
  final Color secondary;
  final Color border;
  final Color trimMuted;
  final Color frameOutline;
  final Color barTrack;
  final Color textBright;
  final Color textMuted;
  final Color stageBg;

  const RealmPalette({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.requiredLevel,
    required this.brightness,
    required this.bgCanvas,
    required this.bgCard,
    required this.bgCardDark,
    required this.navBg,
    required this.accent,
    required this.secondary,
    required this.border,
    required this.trimMuted,
    required this.frameOutline,
    required this.barTrack,
    required this.textBright,
    required this.textMuted,
    required this.stageBg,
  });

  bool get isLight => brightness == Brightness.light;
  bool isUnlockedForLevel(int level) => level >= requiredLevel;

  /// Theme-calibrated semantic ink tones (rich jewel ink on light parchment,
  /// vibrant luminous tones on dark realms).
  Color get positive =>
      isLight ? const Color(0xFF197A42) : const Color(0xFF38B764);
  Color get danger =>
      isLight ? const Color(0xFFB82E46) : const Color(0xFFFF5C77);
  Color get warning =>
      isLight ? const Color(0xFFC25311) : const Color(0xFFFF9B3D);
}

const realmPalettes = <RealmPalette>[
  RealmPalette(
    id: 'midnight_rpg',
    name: 'Midnight Guild',
    subtitle: 'Classic indigo dungeon & warm gold trim.',
    requiredLevel: 1,
    brightness: Brightness.dark,
    bgCanvas: Color(0xFF131222),
    bgCard: Color(0xFF22203B),
    bgCardDark: Color(0xFF18162C),
    navBg: Color(0xFF12111F),
    accent: Color(0xFFF4B41B),
    secondary: Color(0xFF38B7E8),
    border: Color(0xFFC99D63),
    trimMuted: Color(0xFFCBC7B4),
    frameOutline: Color(0xFF0E0D17),
    barTrack: Color(0xFF2B2940),
    textBright: Color(0xFFF4F4E8),
    textMuted: Color(0xFFB4ADBF),
    stageBg: Color(0xFF0D0C16),
  ),
  RealmPalette(
    id: 'parchment_guild',
    name: 'Parchment Light',
    subtitle: 'Daytime warm vellum scroll & walnut ink.',
    requiredLevel: 1,
    brightness: Brightness.light,
    bgCanvas: Color(0xFFF2EAD7),
    bgCard: Color(0xFFFDF8EC),
    bgCardDark: Color(0xFFE9DEC5),
    navBg: Color(0xFFE5D7B8),
    accent: Color(0xFF9A660F),
    secondary: Color(0xFF1D6A8A),
    border: Color(0xFF8C6438),
    trimMuted: Color(0xFFA79374),
    frameOutline: Color(0xFF3C2B1E),
    barTrack: Color(0xFFDCD0B4),
    textBright: Color(0xFF241A13),
    textMuted: Color(0xFF5D4D3E),
    stageBg: Color(0xFFE2D5BA),
  ),
  RealmPalette(
    id: 'forest_shrine',
    name: 'Forest Shrine',
    subtitle: 'Deep woodland moss with amber lantern glow.',
    requiredLevel: 5,
    brightness: Brightness.dark,
    bgCanvas: Color(0xFF101D17),
    bgCard: Color(0xFF192B23),
    bgCardDark: Color(0xFF13221B),
    navBg: Color(0xFF0C1612),
    accent: Color(0xFFF0C64F),
    secondary: Color(0xFF4ADE80),
    border: Color(0xFF7CA882),
    trimMuted: Color(0xFF99B69E),
    frameOutline: Color(0xFF070E0B),
    barTrack: Color(0xFF23382E),
    textBright: Color(0xFFF1F6EE),
    textMuted: Color(0xFFA5BFA8),
    stageBg: Color(0xFF09120E),
  ),
  RealmPalette(
    id: 'ember_forge',
    name: 'Ember Forge',
    subtitle: 'Volcanic charcoal steel & molten bronze.',
    requiredLevel: 10,
    brightness: Brightness.dark,
    bgCanvas: Color(0xFF1C1316),
    bgCard: Color(0xFF2B1C21),
    bgCardDark: Color(0xFF22151A),
    navBg: Color(0xFF140D10),
    accent: Color(0xFFFFB347),
    secondary: Color(0xFFFF756B),
    border: Color(0xFFD4845A),
    trimMuted: Color(0xFFC4A092),
    frameOutline: Color(0xFF0E080A),
    barTrack: Color(0xFF3A272D),
    textBright: Color(0xFFF9EFEA),
    textMuted: Color(0xFFC7ACB2),
    stageBg: Color(0xFF110A0D),
  ),
];

RealmPalette realmPaletteFor(String id) {
  for (final palette in realmPalettes) {
    if (palette.id == id) return palette;
  }
  return realmPalettes.first;
}

class RealmPaletteExtension extends ThemeExtension<RealmPaletteExtension> {
  final RealmPalette palette;
  const RealmPaletteExtension(this.palette);

  @override
  RealmPaletteExtension copyWith({RealmPalette? palette}) =>
      RealmPaletteExtension(palette ?? this.palette);

  @override
  RealmPaletteExtension lerp(
    covariant ThemeExtension<RealmPaletteExtension>? other,
    double t,
  ) {
    if (other is! RealmPaletteExtension) return this;
    return t < 0.5 ? this : other;
  }
}

extension RealmThemeContext on BuildContext {
  RealmPalette get realm =>
      Theme.of(this).extension<RealmPaletteExtension>()?.palette ??
      realmPalettes.first;
}
