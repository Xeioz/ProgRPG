import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/realm_theme.dart';
import '../../theme/pixel_theme.dart';
import 'rpg_frame.dart';
import 'pixel_icon.dart';

/// Status-bar safe, inset feature header matching the dashboard navigation frame.
class RpgAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title, leading;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final bool automaticallyImplyLeading;
  final double height;
  const RpgAppBar(
      {super.key,
      this.title,
      this.leading,
      this.actions,
      this.bottom,
      this.automaticallyImplyLeading = true,
      this.height = 72});
  factory RpgAppBar.adaptive(BuildContext context,
          {Widget? title,
          Widget? leading,
          List<Widget>? actions,
          PreferredSizeWidget? bottom,
          bool automaticallyImplyLeading = true,
          Color? backgroundColor,
          Color? foregroundColor,
          double? elevation}) =>
      RpgAppBar(
          title: title,
          leading: leading,
          actions: actions,
          bottom: bottom,
          automaticallyImplyLeading: automaticallyImplyLeading,
          height: MediaQuery.textScalerOf(context).scale(16) > 24 ? 112 : 72);
  @override
  Size get preferredSize =>
      Size.fromHeight(height + (bottom?.preferredSize.height ?? 0));
  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final back = leading ??
        (automaticallyImplyLeading && Navigator.canPop(context)
            ? IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.maybePop(context),
                icon: PixelIcon(Icons.arrow_back, color: palette.textBright))
            : null);
    final items = actions ?? const <Widget>[];
    return ColoredBox(
        color: palette.bgCanvas,
        child: SafeArea(
            bottom: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: RpgFrame(
                    trim: palette.border,
                    background: palette.navBg,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Column(children: [
                      SizedBox(
                          height: height - 20,
                          child: LayoutBuilder(builder: (context, c) {
                            final reserve = math.max(
                                back == null ? 0.0 : 48.0, items.length * 48.0);
                            return Stack(
                                alignment: Alignment.center,
                                children: [
                                  Row(children: [
                                    if (back != null) back,
                                    const Spacer(),
                                    ...items
                                  ]),
                                  Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: reserve + 4),
                                      child: Semantics(
                                          header: true,
                                          child: DefaultTextStyle(
                                              style: PixelFonts.title(
                                                  size: 14,
                                                  color: palette.accent),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              child: title ??
                                                  const SizedBox.shrink()))),
                                ]);
                          })),
                      if (bottom != null) bottom!,
                    ])))));
  }
}
