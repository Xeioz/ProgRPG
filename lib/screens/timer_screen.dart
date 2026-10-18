import 'package:flutter/material.dart';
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
  bool _strict = false;
  bool _sound = true, _working = false, _allowPop = false, _confirming = false;
  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text, style: PixelFonts.body(size: 16))));
  @override
  void dispose() {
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
          strict: _strict);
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
        builder: (context) => SafeArea(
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
            ])));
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

  @override
  Widget build(BuildContext context) {
    final timer = context.watch<TimerProvider>();
    final s = timer.session;
    final active = s?.isActive == true;
    final protect = !widget.embedded && active && s!.mode == TimerMode.focus;
    return PopScope(
        canPop: _allowPop || !protect,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && !widget.embedded) _end(timer, exit: true);
        },
        child: Scaffold(
            appBar:
                AppBar(title: Text('TIMER', style: PixelFonts.title(size: 12))),
            body: Padding(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.paddingOf(context).bottom),
                child: timer.loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(padding: const EdgeInsets.all(18), children: [
                        if (timer.error != null)
                          Text(timer.error!,
                              style: PixelFonts.body(
                                  size: 16, color: PixelColors.fire)),
                        if (timer.notificationWarning != null)
                          Text(timer.notificationWarning!,
                              style: PixelFonts.body(
                                  size: 16, color: PixelColors.gold)),
                        if (!active) ...[
                          if (s != null)
                            Padding(
                                padding: const EdgeInsets.only(bottom: 22),
                                child: PixelCard(
                                    goldBorder: true,
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                              s.state == 'completed'
                                                  ? 'TARGET COMPLETE'
                                                  : 'SESSION SAVED',
                                              style: PixelFonts.label(
                                                  size: 14,
                                                  color: PixelColors.gold)),
                                          const SizedBox(height: 12),
                                          Text(
                                              '${timerDuration(s.activeMs)} active • ${timerDuration(s.breakMs)} break',
                                              style: PixelFonts.body(size: 18)),
                                          Text('Earned ${s.xp} XP',
                                              style: PixelFonts.body(
                                                  size: 18,
                                                  color: PixelColors.emerald)),
                                        ]))),
                          Wrap(
                              spacing: 8,
                              children: TimerMode.values
                                  .map((m) => ChoiceChip(
                                      label: Text(m.name.toUpperCase(),
                                          style: PixelFonts.label(
                                              size: 14,
                                              color: _mode == m
                                                  ? PixelColors.bgCanvas
                                                  : PixelColors.textBright)),
                                      selected: _mode == m,
                                      selectedColor: PixelColors.gold,
                                      onSelected: (_) =>
                                          setState(() => _mode = m)))
                                  .toList()),
                          const SizedBox(height: 16),
                          Text(
                              _mode == TimerMode.focus
                                  ? (_strict
                                      ? 'Strict Focus pauses when you leave Timer or lock the phone. Resume when you return.'
                                      : 'Focus continues across tabs, other apps and screen lock. Pause it whenever you need.')
                                  : _mode == TimerMode.busy
                                      ? 'A countdown for work outside ProgRPG. Continues while you use other apps.'
                                      : 'An open-ended stopwatch. Continues until you pause or end it.',
                              style: PixelFonts.body(size: 17)),
                          const SizedBox(height: 18),
                          TextField(
                              controller: _label,
                              maxLength: 60,
                              decoration: const InputDecoration(
                                  labelText: 'Activity (optional)')),
                          if (_mode != TimerMode.open) ...[
                            Wrap(
                                spacing: 8,
                                children: [15, 30, 60]
                                    .map((m) => TextButton(
                                        onPressed: () => setState(
                                            () => _minutes.text = '$m'),
                                        child: Text('$m min')))
                                    .toList()),
                            TextField(
                                controller: _minutes,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                    labelText: 'Duration in minutes (1–180)')),
                          ],
                          if (_mode == TimerMode.focus)
                            SwitchListTile(
                                title: Text('Strict Focus',
                                    style: PixelFonts.body(size: 18)),
                                subtitle: Text(
                                    'Optional: pause when you leave this page or lock your phone.',
                                    style: PixelFonts.body(size: 16)),
                                value: _strict,
                                onChanged: (v) => setState(() => _strict = v)),
                          if (_mode == TimerMode.focus)
                            Text(
                                'Earn 75 XP per 30 active minutes. Rewards start after 5 minutes. Breaks earn no XP.',
                                style: PixelFonts.body(size: 16)),
                          SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text('Timer sound',
                                  style: PixelFonts.body(size: 18)),
                              value: _sound,
                              onChanged: (v) => setState(() => _sound = v)),
                          TextButton.icon(
                              onPressed: _working ? null : _enableAlarms,
                              icon: const Icon(
                                  Icons.notifications_active_outlined),
                              label: const Text('Enable precise alarms')),
                          if (_mode == TimerMode.focus)
                            Text(
                                'XP is paid when you finish or end the session. Existing sessions keep the reward rules they started with.',
                                style: PixelFonts.body(
                                    size: 16, color: PixelColors.textMuted))
                          else
                            Text(
                                'Time is recorded in Time & Focus. Busy and Open do not award XP.',
                                style: PixelFonts.body(
                                    size: 16, color: PixelColors.textMuted)),
                          const SizedBox(height: 22),
                          PixelButton(
                              label: 'START ${_mode.name.toUpperCase()}',
                              isLoading: _working,
                              onPressed: _working ? null : () => _start(timer)),
                        ] else ...[
                          PixelCard(
                              goldBorder: true,
                              child: Column(children: [
                                Text(
                                    '${s!.mode == TimerMode.focus && s.strict ? 'STRICT FOCUS' : s.mode.name.toUpperCase()} • ${s.state.toUpperCase()}',
                                    style: PixelFonts.label(
                                        size: 14, color: PixelColors.gold)),
                                if (s.label.isNotEmpty)
                                  Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Text(s.label,
                                          style: PixelFonts.body(size: 18),
                                          textAlign: TextAlign.center)),
                                const SizedBox(height: 28),
                                FittedBox(
                                    child: Text(
                                        timerDuration(s.state == 'break'
                                            ? (s.breakUntil == null
                                                ? s.breakMs
                                                : s.breakRemainingMs)
                                            : s.targetMs == null
                                                ? s.activeMs
                                                : s.remainingMs),
                                        style: PixelFonts.stat(
                                            size: 32,
                                            color: PixelColors.xpBlueBright))),
                                const SizedBox(height: 14),
                                Text(
                                    s.state == 'break'
                                        ? (s.breakUntil == null
                                            ? 'TOTAL BREAK TIME'
                                            : 'BREAK REMAINING')
                                        : s.targetMs == null
                                            ? 'ELAPSED'
                                            : 'REMAINING',
                                    style: PixelFonts.label(size: 14)),
                                const SizedBox(height: 20),
                                Text(
                                    'Active ${timerDuration(s.activeMs)} • Break ${timerDuration(s.breakMs)}',
                                    style: PixelFonts.body(size: 17)),
                                if (s.mode == TimerMode.focus) ...[
                                  const SizedBox(height: 12),
                                  Text('Pending: ${s.pendingReward.xp} XP',
                                      style: PixelFonts.body(
                                          size: 18, color: PixelColors.gold)),
                                  Text('Not paid until you end this session.',
                                      style: PixelFonts.body(
                                          size: 16,
                                          color: PixelColors.textMuted))
                                ],
                                if (s.state == 'paused')
                                  Text('Paused time earns no rewards.',
                                      style: PixelFonts.body(size: 16)),
                                if (s.state == 'break')
                                  Text(
                                      'Resume when ready. Your session progress is preserved.',
                                      style: PixelFonts.body(size: 16)),
                              ])),
                          const SizedBox(height: 26),
                          PixelButton(
                              label: s.isRunning ? 'PAUSE' : 'RESUME',
                              isLoading: _working,
                              onPressed: _working
                                  ? null
                                  : () => _act(
                                      timer, s.isRunning ? 'pause' : 'resume')),
                          const SizedBox(height: 14),
                          if (s.state != 'break')
                            PixelButton(
                                label: 'TAKE A BREAK',
                                color: PixelColors.xpBlue,
                                onPressed:
                                    _working ? null : () => _break(timer)),
                          const SizedBox(height: 14),
                          PixelButton(
                              label: 'END SESSION',
                              color: PixelColors.crimson,
                              onPressed: _working ? null : () => _end(timer)),
                          const SizedBox(height: 20),
                          Text(
                              'Only one session can run at a time. Break time stays separate from active time.',
                              style: PixelFonts.body(
                                  size: 16, color: PixelColors.textMuted)),
                        ],
                      ]))));
  }
}
