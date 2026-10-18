import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/timer_session.dart';
import '../providers/timer_provider.dart';
import '../services/notification_service.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/pixel_widgets.dart';

String timerDuration(int milliseconds) {
  final seconds = milliseconds ~/ 1000;
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}

class TimerScreen extends StatefulWidget {
  final bool embedded;
  const TimerScreen({super.key, this.embedded = false});
  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  TimerMode _mode = TimerMode.focus;
  final _minutes = TextEditingController(text: '30');
  final _label = TextEditingController();
  bool _background = false;
  bool _immersive = false;
  bool _sound = true, _working = false, _allowPop = false, _confirming = false;
  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text, style: PixelFonts.body(size: 16))));
  @override
  void dispose() {
    if (_immersive) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    _minutes.dispose();
    _label.dispose();
    super.dispose();
  }

  Future<void> _start(TimerProvider timer) async {
    final minutes = int.tryParse(_minutes.text);
    if (_mode != TimerMode.open &&
        (minutes == null || minutes < 1 || minutes > 180)) {
      _message('Enter 1–180 minutes.');
      return;
    }
    setState(() => _working = true);
    var notificationsAllowed = false;
    try {
      try {
        notificationsAllowed = await NotificationService().requestPermissions();
      } catch (_) {
        // Permission failures must not prevent the offline timer from starting.
      }
      if (!mounted) return;
      final started = await timer.start(_mode,
          target: _mode == TimerMode.open ? null : Duration(minutes: minutes!),
          label: _label.text,
          sound: _sound,
          strict: !_background);
      if (mounted && started && !notificationsAllowed) {
        _message(
            'Timer started. Allow notifications in phone settings to hear timer alerts.');
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _enableAlarms() async {
    setState(() => _working = true);
    var allowed = false;
    try {
      allowed = await NotificationService().enablePreciseReminders();
    } catch (_) {/* The user can retry permission settings. */}
    if (!mounted) return;
    setState(() => _working = false);
    _message(allowed
        ? 'Precise timer alarms are enabled.'
        : 'Precise alarms are not enabled. Phone settings may delay background alerts.');
  }

  Future<void> _act(TimerProvider timer, String action,
      {Duration? breakTarget}) async {
    setState(() => _working = true);
    await timer.command(action, breakTarget: breakTarget);
    if (mounted) setState(() => _working = false);
  }

  Future<void> _break(TimerProvider timer) async {
    final duration = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
                child: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('TAKE A BREAK',
                      style:
                          PixelFonts.title(size: 11, color: PixelColors.gold))),
              for (final minutes in [5, 10, 0])
                ListTile(
                    title: Text(
                        minutes == 0
                            ? 'Open-ended break'
                            : '$minutes-minute break',
                        style: PixelFonts.body(size: 19)),
                    onTap: () => Navigator.pop(context, minutes)),
            ]))));
    if (!mounted || duration == null) return;
    await _act(timer, 'break',
        breakTarget: duration == 0 ? null : Duration(minutes: duration));
  }

  Future<void> _end(TimerProvider timer, {bool exit = false}) async {
    if (_confirming || _working) return;
    _confirming = true;
    final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: Text('END SESSION?', style: PixelFonts.title(size: 11)),
                content: Text(
                    'Save the active time and collect earned rewards? This ends the session; a new Focus session starts from zero.',
                    style: PixelFonts.body(size: 17)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Keep session')),
                  TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('End & save'))
                ]));
    _confirming = false;
    if (!mounted || accepted != true) return;
    await _act(timer, 'end');
    if (mounted && exit && timer.session?.isActive != true) {
      setState(() => _allowPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  void _presentation(bool immersive) {
    if (_immersive == immersive) return;
    _immersive = immersive;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(SystemChrome.setEnabledSystemUIMode(immersive
            ? SystemUiMode.immersiveSticky
            : SystemUiMode.edgeToEdge));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final timer = context.watch<TimerProvider>();
    final session = timer.session;
    final active = session?.isActive == true;
    final running = active && session!.isRunning;
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    _presentation(running && landscape);
    return PopScope(
        canPop: widget.embedded || _allowPop || !active,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && !widget.embedded) {
            if (running) {
              _act(timer, 'pause');
            } else {
              _end(timer, exit: true);
            }
          }
        },
        child: Scaffold(
          appBar: running
              ? null
              : RpgAppBar.adaptive(context,
                  title: Text('TIMER', style: PixelFonts.title(size: 12))),
          body: SafeArea(
              top: running,
              bottom: running,
              child: Padding(
                  padding: EdgeInsets.only(
                      bottom:
                          running ? 0 : MediaQuery.paddingOf(context).bottom),
                  child: timer.loading
                      ? const Center(child: CircularProgressIndicator())
                      : active
                          ? _sessionView(timer, session!, landscape)
                          : _setup(timer, session))),
        ));
  }

  Widget _setup(TimerProvider timer, TimerSession? last) =>
      ListView(padding: const EdgeInsets.all(18), children: [
        if (timer.error != null) _feedback(timer.error!, PixelColors.fire),
        if (timer.notificationWarning != null)
          _feedback(timer.notificationWarning!, PixelColors.gold),
        if (last != null)
          Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: PixelCard(
                  goldBorder: true,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                            last.state == 'completed'
                                ? 'TARGET COMPLETE'
                                : 'SESSION SAVED',
                            style: PixelFonts.label(color: PixelColors.gold)),
                        const SizedBox(height: 10),
                        Text(
                            '${timerDuration(last.activeMs)} active • ${timerDuration(last.breakMs)} break',
                            style: PixelFonts.body()),
                        Text('Earned ${last.xp} XP',
                            style: PixelFonts.body(color: PixelColors.emerald)),
                      ]))),
        Wrap(
            alignment: WrapAlignment.center,
            runAlignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: TimerMode.values
                .map((mode) => ChoiceChip(
                    label: Text(mode.name.toUpperCase(),
                        style: PixelFonts.label(
                            color: _mode == mode
                                ? PixelColors.bgCanvas
                                : PixelColors.textBright)),
                    selected: mode == _mode,
                    onSelected: (_) => setState(() => _mode = mode)))
                .toList()),
        const SizedBox(height: 16),
        Text(
            _mode == TimerMode.focus
                ? (_background
                    ? 'Focus continues when you switch apps or lock the phone.'
                    : 'Focus pauses when you leave the app or lock your phone. Return and tap Resume.')
                : _mode == TimerMode.busy
                    ? 'A countdown for work outside ProgRPG. Continues in the background.'
                    : 'An open-ended stopwatch. Continues until you pause or end it.',
            style: PixelFonts.body()),
        const SizedBox(height: 18),
        PixelCard(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              TextField(
                  controller: _label,
                  maxLength: 60,
                  decoration:
                      const InputDecoration(labelText: 'Activity (optional)')),
              if (_mode != TimerMode.open) ...[
                const SizedBox(height: 20),
                Wrap(
                    alignment: WrapAlignment.center,
                    runAlignment: WrapAlignment.center,
                    spacing: 12,
                    children: [15, 30, 60]
                        .map((m) => TextButton(
                            onPressed: () =>
                                setState(() => _minutes.text = '$m'),
                            child: Text('$m min')))
                        .toList()),
                const SizedBox(height: 24),
                TextField(
                    controller: _minutes,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Duration (minutes)',
                        helperText: 'Choose 1–180 minutes')),
              ],
            ])),
        const SizedBox(height: 16),
        if (_mode == TimerMode.focus)
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Continue Focus in background',
                  style: PixelFonts.body()),
              subtitle: Text(
                  'Off by default. Enable before starting to count time across other apps and screen lock.',
                  style: PixelFonts.body(color: PixelColors.textMuted)),
              value: _background,
              onChanged: (v) => setState(() => _background = v)),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Timer sound', style: PixelFonts.body()),
            value: _sound,
            onChanged: (v) => setState(() => _sound = v)),
        TextButton.icon(
            onPressed: _working ? null : _enableAlarms,
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Enable precise alarms')),
        const SizedBox(height: 12),
        Text(
            _mode == TimerMode.focus
                ? 'Earn 75 XP per 30 active minutes. Rewards start after 5 minutes; breaks earn no XP. XP is paid when you finish or end the session.'
                : 'Time is recorded in Time & Focus. Busy and Open do not award XP.',
            style: PixelFonts.body(color: PixelColors.textMuted)),
        const SizedBox(height: 20),
        PixelButton(
            label: 'START ${_mode.name.toUpperCase()}',
            isLoading: _working,
            onPressed: _working ? null : () => _start(timer)),
      ]);

  Widget _feedback(String text, Color color) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
          liveRegion: true,
          child: Text(text, style: PixelFonts.body(color: color))));

  Widget _sessionView(TimerProvider timer, TimerSession s, bool landscape) =>
      LayoutBuilder(builder: (context, c) {
        final running = s.isRunning;
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
        final title = s.label.isEmpty ? s.mode.name.toUpperCase() : s.label;
        final displayMs = s.state == 'break'
            ? (s.breakUntil == null ? s.breakMs : s.breakRemainingMs)
            : s.targetMs == null
                ? s.activeMs
                : s.remainingMs;
        final clock =
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: PixelFonts.label(size: 18, color: PixelColors.gold)),
          const SizedBox(height: 12),
          Expanded(
              child: Semantics(
                  label: s.state == 'break'
                      ? 'Break time'
                      : s.targetMs == null
                          ? 'Elapsed time'
                          : 'Remaining time',
                  value: timerDuration(displayMs),
                  child: ExcludeSemantics(
                      child: SizedBox.expand(
                          child: FittedBox(
                              fit: BoxFit.contain,
                              child: Text(timerDuration(displayMs),
                                  key: const ValueKey('timer-countdown'),
                                  style: PixelFonts.stat(
                                      size: 100,
                                      color: PixelColors.xpBlueBright))))))),
          const SizedBox(height: 12),
          Text(
              s.state == 'paused'
                  ? 'PAUSED'
                  : s.state == 'break'
                      ? 'ON BREAK'
                      : s.targetMs == null
                          ? 'ELAPSED'
                          : 'REMAINING',
              style: PixelFonts.label(
                  color: s.state == 'paused'
                      ? PixelColors.gold
                      : PixelColors.textBright)),
          const SizedBox(height: 16),
          if (s.targetMs != null) ...[
            PixelProgressBar(
                value: s.activeMs / s.targetMs!,
                label: 'Session progress',
                height: 18,
                fillColor: PixelColors.emerald),
            const SizedBox(height: 6),
            Text(
                '${(s.activeMs / s.targetMs! * 100).clamp(0, 100).round()}% complete',
                style: PixelFonts.label()),
          ] else
            Text('Open-ended session • no target',
                style: PixelFonts.label(color: PixelColors.textMuted)),
        ]);
        final controls = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (timer.error != null)
                _feedback(timer.error!, PixelColors.fire),
              if (timer.notificationWarning != null)
                _feedback(timer.notificationWarning!, PixelColors.gold),
              if (!running) ...[
                Text(
                    'Active ${timerDuration(s.activeMs)} • Break ${timerDuration(s.breakMs)}',
                    textAlign: TextAlign.center,
                    style: PixelFonts.body()),
                if (s.mode == TimerMode.focus)
                  Text('Pending: ${s.pendingReward.xp} XP',
                      textAlign: TextAlign.center,
                      style: PixelFonts.body(color: PixelColors.gold)),
                const SizedBox(height: 12),
              ],
              PixelButton(
                  label: running ? 'PAUSE' : 'RESUME',
                  isLoading: _working,
                  onPressed: _working
                      ? null
                      : () => _act(timer, running ? 'pause' : 'resume')),
              if (s.state != 'break') ...[
                const SizedBox(height: 10),
                PixelButton(
                    label: 'TAKE A BREAK',
                    color: PixelColors.xpBlueBright,
                    onPressed: _working ? null : () => _break(timer)),
              ],
              const SizedBox(height: 10),
              PixelButton(
                  label: 'END SESSION',
                  color: PixelColors.crimsonBright,
                  onPressed: _working ? null : () => _end(timer)),
            ]);
        if (landscape && running && !largeText && c.maxHeight >= 260) {
          return Padding(
              padding: const EdgeInsets.all(18),
              child: Row(children: [
                Expanded(flex: 3, child: clock),
                const SizedBox(width: 28),
                Expanded(
                    flex: 2, child: SingleChildScrollView(child: controls)),
              ]));
        }
        // Short displays and large text scroll instead of clipping essential controls.
        if (c.maxHeight < 620 || largeText || !running) {
          return ListView(padding: const EdgeInsets.all(18), children: [
            SizedBox(height: largeText ? 390 : 300, child: clock),
            const SizedBox(height: 24),
            controls,
          ]);
        }
        return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Expanded(child: clock),
              const SizedBox(height: 24),
              controls,
            ]));
      });
}
