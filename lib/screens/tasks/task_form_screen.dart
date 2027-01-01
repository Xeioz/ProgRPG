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
import '../../models/pip_suggestions.dart';
import '../../models/realm_theme.dart';
import '../../theme/pixel_theme.dart';
import '../../widgets/pip_overlay.dart' show PipMood, PipMoodPainter;
import '../../widgets/pixel/craft/rpg_craft.dart';
import '../../widgets/quest_type_selector.dart';
import '../../widgets/pixel/pixel_widgets.dart';

/// Shared create/edit flow. Returns true after a save or confirmed deletion.
class TaskFormScreen extends StatefulWidget {
  final int? initialGoalId;
  final Task? existingTask;
  final QuestType initialType;
  final String? initialTitle;
  final String? initialDescription;
  final TrackingMethod? initialTracking;
  final double? initialTarget;
  final String? initialUnit;
  final TaskPriority? initialPriority;
  final VoidCallback? onManage;
  const TaskFormScreen(
      {super.key,
      this.initialGoalId,
      this.existingTask,
      this.initialType = QuestType.main,
      this.initialTitle,
      this.initialDescription,
      this.initialTracking,
      this.initialTarget,
      this.initialUnit,
      this.initialPriority,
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
  int _pipSuggestionIndex = 0;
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
    _tracking = task?.tracking ?? widget.initialTracking ?? TrackingMethod.checkbox;
    if (task?.isQuantity ?? false) {
      _target.text = formatQuantity(task!.target);
      _unit.text = task.unit;
    } else if (task == null && _tracking == TrackingMethod.quantity) {
      if (widget.initialTarget != null) {
        _target.text = formatQuantity(widget.initialTarget!);
      }
      if (widget.initialUnit != null) {
        _unit.text = widget.initialUnit!;
      }
    }
    if ((task?.isMilestone ?? false) ||
        (task == null && _tracking == TrackingMethod.milestones)) {
      _unit.text = 'milestones';
    }
    _type = task?.questType ?? widget.initialType;
    _priority = task?.priority ?? widget.initialPriority ?? TaskPriority.medium;
    _goal = task?.goalId ?? widget.initialGoalId;
    _due = task?.dueDate;
    _dailyReminderMinute = task?.dailyReminderMinute;
    _title.text = task?.title ?? widget.initialTitle ?? '';
    _description.text = task?.description ?? widget.initialDescription ?? '';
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
    final palette = context.realm;
    final craft = context.craft;
    return PopScope(
        canPop: !_busy && !_dirty,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) _requestExit();
        },
        child: Scaffold(
          backgroundColor: palette.bgCanvas,
          appBar: RpgAppBar.adaptive(context,
              title: Text(widget.isEditing ? 'EDIT QUEST' : 'CREATE QUEST'),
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
                padding: EdgeInsets.fromLTRB(
                  16,
                  14,
                  16,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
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
                                    _pipSuggestionIndex = 0;
                                    if (_type != QuestType.main &&
                                        _tracking ==
                                            TrackingMethod.milestones) {
                                      _tracking = TrackingMethod.checkbox;
                                    }
                                  })),
                          const SizedBox(height: 14),
                          if (!widget.isEditing)
                            _buildPipSuggestionStrip(palette, craft)
                          else
                            RpgCraftFrame(
                              style: RpgCraftStyle.woodInset,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Text(
                                switch (_type) {
                                  QuestType.daily =>
                                    'A habit that resets every day.',
                                  QuestType.main =>
                                    'A project task you complete once.',
                                  QuestType.side =>
                                    'A personal goal or skill you complete once.'
                                },
                                textAlign: TextAlign.center,
                                style: PixelFonts.body(
                                  size: 15.5,
                                  color: craft.insetText,
                                ),
                              ),
                            ),
                          const SizedBox(height: 16),
                          if (_type == QuestType.daily &&
                              !widget.isEditing) ...[
                            const RpgSectionHeader(
                              title: 'START WITH A TEMPLATE',
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final template in dailyQuestTemplates)
                                    RpgCraftButton(
                                      label: template.name,
                                      style: RpgButtonStyle.carvedOak,
                                      compact: true,
                                      fontSize: 13.5,
                                      onPressed: () async {
                                        if (_title.text.trim().isNotEmpty ||
                                            _description.text
                                                .trim()
                                                .isNotEmpty) {
                                          final replace = await showDialog<
                                                  bool>(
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
                                          if (replace != true || !mounted) {
                                            return;
                                          }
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
                                    ),
                                ]),
                            const SizedBox(height: 10),
                            Text(
                              'Starting examples only. Customize every field, or create your own below. Add an optional daily reminder time below.',
                              textAlign: TextAlign.center,
                              style: PixelFonts.body(
                                size: 13.5,
                                color: palette.textMuted,
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],
                          PixelCard(
                              withVines: _type == QuestType.daily,
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                TextFormField(
                                    controller: _title,
                                    maxLength: 200,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    style: PixelFonts.body(
                                      size: 18,
                                      color: palette.textBright,
                                    ),
                                    decoration: const InputDecoration(
                                        labelText: 'Quest title'),
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                            ? 'Enter a quest title.'
                                            : null),
                                const SizedBox(height: 22),
                                TextFormField(
                                    controller: _description,
                                    maxLength: 2000,
                                    minLines: 2,
                                    maxLines: 5,
                                    style: PixelFonts.body(
                                      size: 17,
                                      color: palette.textBright,
                                    ),
                                    decoration: const InputDecoration(
                                        labelText: 'Details (optional)')),
                                if (goals.length > 1) ...[
                                  const SizedBox(height: 14),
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
                          const SizedBox(height: 18),
                          const RpgSectionHeader(title: 'TRACKING'),
                          if (widget.isEditing)
                            Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                    'Tracking changes may be restricted once progress or weekly targets exist. Units stay fixed to protect history.',
                                    textAlign: TextAlign.center,
                                    style: PixelFonts.body(
                                      size: 13.5,
                                      color: palette.textMuted,
                                    ))),
                          const SizedBox(height: 10),
                          Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final method in TrackingMethod.values
                                    .where((m) =>
                                        m != TrackingMethod.milestones ||
                                        _type == QuestType.main))
                                  Semantics(
                                    selected: method == _tracking,
                                    child: RpgCraftButton(
                                      label: method == TrackingMethod.checkbox
                                          ? 'Checkbox'
                                          : method == TrackingMethod.quantity
                                              ? 'Quantity'
                                              : 'Milestones',
                                      style: method == _tracking
                                          ? RpgButtonStyle.goldActive
                                          : RpgButtonStyle.indigoChip,
                                      compact: true,
                                      fontSize: 13.5,
                                      onPressed: widget.isEditing &&
                                              !(widget.existingTask!.tracking ==
                                                      TrackingMethod.checkbox &&
                                                  widget.existingTask!.status ==
                                                      TaskStatus.pending)
                                          ? null
                                          : () => setState(
                                              () => _tracking = method),
                                    ),
                                  ),
                              ]),
                          if (_tracking == TrackingMethod.milestones) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Create the quest, then add ordered stages. Stages count completed items; effort may differ.',
                              textAlign: TextAlign.center,
                              style: PixelFonts.body(
                                size: 14,
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                          if (_tracking == TrackingMethod.quantity) ...[
                            const SizedBox(height: 16),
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
                              const SizedBox(height: 22),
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
                                const SizedBox(height: 10),
                                Text(
                                  'Timer-driven target: linked sessions add active time. Manual time logging is unavailable.',
                                  style: PixelFonts.body(
                                    size: 13.5,
                                    color: palette.secondary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Text(
                                widget.isEditing
                                    ? 'Units stay fixed to protect recorded history. Changing the target can reopen a quest and reconcile its XP.'
                                    : 'Progress starts at zero. Record progress after creating the quest.',
                                style: PixelFonts.body(
                                  size: 13.5,
                                  color: palette.textMuted,
                                ),
                              ),
                            ])),
                          ],
                          const SizedBox(height: 18),
                          const RpgSectionHeader(title: 'DIFFICULTY'),
                          const SizedBox(height: 10),
                          Wrap(
                              alignment: WrapAlignment.center,
                              runAlignment: WrapAlignment.center,
                              spacing: 10,
                              runSpacing: 10,
                              children: TaskPriority.values
                                  .map((p) => Semantics(
                                        selected: p == _priority,
                                        child: RpgCraftButton(
                                          label: switch (p) {
                                            TaskPriority.low => 'Easy',
                                            TaskPriority.medium => 'Medium',
                                            TaskPriority.high => 'Hard'
                                          },
                                          style: p == _priority
                                              ? RpgButtonStyle.goldActive
                                              : RpgButtonStyle.indigoChip,
                                          compact: true,
                                          fontSize: 13.5,
                                          onPressed: () =>
                                              setState(() => _priority = p),
                                        ),
                                      ))
                                  .toList()),
                          const SizedBox(height: 10),
                          Text(
                              '+${ProgressionPolicy.questXp(_priority.name)} XP on completion',
                              textAlign: TextAlign.center,
                              style: PixelFonts.label(
                                  size: 14.5, color: palette.secondary)),
                          const SizedBox(height: 18),
                          if (_type == QuestType.daily) ...[
                            PixelCard(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                  Text('DAILY REMINDER',
                                      style: PixelFonts.title(
                                          color: palette.accent)),
                                  const SizedBox(height: 10),
                                  Text(
                                    _dailyReminderMinute == null
                                        ? 'Off · no phone reminder'
                                        : 'Every day at ${TimeOfDay(hour: _dailyReminderMinute! ~/ 60, minute: _dailyReminderMinute! % 60).format(context)}',
                                    style: PixelFonts.body(
                                      size: 16,
                                      color: palette.textBright,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'A local-time reminder, separate from deadlines. Completing early skips today; tomorrow stays scheduled. Allow notifications and precise alarms in Reminders for timely alerts.',
                                    style: PixelFonts.body(
                                      size: 13.5,
                                      color: palette.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 10,
                                      runSpacing: 10,
                                      children: [
                                        RpgCraftButton(
                                          key: const ValueKey(
                                              'set-daily-reminder'),
                                          label: _dailyReminderMinute == null
                                              ? 'Set reminder time'
                                              : 'Change reminder time',
                                          style: RpgButtonStyle.carvedOak,
                                          compact: true,
                                          fontSize: 13.5,
                                          icon: PixelIcon(
                                            Icons.notifications_outlined,
                                            color: craft.woodTextPrimary,
                                          ),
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
                                        ),
                                        if (_dailyReminderMinute != null)
                                          RpgCraftButton(
                                            label: 'Turn reminder off',
                                            style: RpgButtonStyle.chiseledStone,
                                            compact: true,
                                            fontSize: 13.5,
                                            onPressed: () => setState(() =>
                                                _dailyReminderMinute = null),
                                          ),
                                      ]),
                                ])),
                          ],
                          if (_type != QuestType.daily) ...[
                            PixelCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'DEADLINE',
                                    style: PixelFonts.title(
                                        color: palette.accent),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _due == null
                                        ? 'No deadline'
                                        : 'Due ${MaterialLocalizations.of(context).formatMediumDate(_due!)} at ${TimeOfDay.fromDateTime(_due!).format(context)}',
                                    style: PixelFonts.body(
                                      size: 16,
                                      color: palette.textBright,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    runAlignment: WrapAlignment.center,
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      RpgCraftButton(
                                        label: 'Set deadline',
                                        style: RpgButtonStyle.carvedOak,
                                        compact: true,
                                        fontSize: 13.5,
                                        icon: PixelIcon(
                                          Icons.calendar_today,
                                          color: craft.woodTextPrimary,
                                        ),
                                        onPressed: _date,
                                      ),
                                      if (_due != null)
                                        RpgCraftButton(
                                          label: 'Remove deadline',
                                          style: RpgButtonStyle.chiseledStone,
                                          compact: true,
                                          fontSize: 13.5,
                                          onPressed: () =>
                                              setState(() => _due = null),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_error != null)
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Semantics(
                                    liveRegion: true,
                                    child: Text(_error!,
                                        style: PixelFonts.body(
                                            size: 16, color: palette.danger)))),
                          const SizedBox(height: 18),
                          PixelButton(
                              label: widget.isEditing
                                  ? 'Save changes'
                                  : 'Create quest',
                              isLoading: _saving,
                              onPressed: _busy ? null : _save),
                          if (widget.isEditing) ...[
                            const SizedBox(height: 24),
                            const RpgOrnamentalDivider(),
                            const SizedBox(height: 16),
                            PixelButton(
                              label: _deleting
                                  ? 'Deleting quest…'
                                  : 'Delete quest',
                              style: RpgButtonStyle.crimson3D,
                              icon: const PixelIcon(
                                Icons.delete_outline,
                                color: Color(0xFFFFF4EE),
                              ),
                              onPressed: _busy ? null : _deleteQuest,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Permanently remove this quest. End any active linked timer first.',
                              textAlign: TextAlign.center,
                              style: PixelFonts.body(
                                size: 13.5,
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                        ])),
              )),
        ));
  }

  Future<void> _applyPipSuggestion(PipQuestSuggestion suggestion) async {
    if (_title.text.trim().isNotEmpty || _description.text.trim().isNotEmpty) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Use Pip’s quest idea?'),
          content: const Text(
            'This fills the title, details, tracking, and difficulty with Pip’s suggestion.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Use idea'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }
    setState(() {
      _title.text = suggestion.title;
      _description.text = suggestion.description;
      _tracking = suggestion.tracking;
      _priority = suggestion.priority;
      if (suggestion.tracking == TrackingMethod.quantity) {
        _target.text = formatQuantity(suggestion.target);
        _unit.text = suggestion.unit;
      } else if (suggestion.tracking == TrackingMethod.milestones) {
        _unit.text = 'milestones';
      } else {
        _unit.clear();
      }
    });
  }

  Widget _buildPipSuggestionStrip(
    RealmPalette palette,
    RpgCraftPalette craft,
  ) {
    final list = pipSuggestionsByType[_type] ?? const <PipQuestSuggestion>[];
    final suggestion =
        list.isEmpty ? null : list[_pipSuggestionIndex % list.length];
    final typeLabel = _type.name.toUpperCase();

    return RpgCraftFrame(
      style: RpgCraftStyle.woodInset,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: craft.cardIndigoDeep,
                  border: Border.all(color: craft.goldMid, width: 1.5),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const CustomPaint(
                  painter: PipMoodPainter(
                    mood: PipMood.greeting,
                    blink: false,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PIP’S $typeLabel TIP',
                      style: PixelFonts.label(
                        size: 11.5,
                        color: craft.goldGlow,
                      ).copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      pipTypeCoachingTip(_type),
                      style: PixelFonts.body(
                        size: 13.5,
                        color: craft.insetText,
                      ).copyWith(height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (suggestion != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: craft.cardIndigoDeep.withValues(alpha: 0.48),
                border: Border.all(
                  color: craft.goldDark.withValues(alpha: 0.75),
                  width: 1.2,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'IDEA: ${suggestion.title}',
                    style: PixelFonts.body(
                      size: 14.5,
                      color: palette.textBright,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    suggestion.pipLine,
                    style: PixelFonts.body(
                      size: 13,
                      color: palette.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      RpgCraftButton(
                        key: const ValueKey('pip-apply-suggestion'),
                        label: 'Use idea',
                        style: RpgButtonStyle.emerald3D,
                        compact: true,
                        fontSize: 12.5,
                        onPressed:
                            _busy ? null : () => _applyPipSuggestion(suggestion),
                      ),
                      RpgCraftButton(
                        key: const ValueKey('pip-next-suggestion'),
                        label: 'Another idea',
                        style: RpgButtonStyle.carvedOak,
                        compact: true,
                        fontSize: 12.5,
                        onPressed: _busy
                            ? null
                            : () => setState(() => _pipSuggestionIndex++),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
