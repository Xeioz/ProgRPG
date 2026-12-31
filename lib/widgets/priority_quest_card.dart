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
    final woodHeaderBg = palette.isLight
        ? const Color(0xFFD8BC90)
        : const Color(0xFF533420);
    final woodInsetBg = palette.isLight
        ? const Color(0xFFE7D3B0)
        : const Color(0xFF3E2617);
    return PixelHighlight(
        revision: (pin?.task.id, pin?.milestoneId),
        child: PixelCard(
            goldBorder: true,
            gemColor: palette.secondary,
            padding: EdgeInsets.zero,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Carved wood header banner matching Image 1!
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                    decoration: BoxDecoration(
                      color: woodHeaderBg,
                      border: Border(
                        bottom: BorderSide(
                          color: palette.border,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Text('PRIORITY QUEST',
                              style: PixelFonts.title(color: palette.accent)),
                          if (pin != null)
                            Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                    color: pin.task.questType == QuestType.main
                                        ? const Color(0xFF7A1D33)
                                        : pin.task.questType == QuestType.daily
                                            ? const Color(0xFF1E5936)
                                            : const Color(0xFF1D4A73),
                                    border: Border.all(
                                        color: palette.accent, width: 1.5),
                                    borderRadius: BorderRadius.circular(3)),
                                child: Text(
                                    pin.task.questType.name.toUpperCase(),
                                    style: PixelFonts.label(
                                        size: 13,
                                        color: const Color(0xFFFFE7A8)))),
                        ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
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
                                    Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 8),
                                        decoration: BoxDecoration(
                                            color: woodInsetBg,
                                            border: Border.all(
                                              color: palette.border,
                                              width: 1.5,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(4)),
                                        child: Text(
                                            'Next action: ${pin.milestoneTitle}',
                                            style: PixelFonts.body(
                                                size: 15,
                                                color: palette.accent))),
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
                ])));
  }
}
