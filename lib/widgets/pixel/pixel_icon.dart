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
                    _ControlPainter(kind, tint ?? const Color(0xffefe3bd))));
    final opacity = (theme.opacity ?? 1) * (sprite ? (tint?.a ?? 1) : 1);
    if (opacity < 1) {
      child = Opacity(opacity: opacity.clamp(0, 1).toDouble(), child: child);
    }
    return Semantics(
        label: semanticLabel, excludeSemantics: true, child: child);
  }
}

class _ControlPainter extends CustomPainter {
  final String kind;
  final Color color;
  _ControlPainter(this.kind, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 16, size.height / 16);
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    void b(double x, double y, double w, double h) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint);
    void arrow() {
      for (var i = 0; i < 5; i++) {
        b(4 + i.toDouble(), 3 + i.toDouble(), 2, 2);
        b(4 + i.toDouble(), 11 - i.toDouble(), 2, 2);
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
          b(2 + i.toDouble(), 8 + i.toDouble(), 2, 2);
        }
        for (var i = 0; i < 7; i++) {
          b(5 + i.toDouble(), 10 - i.toDouble(), 2, 2);
        }
      case 'refresh':
        b(4, 2, 8, 2);
        b(2, 4, 2, 7);
        b(4, 11, 8, 2);
        b(12, 6, 2, 5);
        b(10, 2, 4, 5);
      case 'history':
        // A bound logbook with ruled pages, distinct from the refresh arrow.
        b(2, 2, 11, 2);
        b(2, 2, 2, 12);
        b(2, 12, 11, 2);
        b(12, 2, 2, 12);
        b(5, 4, 1, 8);
        b(7, 5, 4, 1);
        b(7, 8, 4, 1);
        b(7, 10, 3, 1);
      case 'lock':
        b(3, 7, 10, 7);
        b(4, 3, 2, 5);
        b(10, 3, 2, 5);
        b(6, 1, 4, 2);
        paint.color = const Color(0xff181824);
        b(7, 9, 2, 3);
      case 'pin':
        b(5, 1, 6, 3);
        b(6, 4, 4, 4);
        b(3, 8, 10, 2);
        b(7, 10, 2, 5);
      case 'warning':
        for (var i = 0; i < 6; i++) {
          b(7 - i.toDouble(), 2 + i * 2.0, 2 + i * 2.0, 2);
        }
        paint.color = const Color(0xff181824);
        b(7, 5, 2, 4);
        b(7, 11, 2, 2);
      case 'grid':
        for (var y = 0; y < 2; y++) {
          for (var x = 0; x < 2; x++) {
            b(2 + x * 7.0, 2 + y * 7.0, 5, 5);
          }
        }
      case 'sound':
        b(2, 6, 4, 5);
        b(5, 4, 3, 9);
        b(8, 2, 2, 13);
        b(12, 5, 2, 7);
      case 'badge':
        // Crisp 16x16 pixel guild ID card
        b(1, 3, 14, 2);
        b(1, 12, 14, 2);
        b(1, 3, 2, 11);
        b(13, 3, 2, 11);
        b(6, 1, 4, 2);
        b(4, 6, 3, 3);
        b(3, 10, 5, 1);
        b(9, 7, 3, 1);
        b(9, 9, 3, 1);
      case 'download':
        // Crisp 16x16 pixel download arrow + tray
        b(7, 2, 2, 7);
        b(5, 7, 6, 2);
        b(6, 9, 4, 1);
        b(7, 10, 2, 1);
        b(2, 11, 2, 3);
        b(12, 11, 2, 3);
        b(2, 12, 12, 2);
      case 'tune':
        // Crisp 16x16 pixel sliders
        b(2, 4, 12, 2);
        b(5, 2, 3, 6);
        b(2, 10, 12, 2);
        b(9, 8, 3, 6);
    }
  }

  @override
  bool shouldRepaint(_ControlPainter old) =>
      old.kind != kind || old.color != color;
}
