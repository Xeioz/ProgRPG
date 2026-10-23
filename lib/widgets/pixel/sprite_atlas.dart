import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Approved icon artwork is decoded once, then painted from transparent bounds.
/// Rectangles describe source art, not a guessed regular grid or clipped cells.
class PixelSprites {
  static ui.Image? image;
  static Future<void>? _loading;
  static Future<void> preload() => _loading ??= _load();
  static Future<void> _load() async {
    final bytes =
        await rootBundle.load('assets/branding/pixel-icons-atlas.png');
    final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
    image = (await codec.getNextFrame()).image;
    codec.dispose();
  }

  static const bounds = <String, Rect>{
    'home': Rect.fromLTRB(54, 97, 278, 302),
    'timer': Rect.fromLTRB(352, 87, 520, 305),
    'stats': Rect.fromLTRB(605, 108, 796, 299),
    'calendar': Rect.fromLTRB(860, 96, 1073, 303),
    'gear': Rect.fromLTRB(1131, 99, 1345, 314),
    'plus': Rect.fromLTRB(64, 374, 259, 567),
    'daily': Rect.fromLTRB(336, 354, 537, 598),
    'main': Rect.fromLTRB(592, 363, 803, 596),
    'side': Rect.fromLTRB(855, 373, 1063, 594),
    'rewards': Rect.fromLTRB(1124, 384, 1350, 582),
    'xp': Rect.fromLTRB(56, 624, 269, 840),
    'streak': Rect.fromLTRB(341, 629, 535, 858),
    'bell': Rect.fromLTRB(605, 638, 792, 844),
    'hero': Rect.fromLTRB(866, 638, 1059, 843),
    'edit': Rect.fromLTRB(1146, 631, 1342, 829),
    'delete': Rect.fromLTRB(72, 877, 246, 1076),
    'play': Rect.fromLTRB(353, 892, 514, 1073),
    'pause': Rect.fromLTRB(622, 900, 776, 1062),
    'stop': Rect.fromLTRB(882, 896, 1048, 1062),
    'back': Rect.fromLTRB(1154, 903, 1340, 1072),
  };
  static String resolve(String kind) => switch (kind) {
        'book' => 'daily',
        'folder' => 'main',
        'sword' => 'main',
        'crystal' => 'xp',
        _ => kind
      };
}

class SpriteArt extends StatelessWidget {
  final String kind;
  final Color? tint;
  final Widget fallback;
  const SpriteArt(this.kind, {super.key, this.tint, required this.fallback});
  @override
  Widget build(BuildContext context) {
    Widget paint() => CustomPaint(
        painter: _AtlasPainter(PixelSprites.image!,
            PixelSprites.bounds[PixelSprites.resolve(kind)]!));
    Widget art;
    if (PixelSprites.image != null) {
      art = paint();
    } else {
      art = FutureBuilder<void>(
          future: PixelSprites.preload(),
          builder: (context, snap) =>
              snap.connectionState == ConnectionState.done && !snap.hasError
                  ? paint()
                  : fallback);
    }
    // Desaturate inactive/disabled neutral tints; preserve category artwork hues.
    if (tint != null &&
        tint!.r < .85 &&
        tint!.g < .85 &&
        tint!.b < .85 &&
        (tint!.r - tint!.g).abs() < .17 &&
        (tint!.g - tint!.b).abs() < .17) {
      final t = tint!;
      art = ColorFiltered(
          colorFilter: ColorFilter.matrix([
            .2126 * t.r,
            .7152 * t.r,
            .0722 * t.r,
            0,
            0,
            .2126 * t.g,
            .7152 * t.g,
            .0722 * t.g,
            0,
            0,
            .2126 * t.b,
            .7152 * t.b,
            .0722 * t.b,
            0,
            0,
            0,
            0,
            0,
            1,
            0
          ]),
          child: art);
    }
    return art;
  }
}

class _AtlasPainter extends CustomPainter {
  final ui.Image image;
  final Rect source;
  _AtlasPainter(this.image, this.source);
  @override
  void paint(Canvas canvas, Size size) {
    final fit = applyBoxFit(BoxFit.contain, source.size, size);
    canvas.drawImageRect(
        image,
        source,
        Alignment.center.inscribe(fit.destination, Offset.zero & size),
        Paint()
          ..filterQuality = FilterQuality.none
          ..isAntiAlias = false);
  }

  @override
  bool shouldRepaint(_AtlasPainter old) =>
      image != old.image || source != old.source;
}
