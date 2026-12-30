import 'dart:io';
import 'dart:typed_data';

Future<String> exportHeroCardPng(Uint8List pngBytes, String filename) async {
  final file = File('${Directory.systemTemp.path}${Platform.pathSeparator}$filename');
  await file.writeAsBytes(pngBytes, flush: true);
  return 'Saved Hero Card to ${file.path}';
}
