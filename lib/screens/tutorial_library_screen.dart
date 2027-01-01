import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/guide_content.dart';
import '../models/realm_theme.dart';
import '../models/tutorial_progress.dart';
import '../services/database_service.dart';
import '../services/tutorial_store.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pip_overlay.dart' show PipMood;
import '../widgets/pixel/craft/rpg_craft.dart';
import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import '../widgets/pixel/rpg_frame.dart';
import '../widgets/tutorial/pip_dialogue_bar.dart';

class TutorialLibraryScreen extends StatefulWidget {
  final Future<void> Function()? onReplay;
  const TutorialLibraryScreen({super.key, this.onReplay});
  @override
  State<TutorialLibraryScreen> createState() => _TutorialLibraryScreenState();
}

class _TutorialLibraryScreenState extends State<TutorialLibraryScreen> {
  late final TutorialStore _store =
      TutorialStore(context.read<DatabaseService>());
  late Future<TutorialProgress?> _progress = _store.load();

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final craft = context.craft;
    return Scaffold(
      backgroundColor: palette.bgCanvas,
      appBar: RpgAppBar.adaptive(context, title: const Text('TUTORIAL & GUIDE')),
      body: FutureBuilder<TutorialProgress?>(
        future: _progress,
        builder: (context, snapshot) {
          final readIds = snapshot.data?.lessons ?? const <String>{};
          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              PipDialogueBar(
                speaker: 'PIP · ACADEMY',
                badge: '${readIds.length}/${guideLessons.length} READ',
                title: 'Learn with Pip',
                body:
                    'Replay the 7-step interactive tour or pick a bite-sized field guide below. Guide examples never touch your quests, timer, or XP.',
                mood: PipMood.cheering,
                portraitSize: 64,
                actions: [
                  RpgCraftButton(
                    key: const ValueKey('replay-tutorial'),
                    label: 'Replay introductory tour',
                    style: RpgButtonStyle.emerald3D,
                    compact: true,
                    fontSize: 13.5,
                    onPressed: widget.onReplay == null
                        ? null
                        : () async {
                            Navigator.pop(context);
                            await widget.onReplay!();
                          },
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const RpgSectionHeader(title: 'FIELD GUIDE LESSONS'),
              const SizedBox(height: 14),
              for (final lesson in guideLessons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Builder(builder: (context) {
                    final isRead = readIds.contains(lesson.id);
                    return RpgCraftFrame(
                      style: RpgCraftStyle.indigoRope,
                      withVines: isRead,
                      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                      child: InkWell(
                        key: ValueKey('guide-lesson-${lesson.id}'),
                        borderRadius: BorderRadius.circular(4),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => GuideLessonScreen(lesson: lesson),
                            ),
                          );
                          if (mounted) {
                            setState(() => _progress = _store.load());
                          }
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: craft.cardIndigoDeep,
                                border: Border.all(
                                  color: isRead
                                      ? craft.emeraldLight
                                      : craft.goldDark,
                                  width: 1.4,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: RpgIcon(lesson.icon, size: 26),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lesson.title,
                                    style: PixelFonts.body(
                                      size: 17.5,
                                      color: palette.textBright,
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${lesson.pages.length} short steps${isRead ? ' · Read ✓' : ''}',
                                    style: PixelFonts.body(
                                      size: 14,
                                      color: isRead
                                          ? craft.emeraldLight
                                          : palette.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PixelIcon(
                              Icons.chevron_right,
                              size: 20,
                              color: craft.goldGlow,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
            ],
          );
        },
      ),
    );
  }
}

class GuideLessonScreen extends StatefulWidget {
  final GuideLesson lesson;
  const GuideLessonScreen({super.key, required this.lesson});
  @override
  State<GuideLessonScreen> createState() => _GuideLessonScreenState();
}

class _GuideLessonScreenState extends State<GuideLessonScreen> {
  int _page = 0;
  bool _saving = false;
  String? _error;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _move(int page) {
    setState(() {
      _page = page;
      _error = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await TutorialStore(context.read<DatabaseService>())
          .update(lesson: widget.lesson.id);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not save the read marker. Retry, or use Back to leave.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final page = widget.lesson.pages[_page];
    final last = _page == widget.lesson.pages.length - 1;

    return Scaffold(
      backgroundColor: palette.bgCanvas,
      appBar: RpgAppBar.adaptive(context, title: Text(widget.lesson.title)),
      body: ListView(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(
          16,
          18,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          PipDialogueBar(
            speaker: 'PIP · FIELD GUIDE',
            badge: '${_page + 1}/${widget.lesson.pages.length}',
            title: page.title,
            body: page.text,
            mood: last ? PipMood.cheering : PipMood.greeting,
            footerNote: 'Lesson ${_page + 1} of ${widget.lesson.pages.length}',
            errorText: _error,
            busy: _saving,
            portraitSize: 62,
            actions: [
              if (_page > 0)
                RpgCraftButton(
                  key: const ValueKey('lesson-back'),
                  label: 'Back',
                  style: RpgButtonStyle.carvedOak,
                  compact: true,
                  fontSize: 13.5,
                  onPressed: _saving ? null : () => _move(_page - 1),
                ),
              RpgCraftButton(
                key: const ValueKey('lesson-next'),
                label: last ? 'Finish lesson' : 'Next',
                style:
                    last ? RpgButtonStyle.emerald3D : RpgButtonStyle.goldActive,
                compact: true,
                fontSize: 13.5,
                onPressed: _saving
                    ? null
                    : last
                        ? _finish
                        : () => _move(_page + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
