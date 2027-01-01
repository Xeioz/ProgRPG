import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/guide_content.dart';
import '../../models/realm_theme.dart';
import '../../providers/timer_provider.dart';
import '../../services/database_service.dart';
import '../../services/tutorial_store.dart';
import '../../theme/pixel_theme.dart';
import '../pip_overlay.dart' show PipMood;
import '../pixel/craft/rpg_craft.dart';
import 'pip_dialogue_bar.dart';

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
  Widget build(BuildContext context) {
    final craft = context.craft;
    return PopScope(
      canPop: !isOpen,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && isOpen) skip();
      },
      child: Stack(key: _surface, children: [
        ExcludeSemantics(
            excluding: isOpen,
            child: ExcludeFocus(
                excluding: isOpen,
                child: AbsorbPointer(absorbing: isOpen, child: widget.child))),
        if (isOpen) ...[
          const Positioned.fill(
              child: ModalBarrier(
                  dismissible: false, color: Colors.transparent)),
          Positioned.fill(
              child: IgnorePointer(
                  child: CustomPaint(
                      painter: _Spotlight(
            _prompt ? null : _target,
            craft.goldBright,
          )))),
          Positioned.fill(
              child: SafeArea(child: LayoutBuilder(builder: (context, constraints) {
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
                    maxHeight: constraints.maxHeight * (_prompt ? .9 : .78),
                  ),
                  child: SingleChildScrollView(child: _dialogue(context)),
                ),
              ),
            );
          }))),
        ],
      ]),
    );
  }

  Widget _dialogue(BuildContext context) {
    final craft = context.craft;
    final palette = context.realm;
    final step = introductoryTour[_index];
    final last = _index == introductoryTour.length - 1;

    Widget? exampleCallout;
    if (!_prompt && step.example != null) {
      exampleCallout = RpgCraftFrame(
        style: RpgCraftStyle.woodInset,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'EXAMPLE · NOT RECORDED',
              style: PixelFonts.label(
                size: 11,
                color: palette.secondary,
              ).copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              step.example!,
              style: PixelFonts.body(
                size: 14,
                color: craft.insetText,
              ),
            ),
          ],
        ),
      );
    }

    final actions = <Widget>[
      if (_prompt) ...[
        RpgCraftButton(
          key: const ValueKey('guide-start'),
          label: _index == 0 ? 'Start tour' : 'Resume tour',
          style: RpgButtonStyle.emerald3D,
          compact: true,
          fontSize: 13.5,
          onPressed: _busy ? null : _start,
        ),
        RpgCraftButton(
          key: const ValueKey('guide-skip'),
          label: 'Skip for now',
          style: RpgButtonStyle.carvedOak,
          compact: true,
          fontSize: 13,
          onPressed: _busy ? null : skip,
        ),
      ] else ...[
        if (_index > 0)
          RpgCraftButton(
            key: const ValueKey('guide-back'),
            label: 'Back',
            style: RpgButtonStyle.carvedOak,
            compact: true,
            fontSize: 13,
            onPressed: _busy ? null : () => _move(_index - 1),
          ),
        RpgCraftButton(
          key: const ValueKey('guide-next'),
          label: last ? 'Finish tour' : 'Next',
          style: last ? RpgButtonStyle.emerald3D : RpgButtonStyle.goldActive,
          compact: true,
          fontSize: 13.5,
          onPressed: _busy
              ? null
              : last
                  ? () => _close('completed')
                  : () => _move(_index + 1),
        ),
        RpgCraftButton(
          key: const ValueKey('guide-skip'),
          label: 'Skip tour',
          style: RpgButtonStyle.indigoChip,
          compact: true,
          fontSize: 12.5,
          onPressed: _busy ? null : skip,
        ),
        if (last)
          RpgCraftButton(
            key: const ValueKey('guide-create'),
            label: 'Create first quest',
            style: RpgButtonStyle.goldActive,
            compact: true,
            fontSize: 13,
            onPressed: _busy
                ? null
                : () => _close('completed', create: true),
          ),
      ],
    ];

    return PipDialogueBar(
      speaker: 'PIP · QUEST GUIDE',
      badge: _prompt ? 'WELCOME' : '${_index + 1}/${introductoryTour.length}',
      title: _prompt ? 'Welcome, adventurer!' : step.title,
      titleKey: const ValueKey('guide-title'),
      body: _prompt
          ? 'I’m Pip! Take a quick 7-step tour of ProgRPG, then forge your first quest. Tour examples never change your real progress, and you can replay anytime in Menu → Tutorial & Guide.'
          : step.text,
      mood: _prompt || last ? PipMood.cheering : PipMood.greeting,
      callout: exampleCallout,
      footerNote: _prompt
          ? null
          : 'Step ${_index + 1} of ${introductoryTour.length}',
      errorText: _error,
      busy: _busy,
      closeKey: const ValueKey('guide-close'),
      onClose: _busy
          ? null
          : _error != null
              ? suspend
              : skip,
      actions: actions,
    );
  }
}

class _Spotlight extends CustomPainter {
  final Rect? target;
  final Color borderColor;
  _Spotlight(this.target, this.borderColor);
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
            ..color = borderColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_Spotlight old) =>
      old.target != target || old.borderColor != borderColor;
}
