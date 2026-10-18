import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/services/app_sounds.dart';
import 'package:progress_tracker/widgets/pixel/realm_intro.dart';
import 'package:progress_tracker/widgets/pixel/rpg_app_bar.dart';
import 'package:progress_tracker/widgets/pixel/rpg_frame.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Clicks default off, persist opt-in and tolerate native failure',
      () async {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      AppSounds.clicks.value = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(AppSounds.channel, null);
    });
    var calls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AppSounds.channel, (call) async {
      calls++;
      return true;
    });
    await AppSounds.initialize();
    AppSounds.click();
    expect(calls, 0);
    await AppSounds.setClicks(true);
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);
    AppSounds.clicks.value = false;
    await AppSounds.initialize();
    expect(AppSounds.clicks.value, isTrue);
    expect(await AppSounds.previewReminder(), isTrue);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AppSounds.channel, (_) async {
      throw PlatformException(code: 'unavailable');
    });
    expect(await AppSounds.previewReminder(), isFalse);
    AppSounds.click();
    await Future<void>.delayed(Duration.zero);
  });
  testWidgets('Feature frame stays outside system status area', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(padding: EdgeInsets.only(top: 28)),
            child: Builder(
                builder: (context) => Scaffold(
                    appBar: RpgAppBar.adaptive(context,
                        title: const Text('TIMER')))))));
    expect(
        tester.getTopLeft(find.byType(RpgFrame)).dy, greaterThanOrEqualTo(28));
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'Opening scene supports reduced motion without a repeating animation',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: RealmIntro())));
    await tester.pumpAndSettle();
    expect(find.text('Opening your realm…'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
