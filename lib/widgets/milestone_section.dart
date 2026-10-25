import 'pixel/pixel_icon.dart';
import 'pixel/pixel_motion.dart';
import 'pixel/rpg_frame.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';
import 'priority_quest_card.dart';

class MilestoneSection extends StatefulWidget {
  final Task task;
  final List<Map<String, Object?>> milestones;
  final Future<void> Function() onChanged;
  final bool disabled;
  const MilestoneSection(
      {super.key,
      required this.task,
      required this.milestones,
      required this.onChanged,
      this.disabled = false});
  @override
  State<MilestoneSection> createState() => _MilestoneSectionState();
}

class _MilestoneSectionState extends State<MilestoneSection> {
  bool _working = false;
  String? _error;
  Future<void> _command(String action,
      {Map<String, Object?>? milestone,
      String title = '',
      String note = '',
      bool? done,
      int direction = 0,
      String key = ''}) async {
    if (_working || widget.disabled) return;
    setState(() {
      _working = true;
      _error = null;
    });
    var saved = false;
    try {
      await context.read<DatabaseService>().milestoneCommand(
          widget.task.id, action,
          id: milestone?['id'] as int?,
          title: title,
          note: note,
          done: done,
          revision: milestone?['revision'] as int?,
          direction: direction,
          requestKey: key);
      saved = true;
      if (!mounted) return;
      await context.read<TaskProvider>().refreshTrackedTask(widget.task.id);
      await widget.onChanged();
    } catch (error) {
      if (mounted) {
        setState(() => _error = saved
            ? 'Milestone saved. Refresh the quest to see the latest result.'
            : error.toString());
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _edit([Map<String, Object?>? milestone]) async {
    final value = await showDialog<(String, String)>(
        context: context,
        builder: (_) => MilestoneEditor(milestone: milestone));
    if (value == null || !mounted) return;
    await _command(milestone == null ? 'add' : 'edit',
        milestone: milestone,
        title: value.$1,
        note: value.$2,
        key:
            '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}');
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('MILESTONES', style: PixelFonts.title(color: PixelColors.gold)),
        const SizedBox(height: 12),
        Text(widget.task.progressLabel),
        const SizedBox(height: 12),
        const Text(
            'Stages count completed items; effort may differ. Complete all stages to finish this Main quest.'),
        const SizedBox(height: 20),
        if (widget.milestones.isNotEmpty) ...[
          Semantics(
              label: 'Milestone completion',
              value: widget.task.progressLabel,
              child: ExcludeSemantics(
                  child: PixelProgressBar(
                      value: widget.task.fraction,
                      fillColor: PixelColors.gold))),
          const SizedBox(height: 20),
        ],
        for (var index = 0; index < widget.milestones.length; index++)
          Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: PixelHighlight(
                  revision: (
                    widget.milestones[index]['done'],
                    index == widget.milestones.indexWhere((m) => m['done'] == 0)
                  ),
                  child: PixelCard(
                      goldBorder: index ==
                          widget.milestones.indexWhere((m) => m['done'] == 0),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (index ==
                                widget.milestones
                                    .indexWhere((m) => m['done'] == 0))
                              Text('NEXT STAGE',
                                  style: PixelFonts.label(
                                      color: PixelColors.gold)),
                            CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                value: widget.milestones[index]['done'] == 1,
                                onChanged: _working || widget.disabled
                                    ? null
                                    : (done) => _command('toggle',
                                        milestone: widget.milestones[index],
                                        done: done),
                                title: Text(
                                    '${index + 1}. ${widget.milestones[index]['title']}')),
                            if ((widget.milestones[index]['note'] as String)
                                .isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(widget.milestones[index]['note'] as String)
                            ],
                            const SizedBox(height: 16),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              if (widget.milestones[index]['done'] == 0)
                                PinPriorityButton(
                                    task: widget.task,
                                    milestoneId:
                                        widget.milestones[index]['id'] as int,
                                    milestoneTitle: widget.milestones[index]
                                        ['title'] as String),
                              TextButton(
                                  onPressed: _working || widget.disabled
                                      ? null
                                      : () => _edit(widget.milestones[index]),
                                  child: const Text('Edit stage')),
                              IconButton(
                                  tooltip: 'Move milestone up',
                                  onPressed: _working ||
                                          widget.disabled ||
                                          index == 0
                                      ? null
                                      : () => _command('move',
                                          milestone: widget.milestones[index],
                                          direction: -1),
                                  icon: const PixelIcon(Icons.arrow_upward)),
                              IconButton(
                                  tooltip: 'Move milestone down',
                                  onPressed: _working ||
                                          widget.disabled ||
                                          index == widget.milestones.length - 1
                                      ? null
                                      : () => _command('move',
                                          milestone: widget.milestones[index],
                                          direction: 1),
                                  icon: const PixelIcon(Icons.arrow_downward)),
                              IconButton(
                                  tooltip: 'Delete milestone',
                                  onPressed: _working || widget.disabled
                                      ? null
                                      : () async {
                                          final remove = await showDialog<bool>(
                                              context: context,
                                              builder: (ctx) => AlertDialog(
                                                      title: const Text(
                                                          'Delete milestone?'),
                                                      content: const Text(
                                                          'The stage count and any quest completion XP will be recalculated.'),
                                                      actions: [
                                                        TextButton(
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                    ctx, false),
                                                            child: const Text(
                                                                'Keep')),
                                                        TextButton(
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                    ctx, true),
                                                            child: const Text(
                                                                'Delete'))
                                                      ]));
                                          if (remove == true && mounted) {
                                            await _command('delete',
                                                milestone:
                                                    widget.milestones[index]);
                                          }
                                        },
                                  icon: const PixelIcon(Icons.delete_outline)),
                            ])
                          ])))),
        if (_error != null)
          Semantics(
              liveRegion: true,
              child: Text(_error!,
                  style: PixelFonts.body(color: PixelColors.fire))),
        PixelButton(
            label: 'Add milestone',
            isLoading: _working,
            onPressed:
                _working || widget.disabled || widget.milestones.length >= 50
                    ? null
                    : () => _edit()),
        const SizedBox(height: 24),
      ]);
}

class MilestoneEditor extends StatefulWidget {
  final Map<String, Object?>? milestone;
  const MilestoneEditor({super.key, this.milestone});
  @override
  State<MilestoneEditor> createState() => _MilestoneEditorState();
}

class _MilestoneEditorState extends State<MilestoneEditor> {
  final _form = GlobalKey<FormState>();
  late final _title =
      TextEditingController(text: widget.milestone?['title'] as String? ?? '');
  late final _note =
      TextEditingController(text: widget.milestone?['note'] as String? ?? '');
  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          shape: const RpgBorder(),
          title: Text(
              widget.milestone == null ? 'ADD MILESTONE' : 'EDIT MILESTONE'),
          content: SingleChildScrollView(
              child: Form(
                  key: _form,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextFormField(
                        controller: _title,
                        maxLength: 100,
                        decoration:
                            const InputDecoration(labelText: 'Stage title'),
                        validator: (s) => s == null || s.trim().isEmpty
                            ? 'Enter a stage title.'
                            : null),
                    const SizedBox(height: 24),
                    TextFormField(
                        controller: _note,
                        maxLength: 1000,
                        minLines: 2,
                        maxLines: 5,
                        decoration: const InputDecoration(
                            labelText: 'Note (optional)')),
                  ]))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            TextButton(
                onPressed: () {
                  if (_form.currentState!.validate()) {
                    Navigator.pop(
                        context, (_title.text.trim(), _note.text.trim()));
                  }
                },
                child: const Text('Save stage'))
          ]);
}
