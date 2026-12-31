import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/realm_theme.dart';
import '../../theme/pixel_theme.dart';
import 'craft/rpg_craft.dart';
import 'pixel_icon.dart';
import 'rpg_frame.dart';

/// Status-bar safe, handcrafted 16-bit feature header harmonized across all 4 realms.
/// Defaults to carved-wood with braided rope, vines & sapphire corners (Timer,
/// Calendar, Menu); set [woodHeader] to false for the indigo-rope variant (Stats).
class RpgAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title, leading;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final bool automaticallyImplyLeading;
  final double height;
  final bool woodHeader;

  const RpgAppBar({
    super.key,
    this.title,
    this.leading,
    this.actions,
    this.bottom,
    this.automaticallyImplyLeading = true,
    this.height = 72,
    this.woodHeader = true,
  });

  factory RpgAppBar.adaptive(
    BuildContext context, {
    Widget? title,
    Widget? leading,
    List<Widget>? actions,
    PreferredSizeWidget? bottom,
    bool automaticallyImplyLeading = true,
    bool woodHeader = true,
    Color? backgroundColor,
    Color? foregroundColor,
    double? elevation,
  }) =>
      RpgAppBar(
        title: title,
        leading: leading,
        actions: actions,
        bottom: bottom,
        automaticallyImplyLeading: automaticallyImplyLeading,
        woodHeader: woodHeader,
        height: MediaQuery.textScalerOf(context).scale(16) > 24 ? 112 : 72,
      );

  @override
  Size get preferredSize =>
      Size.fromHeight(height + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final craft = context.craft;
    final iconColor = woodHeader
        ? (craft.isLight ? craft.woodTextPrimary : craft.goldGlow)
        : palette.textBright;
    final titleColor = woodHeader
        ? (craft.isLight ? const Color(0xFF241306) : craft.goldGlow)
        : palette.accent;

    final back = leading ??
        (automaticallyImplyLeading && Navigator.canPop(context)
            ? IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.maybePop(context),
                icon: PixelIcon(Icons.arrow_back, color: iconColor))
            : null);
    final items = actions ?? const <Widget>[];

    return ColoredBox(
        color: palette.bgCanvas,
        child: SafeArea(
            bottom: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: RpgFrame(
                    craftStyle: woodHeader
                        ? RpgCraftStyle.carvedWood
                        : RpgCraftStyle.indigoRope,
                    withVines: woodHeader,
                    sapphireCorners: true,
                    braided: true,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Column(children: [
                      SizedBox(
                          height: height - 20,
                          child: LayoutBuilder(builder: (context, c) {
                            final leftReserve = back == null ? 8.0 : 44.0;
                            final rightReserve =
                                items.isEmpty ? 8.0 : items.length * 44.0;
                            final symReserve =
                                math.max(leftReserve, rightReserve);
                            final canCenter =
                                (c.maxWidth - (symReserve * 2) - 8) >= 145;
                            final titlePad = canCenter
                                ? EdgeInsets.symmetric(
                                    horizontal: symReserve + 4)
                                : EdgeInsets.only(
                                    left: leftReserve + 4,
                                    right: rightReserve + 4,
                                  );
                            final titleAlign = canCenter
                                ? Alignment.center
                                : Alignment.centerLeft;
                            return Stack(
                                alignment: Alignment.center,
                                children: [
                                  Row(children: [
                                    if (back != null) back,
                                    const Spacer(),
                                    for (final item in items)
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 44,
                                        ),
                                        child: IconTheme(
                                          data: IconThemeData(color: iconColor),
                                          child: item,
                                        ),
                                      ),
                                  ]),
                                  Positioned.fill(
                                    child: Padding(
                                      padding: titlePad,
                                      child: Align(
                                        alignment: titleAlign,
                                        child: Semantics(
                                          header: true,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: titleAlign,
                                            child: DefaultTextStyle(
                                              style: PixelFonts.title(
                                                size: 16,
                                                color: titleColor,
                                              ).copyWith(
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 1.0,
                                                shadows: [
                                                  Shadow(
                                                    color: woodHeader
                                                        ? craft.woodTextShadow
                                                        : Colors.black54,
                                                    offset:
                                                        const Offset(0, 1.5),
                                                  ),
                                                ],
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: canCenter
                                                  ? TextAlign.center
                                                  : TextAlign.left,
                                              child: title ??
                                                  const SizedBox.shrink(),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ]);
                          })),
                      if (bottom != null) bottom!,
                    ])))));
  }
}
