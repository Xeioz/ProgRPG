import '../widgets/pixel/craft/rpg_craft.dart';
import '../widgets/pixel/pixel_icon.dart';
import 'saved_activities_screen.dart';
import '../widgets/activity_stopped_notice.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/realm_theme.dart';
import '../models/timer_session.dart';
import '../models/task.dart';
import '../services/database_service.dart';
import '../widgets/pip_overlay.dart';
import '../widgets/quest_link_picker.dart';
import '../widgets/weekly_boss_card.dart';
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
  final bool visible;
  final Task? initialTask;
  final Future<void> Function(int)? onNavigate;
  const TimerScreen(
      {super.key,
      this.embedded = false,
      this.visible = true,
      this.initialTask,
      this.onNavigate});
  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  TimerMode _mode = TimerMode.focus;
  late Task? _linked = widget.initialTask;
  Future<void> _chooseQuest(TimerProvider timer) async {
    final task = await Navigator.push<Task>(context,
        MaterialPageRoute(builder: (_) => QuestLinkPicker(db: timer.db)));
    if (mounted && task != null) setState(() => _setLink(task));
  }

  final _minutes = TextEditingController(text: '30');
  final _label = TextEditingController();
  bool _background = false;
  bool _alertsDisabled = false;
  bool _immersive = false;
  bool _showOptions = false;
  bool _sound = true, _working = false, _allowPop = false, _confirming = false;
  TimerProvider? _routeTimer;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _stopNotice;
  void _clearStopNotice() {
    _stopNotice?.close();
    _stopNotice = null;
  }

  @override
  void didUpdateWidget(covariant TimerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visible && !widget.visible) _clearStopNotice();
  }

  @override
  void initState() {
    super.initState();
    _setLink(_linked);
    if (!widget.embedded) {
      _routeTimer = context.read<TimerProvider>();
      _routeTimer!.retainFocusRoute();
    }
  }

  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text, style: PixelFonts.body(size: 16))));
  @override
  void dispose() {
    _clearStopNotice();
    if (_routeTimer != null) unawaited(_routeTimer!.releaseFocusRoute());
    if (_immersive) {
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    _minutes.dispose();
    _label.dispose();
    super.dispose();
  }

  void _setLink(Task? task) {
    _linked = task;
    if (task?.isTimerDriven == true) {
      if (_mode == TimerMode.open) _mode = TimerMode.focus;
      _minutes.text =
          '${(linkedQuestDuration(task!)!.inMilliseconds / 60000).ceil()}';
    }
  }

  Future<void> _continueActivity(TimerProvider timer, TimerSession last) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      final previousLink = await timer.db.timerQuestLink(last.id);
      final taskId = previousLink?['task_id'] as int?;
      final linked = taskId == null ? null : await timer.db.getTask(taskId);
      if (!mounted) return;
      if (taskId != null && linked == null) {
        _message(
            'The linked quest is unavailable. Choose another quest or start an unlinked activity.');
        return;
      }
      setState(() {
        _mode = last.mode;
        _background = !last.strict;
        _sound = last.sound;
        _label.text = last.label;
        final remaining =
            last.remainingMs > 0 ? last.remainingMs : last.targetMs ?? 1800000;
        _minutes.text = '${(remaining / 60000).ceil().clamp(1, 180)}';
        _setLink(linked);
      });
    } catch (_) {
      if (mounted) {
        _message('Could not prepare this activity. Please try again.');
      }
      return;
    } finally {
      if (mounted) setState(() => _working = false);
    }
    if (mounted) await _start(timer, continuationOf: last.id);
  }

  Future<void> _stopActivity(TimerProvider timer, int id) async {
    if (_working) return;
    setState(() => _working = true);
    final saved = await timer.setActivitySaved(id, false);
    if (!mounted) return;
    setState(() => _working = false);
    if (saved) {
      _stopNotice = showActivityStoppedNotice(
          context, () => timer.setActivitySaved(id, true));
      final current = _stopNotice;
      current!.closed.then((_) {
        if (identical(_stopNotice, current)) _stopNotice = null;
      });
    }
  }

  Future<void> _start(TimerProvider timer, {int? continuationOf}) async {
    if (_working) return;
    setState(() => _working = true);
    var notificationsAllowed = false;
    try {
      Duration? target;
      if (_linked != null) {
        final fresh = await timer.db.getTask(_linked!.id);
        if (!mounted) return;
        if (fresh == null) {
          _message(
              'This quest is no longer available. Remove or change the link.');
          return;
        }
        setState(() => _setLink(fresh));
        target = linkedQuestDuration(fresh);
        if (target == Duration.zero) {
          _message(
              'This quest target is already complete. Choose another quest or remove the link.');
          return;
        }
      }
      final minutes = int.tryParse(_minutes.text);
      if (target == null && _mode != TimerMode.open) {
        if (minutes == null || minutes < 1 || minutes > 180) {
          _message('Enter 1–180 minutes.');
          return;
        }
        target = Duration(minutes: minutes);
      }
      try {
        notificationsAllowed = await NotificationService().requestPermissions();
      } catch (_) {
        // Permission failures must not prevent the offline timer from starting.
      }
      if (!mounted) return;
      final started = await timer.start(_mode,
          target: _mode == TimerMode.open ? null : target,
          label:
              _label.text.trim().isEmpty ? _linked?.title ?? '' : _label.text,
          sound: _sound,
          strict: !_background,
          taskId: _linked?.id,
          continuationOf: continuationOf);
      if (mounted && started) ScaffoldMessenger.of(context).clearSnackBars();
      if (mounted && started && !notificationsAllowed) {
        setState(() => _alertsDisabled = true);
      }
    } catch (_) {
      if (mounted) {
        _message(
            'Could not prepare the timer. Your saved sessions are unchanged.');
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
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: RpgCraftFrame(
            style: RpgCraftStyle.indigoRope,
            withVines: true,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const RpgSectionHeader(title: 'TAKE A BREAK'),
                  const SizedBox(height: 12),
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    RpgCraftButton(
                      label: const [5, 10, 0][i] == 0
                          ? 'Open-ended break'
                          : '${const [5, 10, 0][i]}-minute break',
                      style: i == 0
                          ? RpgButtonStyle.carvedOak
                          : i == 1
                              ? RpgButtonStyle.carvedOak
                              : RpgButtonStyle.indigoChip,
                      icon: PixelIcon(
                        Icons.hourglass_bottom,
                        color: i == 2
                            ? (context.craft.isLight
                                ? context.craft.insetText
                                : context.craft.woodTextPrimary)
                            : context.craft.woodTextPrimary,
                      ),
                      onPressed: () =>
                          Navigator.pop(context, const [5, 10, 0][i]),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted || duration == null) return;
    await _act(timer, 'break',
        breakTarget: duration == 0 ? null : Duration(minutes: duration));
  }

  Future<void> _end(TimerProvider timer, {bool exit = false}) async {
    if (_confirming || _working) return;
    _confirming = true;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: RpgCraftFrame(
            style: RpgCraftStyle.ambushCrimson,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'END SESSION?',
                    textAlign: TextAlign.center,
                    style: PixelFonts.title(
                      size: 14,
                      color: const Color(0xFFFFE599),
                    ).copyWith(
                      shadows: const [
                        Shadow(color: Colors.black87, offset: Offset(0, 1.5)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Save the active time and collect earned rewards? This ends the session; a new Focus session starts from zero.',
                    textAlign: TextAlign.center,
                    style: PixelFonts.body(
                      size: 16,
                      color: const Color(0xFFFFF4EE),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: RpgCraftButton(
                          label: 'Keep session',
                          style: RpgButtonStyle.chiseledStone,
                          compact: true,
                          fontSize: 13.5,
                          onPressed: () => Navigator.pop(context, false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: RpgCraftButton(
                          label: 'End & save',
                          style: RpgButtonStyle.crimson3D,
                          compact: true,
                          fontSize: 13.5,
                          onPressed: () => Navigator.pop(context, true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    _confirming = false;
    if (!mounted || accepted != true) return;
    await _act(timer, 'end');
    final ended = timer.session;
    if (mounted && ended != null && !ended.isActive) {
      notifyPipCelebration(
        ended.state == 'completed'
            ? 'You finished the whole session! That Boss didn\'t stand a chance!'
            : 'Don\'t let the Boss get to you — showing up still counts! Take a breather and strike back stronger.',
      );
    }
    if (mounted && exit && timer.session?.isActive != true) {
      setState(() => _allowPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  Future<void> _pages() async {
    final destination = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
                child: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final item in [
                (0, 'Home', Icons.home),
                (2, 'Calendar', Icons.calendar_month),
                (3, 'Stats', Icons.bar_chart_rounded),
                (4, 'Menu', Icons.settings_outlined)
              ])
                ListTile(
                    leading: PixelIcon(item.$3),
                    title: Text(item.$2),
                    onTap: () => Navigator.pop(context, item.$1)),
            ]))));
    if (mounted && destination != null) {
      await widget.onNavigate?.call(destination);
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
    _presentation(active && landscape && widget.visible);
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
          backgroundColor: context.realm.bgCanvas,
          appBar: running || (active && landscape)
              ? null
              : RpgAppBar.adaptive(context, title: const Text('TIMER')),
          body: SafeArea(
              top: running || (active && landscape),
              bottom: false,
              child: timer.loading
                  ? const Center(child: CircularProgressIndicator())
                  : active
                      ? _sessionView(timer, session!, landscape)
                      : _setup(timer, session)),
        ));
  }

  Widget _setup(TimerProvider timer, TimerSession? last) => ListView(
          padding: EdgeInsets.fromLTRB(
              18, 18, 18, 18 + MediaQuery.paddingOf(context).bottom),
          children: [
            if (timer.error != null) _feedback(timer.error!, PixelColors.fire),
            if (timer.screenAwakeWarning != null)
              _feedback(timer.screenAwakeWarning!, PixelColors.gold),
            if (timer.notificationWarning != null)
              _feedback(timer.notificationWarning!, PixelColors.gold),
            if (_alertsDisabled)
              _feedback(
                  'Phone alerts are disabled. Enable notifications in phone settings to receive background alerts.',
                  PixelColors.gold),
            if (last != null && last.activityOpen)
              Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: PixelCard(
                      goldBorder: true,
                      withVines: true,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                                last.state == 'completed'
                                    ? 'TARGET COMPLETE'
                                    : 'SESSION SAVED',
                                style: PixelFonts.label(
                                    color: context.realm.accent)),
                            const SizedBox(height: 12),
                            Text(
                                last.label.isNotEmpty
                                    ? last.label
                                    : timer.questLink?['title'] as String? ??
                                        '${last.mode.name.toUpperCase()} activity',
                                textAlign: TextAlign.center),
                            const SizedBox(height: 10),
                            Text(
                                '${timerDuration(last.activeMs)} active • ${timerDuration(last.breakMs)} break',
                                style: PixelFonts.body()),
                            if (timer.questLink != null) ...[
                              const SizedBox(height: 16),
                              Text('Linked: ${timer.questLink!['title']}',
                                  textAlign: TextAlign.center,
                                  style: PixelFonts.body()),
                              const SizedBox(height: 12),
                              Text(
                                  'Recorded ${formatQuantity((timer.contributionSummary?['milliseconds'] as num? ?? 0) / 60000)} active min.',
                                  style: PixelFonts.body(),
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              Text(
                                  (timer.contributionSummary?['amount']
                                                  as num? ??
                                              0) >
                                          0
                                      ? 'Added ${formatQuantity((timer.contributionSummary!['amount'] as num).toDouble())} ${timer.questLink!['unit']} to quest quantity.'
                                      : 'Effort recorded; quest quantity unchanged.',
                                  textAlign: TextAlign.center,
                                  style: PixelFonts.body(
                                      color: context.realm.secondary)),
                              const SizedBox(height: 16),
                              Text(
                                  'Quest completion rewards are separate from the session reward.',
                                  textAlign: TextAlign.center,
                                  style: PixelFonts.body(
                                      color: context.realm.textMuted)),
                            ],
                            const SizedBox(height: 16),
                            Text('Session reward: ${last.xp} XP',
                                style: PixelFonts.body(
                                    color: context.realm.positive)),
                            const SizedBox(height: 16),
                            Text(
                                'Saved as a finished record. Continuing starts a new session.',
                                textAlign: TextAlign.center,
                                style: PixelFonts.body(
                                    size: 14, color: context.realm.textMuted)),
                            const SizedBox(height: 16),
                            PixelButton(
                              key: const ValueKey('continue-activity'),
                              label: last.state == 'completed'
                                  ? 'Repeat activity'
                                  : 'Continue activity',
                              icon: const PixelIcon(Icons.play_arrow),
                              onPressed: _working
                                  ? null
                                  : () => _continueActivity(timer, last),
                            ),
                            const SizedBox(height: 10),
                            RpgCraftButton(
                              key: const ValueKey('stop-activity'),
                              label: 'Stop activity',
                              style: RpgButtonStyle.chiseledStone,
                              compact: true,
                              fontSize: 13.5,
                              icon: PixelIcon(
                                Icons.stop,
                                color: context.craft.stoneText,
                              ),
                              onPressed: _working
                                  ? null
                                  : () => _stopActivity(timer, last.id),
                            ),
                          ]))),
            Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: InkWell(
                  key: const ValueKey('saved-activities'),
                  borderRadius: BorderRadius.circular(4),
                  onTap: _working
                      ? null
                      : () async {
                          final selected = await Navigator.push<TimerSession>(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const SavedActivitiesScreen()));
                          if (mounted && selected != null) {
                            await _continueActivity(timer, selected);
                          }
                        },
                  child: RpgCraftFrame(
                    style: RpgCraftStyle.carvedWood,
                    withVines: true,
                    sapphireCorners: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PixelIcon(
                          Icons.history,
                          size: 20,
                          color: context.craft.woodTextPrimary,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Saved activities (${timer.savedActivityCount})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PixelFonts.label(
                              size: 14,
                              color: context.craft.woodTextPrimary,
                            ).copyWith(
                              shadows: [
                                Shadow(
                                  color: context.craft.woodTextShadow,
                                  offset: const Offset(0, 1.2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )),
            PixelFlexTabs<TimerMode>(
              items: [
                for (final mode in TimerMode.values)
                  (mode, mode.name.toUpperCase()),
              ],
              selected: _mode,
              disabled: {
                if (_linked?.isTimerDriven == true) TimerMode.open,
              },
              onSelected: _working
                  ? null
                  : (mode) => setState(() => _mode = mode),
            ),
            const SizedBox(height: 12),
            if (_mode == TimerMode.focus) ...[
              WeeklyBossCard(
                compactBattle: true,
                sessionJustStopped: last != null &&
                    last.activityOpen &&
                    last.mode == TimerMode.focus &&
                    last.state == 'ended',
              ),
              const SizedBox(height: 12),
            ],
            RpgCraftFrame(
              style: RpgCraftStyle.woodInset,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Text(
                _mode == TimerMode.focus
                    ? (_background
                        ? 'Focus continues when you switch apps or lock the phone.'
                        : 'Focus pauses when you leave the app or lock your phone. Return and tap Resume.')
                    : _mode == TimerMode.busy
                        ? 'A countdown for work outside ProgRPG. Continues in the background.'
                        : 'An open-ended stopwatch. Continues until you pause or end it.',
                style: PixelFonts.body(
                  size: 13.5,
                  color: context.craft.insetText,
                ),
              ),
            ),
            const SizedBox(height: 14),
            RpgCraftFrame(
                style: RpgCraftStyle.carvedWood,
                withVines: true,
                sapphireCorners: true,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  TextField(
                      controller: _label,
                      maxLength: 60,
                      style: PixelFonts.body(
                        size: 16,
                        color: context.craft.woodTextPrimary,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Activity (optional)',
                        fillColor: context.craft.insetBg,
                        labelStyle: PixelFonts.label(
                          size: 14,
                          color: context.craft.woodTextMuted,
                        ),
                        counterStyle: PixelFonts.label(
                          size: 12,
                          color: context.craft.woodTextMuted,
                        ),
                      )),
                  if (_mode != TimerMode.open) ...[
                    const SizedBox(height: 16),
                    if (_linked?.isTimerDriven != true)
                      Row(
                        children: [
                          for (var i = 0; i < 3; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: RpgCraftButton(
                                label: '${const [15, 30, 60][i]} min',
                                style: _minutes.text.trim() ==
                                        '${const [15, 30, 60][i]}'
                                    ? RpgButtonStyle.goldActive
                                    : RpgButtonStyle.carvedOak,
                                compact: true,
                                fontSize: 13.5,
                                onPressed: () => setState(() =>
                                    _minutes.text = '${const [15, 30, 60][i]}'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    const SizedBox(height: 18),
                    TextField(
                        controller: _minutes,
                        readOnly: _linked?.isTimerDriven == true,
                        keyboardType: TextInputType.number,
                        style: PixelFonts.body(
                          size: 16,
                          color: context.craft.woodTextPrimary,
                        ),
                        decoration: InputDecoration(
                            fillColor: context.craft.insetBg,
                            labelStyle: PixelFonts.label(
                              size: 14,
                              color: context.craft.woodTextMuted,
                            ),
                            helperStyle: PixelFonts.body(
                              size: 13,
                              color: context.craft.woodTextMuted,
                            ),
                            labelText: _linked?.isTimerDriven == true
                                ? 'Automatic quest duration'
                                : 'Duration (minutes)',
                            helperText: _linked?.isTimerDriven == true
                                ? 'Exact remaining time: ${timerDuration(linkedQuestDuration(_linked!)!.inMilliseconds)}. Up to 180 min per session.'
                                : 'Choose 1–180 minutes')),
                  ],
                ])),
            const SizedBox(height: 16),
            PixelCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  Text('LINK TO A QUEST',
                      style: PixelFonts.title(color: context.realm.accent)),
                  const SizedBox(height: 12),
                  Text(_linked?.title ?? 'No quest linked • time only'),
                  if (_linked?.isTimerDriven == true)
                    const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text(
                            'Focus or Busy counts down the remaining target automatically. Longer targets use 180-minute blocks.')),
                  const SizedBox(height: 10),
                  Text(_linked?.isQuantity == true &&
                          timerUnitMilliseconds(_linked!.unit) != null
                      ? 'Active time advances this ${_linked!.unit} target when the session ends. Breaks are excluded. Time is recorded by linked timers only.'
                      : 'Linking records effort. Checkbox quests and milestones still need your completion action.'),
                  const SizedBox(height: 12),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    RpgCraftButton(
                        label:
                            _linked == null ? 'Choose quest' : 'Change quest',
                        style: RpgButtonStyle.carvedOak,
                        compact: true,
                        fontSize: 13.5,
                        onPressed: _working ? null : () => _chooseQuest(timer)),
                    if (_linked != null)
                      RpgCraftButton(
                          label: 'Remove link',
                          style: RpgButtonStyle.indigoChip,
                          compact: true,
                          fontSize: 13.5,
                          onPressed: _working
                              ? null
                              : () => setState(() {
                                    _setLink(null);
                                    _minutes.text = '30';
                                  })),
                  ]),
                ])),
            const SizedBox(height: 16),
            PixelButton(
                label: 'START ${_mode.name.toUpperCase()}',
                icon: const PixelIcon(Icons.play_arrow),
                isLoading: _working,
                onPressed: _working ? null : () => _start(timer)),
            const SizedBox(height: 14),
            RpgCraftButton(
                style: RpgButtonStyle.indigoChip,
                compact: true,
                onPressed: () => setState(() => _showOptions = !_showOptions),
                icon: PixelIcon(
                  _showOptions ? Icons.expand_less : Icons.tune,
                  color: context.craft.isLight
                      ? context.craft.insetText
                      : context.craft.woodTextPrimary,
                ),
                label: _showOptions
                    ? 'Hide timer options'
                    : 'Timer options & audio'),
            if (_showOptions) ...[
              const SizedBox(height: 8),
              if (_mode == TimerMode.focus)
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Keep screen awake during Focus'),
                    subtitle: Text(
                        'Prevents automatic screen timeout while Focus runs.',
                        style: PixelFonts.body(
                            size: 14, color: context.realm.textMuted)),
                    value: timer.keepScreenAwake,
                    onChanged: timer.setKeepScreenAwake),
              if (_mode == TimerMode.focus)
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Continue Focus in background',
                        style: PixelFonts.body()),
                    subtitle: Text(
                        'Enable before starting to count time across apps.',
                        style: PixelFonts.body(
                            size: 14, color: context.realm.textMuted)),
                    value: _background,
                    onChanged: (v) => setState(() => _background = v)),
              SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Timer sound', style: PixelFonts.body()),
                  value: _sound,
                  onChanged: (v) => setState(() => _sound = v)),
              TextButton.icon(
                  onPressed: _working ? null : _enableAlarms,
                  icon: const PixelIcon(Icons.notifications_active_outlined),
                  label: const Text('Enable precise alarms')),
            ],
            const SizedBox(height: 92),
          ]);

  Widget _feedback(String text, Color color) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
          liveRegion: true,
          child: Text(text, style: PixelFonts.body(color: color))));

  Widget _sessionView(TimerProvider timer, TimerSession s, bool landscape) =>
      LayoutBuilder(builder: (context, c) {
        final running = s.isRunning;
        final onBreak = s.state == 'break';
        final isPaused = s.state == 'paused';
        final isBusy = s.mode == TimerMode.busy;
        final craft = context.craft;
        final palette = context.realm;
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
        final title = s.label.isNotEmpty
            ? s.label
            : timer.questLink?['title'] as String? ?? s.mode.name.toUpperCase();
        final displayMs = onBreak
            ? (s.breakUntil == null ? s.breakMs : s.breakRemainingMs)
            : s.targetMs == null
                ? s.activeMs
                : s.remainingMs;

        final clockFrameStyle = (!onBreak && isBusy)
            ? RpgCraftStyle.carvedWood
            : RpgCraftStyle.indigoRope;
        final onWoodClock = clockFrameStyle == RpgCraftStyle.carvedWood;
        final clockColor = onBreak
            ? palette.positive
            : isPaused
                ? (onWoodClock ? craft.goldGlow : palette.accent)
                : onWoodClock
                    ? (craft.isLight ? const Color(0xFF241306) : craft.goldGlow)
                    : palette.secondary;
        final statusLabel = isPaused
            ? 'PAUSED'
            : onBreak
                ? 'ON BREAK'
                : s.targetMs == null
                    ? 'ELAPSED'
                    : 'REMAINING';
        final statusColor = isPaused
            ? (onWoodClock ? craft.goldGlow : palette.accent)
            : onBreak
                ? palette.positive
                : onWoodClock
                    ? craft.woodTextPrimary
                    : palette.textBright;

        final clock = RpgCraftFrame(
          style: clockFrameStyle,
          withVines: true,
          hangingVines: onBreak || s.mode == TimerMode.focus,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: PixelFonts.title(
                  size: 14,
                  color: onWoodClock
                      ? (craft.isLight
                          ? const Color(0xFF241306)
                          : craft.goldGlow)
                      : palette.accent,
                ).copyWith(
                  letterSpacing: 1.0,
                  shadows: [
                    Shadow(
                      color: onWoodClock
                          ? craft.woodTextShadow
                          : Colors.black54,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Semantics(
                  label: onBreak
                      ? 'Break time'
                      : s.targetMs == null
                          ? 'Elapsed time'
                          : 'Remaining time',
                  value: timerDuration(displayMs),
                  child: ExcludeSemantics(
                    child: SizedBox.expand(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: Text(
                          timerDuration(displayMs),
                          key: const ValueKey('timer-countdown'),
                          style: PixelFonts.stat(
                            size: 100,
                            color: clockColor,
                          ).copyWith(
                            shadows: craft.isLight
                                ? null
                                : const [
                                    Shadow(
                                      color: Colors.black87,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: (onBreak
                          ? palette.positive
                          : isPaused
                              ? palette.accent
                              : palette.secondary)
                      .withValues(alpha: 0.16),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.65),
                    width: 1.4,
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  statusLabel,
                  style: PixelFonts.label(
                    size: 12.5,
                    color: statusColor,
                  ).copyWith(fontWeight: FontWeight.w800, letterSpacing: 1.0),
                ),
              ),
              const SizedBox(height: 12),
              if (s.targetMs != null) ...[
                PixelProgressBar(
                  value: s.activeMs / s.targetMs!,
                  label: 'Session progress',
                  height: 16,
                  fillColor: onBreak ? palette.secondary : craft.emeraldLight,
                ),
                const SizedBox(height: 5),
                Text(
                  '${(s.activeMs / s.targetMs! * 100).clamp(0, 100).round()}% complete',
                  style: PixelFonts.label(
                    size: 13,
                    color: onWoodClock
                        ? craft.woodTextPrimary
                        : palette.textMuted,
                  ),
                ),
              ] else
                Text(
                  'Open-ended session • no target',
                  style: PixelFonts.label(
                    size: 13,
                    color: onWoodClock
                        ? craft.woodTextMuted
                        : palette.textMuted,
                  ),
                ),
            ],
          ),
        );

        final controls = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (timer.error != null)
                _feedback(timer.error!, palette.danger),
              if (timer.notificationWarning != null)
                _feedback(timer.notificationWarning!, palette.accent),
              if (timer.screenAwakeWarning != null)
                _feedback(timer.screenAwakeWarning!, palette.accent),
              if (s.mode == TimerMode.focus &&
                  !(landscape && c.maxWidth >= 480)) ...[
                WeeklyBossCard(
                  liveFocusElapsedMs: s.activeMs,
                  liveBattleActive: running,
                  livePaused: !running,
                  compactBattle: true,
                ),
                const SizedBox(height: 10),
              ],
              if (!running) ...[
                RpgCraftFrame(
                  style: RpgCraftStyle.woodInset,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Active ${timerDuration(s.activeMs)} • Break ${timerDuration(s.breakMs)}',
                        textAlign: TextAlign.center,
                        style: PixelFonts.body(
                          size: 14.5,
                          color: craft.insetText,
                        ),
                      ),
                      if (s.mode == TimerMode.focus) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Pending: ${s.pendingReward.xp} XP',
                          textAlign: TextAlign.center,
                          style: PixelFonts.label(
                            size: 13.5,
                            color: craft.isLight
                                ? const Color(0xFF7B4A08)
                                : craft.goldGlow,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (landscape && !running && widget.onNavigate != null) ...[
                RpgCraftButton(
                  label: 'Pages',
                  style: RpgButtonStyle.indigoChip,
                  compact: true,
                  fontSize: 13.5,
                  onPressed: _working ? null : _pages,
                  icon: PixelIcon(
                    Icons.apps,
                    color: craft.isLight
                        ? craft.insetText
                        : craft.woodTextPrimary,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              RpgCraftButton(
                label: running ? 'PAUSE' : 'RESUME',
                style: running
                    ? RpgButtonStyle.goldActive
                    : RpgButtonStyle.emerald3D,
                icon: PixelIcon(
                  running ? Icons.pause : Icons.play_arrow,
                  color: running ? craft.activeGoldInk : craft.ctaText,
                ),
                isLoading: _working,
                onPressed: _working
                    ? null
                    : () => _act(timer, running ? 'pause' : 'resume'),
              ),
              if (!onBreak) ...[
                const SizedBox(height: 10),
                RpgCraftButton(
                  label: 'TAKE A BREAK',
                  style: RpgButtonStyle.carvedOak,
                  icon: PixelIcon(
                    Icons.hourglass_bottom,
                    color: craft.woodTextPrimary,
                  ),
                  onPressed: _working ? null : () => _break(timer),
                ),
              ],
              const SizedBox(height: 10),
              RpgCraftButton(
                label: 'END SESSION',
                style: RpgButtonStyle.crimson3D,
                icon: const PixelIcon(
                  Icons.stop,
                  color: Color(0xFFFFF4EE),
                ),
                onPressed: _working ? null : () => _end(timer),
              ),
              if (!running && _alertsDisabled) ...[
                const SizedBox(height: 12),
                const Text('Phone alerts are disabled.',
                    textAlign: TextAlign.center),
              ],
            ]);
        if (landscape && c.maxWidth >= 480) {
          return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(children: [
                Expanded(
                    flex: 3,
                    child: Column(
                      children: [
                        if (s.mode == TimerMode.focus) ...[
                          WeeklyBossCard(
                            liveFocusElapsedMs: s.activeMs,
                            liveBattleActive: running,
                            livePaused: !running,
                            landscapeBattle: true,
                          ),
                          const SizedBox(height: 8),
                        ],
                        Expanded(
                          child: LayoutBuilder(builder: (context, panel) {
                            final minimum = largeText ? 260.0 : 180.0;
                            if (panel.maxHeight >= minimum) return clock;
                            return SingleChildScrollView(
                                child: SizedBox(height: minimum, child: clock));
                          }),
                        ),
                      ],
                    )),
                const SizedBox(width: 24),
                Expanded(
                    flex: 2, child: SingleChildScrollView(child: controls)),
              ]));
        }
        // Short/narrow displays and large text scroll instead of clipping essential controls.
        if (c.maxHeight < 760 || c.maxWidth < 360 || largeText || !running) {
          return ListView(
              padding: EdgeInsets.fromLTRB(
                  18, 18, 18, 18 + MediaQuery.paddingOf(context).bottom),
              children: [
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
