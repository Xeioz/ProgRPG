import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:progress_tracker/screens/dashboard_screen.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/pixel/rpg_frame.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  testWidgets('approved sprite artwork and centered Home remain readable',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await fonts(tester);
    final image = PixelSprites.image!;
    expect(PixelSprites.bounds, hasLength(20));
    for (final rect in PixelSprites.bounds.values) {
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(image.width));
      expect(rect.bottom, lessThanOrEqualTo(image.height));
    }
    expect(PixelSprites.bounds['rewards'], isNot(PixelSprites.bounds['side']));
    final key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
        theme: PixelTheme.theme,
        home: RepaintBoundary(
            key: key,
            child: Scaffold(
                body: SafeArea(
                    child: Column(children: [
                  const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('ProgRPG · ICONS')),
                  Expanded(
                      child: GridView.count(
                          crossAxisCount: 5,
                          childAspectRatio: .66,
                          children: [
                        for (final kind in PixelSprites.bounds.keys)
                          Column(children: [
                            RpgIcon(kind, size: 48),
                            const SizedBox(height: 8),
                            Text(kind,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontFamily: 'Monocraft', fontSize: 12)),
                            const SizedBox(height: 8),
                            RpgIcon(kind, size: 24)
                          ]),
                      ])),
                ])),
                bottomNavigationBar:
                    PixelNavBar(currentIndex: 0, onTap: (_) {})))));
    await tester.pumpAndSettle();
    final order = ['timer', 'stats', 'home', 'calendar', 'menu'];
    double previous = -1;
    for (final item in order) {
      final target = find.byKey(ValueKey('nav-$item'));
      final x = tester.getCenter(target).dx;
      expect(x, greaterThan(previous));
      previous = x;
      expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
    }
    expect(tester.getCenter(find.byKey(const ValueKey('nav-home'))).dx,
        closeTo(195, 1));
    expect(tester.takeException(), isNull);
    await capture(tester, key, 'pixel-icon-system', 390);
  });

  test('export approved launcher art to Android density and adaptive assets',
      () async {
    if (!const bool.fromEnvironment('EXPORT_BRANDING')) return;
    final bytes = await rootBundle
        .load('assets/branding/progrpg-launcher-foreground.png');
    final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
    final source = (await codec.getNextFrame()).image;
    codec.dispose();
    Future<void> export(String path, int pixels,
        {bool background = true}) async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      if (background) canvas.drawColor(const Color(0xff181824), BlendMode.src);
      final n = pixels.toDouble();
      final scale = background ? .88 : .70;
      final inset = n * (1 - scale) / 2;
      canvas.drawImageRect(
          source,
          Rect.fromLTWH(
              0, 0, source.width.toDouble(), source.height.toDouble()),
          Rect.fromLTWH(inset, inset, n * scale, n * scale),
          Paint()..filterQuality = FilterQuality.none);
      final picture = recorder.endRecording();
      final image = await picture.toImage(pixels, pixels);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File(path);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    }

    await export('assets/branding/progrpg-icon.png', 512);
    for (final density in {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192
    }.entries) {
      await export(
          'android/app/src/main/res/mipmap-${density.key}/ic_launcher.png',
          density.value);
    }
    await export(
        'android/app/src/main/res/drawable-nodpi/progrpg_launcher_art.png', 432,
        background: false);
    source.dispose();
  });
}
