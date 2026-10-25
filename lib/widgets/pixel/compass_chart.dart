import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/pixel_theme.dart';
import 'pixel_widgets.dart';
import 'rpg_border.dart';
import 'pixel_motion.dart';
import '../tutorial/pip_hint.dart';

class TrackerColors {
  static const blue = Color(0xff36b9ed);
  static const red = Color(0xffed6575);
  static const orange = Color(0xffff934f);
  static const yellow = Color(0xffffd45c);
}

class CompassSlice {
  final String label, detail;
  final String? ringLabel;
  final double value;
  final Color color;
  const CompassSlice(this.label, this.value, this.color, this.detail,
      {this.ringLabel});
}

/// Pixel vessels decorate the values; category colors never imply success.
class CompassChart extends StatefulWidget {
  final String title, totalLabel, totalValue, emptyLabel, explanation;
  final String centerLabel;
  final List<CompassSlice> slices;
  const CompassChart(
      {super.key,
      required this.title,
      required this.totalLabel,
      required this.totalValue,
      required this.emptyLabel,
      required this.explanation,
      required this.slices,
      this.centerLabel = 'COMPLETED'});
  @override
  State<CompassChart> createState() => _CompassChartState();
}

class _CompassChartState extends State<CompassChart> {
  int? _selected;
  @override
  void didUpdateWidget(covariant CompassChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.totalValue != widget.totalValue ||
        oldWidget.slices.map((s) => s.value).join(',') !=
            widget.slices.map((s) => s.value).join(',')) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final total =
        widget.slices.fold<double>(0, (n, s) => n + math.max(0, s.value));
    return PixelCard(
        goldBorder: true,
        padding: const EdgeInsets.all(16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
              child: DecoratedBox(
                  decoration: const ShapeDecoration(
                      shape: RpgBorder(
                          side:
                              BorderSide(color: Color(0xff886838), width: 1))),
                  child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 10),
                      child: Text(
                          widget.centerLabel == 'RECORDED'
                              ? 'TIME MEDALLION'
                              : 'QUEST MEDALLION',
                          style: const TextStyle(
                              fontFamily: 'Monocraft',
                              fontSize: 11,
                              color: Color(0xffd8b677),
                              letterSpacing: 1.5))))),
          const SizedBox(height: 12),
          Text(widget.title,
              textAlign: TextAlign.center,
              style: PixelFonts.title(size: 20, color: const Color(0xfff2ce82))
                  .copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Divider(color: Color(0xff886838), height: 2, thickness: 1),
          const SizedBox(height: 12),
          Semantics(
              label: total == 0
                  ? widget.emptyLabel
                  : '${widget.totalLabel}: ${widget.totalValue}. ${widget.explanation}',
              child: const SizedBox.shrink()),
          Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 250),
                  child: AspectRatio(
                      aspectRatio: 1,
                      child: LayoutBuilder(
                          builder: (context, c) => GestureDetector(
                              onTapUp: (tap) {
                                final d = tap.localPosition -
                                    Offset(c.maxWidth / 2, c.maxWidth / 2);
                                if (total == 0 ||
                                    d.distance < c.maxWidth * .255 ||
                                    d.distance > c.maxWidth * .445) {
                                  return;
                                }
                                final a = (math.atan2(d.dy, d.dx) +
                                        math.pi / 2 +
                                        2 * math.pi) %
                                    (2 * math.pi);
                                var end = 0.0;
                                for (var i = 0; i < widget.slices.length; i++) {
                                  end += math.max(0, widget.slices[i].value) /
                                      total *
                                      2 *
                                      math.pi;
                                  if (a < end) {
                                    setState(() => _selected = i);
                                    break;
                                  }
                                }
                              },
                              child: PixelValues(
                                  values: widget.slices
                                      .map((s) => s.value)
                                      .toList(),
                                  builder: (context, values, phase) =>
                                      CustomPaint(
                                          painter: _CompassPainter(
                                              widget.slices, _selected, phase),
                                          child: Center(
                                              child: ExcludeSemantics(
                                                  child: SizedBox(
                                                      width: c.maxWidth * .40,
                                                      child: Column(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Text(
                                                                total == 0
                                                                    ? '—'
                                                                    : _selected ==
                                                                            null
                                                                        ? widget
                                                                            .totalValue
                                                                        : widget.slices[_selected!].ringLabel ??
                                                                            '${widget.slices[_selected!].value.round()}',
                                                                textAlign:
                                                                    TextAlign
                                                                        .center,
                                                                maxLines: 2,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                style: PixelFonts.stat(
                                                                    size: math
                                                                        .min(
                                                                            30,
                                                                            c.maxWidth *
                                                                                .43 /
                                                                                (math.max(1, widget.totalValue.length) * .7 * MediaQuery.textScalerOf(context).scale(1)))
                                                                        .clamp(14, 30)
                                                                        .toDouble(),
                                                                    color: PixelColors.gold)),
                                                            const SizedBox(
                                                                height: 6),
                                                            FittedBox(
                                                                fit: BoxFit
                                                                    .scaleDown,
                                                                child: Text(
                                                                    _selected == null
                                                                        ? widget
                                                                            .centerLabel
                                                                        : widget
                                                                            .slices[
                                                                                _selected!]
                                                                            .label,
                                                                    textAlign:
                                                                        TextAlign
                                                                            .center,
                                                                    style: const TextStyle(
                                                                        fontFamily:
                                                                            'Monocraft',
                                                                        fontSize:
                                                                            10,
                                                                        color: Color(
                                                                            0xffe7c47e),
                                                                        letterSpacing:
                                                                            1.1)))
                                                          ]))))))))))),
          const SizedBox(height: 12),
          if (_selected != null)
            Semantics(
                liveRegion: true,
                child: Text(
                    'Selected ${widget.slices[_selected!].label}: ${widget.slices[_selected!].detail}')),
          for (var i = 0; i < widget.slices.length; i++) ...[
            Semantics(
                selected: i == _selected,
                button: true,
                label: '${widget.slices[i].label}, ${widget.slices[i].detail}',
                child: Center(
                    child: SizedBox(
                        width: 200,
                        child: InkWell(
                            onTap: () => setState(() => _selected = i),
                            child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(minHeight: 48),
                                child: ColoredBox(
                                    color: i == _selected
                                        ? widget.slices[i].color
                                            .withValues(alpha: .12)
                                        : Colors.transparent,
                                    child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 8),
                                        child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.start,
                                            children: [
                                              Container(
                                                  width: 12,
                                                  height: 12,
                                                  color:
                                                      widget.slices[i].color),
                                              const SizedBox(width: 12),
                                              Flexible(
                                                  child: Text(
                                                      '${widget.slices[i].label}  ${widget.slices[i].ringLabel ?? widget.slices[i].value.round()}',
                                                      style: PixelFonts.body(
                                                          size: 16)))
                                            ])))))))),
          ],
          if (total == 0)
            Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(children: [
                  Text(widget.emptyLabel, textAlign: TextAlign.center),
                  PipHint(
                      message: widget.centerLabel == 'RECORDED'
                          ? 'Pip: Start a timer session to build your effort record.'
                          : 'Pip: Complete a quest to begin your progress record.')
                ])),
          if (_selected != null)
            Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(widget.explanation,
                    style: PixelFonts.body(color: PixelColors.textMuted))),
        ]));
  }
}

class _CompassPainter extends CustomPainter {
  final List<CompassSlice> slices;
  final int? selected;
  final double reveal;
  _CompassPainter(this.slices, this.selected, this.reveal);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero), r = size.shortestSide / 2;
    final total = slices.fold<double>(0, (n, s) => n + math.max(0, s.value));
    final step = size.shortestSide / 70;
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0.0; y < size.height; y += step) {
      for (var x = 0.0; x < size.width; x += step) {
        final d = Offset(x + step / 2, y + step / 2) - center,
            distance = d.distance / r;
        Color? color;
        // Circular silhouette on a discrete grid matches the reference coin.
        // Thin layered rims stay separate from the data ring and center well.
        if (distance < .99) color = const Color(0xff47331f);
        if (distance < .97) color = const Color(0xffa67a40);
        if (distance < .945) color = const Color(0xfff1d08d);
        if (distance < .92) color = const Color(0xff9e713b);
        if (distance < .90) color = const Color(0xff100e19);
        if (distance < .50) color = const Color(0xff76582f);
        if (distance < .478) color = const Color(0xffc69b55);
        if (distance < .455) color = const Color(0xff12121e);
        if (distance > .51 && distance < .885) {
          color = const Color(0xff2c2a40);
          if (total > 0) {
            final angle = (math.atan2(d.dy, d.dx) + math.pi / 2 + math.pi * 2) %
                (math.pi * 2);
            var start = 0.0;
            for (var i = 0; i < slices.length; i++) {
              final end =
                  start + math.max(0, slices[i].value) / total * math.pi * 2;
              if (angle >= start &&
                  angle < end &&
                  angle < math.pi * 2 * reveal) {
                if (angle - start > .024 && end - angle > .024 ||
                    slices[i].value == total) {
                  color = selected == i && distance > .86
                      ? Colors.white
                      : slices[i].color;
                }
                break;
              }
              start = end;
            }
          }
        }
        if (color != null) {
          canvas.drawRect(
              Rect.fromLTWH(x, y, step + .2, step + .2), paint..color = color);
        }
      }
    }
    // Keep values on their colored segments. Tiny segments use the accessible
    // detail list instead of overlapping neighboring numbers.
    var start = -math.pi / 2;
    for (final slice in slices) {
      final sweep =
          total == 0 ? 0.0 : math.max(0, slice.value) / total * math.pi * 2;
      final text = slice.ringLabel ?? '${slice.value.round()}';
      final label = TextPainter(
          text: TextSpan(
              text: text,
              style: const TextStyle(
                  fontFamily: 'Monocraft',
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xff101020))),
          textDirection: TextDirection.ltr)
        ..layout();
      if (start + math.pi / 2 + sweep <= math.pi * 2 * reveal &&
          sweep >= .45 &&
          label.width + 8 < r * .69 * sweep &&
          label.height < r * .27) {
        final angle = start + sweep / 2;
        final at = center + Offset(math.cos(angle), math.sin(angle)) * r * .69;
        label.paint(canvas, at - Offset(label.width / 2, label.height / 2));
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) {
    if (reveal != oldDelegate.reveal ||
        selected != oldDelegate.selected ||
        slices.length != oldDelegate.slices.length) {
      return true;
    }
    for (var i = 0; i < slices.length; i++) {
      if (slices[i].value != oldDelegate.slices[i].value ||
          slices[i].color != oldDelegate.slices[i].color ||
          slices[i].ringLabel != oldDelegate.slices[i].ringLabel) {
        return true;
      }
    }
    return false;
  }
}
