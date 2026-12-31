import 'pixel/pixel_icon.dart';
import 'pixel/pixel_motion.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/realm_theme.dart';
import '../models/task.dart';
import '../providers/dashboard_provider.dart';
import '../providers/timer_provider.dart';
import '../services/database_service.dart';
import '../screens/tasks/quest_progress_screen.dart';
import '../screens/timer_screen.dart';
import 'quest_link_picker.dart';
import 'dashboard_quest_card.dart' show questDeadline;
import '../theme/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';
import 'pixel/rpg_frame.dart';

Future<void> choosePriority(BuildContext context,
    {Task? task, int? milestoneId, String? milestoneTitle}) async {
  final db = context.read<DatabaseService>();
  try {
    final chosen = task ??
        await Navigator.push<Task>(
            context,
            MaterialPageRoute(
                builder: (_) => QuestLinkPicker(db: db, priorityOnly: true)));
    if (chosen == null || !context.mounted) return;
    final previous = await db.priorityQuest();
    if (!context.mounted) return;
    if (previous != null &&
        (previous.task.id != chosen.id ||
            previous.milestoneId != milestoneId)) {
      final replace = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  scrollable: true,
                  title: const Text('Replace priority quest?'),
                  content: Text(
                      'Replace “${previous.milestoneTitle ?? previous.task.title}” with “${milestoneTitle ?? chosen.title}”? Progress and rewards stay unchanged.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Keep priority')),
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Replace'))
                  ]));
      if (replace != true || !context.mounted) return;
    }
    await db.pinPriority(chosen.id,
        milestoneId: milestoneId,
        expectedTaskId: previous?.task.id,
        expectedMilestoneId: previous?.milestoneId);
    if (!context.mounted) return;
    await context.read<DashboardProvider?>()?.fetchDashboard(quietly: true);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Priority quest selected.')));
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}

class PinPriorityButton extends StatefulWidget {
  final Task task;
  final int? milestoneId;
  final String? milestoneTitle;
  const PinPriorityButton(
      {super.key, required this.task, this.milestoneId, this.milestoneTitle});
  @override
  State<PinPriorityButton> createState() => _PinPriorityButtonState();
}

class _PinPriorityButtonState extends State<PinPriorityButton> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) => TextButton.icon(
      onPressed: _busy || widget.task.status == TaskStatus.completed
          ? null
          : () async {
              setState(() => _busy = true);
              await choosePriority(context,
                  task: widget.task,
                  milestoneId: widget.milestoneId,
                  milestoneTitle: widget.milestoneTitle);
              if (mounted) setState(() => _busy = false);
            },
      icon: const PixelIcon(Icons.push_pin_outlined),
      label: const Text('Pin as priority'));
}

class PriorityQuestCard extends StatefulWidget {
  const PriorityQuestCard({super.key});
  @override
  State<PriorityQuestCard> createState() => _PriorityQuestCardState();
}

class _PriorityQuestCardState extends State<PriorityQuestCard> {
  bool _busy = false;
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) {
        await context.read<DashboardProvider>().fetchDashboard(quietly: true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not update priority. Please retry.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pin = context.watch<DashboardProvider>().priority;
    final active = context.watch<TimerProvider?>()?.session?.isActive == true;
    final palette = context.realm;
    return PixelHighlight(
        revision: (pin?.task.id, pin?.milestoneId),
        child: RepaintBoundary(
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              // Unified card body + slim gold-sapphire lower border behind header!
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.bgCard,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: RpgNineSlice(
                    asset: 'assets/ui/panel_main_gold.png',
                    imgWidth: 100,
                    imgHeight: 100,
                    left: 32,
                    top: 32,
                    right: 32,
                    bottom: 32,
                    scale: 1.0,
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Authentic 16-bit carved wood header flush over top corners (IDENTICAL to reference!)
                      Stack(
                        fit: StackFit.passthrough,
                        children: [
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Image.asset(
                                'assets/ui/priority_header.png',
                                fit: BoxFit.fill,
                                filterQuality: FilterQuality.none,
                                gaplessPlayback: true,
                                errorBuilder: (_, __, ___) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                            child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  Text('PRIORITY QUEST',
                                      style: PixelFonts.title(
                                        color: const Color(0xFFFFD466),
                                      ).copyWith(
                                        shadows: const [
                                          Shadow(
                                            color: Color(0xFF231308),
                                            offset: Offset(0, 1.5),
                                          ),
                                        ],
                                      )),
                                  if (pin != null)
                                    Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Positioned.fill(
                                          child: IgnorePointer(
                                            child: Image.asset(
                                              pin.task.questType ==
                                                      QuestType.main
                                                  ? 'assets/ui/badge_main.png'
                                                  : pin.task.questType ==
                                                          QuestType.daily
                                                      ? 'assets/ui/badge_daily.png'
                                                      : 'assets/ui/badge_side.png',
                                              fit: BoxFit.fill,
                                              filterQuality: FilterQuality.none,
                                              gaplessPlayback: true,
                                              errorBuilder: (_, __, ___) =>
                                                  const SizedBox.shrink(),
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 7),
                                          child: Text(
                                            pin.task.questType.name
                                                .toUpperCase(),
                                            style: PixelFonts.label(
                                              size: 13,
                                              color: const Color(0xFFFFE599),
                                            ).copyWith(
                                              shadows: const [
                                                Shadow(
                                                  color: Color(0xFF260912),
                                                  offset: Offset(0, 1),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                ]),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                  if (pin == null) ...[
                    Text('Choose the quest that matters most next.',
                        style: PixelFonts.body(color: palette.textMuted)),
                    const SizedBox(height: 12),
                    PixelButton(
                        label: 'Choose priority quest',
                        icon: const PixelIcon(Icons.push_pin_outlined),
                        onPressed: _busy
                            ? null
                            : () => _run(() => choosePriority(context))),
                  ] else ...[
                    InkWell(
                        onTap: _busy
                            ? null
                            : () => _run(() async {
                                  await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => QuestProgressScreen(
                                              task: pin.task)));
                                }),
                        child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(pin.task.title,
                                      style: PixelFonts.body(
                                              size: 20,
                                              color: palette.textBright)
                                          .copyWith(
                                              fontWeight: FontWeight.w700)),
                                  if (pin.milestoneTitle != null) ...[
                                    const SizedBox(height: 10),
                                    RpgFrame(
                                      style: RpgFrameStyle.woodInset,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 11,
                                      ),
                                      child: SizedBox(
                                        width: double.infinity,
                                        child: Text(
                                          'Next action: ${pin.milestoneTitle}',
                                          style: PixelFonts.body(
                                            size: 15,
                                            color: const Color(0xFFFFD466),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Text(
                                      pin.task.hasProgressTracking
                                          ? pin.task.progressLabel
                                          : 'Not completed yet',
                                      style: PixelFonts.body(
                                          size: 16,
                                          color: pin.task.hasProgressTracking
                                              ? palette.accent
                                              : palette.textMuted)),
                                  if (pin.task.hasProgressTracking) ...[
                                    const SizedBox(height: 6),
                                    PixelProgressBar(
                                        value: pin.task.fraction,
                                        fillColor: palette.accent,
                                        height: 10),
                                  ],
                                  const SizedBox(height: 8),
                                  Text(questDeadline(pin.task),
                                      style: PixelFonts.body(
                                          size: 15,
                                          color: palette.textMuted)),
                                  if (pin.task.questType == QuestType.daily)
                                    Text('Priority for today only',
                                        style: PixelFonts.body(
                                            size: 15,
                                            color: palette.textMuted)),
                                ]))),
                    const SizedBox(height: 12),
                    PixelButton(
                        label:
                            active ? 'View active timer' : 'Start linked timer',
                        icon: const PixelIcon(Icons.timer_outlined),
                        onPressed: _busy
                            ? null
                            : () => _run(() async {
                                  await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => TimerScreen(
                                              initialTask: pin.task)));
                                })),
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      TextButton(
                          onPressed: _busy
                              ? null
                              : () => _run(() => choosePriority(context)),
                          child: const Text('Change priority')),
                      TextButton(
                          onPressed: _busy
                              ? null
                              : () => _run(() => context
                                  .read<DatabaseService>()
                                  .unpinPriority()),
                          child: const Text('Unpin')),
                      TextButton(
                          onPressed: _busy
                              ? null
                              : () => _run(() async {
                                    await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) => QuestProgressScreen(
                                                task: pin.task)));
                                  }),
                          child: const Text('View quest')),
                    ]),
                  ],
                  if (_busy) const LinearProgressIndicator(),
                      ],
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ));
  }
}
