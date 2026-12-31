import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../models/realm_theme.dart';

/// Frames ProgRPG as a crisp 412x860 mobile app when previewed on desktop
/// web monitors (> 520px), while always running full edge-to-edge on actual
/// Android/iOS phones in both portrait and landscape orientations.
class RpgWebStage extends StatelessWidget {
  final Widget child;
  final RealmPalette? palette;
  const RpgWebStage({super.key, required this.child, this.palette});

  static const double _breakpoint = 520;
  static const double _phoneWidth = 412;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (!kIsWeb ||
        media.size.width <= _breakpoint ||
        media.size.height < 620) {
      return child;
    }

    final active = palette ?? realmPalettes.first;
    final maxH = media.size.height;
    final compactH = maxH < 680;
    final vPad = compactH ? 0.0 : 18.0;
    final phoneHeight = (maxH - (vPad * 2)).clamp(500.0, 860.0);

    return ColoredBox(
      color: active.stageBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(painter: _StageGridPainter(active.border)),
          ),
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: vPad),
              child: Container(
                width: _phoneWidth,
                height: compactH ? maxH : phoneHeight,
                decoration: BoxDecoration(
                  color: active.bgCanvas,
                  borderRadius: BorderRadius.circular(compactH ? 0 : 18),
                  border: Border.all(
                    color: active.border,
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: active.isLight ? 0.18 : 0.62,
                      ),
                      blurRadius: 40,
                      spreadRadius: 4,
                      offset: const Offset(0, 14),
                    ),
                    BoxShadow(
                      color: active.accent.withValues(alpha: 0.16),
                      blurRadius: 24,
                      spreadRadius: -4,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(compactH ? 0 : 15),
                  child: MediaQuery(
                    data: media.copyWith(
                      size: Size(
                        _phoneWidth - 5,
                        (compactH ? maxH : phoneHeight) - 5,
                      ),
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StageGridPainter extends CustomPainter {
  final Color dotBase;
  const _StageGridPainter(this.dotBase);

  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()..color = dotBase.withValues(alpha: 0.11);
    const step = 28.0;
    for (double y = step / 2; y < size.height; y += step) {
      for (double x = step / 2; x < size.width; x += step) {
        canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StageGridPainter oldDelegate) =>
      oldDelegate.dotBase != dotBase;
}
