import 'package:flutter/material.dart';
import 'rpg_frame.dart';

/// Shared artwork for app-owned controls, preserving the surrounding IconTheme.
class PixelIcon extends StatelessWidget {
  final IconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  const PixelIcon(this.icon,
      {super.key, this.size, this.color, this.semanticLabel});
  static final kinds = <IconData, String>{
    Icons.home: 'home',
    Icons.timer_outlined: 'timer',
    Icons.access_time: 'timer',
    Icons.bar_chart_rounded: 'stats',
    Icons.trending_up: 'stats',
    Icons.calendar_month: 'calendar',
    Icons.calendar_today: 'calendar',
    Icons.calendar_today_outlined: 'calendar',
    Icons.calendar_view_week: 'calendar',
    Icons.event_available_outlined: 'calendar',
    Icons.event_busy: 'calendar',
    Icons.settings_outlined: 'gear',
    Icons.add: 'plus',
    Icons.assignment_add: 'plus',
    Icons.list_alt: 'daily',
    Icons.menu_book: 'side',
    Icons.flag_outlined: 'main',
    Icons.auto_awesome: 'xp',
    Icons.local_fire_department: 'streak',
    Icons.notifications_active: 'bell',
    Icons.notifications_active_outlined: 'bell',
    Icons.notifications_none: 'bell',
    Icons.notifications_outlined: 'bell',
    Icons.notifications_off_outlined: 'bell',
    Icons.person_outline: 'hero',
    Icons.edit_note: 'edit',
    Icons.edit_outlined: 'edit',
    Icons.edit: 'edit',
    Icons.badge_outlined: 'badge',
    Icons.download_outlined: 'download',
    Icons.tune: 'tune',
    Icons.delete_outline: 'delete',
    Icons.play_arrow: 'play',
    Icons.pause: 'pause',
    Icons.stop: 'stop',
    Icons.arrow_back: 'back',
    Icons.chevron_left: 'left',
    Icons.chevron_right: 'right',
    Icons.expand_more: 'down',
    Icons.expand_less: 'up',
    Icons.arrow_downward: 'down',
    Icons.arrow_upward: 'up',
    Icons.check: 'check',
    Icons.check_circle_outline: 'check',
    Icons.task_alt: 'check',
    Icons.refresh: 'refresh',
    Icons.history: 'history',
    Icons.lock_outline: 'lock',
    Icons.push_pin_outlined: 'pin',
    Icons.warning_amber_rounded: 'warning',
    Icons.apps: 'grid',
    Icons.music_note: 'sound',
    Icons.volume_up_outlined: 'sound',
  };
  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final extent = size ?? theme.size ?? 24;
    final kind = kinds[icon];
    if (kind == null) {
      return Icon(icon, size: size, color: color, semanticLabel: semanticLabel);
    }
    final tint = color ?? theme.color;
    final sprite = PixelSprites.bounds.containsKey(PixelSprites.resolve(kind));
    Widget child = SizedBox(
        width: extent,
        height: extent,
        child: sprite
            ? RpgIcon(kind, size: extent, color: tint)
            : CustomPaint(
                painter:
                    _ControlPainter(kind, tint ?? const Color(0xFFE0B660))));
    final opacity = (theme.opacity ?? 1) * (sprite ? (tint?.a ?? 1) : 1);
    if (opacity < 1) {
      child = Opacity(opacity: opacity.clamp(0, 1).toDouble(), child: child);
    }
    return Semantics(
        label: semanticLabel, excludeSemantics: true, child: child);
  }
}

/// Shaded 16-bit pixel-art control icons with dark ink outlines, specular top
/// highlights, and rich depth — eliminating flat 1-bit monochrome blocks.
class _ControlPainter extends CustomPainter {
  final String kind;
  final Color color;
  _ControlPainter(this.kind, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 16, size.height / 16);
    final paint = Paint()..isAntiAlias = false;

    const ink = Color(0xFF100E1B);
    final hi = Color.lerp(color, const Color(0xFFFFFCE6), 0.38)!;
    final mid = color;
    final sh = Color.lerp(color, const Color(0xFF281608), 0.42)!;
    final innerBg = Color.lerp(ink, sh, 0.25)!;

    void r(double x, double y, double w, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint..color = c);

    void arrow() {
      // Shaded pixel chevron with crisp shadow
      for (var i = 0; i < 5; i++) {
        r(5 + i.toDouble(), 4 + i.toDouble(), 2, 2, ink);
        r(5 + i.toDouble(), 12 - i.toDouble(), 2, 2, ink);
      }
      for (var i = 0; i < 5; i++) {
        r(4 + i.toDouble(), 3 + i.toDouble(), 2, 2, i < 2 ? hi : mid);
        r(4 + i.toDouble(), 11 - i.toDouble(), 2, 2, i < 2 ? mid : sh);
      }
    }

    switch (kind) {
      case 'left':
        canvas.translate(16, 16);
        canvas.rotate(3.14159265359);
        arrow();
      case 'right':
        arrow();
      case 'up':
        canvas.translate(0, 16);
        canvas.rotate(-1.57079632679);
        arrow();
      case 'down':
        canvas.translate(16, 0);
        canvas.rotate(1.57079632679);
        arrow();
      case 'check':
        for (var i = 0; i < 3; i++) {
          r(2 + i.toDouble(), 9 + i.toDouble(), 2, 2, ink);
        }
        for (var i = 0; i < 7; i++) {
          r(5 + i.toDouble(), 11 - i.toDouble(), 2, 2, ink);
        }
        for (var i = 0; i < 3; i++) {
          r(2 + i.toDouble(), 8 + i.toDouble(), 2, 2, mid);
        }
        for (var i = 0; i < 7; i++) {
          r(5 + i.toDouble(), 10 - i.toDouble(), 2, 2, i > 4 ? hi : mid);
        }
      case 'badge':
        // Shaded 16-bit Adventurer Guild ID Card with dark outline & gold bezel
        r(5, 0, 6, 3, ink);
        r(0, 2, 16, 13, ink);
        r(6, 1, 4, 2, hi);
        r(1, 3, 14, 11, mid);
        r(1, 3, 14, 1, hi);
        r(1, 13, 14, 1, sh);
        r(2, 4, 12, 9, innerBg);
        // Portrait head & shoulders inside card
        r(4, 6, 3, 3, hi);
        r(3, 9, 5, 2, mid);
        // Inscribed stat lines on right half
        r(9, 6, 4, 1, hi);
        r(9, 8, 3, 1, mid);
        r(9, 10, 4, 1, sh);
      case 'history':
        // Shaded 16-bit bound Guild Chronicle Tome (parchment pages + spine)
        r(1, 1, 14, 14, ink);
        r(2, 2, 12, 12, mid);
        r(2, 2, 12, 1, hi);
        r(2, 13, 12, 1, sh);
        // Dark leather spine on left
        r(2, 2, 3, 12, sh);
        r(3, 2, 1, 12, mid);
        // Warm recessed parchment page area + ruled ink entries
        r(5, 3, 8, 10, innerBg);
        r(6, 5, 6, 1, hi);
        r(6, 7, 5, 1, mid);
        r(6, 9, 6, 1, mid);
        r(6, 11, 4, 1, sh);
      case 'refresh':
        // Shaded 16-bit circular curved rune refresh arrow (NOT a flat square!)
        r(3, 1, 9, 3, ink);
        r(1, 3, 4, 9, ink);
        r(3, 11, 9, 4, ink);
        r(10, 1, 5, 6, ink);
        r(11, 7, 4, 5, ink);
        // Top & left bright curved arc
        r(4, 2, 7, 2, hi);
        r(2, 4, 2, 7, mid);
        r(4, 12, 8, 2, sh);
        r(12, 8, 2, 4, sh);
        // Crisp directional arrowhead at top-right
        r(10, 2, 3, 3, hi);
        r(11, 5, 3, 1, mid);
        r(9, 4, 2, 1, mid);
      case 'lock':
        r(4, 1, 8, 6, ink);
        r(2, 6, 12, 9, ink);
        r(5, 2, 6, 2, hi);
        r(5, 3, 2, 4, mid);
        r(9, 3, 2, 4, sh);
        r(3, 7, 10, 7, mid);
        r(3, 7, 10, 1, hi);
        r(3, 13, 10, 1, sh);
        r(7, 9, 2, 3, ink);
      case 'pin':
        r(4, 0, 8, 5, ink);
        r(2, 7, 12, 4, ink);
        r(6, 10, 4, 6, ink);
        r(5, 1, 6, 3, hi);
        r(6, 4, 4, 4, mid);
        r(3, 8, 10, 2, hi);
        r(3, 9, 10, 1, sh);
        r(7, 10, 2, 5, mid);
      case 'warning':
        for (var i = 0; i < 6; i++) {
          r(7 - i.toDouble(), 2 + i * 2.0, 2 + i * 2.0, 2, i < 2 ? hi : mid);
        }
        r(2, 13, 12, 1, sh);
        r(7, 5, 2, 4, ink);
        r(7, 11, 2, 2, ink);
      case 'grid':
        for (var y = 0; y < 2; y++) {
          for (var x = 0; x < 2; x++) {
            final gx = 1 + x * 7.0;
            final gy = 1 + y * 7.0;
            r(gx, gy, 7, 7, ink);
            r(gx + 1, gy + 1, 5, 5, mid);
            r(gx + 1, gy + 1, 5, 1, hi);
            r(gx + 1, gy + 5, 5, 1, sh);
          }
        }
      case 'sound':
        r(1, 5, 5, 7, ink);
        r(5, 2, 6, 13, ink);
        r(2, 6, 4, 5, mid);
        r(2, 6, 4, 1, hi);
        r(5, 4, 3, 9, mid);
        r(8, 3, 2, 11, hi);
        r(8, 12, 2, 2, sh);
        r(12, 5, 2, 7, hi);
        r(12, 10, 2, 2, sh);
      case 'download':
        r(6, 1, 4, 8, ink);
        r(4, 6, 8, 4, ink);
        r(1, 10, 14, 5, ink);
        r(7, 2, 2, 7, hi);
        r(5, 7, 6, 2, mid);
        r(6, 9, 4, 1, sh);
        r(2, 11, 2, 3, mid);
        r(12, 11, 2, 3, mid);
        r(2, 12, 12, 2, hi);
        r(2, 13, 12, 1, sh);
      case 'tune':
        r(1, 3, 14, 4, ink);
        r(1, 9, 14, 4, ink);
        r(2, 4, 12, 2, sh);
        r(5, 2, 3, 6, hi);
        r(6, 6, 2, 2, sh);
        r(2, 10, 12, 2, sh);
        r(9, 8, 3, 6, hi);
        r(10, 12, 2, 2, sh);
    }
  }

  @override
  bool shouldRepaint(_ControlPainter old) =>
      old.kind != kind || old.color != color;
}
