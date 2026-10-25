import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/guide_content.dart';
import '../models/tutorial_progress.dart';
import '../services/database_service.dart';
import '../services/tutorial_store.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import '../widgets/pixel/rpg_frame.dart';
import '../widgets/tutorial/guide_companion.dart';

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
  Widget build(BuildContext context) => Scaffold(
        appBar:
            RpgAppBar.adaptive(context, title: const Text('TUTORIAL & GUIDE')),
        body: FutureBuilder<TutorialProgress?>(
            future: _progress,
            builder: (context, snapshot) =>
                ListView(padding: const EdgeInsets.all(18), children: [
                  PixelCard(
                      goldBorder: true,
                      child: Column(children: [
                        const GuideCompanion(size: 72),
                        const SizedBox(height: 12),
                        Text('LEARN WITH PIP',
                            style: PixelFonts.title(color: PixelColors.gold),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 14),
                        Text(
                            'Replay the short tour or choose a lesson. Guide examples do not create quests, record time or award XP.',
                            style: PixelFonts.body().copyWith(height: 1.5)),
                        const SizedBox(height: 16),
                        TextButton(
                            key: const ValueKey('replay-tutorial'),
                            onPressed: widget.onReplay == null
                                ? null
                                : () async {
                                    Navigator.pop(context);
                                    await widget.onReplay!();
                                  },
                            child: const Text('Replay introductory tour')),
                      ])),
                  const SizedBox(height: 24),
                  Text('SHORT LESSONS',
                      style: PixelFonts.title(color: PixelColors.gold)),
                  const SizedBox(height: 16),
                  for (final lesson in guideLessons)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: PixelCard(
                            child: ListTile(
                          key: ValueKey('guide-lesson-${lesson.id}'),
                          leading: RpgIcon(lesson.icon, size: 30),
                          title: Text(lesson.title),
                          subtitle: Text(
                              '${lesson.pages.length} short steps${snapshot.data?.lessons.contains(lesson.id) == true ? ' · Read' : ''}'),
                          onTap: () async {
                            await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        GuideLessonScreen(lesson: lesson)));
                            if (mounted) {
                              setState(() => _progress = _store.load());
                            }
                          },
                        ))),
                ])),
      );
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
    final page = widget.lesson.pages[_page];
    final last = _page == widget.lesson.pages.length - 1;
    return Scaffold(
        appBar: RpgAppBar.adaptive(context, title: Text(widget.lesson.title)),
        body: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(18),
            children: [
              PixelCard(
                  goldBorder: true,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: GuideCompanion(size: 72)),
                        const SizedBox(height: 16),
                        Semantics(
                            liveRegion: true,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(page.title,
                                      style: PixelFonts.title(
                                          color: PixelColors.gold)),
                                  const SizedBox(height: 20),
                                  Text(page.text,
                                      style: PixelFonts.body(size: 18)
                                          .copyWith(height: 1.6)),
                                ])),
                        const SizedBox(height: 24),
                        Text(
                            'Lesson ${_page + 1} of ${widget.lesson.pages.length}',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        if (_error != null)
                          Text(_error!,
                              style: PixelFonts.body(color: PixelColors.fire)),
                        Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              if (_page > 0)
                                TextButton(
                                    key: const ValueKey('lesson-back'),
                                    onPressed:
                                        _saving ? null : () => _move(_page - 1),
                                    child: const Text('Back')),
                              TextButton(
                                  key: const ValueKey('lesson-next'),
                                  onPressed: _saving
                                      ? null
                                      : last
                                          ? _finish
                                          : () => _move(_page + 1),
                                  child: Text(last ? 'Finish lesson' : 'Next')),
                            ]),
                      ])),
            ]));
  }
}
