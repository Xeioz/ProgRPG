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
  final RpgFrameStyle style;
  const RpgAppBar(
      {super.key,
      this.title,
      this.leading,
      this.actions,
      this.bottom,
      this.automaticallyImplyLeading = true,
      this.height = 72,
      this.style = RpgFrameStyle.headerWoodVine});
  factory RpgAppBar.adaptive(BuildContext context,
          {Widget? title,
          Widget? leading,
          List<Widget>? actions,
          PreferredSizeWidget? bottom,
          bool automaticallyImplyLeading = true,
          RpgFrameStyle style = RpgFrameStyle.headerWoodVine,
          Color? backgroundColor,
          Color? foregroundColor,
          double? elevation}) =>
      RpgAppBar(
          title: title,
          leading: leading,
          actions: actions,
          bottom: bottom,
          automaticallyImplyLeading: automaticallyImplyLeading,
          style: style,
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
                icon: const PixelIcon(Icons.arrow_back,
                    color: Color(0xFFFFE49E)))
            : null);
    final items = actions ?? const <Widget>[];
    return ColoredBox(
        color: palette.bgCanvas,
        child: SafeArea(
            bottom: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: RpgFrame(
                    style: style,
                    ornate: true,
                    trim: palette.border,
                    gemColor: palette.secondary,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                                  IconTheme(
                                    data: const IconThemeData(
                                        color: Color(0xFFFFE49E)),
                                    child: Row(children: [
                                      if (back != null) back,
                                      const Spacer(),
                                      for (final item in items)
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 44,
                                          ),
                                          child: item,
                                        ),
                                    ]),
                                  ),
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
                                                  size: 14,
                                                  color: const Color(0xFFFFD86B)),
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
