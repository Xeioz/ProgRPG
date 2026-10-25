import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Finite visual interpolation. Semantics and persisted values stay with the
/// caller. Hidden/reduced-motion widgets finish immediately and never replay
/// just because their page becomes visible again.
class PixelValues extends StatefulWidget {
  final List<double> values;
  final Object? revision;
  final bool entrance;
  final Duration duration;
  final Widget Function(BuildContext, List<double>, double) builder;
  const PixelValues(
      {super.key,
      required this.values,
      required this.builder,
      this.revision,
      this.entrance = true,
      this.duration = const Duration(milliseconds: 550)});
  @override
  State<PixelValues> createState() => _PixelValuesState();
}

class _PixelValuesState extends State<PixelValues>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion =
      AnimationController(vsync: this, duration: widget.duration);
  late List<double> _from = widget.entrance
      ? List.filled(widget.values.length, 0)
      : List.of(widget.values);
  late List<double> _to = List.of(widget.values);
  bool _started = false, _enabled = false;
  List<double> get _current => List.generate(
      _to.length,
      (i) =>
          (_from.length > i ? _from[i] : 0) +
          (_to[i] - (_from.length > i ? _from[i] : 0)) *
              Curves.easeOutCubic.transform(_motion.value));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled = !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (!_enabled) {
      _motion.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      if (widget.entrance) {
        _motion.forward();
      } else {
        _motion.value = 1;
      }
    }
  }

  @override
  void didUpdateWidget(covariant PixelValues old) {
    super.didUpdateWidget(old);
    _motion.duration = widget.duration;
    if (!listEquals(old.values, widget.values) ||
        old.revision != widget.revision) {
      _from = old.revision != widget.revision
          ? List.filled(widget.values.length, 0)
          : _current;
      _to = List.of(widget.values);
      if (_enabled) {
        _motion.forward(from: 0);
      } else {
        _motion.value = 1;
      }
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _motion,
      builder: (context, _) => widget.builder(
          context, _current, Curves.easeOutCubic.transform(_motion.value)));
}

/// One brief confirmation flash on an actual selection/state change.
class PixelHighlight extends StatelessWidget {
  final Object? revision;
  final Widget child;
  final Color color;
  const PixelHighlight(
      {super.key,
      required this.revision,
      required this.child,
      this.color = const Color(0xffffd45c)});
  @override
  Widget build(BuildContext context) => PixelValues(
      values: const [1],
      revision: revision,
      entrance: false,
      builder: (context, _, phase) => DecoratedBox(
          decoration: BoxDecoration(
              border: Border.all(
                  color: color.withValues(alpha: (1 - phase) * .8), width: 2)),
          child: child));
}

class PixelCount extends StatelessWidget {
  final int value;
  final String suffix;
  final TextStyle? style;
  const PixelCount(
      {super.key, required this.value, this.suffix = '', this.style});
  @override
  Widget build(BuildContext context) => Semantics(
      label: '$value$suffix',
      child: ExcludeSemantics(
          child: PixelValues(
              values: [value.toDouble()],
              builder: (context, values, _) =>
                  Text('${values.first.round()}$suffix', style: style))));
}
