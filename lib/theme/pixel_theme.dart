import 'package:flutter/material.dart';
import '../widgets/pixel/rpg_border.dart';

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL RPG COLOR PALETTE
// ──────────────────────────────────────────────────────────────────────────────
class PixelColors {
  PixelColors._();

  // Backgrounds
  static const Color bgCanvas = Color(0xFF181825); // Deep midnight canvas
  static const Color bgCard = Color(0xFF242037); // Elevated card bg
  static const Color bgCardDark = Color(0xFF1e2138); // Deeper card variant

  // Bevel / Frame
  static const Color bevelLight = Color(0xFFd89b65); // Warm bronze highlight
  static const Color bevelDark = Color(0xFF4f2b1d); // Dark umber shadow
  static const Color bevelGold = Color(0xFFf4b41b); // Pure gold accent
  static const Color frameOuter = Color(0xFF000000); // Pixel outer border

  // Parchment & Inputs
  static const Color parchment = Color(0xFFf4f4e8); // Vintage parchment input
  static const Color parchmentDark = Color(0xFFe0dfc8);

  // Accent — Progress / HP
  static const Color crimson = Color(0xFFb71e3b); // Progress / HP bar
  static const Color crimsonBright = Color(0xFFff7285);

  // Accent — XP / Mana
  static const Color xpBlue = Color(0xFF2a5ca8); // XP bar base
  static const Color xpBlueBright = Color(0xFF38b7e8); // XP bar fill

  // Accent — Gold / Currency
  static const Color gold = Color(0xFFf4b41b);
  static const Color goldDim = Color(0xFFe4a672);

  // Accent — Success / Complete
  static const Color emerald = Color(0xFF38b764);
  static const Color emeraldDim = Color(0xFF2d9a52);

  // Accent — Streak / Fire
  static const Color fire = Color(0xFFf87349);
  static const Color fireDim = Color(0xFFd9603a);

  // Text
  static const Color textBright = Color(0xFFf4f4e8);
  static const Color textMuted = Color(0xFFb4adbf);
  static const Color textGold = Color(0xFFf4b41b);
  static const Color textShadow = Color(0xFF000000);

  // Rare / Legendary
  static const Color rarityCommon = Color(0xFFb4adbf);
  static const Color rarityRare = Color(0xFF38b7e8);
  static const Color rarityLegend = Color(0xFFf4b41b);

  // Nav bar
  static const Color navBg = Color(0xFF12111f);
  static const Color navBorder = Color(0xFF4f2b1d);
  static const Color navActive = Color(0xFFf4b41b);
  static const Color navInactive = Color(0xFFb4adbf);
}

// ──────────────────────────────────────────────────────────────────────────────
// TYPOGRAPHY — bundled fonts; pixel headings, readable controls
// ──────────────────────────────────────────────────────────────────────────────
class PixelFonts {
  PixelFonts._();

  /// Primary pixel/retro font — used for all headings, stats, labels, buttons
  static TextStyle title(
          {double size = 16, Color color = PixelColors.textBright}) =>
      TextStyle(
          fontFamily: 'Monocraft',
          fontSize: size < 16 ? 16 : size,
          color: color,
          height: 1.4);

  /// Control labels retain a 14 logical-pixel floor and system text scaling.
  static TextStyle label(
          {double size = 14, Color color = PixelColors.textBright}) =>
      TextStyle(
          fontFamily: 'Monocraft',
          fontFamilyFallback: const ['AppSans'],
          fontSize: size < 14 ? 14 : size,
          fontWeight: FontWeight.w600,
          color: color,
          height: 1.4);

  /// Reading text uses the bundled sans font; pixel art stays in headings.
  static TextStyle body(
          {double size = 16, Color color = PixelColors.textBright}) =>
      TextStyle(
          fontFamily: 'Monocraft',
          fontFamilyFallback: const ['AppSans'],
          fontSize: size < 16 ? 16 : size,
          color: color,
          height: 1.4);

  /// Large stat numbers — bold and crisp
  static TextStyle stat(
          {double size = 22, Color color = PixelColors.textBright}) =>
      TextStyle(
          fontFamily: 'Monocraft', fontSize: size, color: color, height: 1.2);
}

// ──────────────────────────────────────────────────────────────────────────────
// PIXEL DECORATION HELPERS
// ──────────────────────────────────────────────────────────────────────────────
class PixelDecor {
  PixelDecor._();

  /// Classic RPG double-bevel card frame
  static BoxDecoration card({Color? bg, double radius = 12}) => BoxDecoration(
        color: bg ?? PixelColors.bgCard,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: PixelColors.frameOuter, width: 2),
        boxShadow: const [
          // Top-left bevel highlight
          BoxShadow(
              color: PixelColors.bevelLight,
              offset: Offset(-3, -3),
              blurRadius: 0,
              spreadRadius: 0),
          // Bottom-right bevel shadow
          BoxShadow(
              color: PixelColors.bevelDark,
              offset: Offset(3, 3),
              blurRadius: 0,
              spreadRadius: 0),
          // Ambient drop shadow
          BoxShadow(
              color: Color(0x88000000), offset: Offset(4, 6), blurRadius: 8),
        ],
      );

  /// Gold-accented player header card
  static BoxDecoration playerCard() => BoxDecoration(
        color: PixelColors.bgCardDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: PixelColors.bevelGold, width: 3),
        boxShadow: const [
          BoxShadow(
              color: PixelColors.bevelLight,
              offset: Offset(-2, -2),
              blurRadius: 0),
          BoxShadow(
              color: PixelColors.bevelDark,
              offset: Offset(3, 3),
              blurRadius: 0),
          BoxShadow(
              color: Color(0xAAf4b41b),
              offset: Offset(0, 0),
              blurRadius: 14,
              spreadRadius: -4),
        ],
      );

  /// Recessed input box
  static BoxDecoration inputBox() => BoxDecoration(
        color: PixelColors.bgCanvas,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: PixelColors.bevelDark, width: 2),
        boxShadow: const [
          BoxShadow(
              color: PixelColors.bevelDark,
              offset: Offset(2, 2),
              blurRadius: 0),
          BoxShadow(
              color: Color(0x33000000), offset: Offset(0, 2), blurRadius: 4),
        ],
      );

  /// Section header — parchment ribbon style
  static BoxDecoration ribbon() => BoxDecoration(
        color: PixelColors.bevelGold,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: PixelColors.bevelDark, width: 1),
      );
}

// ──────────────────────────────────────────────────────────────────────────────
// FLUTTER THEME DATA
// ──────────────────────────────────────────────────────────────────────────────
class PixelTheme {
  PixelTheme._();

  static ThemeData get theme => ThemeData(
        useMaterial3: false,
        scaffoldBackgroundColor: PixelColors.bgCanvas,
        colorScheme: const ColorScheme.dark(
          primary: PixelColors.gold,
          secondary: PixelColors.xpBlueBright,
          surface: PixelColors.bgCard,
          error: PixelColors.crimsonBright,
        ),
        textTheme: ThemeData.dark().textTheme.apply(
              fontFamily: 'Monocraft',
              fontFamilyFallback: const ['AppSans'],
              bodyColor: PixelColors.textBright,
              displayColor: PixelColors.textBright,
            ),
        appBarTheme: const AppBarTheme(
          backgroundColor: PixelColors.navBg,
          shape: RpgBorder(),
          centerTitle: true,
          toolbarHeight: 76,
          foregroundColor: PixelColors.textBright,
          elevation: 0,
          titleTextStyle: TextStyle(
            fontFamily: 'Monocraft',
            color: PixelColors.textGold,
            fontSize: 13,
            letterSpacing: 1,
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: PixelColors.navBg,
          indicatorColor: PixelColors.bevelGold.withValues(alpha: 0.25),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                  fontFamily: 'Monocraft',
                  fontFamilyFallback: ['AppSans'],
                  color: PixelColors.navActive,
                  fontSize: 14);
            }
            return const TextStyle(
                fontFamily: 'Monocraft',
                fontFamilyFallback: ['AppSans'],
                color: PixelColors.navInactive,
                fontSize: 14);
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(
                  color: PixelColors.navActive, size: 22);
            }
            return const IconThemeData(
                color: PixelColors.navInactive, size: 22);
          }),
        ),
        inputDecorationTheme: InputDecorationTheme(
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          filled: true,
          fillColor: PixelColors.bgCanvas,
          labelStyle: const TextStyle(
              fontFamily: 'Monocraft',
              fontFamilyFallback: ['AppSans'],
              color: PixelColors.textMuted,
              fontSize: 16),
          hintStyle: const TextStyle(
              fontFamily: 'Monocraft',
              fontFamilyFallback: ['AppSans'],
              color: PixelColors.textMuted,
              fontSize: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide:
                const BorderSide(color: PixelColors.bevelDark, width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide:
                const BorderSide(color: PixelColors.bevelDark, width: 2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide:
                const BorderSide(color: PixelColors.bevelGold, width: 2),
          ),
        ),
        cardTheme: const CardThemeData(
          color: PixelColors.bgCard,
          elevation: 0,
          shape:
              RpgBorder(side: BorderSide(color: Color(0xffcbc7b4), width: 2)),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: PixelColors.bgCardDark,
          shape: RpgBorder(),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: PixelColors.bgCardDark,
            shape: RpgBorder(),
            clipBehavior: Clip.antiAlias),
        popupMenuTheme: const PopupMenuThemeData(
            color: PixelColors.bgCardDark, shape: RpgBorder()),
        materialTapTargetSize: MaterialTapTargetSize.padded,
        chipTheme: ChipThemeData(
          backgroundColor: PixelColors.bgCardDark,
          selectedColor: PixelColors.gold,
          disabledColor: PixelColors.bgCanvas,
          labelStyle: PixelFonts.label(),
          secondaryLabelStyle: PixelFonts.label(color: PixelColors.bgCanvas),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          shape: const RpgBorder(side: BorderSide(color: Color(0xffcbc7b4))),
        ),
        filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: PixelColors.bgCardDark,
          foregroundColor: PixelColors.gold,
          textStyle: PixelFonts.label(size: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: const RpgBorder(),
        )),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: PixelFonts.label(size: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: const RpgBorder(),
        )),
        elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
                backgroundColor: PixelColors.bgCardDark,
                foregroundColor: PixelColors.gold,
                minimumSize: const Size(48, 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: const RpgBorder(),
                textStyle: PixelFonts.label(size: 16))),
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
          shape: const RpgBorder(
              side: BorderSide(color: PixelColors.bevelLight, width: 1)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          minimumSize: const Size(48, 48),
          textStyle: PixelFonts.label(size: 16),
        )),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: PixelColors.bgCard,
          contentTextStyle: TextStyle(
              fontFamily: 'Monocraft',
              fontFamilyFallback: ['AppSans'],
              color: PixelColors.textBright,
              fontSize: 16),
        ),
      );
}
