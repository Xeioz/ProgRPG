import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/pip_suggestions.dart';
import '../models/realm_theme.dart';
import '../models/task.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/gamification_provider.dart';
import '../screens/tasks/quest_progress_screen.dart';
import '../screens/tasks/task_form_screen.dart';
import '../screens/timer_screen.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';
import 'pixel/craft/rpg_craft.dart';
import 'quest_month_grid.dart';
import 'tutorial/pip_dialogue_bar.dart';

enum PipMood { greeting, cheering, sad, lonely, scared, relieved }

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

/// In-memory mirror of today's calmed urgent quest keys so Pip calms down
/// instantaneously across rebuilds and tests.
final Set<String> _calmedQuestKeysToday = <String>{};

void resetPipCalmedCacheForTest() => _calmedQuestKeysToday.clear();

String _pipCalmKey(int taskId, DateTime now) {
  final y = now.year.toString().padLeft(4, '0');
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return 'pip_calmed_${taskId}_$y-$m-$d';
}

/// Persistent floating Pip companion overlaid across all tabs in DashboardScreen.
/// Takes zero permanent scroll/card space, greets on launch, turns sad after
/// 2-4+ inactive days, lets the user calm Pip down with "Got it" on urgent dues,
/// and opens as a Classic JRPG Portrait-Left Dialogue Banner with Daily/Side/Main
/// quest suggestions and 1-tap actions.
class PipFloatingOverlay extends StatefulWidget {
  final int currentTab;
  final bool hidden;
  final bool initiallyOpen;

  const PipFloatingOverlay({
    super.key,
    required this.currentTab,
    this.hidden = false,
    this.initiallyOpen = false,
  });

  @override
  State<PipFloatingOverlay> createState() => _PipFloatingOverlayState();
}

class _PipFloatingOverlayState extends State<PipFloatingOverlay>
    with TickerProviderStateMixin {
  int? _inactiveDays;
  bool _loaded = false;
  late bool _bubbleOpen = widget.initiallyOpen;
  String? _reactionOverride;
  bool _relievedMode = false;
  PipQuestSuggestion? _activeSuggestion;
  int _suggestionIndex = 0;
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
      setState(() {
        _bubbleOpen = false;
        _activeSuggestion = null;
        _relievedMode = false;
      });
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
      // Load persisted calmed-quest keys for today.
      final prefs = await SharedPreferences.getInstance();
      final todaySuffix = _pipCalmKey(0, DateTime.now()).split('_').last;
      for (final key in prefs.getKeys()) {
        if (key.startsWith('pip_calmed_') && key.endsWith(todaySuffix)) {
          if (prefs.getBool(key) == true) {
            _calmedQuestKeysToday.add(key);
          }
        }
      }

      if (!mounted) return;
      final db = context.read<DatabaseService>();
      if (_inTest && db.databasePath == null) {
        setState(() => _loaded = true);
        return;
      }
      final days = await db.daysSinceLastActivity();
      if (!mounted) return;
      setState(() {
        _inactiveDays = days;
        _loaded = true;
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
      _relievedMode = false;
      _activeSuggestion = null;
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
          _relievedMode = false;
          _activeSuggestion = null;
        });
      }
    });
  }

  void _toggleBubble() {
    _autoHide?.cancel();
    setState(() {
      _bubbleOpen = !_bubbleOpen;
      if (!_bubbleOpen) {
        _reactionOverride = null;
        _relievedMode = false;
        _activeSuggestion = null;
      }
    });
    if (_bubbleOpen && !_inTest && !MediaQuery.disableAnimationsOf(context)) {
      _hop.forward(from: 0);
    }
  }

  Future<void> _calmDownUrgentQuests(
    List<Task> burningQuests,
    Task primaryQuest,
  ) async {
    _autoHide?.cancel();
    final now = DateTime.now();
    final keys = [
      for (final q in burningQuests) _pipCalmKey(q.id, now),
    ];
    _calmedQuestKeysToday.addAll(keys);
    setState(() {
      _relievedMode = true;
      _activeSuggestion = null;
      _reactionOverride = burningQuests.length > 1
          ? 'Phew — got it! I\'ll hush all ${burningQuests.length} urgent alerts for today so you can focus.'
          : 'Phew — got it! I\'ll hush about "${primaryQuest.title}" today so you can focus at your own pace.';
      _bubbleOpen = true;
    });
    if (!_inTest && !MediaQuery.disableAnimationsOf(context)) {
      _hop.forward(from: 0);
    }
    if (!_inTest) {
      _scheduleAutoHide(const Duration(milliseconds: 3600));
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in keys) {
        await prefs.setBool(key, true);
      }
    } catch (_) {
      // In-memory calm remains active for the session even if prefs fail.
    }
  }

  void _encourageUser() {
    _autoHide?.cancel();
    setState(() {
      _bubbleOpen = true;
      _relievedMode = false;
      _activeSuggestion = null;
      _reactionOverride =
          pipEncouragements[_encourageIndex % pipEncouragements.length];
      _encourageIndex++;
    });
    if (!_inTest && !MediaQuery.disableAnimationsOf(context)) {
      _hop.forward(from: 0);
    }
  }

  void _cycleQuestSuggestion(List<Task> tasks) {
    _autoHide?.cancel();
    final dailyCount = tasks.where((t) => t.questType == QuestType.daily).length;
    final sideCount = tasks.where((t) => t.questType == QuestType.side).length;
    final mainCount = tasks.where((t) => t.questType == QuestType.main).length;

    // Prioritize whichever quest category the hero has fewest of right now.
    final preferred = dailyCount <= sideCount && dailyCount <= mainCount
        ? QuestType.daily
        : sideCount <= mainCount
            ? QuestType.side
            : QuestType.main;

    final ordered = pipSuggestionsOrdered(preferred);
    final suggestion = ordered[_suggestionIndex % ordered.length];
    setState(() {
      _bubbleOpen = true;
      _relievedMode = false;
      _reactionOverride = null;
      _activeSuggestion = suggestion;
      _suggestionIndex++;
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
    final craft = context.craft;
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
    // Only panic on burning deadlines that the user has NOT calmed today.
    final burningQuests = tasks
        .where((t) =>
            isBurningDeadline(t, now) &&
            !_calmedQuestKeysToday.contains(_pipCalmKey(t.id, now)))
        .toList();
    final urgentQuest = burningQuests.firstOrNull;

    final inactive = _inactiveDays ?? 0;
    final PipMood mood;
    if (_relievedMode) {
      mood = PipMood.relieved;
    } else if (_activeSuggestion != null) {
      mood = PipMood.cheering;
    } else if (_reactionOverride != null) {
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

    final partialTimerTask = pendingDailies
        .where((t) => t.isTimerDriven && t.quantity > 0)
        .firstOrNull;
    final nextTask = urgentQuest ??
        partialTimerTask ??
        pin?.task ??
        pendingDailies.firstOrNull;

    String speaker = 'PIP · COMPANION';
    String? badge;
    String? title;
    String body;
    Widget? callout;
    final actions = <Widget>[];

    if (_relievedMode && _reactionOverride != null) {
      speaker = 'PIP · RELIEVED';
      badge = 'CALMED';
      title = 'All calm!';
      body = _reactionOverride!;
      actions.add(
        RpgCraftButton(
          key: const ValueKey('pip-close-relieved'),
          label: 'Back to quests',
          style: RpgButtonStyle.carvedOak,
          compact: true,
          fontSize: 12.5,
          onPressed: _toggleBubble,
        ),
      );
    } else if (_activeSuggestion != null) {
      final s = _activeSuggestion!;
      final typeTag = s.type.name.toUpperCase();
      speaker = 'PIP · QUEST IDEA';
      badge = typeTag;
      title = s.title;
      body = s.pipLine;
      callout = RpgCraftFrame(
        style: RpgCraftStyle.woodInset,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Text(
          s.description,
          style: PixelFonts.body(
            size: 13.5,
            color: craft.insetText,
          ),
        ),
      );
      actions.addAll([
        RpgCraftButton(
          key: const ValueKey('pip-use-suggestion'),
          label: '+ Create $typeTag',
          style: RpgButtonStyle.emerald3D,
          compact: true,
          fontSize: 12.5,
          onPressed: () {
            setState(() {
              _bubbleOpen = false;
              _activeSuggestion = null;
            });
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TaskFormScreen(
                  initialType: s.type,
                  initialTitle: s.title,
                  initialDescription: s.description,
                  initialTracking: s.tracking,
                  initialTarget: s.target,
                  initialUnit: s.unit,
                  initialPriority: s.priority,
                ),
              ),
            );
          },
        ),
        RpgCraftButton(
          key: const ValueKey('pip-suggest-quest'),
          label: 'Next idea',
          style: RpgButtonStyle.goldActive,
          compact: true,
          fontSize: 12.5,
          onPressed: () => _cycleQuestSuggestion(tasks),
        ),
      ]);
    } else if (_reactionOverride != null) {
      speaker = 'PIP CHEERS!';
      body = _reactionOverride!;
      actions.addAll([
        RpgCraftButton(
          key: const ValueKey('pip-suggest-quest'),
          label: 'Quest idea',
          style: RpgButtonStyle.goldActive,
          compact: true,
          fontSize: 12.5,
          onPressed: () => _cycleQuestSuggestion(tasks),
        ),
        RpgCraftButton(
          label: 'Cheer again',
          style: RpgButtonStyle.carvedOak,
          compact: true,
          fontSize: 12.5,
          onPressed: _encourageUser,
        ),
      ]);
    } else if (mood == PipMood.scared && urgentQuest != null) {
      final isOverdue = urgentQuest.dueDate!.isBefore(now);
      speaker = isOverdue ? 'PIP · OVERDUE!' : 'PIP · DUE SOON!';
      badge = urgentQuest.questType.name.toUpperCase();
      title = urgentQuest.title;
      body = isOverdue
          ? 'Ack!! This quest passed its due date and the Boss is grinning! Want to tackle it now, or tell me to calm down?'
          : 'Eek! This quest is due soon! Knock out a chunk now, or tap "Got it" and I\'ll stop nagging today.';
      actions.addAll([
        RpgCraftButton(
          key: const ValueKey('pip-got-it'),
          label: 'Got it',
          style: RpgButtonStyle.emerald3D,
          compact: true,
          fontSize: 13,
          onPressed: () => _calmDownUrgentQuests(burningQuests, urgentQuest),
        ),
        RpgCraftButton(
          key: const ValueKey('pip-open-urgent'),
          label: 'Open Quest →',
          style: RpgButtonStyle.goldActive,
          compact: true,
          fontSize: 12.5,
          onPressed: () {
            setState(() => _bubbleOpen = false);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => QuestProgressScreen(task: urgentQuest),
              ),
            );
          },
        ),
      ]);
    } else {
      if (mood == PipMood.lonely) {
        speaker = 'PIP MISSED YOU';
        body =
            'It\'s been $inactive days, $name... my pages got dusty! Let\'s knock out just 1 tiny quest together.';
      } else if (mood == PipMood.sad) {
        speaker = 'HEY $name...';
        body =
            'I missed you the last $inactive days. No guilt — tap one small quest and we\'ll get moving again.';
      } else {
        switch (widget.currentTab) {
          case 1:
            speaker = 'PIP · BOSS BATTLE';
            body =
                'Every active Focus minute chips the Weekly Boss live! Lock in and watch its HP drop.';
          case 2:
            speaker = 'PIP · CHRONICLE';
            body =
                'Red flames mark quests due soon; cracked stones mark overdue ones. Plan ahead to guard your streak!';
          case 3:
            speaker = 'PIP · GUILD STATS';
            body =
                '${gam?.streak ?? 0}-day streak and Level ${gam?.level ?? 1}! Tap any heatmap tile or potion tube to inspect.';
          case 4:
            speaker = 'PIP · GUILD HALL';
            body =
                'Switch between 4 Realm Themes or equip any unlocked Avatar Aura Border inside Rewards!';
          default:
            speaker = '${_greetingWord()}, $name!';
            if (dailies.isNotEmpty && pendingDailies.isEmpty) {
              body =
                  'All ${dailies.length} dailies cleared today — streak locked in! Ready for a Side or Main quest?';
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
              body =
                  'Add a Daily, Side, or Main quest — or tap Quest idea and I\'ll suggest one for you!';
            }
        }
      }

      if (widget.currentTab == 0) {
        if (partialTimerTask != null) {
          actions.add(
            RpgCraftButton(
              label: 'Resume Focus →',
              style: RpgButtonStyle.emerald3D,
              compact: true,
              fontSize: 12.5,
              onPressed: () {
                setState(() => _bubbleOpen = false);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TimerScreen(initialTask: partialTimerTask),
                  ),
                );
              },
            ),
          );
        } else if (nextTask != null) {
          actions.add(
            RpgCraftButton(
              label: pin != null ? 'Open Priority →' : 'Open Quest →',
              style: RpgButtonStyle.goldActive,
              compact: true,
              fontSize: 12.5,
              onPressed: () {
                setState(() => _bubbleOpen = false);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QuestProgressScreen(task: nextTask),
                  ),
                );
              },
            ),
          );
        }
      }
      actions.addAll([
        RpgCraftButton(
          key: const ValueKey('pip-suggest-quest'),
          label: 'Quest idea',
          style: RpgButtonStyle.goldActive,
          compact: true,
          fontSize: 12.5,
          onPressed: () => _cycleQuestSuggestion(tasks),
        ),
        RpgCraftButton(
          label: 'Cheer me on',
          style: RpgButtonStyle.carvedOak,
          compact: true,
          fontSize: 12.5,
          onPressed: _encourageUser,
        ),
      ]);
    }

    final bottomOffset = 94.0 + MediaQuery.paddingOf(context).bottom;

    return Positioned(
      left: _bubbleOpen ? 12 : null,
      right: _bubbleOpen ? 12 : 14,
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
                    key: ValueKey('pip-dialogue-$speaker-$body'),
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: PipDialogueBar(
                          speaker: speaker,
                          badge: badge,
                          title: title,
                          body: body,
                          mood: mood,
                          callout: callout,
                          onClose: _toggleBubble,
                          actions: actions,
                          portraitSize: 56,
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
              key: const ValueKey('pip-floating-mascot'),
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
                          : mood == PipMood.relieved
                              ? 1.8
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
    final relieved = mood == PipMood.relieved;

    rect(
      4,
      17,
      12,
      1,
      scared
          ? 0x88FF5C77
          : relieved
              ? 0x7738B764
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
    } else if (relieved) {
      // Soft closed happy eyes + calm smile + gentle emerald sigh puff
      rect(7, 8, 2, 1, 0xff78e08f);
      rect(6, 7, 1, 1, 0xff78e08f);
      rect(9, 7, 1, 1, 0xff78e08f);
      rect(12, 8, 2, 1, 0xff78e08f);
      rect(11, 7, 1, 1, 0xff78e08f);
      rect(14, 7, 1, 1, 0xff78e08f);
      rect(9, 10, 3, 1, 0xfff2ce82);
      // Gentle sigh puff above right corner
      rect(16, 2, 2, 1, 0xffa8f0c6);
      rect(17, 1, 2, 1, 0xffd8ffe8);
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

    if (!sad && !relieved) {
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
