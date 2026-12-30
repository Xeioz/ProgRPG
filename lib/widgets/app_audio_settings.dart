import 'pixel/pixel_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/realm_theme.dart';
import '../services/app_sounds.dart';
import '../services/notification_service.dart';
import '../theme/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';

class AppAudioSettings extends StatefulWidget {
  final Future<void> Function()? onFocusPreferenceChanged;
  const AppAudioSettings({super.key, this.onFocusPreferenceChanged});
  @override
  State<AppAudioSettings> createState() => _AppAudioSettingsState();
}

class _AppAudioSettingsState extends State<AppAudioSettings> {
  bool _busy = false;
  String? _message;
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) {
        setState(() => _message = error is StateError
            ? error.message.toString()
            : error is PlatformException
                ? error.message ?? 'Device audio is unavailable.'
                : 'Could not save or test audio. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _preview(Future<bool> Function() action) => _run(() async {
        final played = await action();
        if (mounted) {
          setState(() => _message = played
              ? 'Sound played. Use your media volume to adjust it.'
              : AppSounds.lastError.value ?? 'Audio is unavailable.');
        }
      });

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    return PixelCard(
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
              'Original RPG cues for your progress. Each sound can be muted separately.',
              style: PixelFonts.body(size: 15, color: palette.textMuted)),
          const SizedBox(height: 16),
          for (final cue in FeedbackCue.values) ...[
            ValueListenableBuilder<bool>(
                valueListenable: AppSounds.preference(cue),
                builder: (context, enabled, _) => SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          switch (cue) {
                            FeedbackCue.quest => 'Quest completion sound',
                            FeedbackCue.focus => 'Focus completion sound',
                            FeedbackCue.level => 'Level-up sound',
                          },
                          style: PixelFonts.body(
                              size: 17, color: palette.accent)),
                      subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                              switch (cue) {
                                FeedbackCue.quest =>
                                  'First completion only. Daily quests chime once each day.',
                                FeedbackCue.focus =>
                                  'Reaching your Focus target. Early endings do not play this cue.',
                                FeedbackCue.level =>
                                  'A new highest level. Plays instead of other completion cues.',
                              },
                              style: PixelFonts.body(
                                  size: 14, color: palette.textMuted))),
                      value: enabled,
                      onChanged: _busy
                          ? null
                          : (value) => _run(() async {
                                await AppSounds.setFeedback(cue, value);
                                if (cue == FeedbackCue.focus) {
                                  await widget.onFocusPreferenceChanged?.call();
                                }
                              }),
                    )),
            const SizedBox(height: 8),
            OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _preview(() => AppSounds.previewFeedback(cue)),
                icon: const PixelIcon(Icons.volume_up_outlined),
                label: Text('Preview ${switch (cue) {
                  FeedbackCue.quest => 'quest',
                  FeedbackCue.focus => 'Focus',
                  FeedbackCue.level => 'level-up'
                }} sound')),
            const SizedBox(height: 14),
            Divider(color: palette.border.withValues(alpha: 0.35)),
            const SizedBox(height: 10),
          ],
          ValueListenableBuilder<bool>(
              valueListenable: AppSounds.clicks,
              builder: (context, enabled, _) => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Button click sounds',
                        style:
                            PixelFonts.body(size: 17, color: palette.accent)),
                    subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                            'Optional soft clicks for primary actions and navigation. Off by default.',
                            style: PixelFonts.body(
                                size: 14, color: palette.textMuted))),
                    value: enabled,
                    onChanged: _busy
                        ? null
                        : (value) => _run(() => AppSounds.setClicks(value)),
                  )),
          const SizedBox(height: 10),
          OutlinedButton(
              onPressed: _busy ? null : () => _preview(AppSounds.previewClick),
              child: const Text('Test button click')),
          const SizedBox(height: 14),
          OutlinedButton.icon(
              onPressed:
                  _busy ? null : () => _preview(AppSounds.previewReminder),
              icon: const PixelIcon(Icons.music_note),
              label: const Text('Preview reminder chime')),
          const SizedBox(height: 10),
          OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => _run(() async {
                        await NotificationService().testReminderSound();
                        if (mounted) {
                          setState(() => _message =
                              'Test notification sent. Check its sound and channel settings.');
                        }
                      }),
              icon: const PixelIcon(Icons.notifications_active_outlined),
              label: const Text('Test notification sound')),
          const SizedBox(height: 10),
          TextButton(
              onPressed:
                  _busy ? null : () => _run(AppSounds.openNotificationSettings),
              child: const Text('Open notification settings')),
          const SizedBox(height: 12),
          Text(
              'Sounds are optional; your progress and visual feedback work in silent mode too.',
              style: PixelFonts.body(size: 14, color: palette.textMuted)),
          if (_message != null) ...[
            const SizedBox(height: 14),
            Semantics(
                liveRegion: true,
                child: Text(_message!,
                    style: PixelFonts.body(color: palette.accent))),
          ],
        ],
      ));
  }
}
