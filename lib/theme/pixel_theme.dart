import 'package:flutter/material.dart';
import '../models/realm_theme.dart';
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

  /// Primary pixel/retro font — inherits active theme ink color unless specified
  static TextStyle title({double size = 16, Color? color}) => TextStyle(
      fontFamily: 'Monocraft',
      fontSize: size < 16 ? 16 : size,
      color: color,
      height: 1.4);

  /// Control labels retain a 14 logical-pixel floor and system text scaling.
  static TextStyle label({double size = 14, Color? color}) => TextStyle(
      fontFamily: 'Monocraft',
      fontFamilyFallback: const ['AppSans'],
      fontSize: size < 14 ? 14 : size,
      fontWeight: FontWeight.w600,
      color: color,
      height: 1.4);

  /// Reading text inherits the active theme ink color for crisp dark & light contrast.
  static TextStyle body({double size = 16, Color? color}) => TextStyle(
      fontFamily: 'Monocraft',
      fontFamilyFallback: const ['AppSans'],
      fontSize: size < 16 ? 16 : size,
      color: color,
      height: 1.4);

  /// Large stat numbers — bold and crisp
  static TextStyle stat({double size = 22, Color? color}) => TextStyle(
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
/// Material 2 date headers use TextTheme rather than DatePickerTheme's headline.
/// Keep the selected date readable without truncating the bundled pixel font.
Widget pixelDatePickerBuilder(BuildContext context, Widget? child) {
  final theme = Theme.of(context);
  final large = MediaQuery.textScalerOf(context).scale(16) > 24;
  return Theme(
      data: theme.copyWith(
          textTheme: theme.textTheme.copyWith(
        headlineMedium: PixelFonts.title(size: large ? 18 : 22),
        headlineSmall: PixelFonts.title(size: 20),
      )),
      child: child!);
}

class PixelTheme {
  PixelTheme._();

  static ThemeData get theme => themeFor('midnight_rpg');

  static ThemeData themeFor(String themeId) {
    final palette = realmPaletteFor(themeId);
    final isLight = palette.brightness == Brightness.light;
    final baseText = isLight
        ? ThemeData.light().textTheme
        : ThemeData.dark().textTheme;
    return ThemeData(
        useMaterial3: false,
        brightness: palette.brightness,
        extensions: [RealmPaletteExtension(palette)],
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            for (final platform in TargetPlatform.values)
              platform: const _RpgPageTransitionsBuilder(),
          },
        ),
        scaffoldBackgroundColor: palette.bgCanvas,
        colorScheme: isLight
            ? ColorScheme.light(
                primary: palette.accent,
                secondary: palette.secondary,
                surface: palette.bgCard,
                error: PixelColors.crimson,
              )
            : ColorScheme.dark(
                primary: palette.accent,
                secondary: palette.secondary,
                surface: palette.bgCard,
                error: PixelColors.crimsonBright,
              ),
        textTheme: baseText.apply(
              fontFamily: 'Monocraft',
              fontFamilyFallback: const ['AppSans'],
              bodyColor: palette.textBright,
              displayColor: palette.textBright,
            ),
        datePickerTheme: DatePickerThemeData(
          backgroundColor: palette.bgCard,
          shape: RpgBorder(
              side: BorderSide(color: palette.accent, width: 3)),
          headerBackgroundColor: palette.navBg,
          headerForegroundColor: palette.accent,
          headerHeadlineStyle:
              PixelFonts.title(size: 24, color: palette.textBright),
          headerHelpStyle: PixelFonts.label(color: palette.textBright),
          weekdayStyle: PixelFonts.label(color: palette.textMuted),
          dayStyle: PixelFonts.label(color: palette.textBright),
          yearStyle: PixelFonts.label(color: palette.textBright),
          dayShape: WidgetStateProperty.resolveWith((states) => RpgBorder(
              side: states.contains(WidgetState.selected)
                  ? BorderSide(color: palette.accent)
                  : BorderSide.none)),
          dayForegroundColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.disabled)
                  ? palette.textMuted.withValues(alpha: .45)
                  : states.contains(WidgetState.selected)
                      ? palette.bgCanvas
                      : palette.textBright),
          dayBackgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? palette.accent
                  : Colors.transparent),
          todayBorder: BorderSide(color: palette.secondary, width: 2),
          todayForegroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? palette.bgCanvas
                  : palette.secondary),
          confirmButtonStyle: TextButton.styleFrom(
              textStyle: PixelFonts.label(color: palette.accent),
              shape: const RpgBorder()),
          cancelButtonStyle: TextButton.styleFrom(
              textStyle: PixelFonts.label(color: palette.textBright),
              shape: const RpgBorder()),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: palette.navBg,
          shape: const RpgBorder(),
          centerTitle: true,
          toolbarHeight: 76,
          foregroundColor: palette.textBright,
          elevation: 0,
          titleTextStyle: TextStyle(
            fontFamily: 'Monocraft',
            color: palette.accent,
            fontSize: 13,
            letterSpacing: 1,
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: palette.navBg,
          indicatorColor: palette.accent.withValues(alpha: 0.22),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return TextStyle(
                  fontFamily: 'Monocraft',
                  fontFamilyFallback: const ['AppSans'],
                  color: palette.accent,
                  fontSize: 14);
            }
            return TextStyle(
                fontFamily: 'Monocraft',
                fontFamilyFallback: const ['AppSans'],
                color: palette.textMuted,
                fontSize: 14);
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return IconThemeData(color: palette.accent, size: 22);
            }
            return IconThemeData(color: palette.textMuted, size: 22);
          }),
        ),
        inputDecorationTheme: InputDecorationTheme(
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          filled: true,
          fillColor: palette.bgCanvas,
          labelStyle: TextStyle(
              fontFamily: 'Monocraft',
              fontFamilyFallback: const ['AppSans'],
              color: palette.textMuted,
              fontSize: 16),
          hintStyle: TextStyle(
              fontFamily: 'Monocraft',
              fontFamilyFallback: const ['AppSans'],
              color: palette.textMuted,
              fontSize: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: palette.border, width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: palette.border, width: 2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: palette.accent, width: 2),
          ),
        ),
        cardTheme: CardThemeData(
          color: palette.bgCard,
          elevation: 0,
          shape: RpgBorder(side: BorderSide(color: palette.border, width: 2)),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: palette.bgCardDark,
          shape: const RpgBorder(),
        ),
        bottomSheetTheme: BottomSheetThemeData(
            backgroundColor: palette.bgCardDark,
            shape: const RpgBorder(),
            clipBehavior: Clip.antiAlias),
        popupMenuTheme: PopupMenuThemeData(
            color: palette.bgCardDark, shape: const RpgBorder()),
        materialTapTargetSize: MaterialTapTargetSize.padded,
        chipTheme: ChipThemeData(
          backgroundColor: palette.bgCardDark,
          selectedColor: palette.accent,
          disabledColor: palette.bgCanvas,
          labelStyle: PixelFonts.label(color: palette.textBright),
          secondaryLabelStyle: PixelFonts.label(color: palette.bgCanvas),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          shape: RpgBorder(side: BorderSide(color: palette.border)),
        ),
        filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: palette.bgCardDark,
          foregroundColor: palette.accent,
          textStyle: PixelFonts.label(size: 16, color: palette.accent),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: const RpgBorder(),
        )),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: PixelFonts.label(size: 16, color: palette.textBright),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: const RpgBorder(),
        )),
        elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
                backgroundColor: palette.bgCardDark,
                foregroundColor: palette.accent,
                minimumSize: const Size(48, 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: const RpgBorder(),
                textStyle: PixelFonts.label(size: 16, color: palette.accent))),
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
          shape: RpgBorder(
              side: BorderSide(color: palette.border, width: 1)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          minimumSize: const Size(48, 48),
          textStyle: PixelFonts.label(size: 16, color: palette.accent),
        )),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: palette.bgCard,
          contentTextStyle: TextStyle(
              fontFamily: 'Monocraft',
              fontFamilyFallback: const ['AppSans'],
              color: palette.textBright,
              fontSize: 16),
        ),
      );
  }
}

/// Theme-aligned RPG entry & exit transition: crisp directional slide + fade
/// with a subtle active-realm horizon border sweep on both push (entry) and
/// pop (exit). Respects reduced-motion accessibility settings.
class _RpgPageTransitionsBuilder extends PageTransitionsBuilder {
  const _RpgPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final exit = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeInOutCubic,
    );

    final palette = context.realm;

    return FadeTransition(
      opacity: enter,
      child: AnimatedBuilder(
        animation: Listenable.merge([enter, exit]),
        child: child,
        builder: (context, content) {
          final enterX = (1 - enter.value) * 0.10;
          final exitX = -exit.value * 0.08;
          final sweepOpacity = (enter.value > 0 && enter.value < 1)
              ? (1 - (enter.value - 0.5).abs() * 2).clamp(0.0, 1.0)
              : 0.0;
          return FractionalTranslation(
            translation: Offset(enterX + exitX, 0),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                color: palette.stageBg.withValues(alpha: exit.value * 0.24),
                border: sweepOpacity > 0.02
                    ? Border(
                        left: BorderSide(
                          color:
                              palette.accent.withValues(alpha: sweepOpacity * 0.8),
                          width: 2.5,
                        ),
                      )
                    : null,
              ),
              child: content,
            ),
          );
        },
      ),
    );
  }
}
