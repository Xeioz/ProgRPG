import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:progress_tracker/services/app_sounds.dart';
import 'package:progress_tracker/theme/pixel_theme.dart';
import 'package:progress_tracker/widgets/app_audio_settings.dart';
import 'package:progress_tracker/widgets/pixel/rpg_app_bar.dart';
import 'timer_layout_test.dart' show fonts, capture;

void main() {
  for (final config in [
    (390.0, 844.0, 1.0),
    (320.0, 844.0, 2.0),
    (844.0, 390.0, 1.3)
  ]) {
    testWidgets(
        'audio preferences, previews, mute feedback and backend error at $config',
        (tester) async {
      tester.view.physicalSize = Size(config.$1, config.$2);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
      });
      await fonts(tester);
      SharedPreferences.setMockInitialValues({});
      await AppSounds.initialize();
      final calls = <MethodCall>[];
      var fail = false, refreshes = 0;
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(AppSounds.channel, (call) async {
        calls.add(call);
        if (fail) {
          throw PlatformException(
              code: 'AUDIO_PLAYBACK', message: 'Speaker unavailable.');
        }
        return true;
      });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger
            .setMockMethodCallHandler(AppSounds.channel, null);
      });
      final key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
          theme: PixelTheme.theme,
          debugShowCheckedModeBanner: false,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(config.$3)),
              child: RepaintBoundary(key: key, child: child!)),
          home: Scaffold(
              appBar: const RpgAppBar(title: Text('APP AUDIO')),
              body: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: AppAudioSettings(onFocusPreferenceChanged: () async {
                    refreshes++;
                  })))));
      await tester.pumpAndSettle();
      await capture(tester, key, 'phase9-audio-settings', config.$1);
      Future<void> reveal(Finder target) async {
        await Scrollable.ensureVisible(tester.element(target), alignment: .15);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      for (final label in [
        'Preview quest sound',
        'Preview Focus sound',
        'Preview level-up sound'
      ]) {
        await reveal(find.text(label));
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(calls.map((call) => call.arguments), ['quest', 'focus', 'level']);
      final focusSwitch = find.byType(SwitchListTile).at(1);
      await reveal(focusSwitch);
      await tester.tap(focusSwitch);
      await tester.pumpAndSettle();
      expect(AppSounds.focusCompletion.value, false);
      expect(refreshes, 1);
      await reveal(find.text('Preview Focus sound'));
      await tester.tap(find.text('Preview Focus sound'));
      await tester.pumpAndSettle();
      expect(calls.length, 3);
      expect(find.text('Enable this sound first.'), findsOneWidget);
      await reveal(focusSwitch);
      await tester.tap(focusSwitch);
      await tester.pumpAndSettle();
      expect(AppSounds.focusCompletion.value, true);
      expect(refreshes, 2);
      fail = true;
      await reveal(find.text('Preview quest sound'));
      await tester.tap(find.text('Preview quest sound'));
      await tester.pumpAndSettle();
      final error = find.text('Speaker unavailable.');
      await reveal(error);
      expect(error.hitTestable(), findsOneWidget);
      await capture(tester, key, 'phase9-audio-error', config.$1);
      await reveal(find.text('Test notification sound'));
      await tester.tap(find.text('Test notification sound'));
      await tester.pumpAndSettle();
      expect(find.text('Allow notifications in Android settings, then retry.'),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
