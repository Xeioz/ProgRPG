import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/pixel_theme.dart';
import 'rpg_frame.dart';

/// Decorative motion only; the status describes actual initialization.
class RealmIntro extends StatefulWidget {
  final String status;
  const RealmIntro({super.key, this.status = 'Opening your realm…'});
  @override
  State<RealmIntro> createState() => _RealmIntroState();
}

class _RealmIntroState extends State<RealmIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final media = MediaQuery.of(context);
    if (media.disableAnimations || media.accessibleNavigation) {
      _motion.stop();
      _motion.value = 0;
    } else {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: PixelColors.bgCanvas,
      body: SafeArea(
          child: Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    AnimatedBuilder(
                        animation: _motion,
                        builder: (_, __) => Transform.translate(
                            offset: Offset(
                                0, math.sin(_motion.value * math.pi * 2) * 7),
                            child: RpgFrame(
                                padding: const EdgeInsets.all(24),
                                child: Image.asset(
                                    'assets/branding/progrpg-icon.png',
                                    width: 144,
                                    height: 144,
                                    filterQuality: FilterQuality.none)))),
                    const SizedBox(height: 28),
                    Text('ProgRPG',
                        style: PixelFonts.title(
                            size: 30, color: PixelColors.gold)),
                    const SizedBox(height: 12),
                    Text('Build your realm, one quest at a time.',
                        textAlign: TextAlign.center, style: PixelFonts.body()),
                    const SizedBox(height: 28),
                    Semantics(
                        liveRegion: true,
                        child: Text(widget.status,
                            textAlign: TextAlign.center,
                            style: PixelFonts.body())),
                    const SizedBox(height: 16),
                    AnimatedBuilder(
                        animation: _motion,
                        builder: (_, __) => ExcludeSemantics(
                            child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(
                                    9,
                                    (i) => Container(
                                        width: 12,
                                        height: 12,
                                        margin: const EdgeInsets.all(3),
                                        color: i == (_motion.value * 9).floor()
                                            ? PixelColors.gold
                                            : const Color(0xff3e354b))))))
                  ])))));
}
