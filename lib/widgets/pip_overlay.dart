import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/realm_theme.dart';
import '../models/task.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/gamification_provider.dart';
import '../screens/tasks/quest_progress_screen.dart';
import '../screens/timer_screen.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';
import 'pixel/pixel_icon.dart';
import 'quest_month_grid.dart';

enum PipMood { greeting, cheering, sad, lonely, scared }

class PipReaction {
  final int id;
  final String text;
  const PipReaction(this.id, this.text);
}

/// Global lightweight event channel so quest clears / timer completions make
/// the floating Pip companion leap and cheer from any screen.
final pipReactionBus = ValueNotifier<PipReaction?>(null);
int _pipReactionSeq = 0;

void notifyPipCelebration(String message) {
  pipReactionBus.value = PipReaction(++_pipReactionSeq, message);
}

/// Supportive, genuinely encouraging lines Pip shares whenever you need a boost.
const pipEncouragements = <String>[
  'Small progress is still real progress — even 5 focused minutes moves you forward!',
  'Ignore the Boss\'s trash talk. Showing up today already puts you ahead of yesterday!',
  'You don\'t need a perfect day — just one honest quest cleared at a time.',
  'Momentum beats perfection. Start tiny, and watch how fast your streak comes alive!',
  'Every hero stumbles sometimes. Dust off your boots and take the very next step!',
  'Your future self is going to thank you for the effort you\'re putting in right now.',
  'Hard tasks shrink the moment you start them. I\'ll be right here cheering you on!',
  'You\'ve survived 100% of your toughest days — this quest doesn\'t stand a chance!',
];

/// Persistent floating Pip companion overlaid across all tabs in DashboardScreen.
/// Takes zero permanent scroll/card space, greets on launch, turns sad after
/// 2-4+ inactive days, and offers helpful 1-tap nudges when tapped.
class PipFloatingOverlay extends StatefulWidget {
  final int currentTab;
  final bool hidden;
  const PipFloatingOverlay({
    super.key,
    required this.currentTab,
    this.hidden = false,
  });

  @override
  State<PipFloatingOverlay> createState() => _PipFloatingOverlayState();
}

class _PipFloatingOverlayState extends State<PipFloatingOverlay>
    with TickerProviderStateMixin {
  int? _inactiveDays;
  bool _loaded = false;
  bool _bubbleOpen = false;
  String? _reactionOverride;
  int _encourageIndex = 0;
  Timer? _autoHide;

  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2100),
  );
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  bool _animatingIdle = false;

  bool get _inTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    pipReactionBus.addListener(_onReaction);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initCompanion());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final run = !_inTest &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (run == _animatingIdle) return;
    _animatingIdle = run;
    if (run) {
      _idle.repeat();
    } else {
      _idle.stop();
      _idle.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant PipFloatingOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentTab != widget.currentTab && _bubbleOpen) {
      // Gently collapse bubble when user switches tabs so it never blocks new content.
      setState(() => _bubbleOpen = false);
    }
  }

  @override
  void dispose() {
    _autoHide?.cancel();
    pipReactionBus.removeListener(_onReaction);
    _idle.dispose();
    _hop.dispose();
    super.dispose();
  }

  Future<void> _initCompanion() async {
    try {
      final db = context.read<DatabaseService>();
      if (_inTest && db.databasePath == null) {
        if (mounted) setState(() => _loaded = true);
        return;
      }
      final days = await db.daysSinceLastActivity();
      if (!mounted) return;
      setState(() {
        _inactiveDays = days;
        _loaded = true;
        // Show Pip's welcome/sad greeting briefly on real launch (never blocks tests).
        if (!_inTest) _bubbleOpen = true;
      });
      if (!_inTest) {
        _scheduleAutoHide(const Duration(seconds: 7));
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  void _onReaction() {
    final event = pipReactionBus.value;
    if (event == null || !mounted) return;
    setState(() {
      _inactiveDays = 0;
      _reactionOverride = event.text;
      _bubbleOpen = true;
    });
    if (!_inTest && !MediaQuery.disableAnimationsOf(context)) {
      _hop.forward(from: 0);
    }
    if (!_inTest) {
      _scheduleAutoHide(const Duration(seconds: 4));
    }
  }

  void _scheduleAutoHide(Duration duration) {
    _autoHide?.cancel();
    _autoHide = Timer(duration, () {
      if (mounted) {
        setState(() {
          _bubbleOpen = false;
          _reactionOverride = null;
        });
      }
    });
  }

  void _toggleBubble() {
    _autoHide?.cancel();
    setState(() {
      _bubbleOpen = !_bubbleOpen;
      if (!_bubbleOpen) _reactionOverride = null;
    });
    if (_bubbleOpen && !_inTest && !MediaQuery.disableAnimationsOf(context)) {
      _hop.forward(from: 0);
    }
  }

  void _encourageUser() {
    _autoHide?.cancel();
    setState(() {
      _bubbleOpen = true;
      _reactionOverride =
          pipEncouragements[_encourageIndex % pipEncouragements.length];
      _encourageIndex++;
    });
    if (!_inTest && !MediaQuery.disableAnimationsOf(context)) {
      _hop.forward(from: 0);
    }
  }

  String _greetingWord() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hidden) return const SizedBox.shrink();

    final palette = context.realm;
    final auth = context.watch<AuthProvider?>();
    final dash = context.watch<DashboardProvider?>();
    final gam = context.watch<GamificationProvider?>();

    final rawName = (auth?.user?['name'] ?? 'Adventurer').toString().trim();
    final name = rawName.isEmpty ? 'Adventurer' : rawName;
    final tasks = dash?.upcomingTasks ?? const <Task>[];
    final dailies =
        tasks.where((t) => t.questType == QuestType.daily).toList();
    final pendingDailies =
        dailies.where((t) => t.status != TaskStatus.completed).toList();
    final doneDailies = dailies.length - pendingDailies.length;
    final pin = dash?.priority;

    final now = DateTime.now();
    final urgentQuest = tasks
        .where((t) => isBurningDeadline(t, now))
        .firstOrNull;

    final inactive = _inactiveDays ?? 0;
    final PipMood mood;
    if (_reactionOverride != null) {
      mood = PipMood.cheering;
    } else if (urgentQuest != null) {
      mood = PipMood.scared;
    } else if (_loaded && inactive >= 4) {
      mood = PipMood.lonely;
    } else if (_loaded && inactive >= 2) {
      mood = PipMood.sad;
    } else if (dailies.isNotEmpty &&
        doneDailies >= (dailies.length / 2).ceil()) {
      mood = PipMood.cheering;
    } else {
      mood = PipMood.greeting;
    }

    final moodColor = switch (mood) {
      PipMood.cheering => palette.positive,
      PipMood.scared => palette.danger,
      PipMood.sad || PipMood.lonely => palette.secondary,
      PipMood.greeting => palette.accent,
    };

    // Context-aware dialogue + optional 1-tap helpful action
    final partialTimerTask = pendingDailies
        .where((t) => t.isTimerDriven && t.quantity > 0)
        .firstOrNull;
    final nextTask =
        urgentQuest ?? partialTimerTask ?? pin?.task ?? pendingDailies.firstOrNull;

    String title;
    String body;
    String? actionLabel;
    VoidCallback? onAction;

    if (_reactionOverride != null) {
      title = 'PIP CHEERS!';
      body = _reactionOverride!;
    } else if (mood == PipMood.scared && urgentQuest != null) {
      final isOverdue = urgentQuest.dueDate!.isBefore(now);
      title = isOverdue ? 'EEK! OVERDUE!' : 'DEADLINE NEAR!';
      body = isOverdue
          ? 'Ack!! "${urgentQuest.title}" is overdue — the Boss is grinning! Let\'s knock it out fast!'
          : 'Eek! "${urgentQuest.title}" is due super soon! Let\'s tackle a chunk before the Boss strikes!';
    } else if (mood == PipMood.lonely) {
      title = 'PIP MISSED YOU';
      body =
          'It\'s been $inactive days, $name... my pages got dusty! Let\'s knock out just 1 tiny quest together.';
    } else if (mood == PipMood.sad) {
      title = 'HEY $name...';
      body =
          'I missed you the last $inactive days. No guilt — tap one small quest and we\'ll get moving again.';
    } else {
      switch (widget.currentTab) {
        case 1: // Timer
          title = 'BOSS BATTLE READY';
          body =
              'Every active Focus minute chips the Weekly Boss live! Lock in and watch its HP drop.';
        case 2: // Calendar
          title = 'QUEST SCHEDULE';
          body =
              'Plan deadlines ahead so nothing sneaks up on your streak.';
        case 3: // Stats
          title = 'GUILD CHRONICLE';
          body =
              '${gam?.streak ?? 0}-day streak and Level ${gam?.level ?? 1}! Tap any heatmap square or potion tube to inspect.';
        case 4: // Menu
          title = 'GUILD HALL';
          body =
              'Try switching Realm Themes in Avatar Rewards or export your 3× PNG Hero Card!';
        default: // Home
          title = '${_greetingWord()}, $name!';
          if (dailies.isNotEmpty && pendingDailies.isEmpty) {
            body = 'All ${dailies.length} dailies cleared today — streak locked in!';
          } else if (partialTimerTask != null) {
            final left = (partialTimerTask.target - partialTimerTask.quantity)
                .clamp(1, 180)
                .ceil();
            body =
                '"${partialTimerTask.title}" has $left ${partialTimerTask.unit} left. Ready to finish it?';
          } else if (pin != null) {
            body = pin.milestoneTitle != null
                ? 'Next milestone: ${pin.milestoneTitle}.'
                : 'Priority quest "${pin.task.title}" is waiting!';
          } else if (pendingDailies.isNotEmpty) {
            body =
                '${pendingDailies.length} daily left today — start with "${pendingDailies.first.title}"?';
          } else {
            body = 'Add a daily habit or start a Focus session to strike this week\'s Boss!';
          }
      }
    }

    if (widget.currentTab == 0 && _reactionOverride == null) {
      if (partialTimerTask != null) {
        actionLabel = 'Resume Focus';
        onAction = () {
          setState(() => _bubbleOpen = false);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TimerScreen(initialTask: partialTimerTask),
            ),
          );
        };
      } else if (nextTask != null) {
        actionLabel = pin != null ? 'Open Priority' : 'Open Quest';
        onAction = () {
          setState(() => _bubbleOpen = false);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => QuestProgressScreen(task: nextTask),
            ),
          );
        };
      }
    }

    final bottomOffset = 94.0 + MediaQuery.paddingOf(context).bottom;
    final maxBubbleWidth =
        (MediaQuery.sizeOf(context).width - 48).clamp(196.0, 248.0);

    return Positioned(
      right: 14,
      bottom: bottomOffset,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 200,
            ),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.08),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: anim,
                  curve: Curves.easeOutCubic,
                )),
                child: child,
              ),
            ),
            child: _bubbleOpen
                ? Padding(
                    key: ValueKey('pip-bubble-$title-$body'),
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                        decoration: BoxDecoration(
                          color: palette.bgCard,
                          border: Border.all(color: moodColor, width: 1.5),
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.28),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    title.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: PixelFonts.label(
                                      size: 13,
                                      color: moodColor,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: _toggleBubble,
                                  child: Padding(
                                    padding: const EdgeInsets.all(2),
                                    child: PixelIcon(
                                      Icons.close,
                                      size: 14,
                                      color: palette.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              body,
                              style: PixelFonts.body(
                                size: 13,
                                color: palette.textBright,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                if (actionLabel != null && onAction != null) ...[
                                  Expanded(
                                    child: InkWell(
                                      onTap: onAction,
                                      child: Container(
                                        alignment: Alignment.center,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: palette.bgCanvas,
                                          border: Border.all(color: moodColor),
                                          borderRadius: BorderRadius.circular(3),
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            '$actionLabel →',
                                            style: PixelFonts.label(
                                              size: 12,
                                              color: moodColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  child: InkWell(
                                    onTap: _encourageUser,
                                    child: Container(
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: palette.bgCanvas,
                                        border: Border.all(
                                          color: palette.positive,
                                        ),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          'Cheer me on ✦',
                                          style: PixelFonts.label(
                                            size: 12,
                                            color: palette.positive,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          // Pure floating Pip sprite — zero border, zero box, just Pip herself!
          Semantics(
            button: true,
            label: 'Pip companion (${mood.name}). Tap to talk.',
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _toggleBubble,
              child: RepaintBoundary(
                child: SizedBox(
                  width: 56,
                  height: 60,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_idle, _hop]),
                    builder: (_, __) {
                      final bobAmp = mood == PipMood.cheering
                          ? 4.0
                          : (mood == PipMood.sad || mood == PipMood.lonely)
                              ? 1.2
                              : 2.6;
                      final idleX = _animatingIdle && mood == PipMood.scared
                          ? math.sin(_idle.value * math.pi * 16) * 2.2
                          : 0.0;
                      final idleY = _animatingIdle
                          ? math.sin(_idle.value * math.pi * 2) * bobAmp
                          : 0.0;
                      final hopY = _hop.isAnimating
                          ? -math.sin(_hop.value * math.pi) * 14.0
                          : 0.0;
                      final lift = (-idleY - hopY).clamp(-4.0, 18.0);
                      final shadowScale =
                          (1.0 - lift * 0.025).clamp(0.55, 1.05);
                      return Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          // Soft floating ground shadow beneath Pip
                          Positioned(
                            bottom: 2,
                            child: Transform.scale(
                              scaleX: shadowScale,
                              child: Container(
                                width: 34,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          Transform.translate(
                            offset: Offset(idleX, idleY + hopY - 3),
                            child: SizedBox(
                              width: 50,
                              height: 50,
                              child: CustomPaint(
                                painter: PipMoodPainter(
                                  mood: mood,
                                  blink: _animatingIdle && _idle.value > .90,
                                ),
                              ),
                            ),
                          ),
                          if ((mood == PipMood.sad ||
                                  mood == PipMood.lonely ||
                                  mood == PipMood.scared) &&
                              !_bubbleOpen)
                            Positioned(
                              right: 2,
                              top: 2,
                              child: Container(
                                width: 11,
                                height: 11,
                                decoration: BoxDecoration(
                                  color: mood == PipMood.scared
                                      ? palette.danger
                                      : palette.secondary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: palette.bgCanvas,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PipMoodPainter extends CustomPainter {
  final PipMood mood;
  final bool blink;
  const PipMoodPainter({required this.mood, required this.blink});

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 20, size.height / 20);
    final p = Paint()..isAntiAlias = false;
    void rect(double x, double y, double w, double h, int color) =>
        c.drawRect(Rect.fromLTWH(x, y, w, h), p..color = Color(color));

    final sad = mood == PipMood.sad || mood == PipMood.lonely;
    final scared = mood == PipMood.scared;
    final cheering = mood == PipMood.cheering;

    rect(
      4,
      17,
      12,
      1,
      scared
          ? 0x88FF5C77
          : cheering
              ? 0x77F4B41B
              : (sad ? 0x446688AA : 0x5538B7E8),
    );
    rect(2, 4, 16, 11, 0xff100f1b);
    rect(3, 3, 14, 13, 0xff100f1b);
    rect(3, 4, 14, 11, sad ? 0xff6e5a50 : 0xff926648);
    rect(4, 4, 12, 10, sad ? 0xff463b5e : 0xff584181);
    rect(4, 4, 2, 10, sad ? 0xff2e2640 : 0xff38294f);
    rect(6, 4, 9, 1, sad ? 0xff7b6d91 : 0xffad82be);
    rect(4, 14, 12, 1, 0xffdfc9a0);
    rect(5, 13, 11, 1, 0xfffaf0cf);

    if (scared) {
      // Wide shocked white eyes with tiny pupils + nervous O-mouth + sweat drop
      rect(6, 6, 3, 3, 0xfff4f4e8);
      rect(7, 7, 1, 1, 0xff100f1b);
      rect(11, 6, 3, 3, 0xfff4f4e8);
      rect(12, 7, 1, 1, 0xff100f1b);
      rect(9, 10, 2, 2, 0xffff5c77);
      // Sweat drop on forehead
      rect(15, 2, 2, 3, 0xff66d8ee);
      rect(16, 1, 1, 1, 0xfff4f4e8);
    } else if (cheering) {
      rect(7, 7, 2, 1, 0xfff4b41b);
      rect(6, 8, 1, 1, 0xfff4b41b);
      rect(9, 8, 1, 1, 0xfff4b41b);
      rect(12, 7, 2, 1, 0xfff4b41b);
      rect(11, 8, 1, 1, 0xfff4b41b);
      rect(14, 8, 1, 1, 0xfff4b41b);
      rect(9, 10, 3, 1, 0xfff4b41b);
      rect(8, 9, 1, 1, 0xfff4b41b);
      rect(12, 9, 1, 1, 0xfff4b41b);
    } else if (sad) {
      rect(7, 8, 2, 1, 0xff8ab4d4);
      rect(12, 8, 2, 1, 0xff8ab4d4);
      rect(7, 9, 1, 1, 0xff5ca9e6);
      if (mood == PipMood.lonely) {
        rect(13, 9, 1, 1, 0xff5ca9e6);
      }
      rect(9, 11, 3, 1, 0xffb4adbf);
      rect(8, 12, 1, 1, 0xffb4adbf);
      rect(12, 12, 1, 1, 0xffb4adbf);
    } else {
      rect(7, 7, 2, blink ? 1 : 2, 0xff66d8ee);
      rect(12, 7, 2, blink ? 1 : 2, 0xff66d8ee);
      rect(9, 10, 3, 1, 0xfff2ce82);
    }

    rect(16, 8, 2, 3, 0xfff2ce82);

    if (!sad) {
      final spark = cheering ? 0xfff4b41b : 0xfff2ce82;
      rect(1, 2, 1, 3, spark);
      rect(0, 3, 3, 1, spark);
      rect(18, 1, 1, 3, cheering ? 0xff38b764 : 0xff38b7e8);
      rect(17, 2, 3, 1, cheering ? 0xff38b764 : 0xff38b7e8);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(PipMoodPainter old) =>
      old.mood != mood || old.blink != blink;
}
