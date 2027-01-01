import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/realm_theme.dart';
import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/craft/rpg_craft.dart';
import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import '../widgets/quest_type_selector.dart';
import 'tasks/quest_progress_screen.dart';
import 'tasks/task_form_screen.dart';

class QuestBoardScreen extends StatefulWidget {
  final QuestType initialType;
  final bool manageInitially;
  const QuestBoardScreen({
    super.key,
    this.initialType = QuestType.daily,
    this.manageInitially = false,
  });
  @override
  State<QuestBoardScreen> createState() => _QuestBoardScreenState();
}

class _QuestBoardScreenState extends State<QuestBoardScreen> {
  late bool _manage;
  late QuestType _type;
  @override
  void initState() {
    super.initState();
    _manage = widget.manageInitially;
    _type = widget.initialType;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TaskProvider>().fetchTasks();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_manage) {
      return TaskFormScreen(
        initialType: _type,
        onManage: () => setState(() => _manage = true),
      );
    }
    final provider = context.watch<TaskProvider>();
    final palette = context.realm;
    final craft = context.craft;
    final tasks = provider.tasks.where((t) => t.questType == _type).toList();

    final isMain = _type == QuestType.main;
    final isSide = _type == QuestType.side;
    final frameStyle = isMain
        ? RpgCraftStyle.royalScroll
        : isSide
            ? RpgCraftStyle.bountyParchment
            : RpgCraftStyle.indigoRope;
    final onBountyDarkInk = isSide && craft.isLight;

    return Scaffold(
      backgroundColor: palette.bgCanvas,
      appBar: RpgAppBar.adaptive(context, title: const Text('QUEST BOARD')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: QuestTypeSelector(
              value: _type,
              onChanged: (v) => setState(() => _type = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: RpgCraftButton(
              label: 'Create a quest',
              style: RpgButtonStyle.emerald3D,
              icon: PixelIcon(Icons.add, color: craft.ctaText),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TaskFormScreen(initialType: _type),
                  ),
                );
                if (mounted) provider.fetchTasks();
              },
            ),
          ),
          if (provider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                provider.errorMessage!,
                style: PixelFonts.body(color: palette.danger),
              ),
            ),
          const SizedBox(height: 6),
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: provider.fetchTasks,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        20 + MediaQuery.paddingOf(context).bottom,
                      ),
                      itemCount: tasks.isEmpty ? 1 : tasks.length,
                      itemBuilder: (context, i) {
                        if (tasks.isEmpty) {
                          return RpgCraftFrame(
                            style: RpgCraftStyle.woodInset,
                            padding: const EdgeInsets.all(18),
                            child: Text(
                              'No ${_type.name} quests yet.',
                              textAlign: TextAlign.center,
                              style: PixelFonts.body(
                                size: 17,
                                color: craft.insetText,
                              ),
                            ),
                          );
                        }
                        final task = tasks[i];
                        final done = task.status == TaskStatus.completed;
                        final titleColor = onBountyDarkInk
                            ? const Color(0xFF28180A)
                            : isSide
                                ? const Color(0xFFFFFAF0)
                                : palette.textBright;
                        final subColor = done
                            ? (onBountyDarkInk
                                ? const Color(0xFF206A42)
                                : palette.positive)
                            : onBountyDarkInk
                                ? const Color(0xFF5D4227)
                                : isSide
                                    ? const Color(0xFFEBDCC4)
                                    : palette.textMuted;
                        final editColor = onBountyDarkInk
                            ? const Color(0xFF7D4E0B)
                            : craft.goldGlow;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: RpgCraftFrame(
                            style: frameStyle,
                            withVines: _type == QuestType.daily,
                            padding: isMain
                                ? const EdgeInsets.fromLTRB(18, 16, 14, 16)
                                : isSide
                                    ? const EdgeInsets.fromLTRB(18, 14, 14, 14)
                                    : const EdgeInsets.fromLTRB(18, 14, 14, 14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(4),
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => task.hasProgressTracking
                                        ? QuestProgressScreen(task: task)
                                        : TaskFormScreen(existingTask: task),
                                  ),
                                );
                                if (mounted) provider.fetchTasks();
                              },
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          task.title,
                                          style: PixelFonts.body(
                                            size: 18,
                                            color: titleColor,
                                          ).copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          task.hasProgressTracking
                                              ? task.progressLabel
                                              : done
                                                  ? 'Completed'
                                                  : 'Pending',
                                          style: PixelFonts.body(
                                            size: 14.5,
                                            color: subColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  PixelIcon(
                                    Icons.edit_outlined,
                                    color: editColor,
                                    size: 22,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
