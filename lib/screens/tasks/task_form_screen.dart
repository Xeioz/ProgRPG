import '../../widgets/pixel/pixel_icon.dart';
import '../../models/daily_quest_template.dart';
import 'package:flutter/material.dart';
import '../../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';
import '../../models/task.dart';
import '../../models/progression_policy.dart';
import '../../providers/goal_provider.dart';
import '../../providers/task_provider.dart';
import 'package:flutter/foundation.dart' show listEquals;
import '../../theme/pixel_theme.dart';
import '../../widgets/quest_type_selector.dart';
import '../../widgets/pixel/pixel_widgets.dart';

/// Shared create/edit flow. Returns true after a save or confirmed deletion.
class TaskFormScreen extends StatefulWidget {
  final int? initialGoalId;
  final Task? existingTask;
  final QuestType initialType;
  final VoidCallback? onManage;
  const TaskFormScreen(
      {super.key,
      this.initialGoalId,
      this.existingTask,
      this.initialType = QuestType.main,
      this.onManage});
  bool get isEditing => existingTask != null;
  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController(),
      _description = TextEditingController();
  late TrackingMethod _tracking;
  final _target = TextEditingController(text: '10'),
      _unit = TextEditingController();
  late QuestType _type;
  late TaskPriority _priority;
  DateTime? _due;
  int? _dailyReminderMinute;
  int? _goal;
  bool _saving = false, _deleting = false;
  bool _confirming = false;
  bool get _busy => _saving || _deleting;
  late List<Object?> _initialDraft;
  List<Object?> get _draft => [
        _title.text,
        _description.text,
        _type,
        _priority,
        _goal,
        _type == QuestType.daily ? null : _due,
        _type == QuestType.daily ? _dailyReminderMinute : null,
        _tracking,
        if (_tracking == TrackingMethod.quantity) ...[_target.text, _unit.text],
      ];
  bool get _dirty => !listEquals(_initialDraft, _draft);
  String? _error;
  @override
  void initState() {
    super.initState();
    final task = widget.existingTask;
    _tracking = task?.tracking ?? TrackingMethod.checkbox;
    if (task?.isQuantity ?? false) {
      _target.text = formatQuantity(task!.target);
      _unit.text = task.unit;
    }
    if (task?.isMilestone ?? false) {
      _unit.text = 'milestones';
    }
    _type = task?.questType ?? widget.initialType;
    _priority = task?.priority ?? TaskPriority.medium;
    _goal = task?.goalId ?? widget.initialGoalId;
    _due = task?.dueDate;
    _dailyReminderMinute = task?.dailyReminderMinute;
    _title.text = task?.title ?? '';
    _description.text = task?.description ?? '';
    _initialDraft = _draft;
    for (final controller in [_title, _description, _target, _unit]) {
      controller.addListener(_draftChanged);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<GoalProvider>().fetchGoals();
    });
  }

  void _draftChanged() {
    if (mounted) setState(() {});
  }

  Future<bool> _confirmDiscard() async {
    if (_busy || _confirming) return false;
    if (!_dirty) return true;
    _confirming = true;
    try {
      return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                      scrollable: true,
                      title: const Text('Discard changes?'),
                      content: const Text('Your changes have not been saved.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Keep editing')),
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Discard changes')),
                      ])) ==
          true;
    } finally {
      _confirming = false;
    }
  }

  void _finish([bool? changed]) {
    // Explicit exit follows a completed write or confirmed discard. System Back
    // uses PopScope instead, so it cannot skip the draft/write checks.
    Navigator.pop(context, changed);
  }

  Future<void> _requestExit() async {
    if (await _confirmDiscard() && mounted) _finish();
  }

  Future<void> _deleteQuest() async {
    if (_busy || _confirming || !widget.isEditing) return;
    FocusScope.of(context).unfocus();
    final task = widget.existingTask!;
    _confirming = true;
    bool confirmed;
    try {
      confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                      scrollable: true,
                      title: const Text('Delete quest?'),
                      content: Text('Delete “${task.title}”?\n\n'
                          'This permanently removes the quest from your active lists '
                          'and cancels future reminders. '
                          '${task.questType == QuestType.daily ? 'This Daily quest will stop repeating. ' : ''}'
                          '${task.isMilestone ? 'Its milestone list will be removed. ' : ''}'
                          '\n\nEarned XP, unlocked rewards and recorded past activity remain. '
                          'Deleted quests cannot be reopened from an archive.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel')),
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            style: TextButton.styleFrom(
                                foregroundColor: PixelColors.fire),
                            child: const Text('Delete quest')),
                      ])) ==
          true;
    } finally {
      _confirming = false;
    }
    if (!confirmed || !mounted) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      final tasks = context.read<TaskProvider>();
      final deleted = await tasks.deleteTask(task.id);
      if (!mounted) return;
      if (!deleted) {
        setState(() => _error =
            tasks.errorMessage ?? 'Could not delete your quest. Please retry.');
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tasks.errorMessage ?? 'Quest deleted.')));
      await context.read<GoalProvider>().fetchGoals();
      if (!mounted) return;
      _finish(true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not delete your quest. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  void dispose() {
    _target.dispose();
    _unit.dispose();
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _date() async {
    final now = DateTime.now();
    final chosen = await showDatePicker(
        builder: pixelDatePickerBuilder,
        context: context,
        initialDate: _due != null && _due!.isAfter(now) ? _due! : now,
        firstDate: DateTime(now.year, now.month, now.day),
        lastDate: DateTime(now.year + 10));
    if (chosen == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_due ?? now));
    if (time != null && mounted) {
      setState(() => _due = DateTime(
          chosen.year, chosen.month, chosen.day, time.hour, time.minute));
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final goals = context.read<GoalProvider>();
      final tasks = context.read<TaskProvider>();
      if (_goal == null) {
        if (goals.goals.isEmpty) await goals.fetchGoals();
        if (goals.goals.isEmpty) {
          if (!await goals.createGoal(
              'Quest Log', 'Your personal quests', null)) {
            throw StateError('Could not prepare your quest log. Please retry.');
          }
        }
        _goal = goals.goals.first.id;
      }
      final saved = widget.isEditing
          ? await tasks.updateTask(widget.existingTask!.copyWith(
              tracking: _tracking,
              target: _tracking == TrackingMethod.quantity
                  ? double.parse(_target.text.trim())
                  : 1,
              unit: _tracking == TrackingMethod.quantity
                  ? _unit.text.trim()
                  : _tracking == TrackingMethod.milestones
                      ? 'milestones'
                      : '',
              goalId: _goal!,
              title: _title.text.trim(),
              description: _description.text.trim(),
              questType: _type,
              priority: _priority,
              dueDate: _type == QuestType.daily ? null : _due,
              dailyReminderMinute:
                  _type == QuestType.daily ? _dailyReminderMinute : null))
          : await tasks.createTask(
              tracking: _tracking,
              target: _tracking == TrackingMethod.quantity
                  ? double.parse(_target.text.trim())
                  : 1,
              unit: _tracking == TrackingMethod.quantity
                  ? _unit.text.trim()
                  : _tracking == TrackingMethod.milestones
                      ? 'milestones'
                      : '',
              goalId: _goal!,
              title: _title.text.trim(),
              description: _description.text.trim(),
              questType: _type,
              priority: _priority,
              dueDate: _type == QuestType.daily ? null : _due,
              dailyReminderMinute:
                  _type == QuestType.daily ? _dailyReminderMinute : null);
      if (!mounted) return;
      if (!saved) {
        setState(() => _error =
            tasks.errorMessage ?? 'Could not save your quest. Please retry.');
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tasks.errorMessage ??
              (widget.isEditing ? 'Quest updated.' : 'Quest created.'))));
      _finish(true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save your quest. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<GoalProvider>().goals;
    return PopScope(
        canPop: !_busy && !_dirty,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _requestExit();
        },
        child: Scaffold(
          appBar: RpgAppBar.adaptive(context,
              title: Text(widget.isEditing ? 'EDIT QUEST' : 'CREATE QUEST',
                  style: PixelFonts.title(size: 12)),
              leading: Navigator.canPop(context)
                  ? BackButton(onPressed: _busy ? null : _requestExit)
                  : null,
              automaticallyImplyLeading: false,
              actions: [
                if (widget.onManage != null)
                  IconButton(
                      tooltip: 'Manage quests',
                      onPressed: _busy
                          ? null
                          : () async {
                              if (await _confirmDiscard() && mounted) {
                                widget.onManage!();
                              }
                            },
                      icon: const PixelIcon(Icons.list_alt))
              ]),
          body: AbsorbPointer(
              absorbing: _busy,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                    key: _form,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          QuestTypeSelector(
                              value: _type,
                              onChanged: (v) => setState(() {
                                    if (_type == QuestType.daily &&
                                        v != QuestType.daily) {
                                      _due = null;
                                    }
                                    _type = v;
                                    if (_type != QuestType.main &&
                                        _tracking ==
                                            TrackingMethod.milestones) {
                                      _tracking = TrackingMethod.checkbox;
                                    }
                                  })),
                          const SizedBox(height: 20),
                          Text(
                              switch (_type) {
                                QuestType.daily =>
                                  'A habit that resets every day.',
                                QuestType.main =>
                                  'A project task you complete once.',
                                QuestType.side =>
                                  'A personal goal or skill you complete once.'
                              },
                              textAlign: TextAlign.center,
                              style: PixelFonts.body(size: 18)),
                          const SizedBox(height: 20),
                          if (_type == QuestType.daily &&
                              !widget.isEditing) ...[
                            Text('Start with a template',
                                style: PixelFonts.title()),
                            const SizedBox(height: 12),
                            Wrap(spacing: 10, runSpacing: 10, children: [
                              for (final template in dailyQuestTemplates)
                                OutlinedButton(
                                    onPressed: () async {
                                      if (_title.text.trim().isNotEmpty ||
                                          _description.text.trim().isNotEmpty) {
                                        final replace = await showDialog<bool>(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                                    title: const Text(
                                                        'Use this template?'),
                                                    content: const Text(
                                                        'This replaces the title, details and tracking fields you entered.'),
                                                    actions: [
                                                      TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, false),
                                                          child: const Text(
                                                              'Keep editing')),
                                                      TextButton(
                                                          onPressed: () =>
                                                              Navigator.pop(
                                                                  ctx, true),
                                                          child: const Text(
                                                              'Use template'))
                                                    ]));
                                        if (replace != true || !mounted) return;
                                      }
                                      setState(() {
                                        _title.text = template.title;
                                        _description.text =
                                            template.description;
                                        _tracking = template.tracking;
                                        _target.text =
                                            formatQuantity(template.target);
                                        _unit.text = template.unit;
                                      });
                                    },
                                    child: Text(template.name)),
                            ]),
                            const SizedBox(height: 12),
                            const Text(
                                'Starting examples only. Customize every field, or create your own below. Add an optional daily reminder time below.'),
                            const SizedBox(height: 24),
                          ],
                          PixelCard(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                TextFormField(
                                    controller: _title,
                                    maxLength: 200,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    style: PixelFonts.body(size: 19),
                                    decoration: const InputDecoration(
                                        labelText: 'Quest title'),
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                            ? 'Enter a quest title.'
                                            : null),
                                const SizedBox(height: 28),
                                TextFormField(
                                    controller: _description,
                                    maxLength: 2000,
                                    minLines: 2,
                                    maxLines: 5,
                                    style: PixelFonts.body(size: 18),
                                    decoration: const InputDecoration(
                                        labelText: 'Details (optional)')),
                                if (goals.length > 1) ...[
                                  const SizedBox(height: 16),
                                  DropdownButtonFormField<int>(
                                      initialValue:
                                          goals.any((g) => g.id == _goal)
                                              ? _goal
                                              : null,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                          labelText: 'Goal'),
                                      items: goals
                                          .map((g) => DropdownMenuItem(
                                              value: g.id,
                                              child: Text(g.title,
                                                  overflow:
                                                      TextOverflow.ellipsis)))
                                          .toList(),
                                      onChanged: (v) =>
                                          setState(() => _goal = v)),
                                ],
                              ])),
                          const SizedBox(height: 20),
                          Text('Tracking',
                              textAlign: TextAlign.center,
                              style: PixelFonts.title()),
                          if (widget.isEditing)
                            const Padding(
                                padding: EdgeInsets.only(top: 12),
                                child: Text(
                                    'Tracking changes may be restricted once progress or weekly targets exist. Units stay fixed to protect history.',
                                    textAlign: TextAlign.center)),
                          const SizedBox(height: 12),
                          Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (final method in TrackingMethod.values
                                    .where((m) =>
                                        m != TrackingMethod.milestones ||
                                        _type == QuestType.main))
                                  ChoiceChip(
                                      label: Text(method ==
                                              TrackingMethod.checkbox
                                          ? 'Checkbox'
                                          : method == TrackingMethod.quantity
                                              ? 'Quantity'
                                              : 'Milestones'),
                                      selected: method == _tracking,
                                      onSelected: widget.isEditing &&
                                              !(widget.existingTask!.tracking ==
                                                      TrackingMethod.checkbox &&
                                                  widget.existingTask!.status ==
                                                      TaskStatus.pending)
                                          ? null
                                          : (_) => setState(
                                              () => _tracking = method)),
                              ]),
                          if (_tracking == TrackingMethod.milestones) ...[
                            const SizedBox(height: 16),
                            const Text(
                                'Create the quest, then add ordered stages. Stages count completed items; effort may differ.'),
                          ],
                          if (_tracking == TrackingMethod.quantity) ...[
                            const SizedBox(height: 20),
                            PixelCard(
                                child: Column(children: [
                              TextFormField(
                                  controller: _target,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: InputDecoration(
                                      labelText: _type == QuestType.daily
                                          ? 'Daily target'
                                          : 'Total target',
                                      helperText: 'Up to 2 decimal places'),
                                  validator: (v) {
                                    final n = double.tryParse(v?.trim() ?? '');
                                    return n == null ||
                                            !n.isFinite ||
                                            n <= 0 ||
                                            n > 1000000000 ||
                                            (n * 100 - (n * 100).round())
                                                    .abs() >
                                                .00001
                                        ? 'Use a positive amount, up to 1 billion (2 decimals).'
                                        : null;
                                  }),
                              const SizedBox(height: 28),
                              TextFormField(
                                  controller: _unit,
                                  onChanged: (_) => setState(() {}),
                                  maxLength: 24,
                                  readOnly: widget.isEditing,
                                  decoration: const InputDecoration(
                                      labelText: 'Unit',
                                      hintText: 'pages, lessons, minutes…'),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                          ? 'Enter a unit.'
                                          : null),
                              if (Task.timeUnitMilliseconds(_unit.text) !=
                                  null) ...[
                                const SizedBox(height: 12),
                                const Text(
                                    'Timer-driven target: linked sessions add active time. Manual time logging is unavailable.'),
                              ],
                              const SizedBox(height: 12),
                              Text(widget.isEditing
                                  ? 'Units stay fixed to protect recorded history. Changing the target can reopen a quest and reconcile its XP.'
                                  : 'Progress starts at zero. Record progress after creating the quest.'),
                            ])),
                          ],
                          const SizedBox(height: 24),
                          Text('Difficulty',
                              textAlign: TextAlign.center,
                              style: PixelFonts.body(size: 19)),
                          const SizedBox(height: 8),
                          Wrap(
                              alignment: WrapAlignment.center,
                              runAlignment: WrapAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: TaskPriority.values
                                  .map((p) => ChoiceChip(
                                      label: Text(switch (p) {
                                        TaskPriority.low => 'Easy',
                                        TaskPriority.medium => 'Medium',
                                        TaskPriority.high => 'Hard'
                                      }),
                                      selected: p == _priority,
                                      onSelected: (_) =>
                                          setState(() => _priority = p)))
                                  .toList()),
                          const SizedBox(height: 8),
                          Text(
                              '+${ProgressionPolicy.questXp(_priority.name)} XP on completion',
                              textAlign: TextAlign.center,
                              style: PixelFonts.body(
                                  size: 18, color: PixelColors.xpBlueBright)),
                          const SizedBox(height: 20),
                          if (_type == QuestType.daily) ...[
                            const SizedBox(height: 24),
                            PixelCard(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                  Text('DAILY REMINDER',
                                      style: PixelFonts.title(
                                          color: PixelColors.gold)),
                                  const SizedBox(height: 12),
                                  Text(_dailyReminderMinute == null
                                      ? 'Off · no phone reminder'
                                      : 'Every day at ${TimeOfDay(hour: _dailyReminderMinute! ~/ 60, minute: _dailyReminderMinute! % 60).format(context)}'),
                                  const SizedBox(height: 12),
                                  const Text(
                                      'A local-time reminder, separate from deadlines. Completing early skips today; tomorrow stays scheduled. Allow notifications and precise alarms in Reminders for timely alerts.'),
                                  const SizedBox(height: 12),
                                  Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 12,
                                      runSpacing: 12,
                                      children: [
                                        TextButton.icon(
                                            key: const ValueKey(
                                                'set-daily-reminder'),
                                            onPressed: () async {
                                              final chosen = await showTimePicker(
                                                  context: context,
                                                  initialTime: TimeOfDay(
                                                      hour:
                                                          (_dailyReminderMinute ??
                                                                  720) ~/
                                                              60,
                                                      minute:
                                                          (_dailyReminderMinute ??
                                                                  720) %
                                                              60));
                                              if (mounted && chosen != null) {
                                                setState(() =>
                                                    _dailyReminderMinute =
                                                        chosen.hour * 60 +
                                                            chosen.minute);
                                              }
                                            },
                                            icon: const PixelIcon(
                                                Icons.notifications_outlined),
                                            label: Text(
                                                _dailyReminderMinute == null
                                                    ? 'Set reminder time'
                                                    : 'Change reminder time')),
                                        if (_dailyReminderMinute != null)
                                          TextButton(
                                              onPressed: () => setState(() =>
                                                  _dailyReminderMinute = null),
                                              child: const Text(
                                                  'Turn reminder off')),
                                      ]),
                                ])),
                          ],
                          if (_type != QuestType.daily) ...[
                            Text(
                                _due == null
                                    ? 'No deadline'
                                    : 'Due ${MaterialLocalizations.of(context).formatMediumDate(_due!)} at ${TimeOfDay.fromDateTime(_due!).format(context)}',
                                style: PixelFonts.body(size: 18)),
                            Wrap(
                                alignment: WrapAlignment.center,
                                runAlignment: WrapAlignment.center,
                                spacing: 12,
                                children: [
                                  TextButton.icon(
                                      onPressed: _date,
                                      icon:
                                          const PixelIcon(Icons.calendar_today),
                                      label: const Text('Set deadline')),
                                  if (_due != null)
                                    TextButton(
                                        onPressed: () =>
                                            setState(() => _due = null),
                                        child: const Text('Remove deadline')),
                                ]),
                          ],
                          if (_error != null)
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Semantics(
                                    liveRegion: true,
                                    child: Text(_error!,
                                        style: PixelFonts.body(
                                            size: 18,
                                            color: PixelColors.fire)))),
                          const SizedBox(height: 16),
                          PixelButton(
                              label: widget.isEditing
                                  ? 'Save changes'
                                  : 'Create quest',
                              isLoading: _saving,
                              onPressed: _busy ? null : _save),
                          if (widget.isEditing) ...[
                            const SizedBox(height: 32),
                            const Divider(),
                            const SizedBox(height: 16),
                            PixelButton(
                                label: _deleting
                                    ? 'Deleting quest…'
                                    : 'Delete quest',
                                color: PixelColors.fire,
                                icon: const PixelIcon(Icons.delete_outline),
                                onPressed: _busy ? null : _deleteQuest),
                            const SizedBox(height: 12),
                            const Text(
                                'Permanently remove this quest. End any active linked timer first.',
                                textAlign: TextAlign.center),
                          ],
                          const SizedBox(height: 24),
                        ])),
              )),
        ));
  }
}
