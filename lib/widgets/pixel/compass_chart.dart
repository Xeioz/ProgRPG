import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/pixel_theme.dart';
import 'pixel_widgets.dart';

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
  final List<CompassSlice> slices;
  const CompassChart(
      {super.key,
      required this.title,
      required this.totalLabel,
      required this.totalValue,
      required this.emptyLabel,
      required this.explanation,
      required this.slices});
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
          Text(widget.title, style: PixelFonts.title(color: PixelColors.gold)),
          const SizedBox(height: 12),
          Semantics(
              label: total == 0
                  ? widget.emptyLabel
                  : '${widget.totalLabel}: ${widget.totalValue}',
              excludeSemantics: true,
              child: Text(total == 0 ? widget.emptyLabel : widget.totalLabel)),
          const SizedBox(height: 16),
          Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: AspectRatio(
                      aspectRatio: 1,
                      child: LayoutBuilder(
                          builder: (context, c) => GestureDetector(
                              onTapUp: (tap) {
                                final d = tap.localPosition -
                                    Offset(c.maxWidth / 2, c.maxWidth / 2);
                                if (total == 0 ||
                                    d.distance < c.maxWidth * .25 ||
                                    d.distance > c.maxWidth * .47) {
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
                              child: CustomPaint(
                                  painter:
                                      _CompassPainter(widget.slices, _selected),
                                  child: Center(
                                      child: ExcludeSemantics(
                                          child: SizedBox(
                                              width: c.maxWidth * .43,
                                              child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                        total == 0
                                                            ? '—'
                                                            : widget.totalValue,
                                                        textAlign:
                                                            TextAlign.center,
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: PixelFonts.stat(
                                                            size: math
                                                                .min(
                                                                    30,
                                                                    c.maxWidth *
                                                                        .43 /
                                                                        (math.max(1, widget.totalValue.length) *
                                                                            .7 *
                                                                            MediaQuery.textScalerOf(context).scale(
                                                                                1)))
                                                                .clamp(14, 30)
                                                                .toDouble(),
                                                            color: PixelColors
                                                                .gold)),
                                                    const SizedBox(height: 6),
                                                    Text('TOTAL',
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: PixelFonts.body(
                                                            size: 11,
                                                            color: PixelColors
                                                                .textMuted))
                                                  ])))))))))),
          const SizedBox(height: 12),
          if (_selected != null)
            Semantics(
                liveRegion: true,
                child: Text(
                    'Selected ${widget.slices[_selected!].label}: ${widget.slices[_selected!].detail}')),
          for (var i = 0; i < widget.slices.length; i++) ...[
            const SizedBox(height: 8),
            Semantics(
                selected: i == _selected,
                button: true,
                label: '${widget.slices[i].label}, ${widget.slices[i].detail}',
                child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.all(12),
                        side: BorderSide(
                            color: i == _selected
                                ? Colors.white
                                : widget.slices[i].color,
                            width: i == _selected ? 3 : 1)),
                    onPressed: () => setState(() => _selected = i),
                    child: Row(children: [
                      Container(
                          width: 12, height: 12, color: widget.slices[i].color),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(
                              '${widget.slices[i].label}: ${widget.slices[i].detail}',
                              style: PixelFonts.body(size: 16)))
                    ]))),
          ],
          const SizedBox(height: 12),
          Text(widget.explanation,
              style: PixelFonts.body(size: 14, color: PixelColors.textMuted)),
          const SizedBox(height: 8),
          const Text(
              'Tap a segment or category for details. Small segments keep their values in the list below.'),
        ]));
  }
}

class _CompassPainter extends CustomPainter {
  final List<CompassSlice> slices;
  final int? selected;
  _CompassPainter(this.slices, this.selected);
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
        if (distance > .87 && distance < .96) color = const Color(0xffc99d63);
        if (distance > .90 && distance < .93) color = const Color(0xfff0d59d);
        if (distance > .55 && distance < .84) {
          color = const Color(0xff2c2a40);
          if (total > 0) {
            final angle = (math.atan2(d.dy, d.dx) + math.pi / 2 + math.pi * 2) %
                (math.pi * 2);
            var start = 0.0;
            for (var i = 0; i < slices.length; i++) {
              final end =
                  start + math.max(0, slices[i].value) / total * math.pi * 2;
              if (angle >= start && angle < end) {
                if (angle - start > .024 && end - angle > .024 ||
                    slices[i].value == total) {
                  color = selected == i && distance > .79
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
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2 - math.pi / 2;
      final p = center + Offset(math.cos(a), math.sin(a)) * r * .98;
      canvas.drawRect(
          Rect.fromCenter(center: p, width: step * 2, height: step * 2),
          paint..color = Colors.white);
    }
    if (selected != null && total > 0 && slices[selected!].value > 0) {
      final before = slices
          .take(selected!)
          .fold<double>(0, (n, s) => n + math.max(0, s.value));
      final a = (before + slices[selected!].value / 2) / total * math.pi * 2 -
          math.pi / 2;
      final dir = Offset(math.cos(a), math.sin(a)),
          side = Offset(-dir.dy, dir.dx);
      final base = center + dir * r * .47, tip = center + dir * r * .79;
      canvas.drawPath(
          Path()
            ..moveTo(tip.dx, tip.dy)
            ..lineTo((base + side * step * 2).dx, (base + side * step * 2).dy)
            ..lineTo((base - side * step * 2).dx, (base - side * step * 2).dy)
            ..close(),
          paint..color = Colors.white);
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
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xff101020))),
          textDirection: TextDirection.ltr)
        ..layout();
      if (sweep >= .45 &&
          label.width + 8 < r * .69 * sweep &&
          label.height < r * .27) {
        final angle = start + sweep / 2;
        final at = center + Offset(math.cos(angle), math.sin(angle)) * r * .695;
        label.paint(canvas, at - Offset(label.width / 2, label.height / 2));
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) {
    if (selected != oldDelegate.selected ||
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
