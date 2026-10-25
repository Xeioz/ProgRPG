import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/guide_content.dart';
import '../../services/database_service.dart';
import '../../services/tutorial_store.dart';
import '../../providers/timer_provider.dart';
import '../../theme/pixel_theme.dart';
import '../pixel/pixel_widgets.dart';
import '../pixel/pixel_icon.dart';
import 'guide_companion.dart';

class GuidedTourHost extends StatefulWidget {
  final Widget child;
  final Map<String, GlobalKey> targets;
  final Future<void> Function(int) onPage;
  final int Function() currentPage;
  final Future<void> Function() onCreate;
  const GuidedTourHost(
      {super.key,
      required this.child,
      required this.targets,
      required this.onPage,
      required this.currentPage,
      required this.onCreate});
  @override
  State<GuidedTourHost> createState() => GuidedTourHostState();
}

class GuidedTourHostState extends State<GuidedTourHost> {
  bool _prompt = false, _tour = false, _busy = false, _replay = false;
  int _index = 0, _returnPage = 0, _epoch = 0;
  String? _error;
  Rect? _target;
  bool get isOpen => _prompt || _tour;
  late final TutorialStore _store =
      TutorialStore(context.read<DatabaseService>());
  final _surface = GlobalKey();

  Future<bool> _available() async {
    final timer = context.read<TimerProvider>();
    await timer.ready;
    if (!mounted) return false;
    if (timer.session?.isActive == true) return false;
    return ModalRoute.of(context)?.isCurrent == true;
  }

  Future<void> offerIfEligible() async {
    final epoch = _epoch;
    if (isOpen || !await _available()) return;
    try {
      final saved = await _store.load();
      if (!mounted || saved?.shouldOffer != true || !await _available()) return;
      if (!mounted || epoch != _epoch) return;
      final found = introductoryTour.indexWhere((s) => s.id == saved!.step);
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _index = found < 0 ? 0 : found;
        _returnPage = widget.currentPage();
        _prompt = true;
        _replay = false;
      });
    } catch (_) {/* Onboarding must never prevent access to saved progress. */}
  }

  Future<void> replay() async {
    final epoch = _epoch;
    if (isOpen || _busy) return;
    if (!await _available()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'End your current timer before starting the tour. You can still read the guide lessons.'),
            showCloseIcon: true));
      }
      return;
    }
    if (!mounted || epoch != _epoch) return;
    _returnPage = widget.currentPage();
    _replay = true;
    _index = 0;
    await _start();
  }

  Future<void> _start() async {
    if (_busy) return;
    final epoch = _epoch;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _store.update(status: 'active', step: introductoryTour[_index].id);
      if (!mounted || epoch != _epoch) return;
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _prompt = false;
        _tour = true;
      });
      await widget.onPage(introductoryTour[_index].page);
      _locate();
    } catch (_) {
      if (mounted && epoch == _epoch) {
        setState(() {
          _prompt = true;
          _error =
              'Could not save tour progress. Try again, or close the guide.';
        });
      }
    } finally {
      if (mounted && epoch == _epoch) setState(() => _busy = false);
    }
  }

  Future<void> _move(int next) async {
    if (_busy || next < 0 || next >= introductoryTour.length) return;
    final epoch = _epoch;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _store.update(status: 'active', step: introductoryTour[next].id);
      if (!mounted || epoch != _epoch) return;
      await widget.onPage(introductoryTour[next].page);
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _index = next;
        _target = null;
      });
      _locate();
    } catch (_) {
      if (mounted && epoch == _epoch) {
        setState(() => _error = 'Could not save this step. Please retry.');
      }
    } finally {
      if (mounted && epoch == _epoch) setState(() => _busy = false);
    }
  }

  Future<void> skip() => _close('skipped');
  Future<void> _close(String status, {bool create = false}) async {
    if (_busy) return;
    final epoch = _epoch;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _store.update(status: status, step: introductoryTour[_index].id);
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _prompt = false;
        _tour = false;
        _target = null;
      });
      await widget.onPage(create || !_replay ? 0 : _returnPage);
      if (mounted && epoch == _epoch && create) await widget.onCreate();
    } catch (_) {
      if (mounted && epoch == _epoch) {
        setState(() => _error =
            'Could not save tutorial progress. Close the guide to continue using the app.');
      }
    } finally {
      if (mounted && epoch == _epoch) setState(() => _busy = false);
    }
  }

  /// Notification navigation interrupts the overlay without losing its saved step.
  void suspend() {
    _epoch++;
    if (!mounted) return;
    setState(() {
      _busy = false;
      _prompt = false;
      _tour = false;
      _target = null;
    });
  }

  void _locate() {
    final index = _index;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !_tour || index != _index) return;
      final anchor =
          widget.targets[introductoryTour[_index].target]?.currentContext;
      if (anchor == null) return;
      await Scrollable.ensureVisible(anchor, alignment: .25);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_tour || index != _index || !anchor.mounted) return;
        final box = anchor.findRenderObject();
        final surface = _surface.currentContext?.findRenderObject();
        if (box is! RenderBox ||
            surface is! RenderBox ||
            !box.attached ||
            !box.hasSize ||
            !surface.hasSize) {
          return;
        }
        final rect =
            (surface.globalToLocal(box.localToGlobal(Offset.zero)) & box.size)
                .inflate(6)
                .intersect((Offset.zero & surface.size).deflate(6));
        if (_target != rect) setState(() => _target = rect);
      });
      if (mounted) setState(() {});
    });
  }

  Size? _size;
  double? _scale;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context),
        scale = MediaQuery.textScalerOf(context).scale(1);
    if (_size != size || _scale != scale) {
      _size = size;
      _scale = scale;
      if (_tour) _locate();
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !isOpen,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && isOpen) skip();
        },
        child: Stack(key: _surface, children: [
          ExcludeSemantics(
              excluding: isOpen,
              child: ExcludeFocus(
                  excluding: isOpen,
                  child:
                      AbsorbPointer(absorbing: isOpen, child: widget.child))),
          if (isOpen) ...[
            const Positioned.fill(
                child: ModalBarrier(
                    dismissible: false, color: Colors.transparent)),
            Positioned.fill(
                child: IgnorePointer(
                    child: CustomPaint(
                        painter: _Spotlight(_prompt ? null : _target)))),
            Positioned.fill(child:
                SafeArea(child: LayoutBuilder(builder: (context, constraints) {
              final top = _tour &&
                  _target != null &&
                  _target!.center.dy > MediaQuery.sizeOf(context).height * .55;
              return Align(
                alignment: _prompt
                    ? Alignment.center
                    : top
                        ? Alignment.topCenter
                        : Alignment.bottomCenter,
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: 520,
                          maxHeight:
                              constraints.maxHeight * (_prompt ? .9 : .74)),
                      child: PixelCard(
                          goldBorder: true,
                          padding: const EdgeInsets.all(18),
                          child: SingleChildScrollView(child: _dialogue())),
                    )),
              );
            }))),
          ],
        ]),
      );

  Widget _dialogue() {
    final step = introductoryTour[_index];
    final last = _index == introductoryTour.length - 1;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const GuideCompanion(size: 52),
            const SizedBox(width: 12),
            Expanded(
                child: Text('PIP · QUEST GUIDE',
                    style: PixelFonts.label(color: PixelColors.gold))),
            IconButton(
                key: const ValueKey('guide-close'),
                tooltip: 'Close guide',
                onPressed: _busy
                    ? null
                    : _error != null
                        ? suspend
                        : skip,
                icon: const PixelIcon(Icons.close)),
          ]),
          const SizedBox(height: 12),
          Semantics(
              liveRegion: true,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(_prompt ? 'Welcome, adventurer!' : step.title,
                        key: const ValueKey('guide-title'),
                        style: PixelFonts.title(color: PixelColors.gold)),
                    const SizedBox(height: 12),
                    Text(
                        _prompt
                            ? 'I’m Pip. Take a short tour of ProgRPG, then create your first quest. Examples never change your progress. You can skip and replay from Menu → Tutorial & Guide.'
                            : step.text,
                        style: PixelFonts.body().copyWith(height: 1.5)),
                  ])),
          if (!_prompt && step.example != null) ...[
            const SizedBox(height: 14),
            Container(
                padding: const EdgeInsets.all(12),
                color: PixelColors.bgCanvas,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('EXAMPLE · NOT RECORDED',
                          style: PixelFonts.label(
                              color: PixelColors.xpBlueBright)),
                      const SizedBox(height: 10),
                      Text(step.example!),
                    ])),
          ],
          const SizedBox(height: 16),
          if (!_prompt) ...[
            Text('Step ${_index + 1} of ${introductoryTour.length}',
                textAlign: TextAlign.center),
            const SizedBox(height: 12)
          ],
          if (_error != null) ...[
            Text(_error!, style: PixelFonts.body(color: PixelColors.fire)),
            const SizedBox(height: 12)
          ],
          if (_busy) const LinearProgressIndicator(),
          Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                if (_prompt) ...[
                  TextButton(
                      key: const ValueKey('guide-start'),
                      onPressed: _busy ? null : _start,
                      child: Text(_index == 0 ? 'Start tour' : 'Resume tour')),
                  TextButton(
                      key: const ValueKey('guide-skip'),
                      onPressed: _busy ? null : skip,
                      child: const Text('Skip for now')),
                ] else ...[
                  if (_index > 0)
                    TextButton(
                        key: const ValueKey('guide-back'),
                        onPressed: _busy ? null : () => _move(_index - 1),
                        child: const Text('Back')),
                  TextButton(
                      key: const ValueKey('guide-next'),
                      onPressed: _busy
                          ? null
                          : last
                              ? () => _close('completed')
                              : () => _move(_index + 1),
                      child: Text(last ? 'Finish tour' : 'Next')),
                  TextButton(
                      key: const ValueKey('guide-skip'),
                      onPressed: _busy ? null : skip,
                      child: const Text('Skip tour')),
                  if (last)
                    TextButton(
                        key: const ValueKey('guide-create'),
                        onPressed: _busy
                            ? null
                            : () => _close('completed', create: true),
                        child: const Text('Create first quest')),
                ],
              ]),
        ]);
  }
}

class _Spotlight extends CustomPainter {
  final Rect? target;
  _Spotlight(this.target);
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (target != null && !target!.isEmpty) {
      path.addRRect(RRect.fromRectAndRadius(target!, const Radius.circular(4)));
    }
    canvas.drawPath(path, Paint()..color = Colors.black.withValues(alpha: .76));
    if (target != null && !target!.isEmpty) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(target!, const Radius.circular(4)),
          Paint()
            ..color = PixelColors.gold
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_Spotlight old) => old.target != target;
}
