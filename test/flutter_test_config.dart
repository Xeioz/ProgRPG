import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:progress_tracker/widgets/pixel/sprite_atlas.dart';

/// Decode shared app artwork outside individual widget tests' fake-async zones.
/// This mirrors startup and prevents an unfinished asset future crossing tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await PixelSprites.preload();
  await testMain();
}
