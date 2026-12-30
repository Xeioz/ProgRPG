import 'dart:typed_data';

import 'hero_card_export_io.dart'
    if (dart.library.js_interop) 'hero_card_export_web.dart' as impl;

Future<String> exportHeroCardPng(Uint8List pngBytes, String filename) =>
    impl.exportHeroCardPng(pngBytes, filename);
