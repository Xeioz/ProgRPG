import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/level_gain.dart';
import '../providers/gamification_provider.dart';
import '../theme/pixel_theme.dart';
import 'player_avatar.dart';
import 'pixel/pixel_widgets.dart';
import 'pixel/rpg_frame.dart';

/// Stays mounted with Home while other routes/tabs earn rewards.
class LevelCelebrationHost extends StatefulWidget {
  final Widget child;
  const LevelCelebrationHost({super.key, required this.child});
  @override
  State<LevelCelebrationHost> createState() => _LevelCelebrationHostState();
}

class _LevelCelebrationHostState extends State<LevelCelebrationHost> {
  late GamificationProvider _game;
  LevelGain? _pending;
  Timer? _timer;
  int _seen = 0, _peak = 0;
  bool _showing = false;
  @override
  void initState() {
    super.initState();
    _game = context.read<GamificationProvider>();
    _peak = _game.level;
    _seen = _game.levelGain?.revision ?? 0;
    _game.addListener(_changed);
  }

  void _changed() {
    final gain = _game.levelGain;
    if (gain == null || gain.revision <= _seen) {
      // Quiet startup/restoration reloads establish the current high-water mark.
      if (!_game.isRewardRefresh && _pending == null && !_showing) {
        _peak = math.max(_peak, _game.level);
      }
      return;
    }
    _seen = gain.revision;
    if (gain.toLevel <= _peak) return;
    _pending = _pending?.merge(gain) ?? gain;
    if (!_showing) {
      _timer?.cancel();
      _timer = Timer(const Duration(milliseconds: 600), _show);
    }
  }

  Future<void> _show() async {
    final gain = _pending;
    if (!mounted || gain == null || _showing) return;
    if (_game.level < gain.toLevel) {
      _pending = null;
      return;
    }
    _pending = null;
    _showing = true;
    _peak = gain.toLevel;
    await showDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: false,
        builder: (_) => LevelCelebrationDialog(gain: gain));
    _showing = false;
    if (mounted && _pending != null) {
      _timer = Timer(const Duration(milliseconds: 300), _show);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _game.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class LevelCelebrationDialog extends StatelessWidget {
  final LevelGain gain;
  const LevelCelebrationDialog({super.key, required this.gain});
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
            constraints: BoxConstraints(
                maxWidth: 420,
                maxHeight: MediaQuery.sizeOf(context).height - 64),
            child: RpgFrame(
                ornate: true,
                trim: PixelColors.gold,
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      Text('LEVEL UP!',
                          textAlign: TextAlign.center,
                          style: PixelFonts.title(
                              size: 26, color: PixelColors.gold)),
                      const SizedBox(height: 20),
                      TweenAnimationBuilder<double>(
                          tween: Tween(begin: reduced ? 1 : 0, end: 1),
                          duration: Duration(milliseconds: reduced ? 0 : 1000),
                          builder: (_, value, child) => CustomPaint(
                              foregroundPainter: _Sparks(value),
                              child: Transform.scale(
                                  scale: reduced ? 1 : .9 + value * .1,
                                  child: child)),
                          child: Center(
                              child: PlayerAvatar(id: gain.avatar, size: 100))),
                      const SizedBox(height: 24),
                      Text('Level ${gain.fromLevel} → Level ${gain.toLevel}',
                          textAlign: TextAlign.center,
                          style: PixelFonts.stat(
                              size: 24, color: PixelColors.gold)),
                      const SizedBox(height: 12),
                      Text('+${gain.toXp - gain.fromXp} XP earned',
                          textAlign: TextAlign.center),
                      const SizedBox(height: 18),
                      TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: (gain.toXp % 500) / 500),
                          duration: Duration(milliseconds: reduced ? 0 : 900),
                          builder: (_, value, __) => PixelProgressBar(
                              value: value,
                              fillColor: PixelColors.xpBlueBright)),
                      const SizedBox(height: 10),
                      Text('${gain.toXp % 500} / 500 XP this level',
                          textAlign: TextAlign.center),
                      if (gain.unlocked.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Text('AVATAR UNLOCKED',
                            textAlign: TextAlign.center,
                            style: PixelFonts.title(color: PixelColors.gold)),
                        const SizedBox(height: 16),
                        for (final reward in gain.unlocked)
                          Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Column(children: [
                                PlayerAvatar(id: reward.id, size: 72),
                                const SizedBox(height: 8),
                                Text('${reward.name} unlocked!',
                                    textAlign: TextAlign.center)
                              ])),
                        const Text('Equip it from Rewards.',
                            textAlign: TextAlign.center),
                      ],
                      const SizedBox(height: 28),
                      PixelButton(
                          label: 'Continue',
                          onPressed: () => Navigator.pop(context)),
                    ])))));
  }
}

class _Sparks extends CustomPainter {
  final double progress;
  _Sparks(this.progress);
  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1) return;
    final paint = Paint()..isAntiAlias = false;
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final radius = 36 + progress * 38;
      paint.color = (i.isEven ? PixelColors.gold : PixelColors.xpBlueBright)
          .withValues(alpha: 1 - progress);
      canvas.drawRect(
          Rect.fromCenter(
              center: Offset(size.width / 2 + math.cos(angle) * radius,
                  size.height / 2 + math.sin(angle) * radius),
              width: 6,
              height: 6),
          paint);
    }
  }

  @override
  bool shouldRepaint(_Sparks old) => old.progress != progress;
}
