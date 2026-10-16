import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/pixel_theme.dart';
import '../../providers/dashboard_provider.dart';
import '../dashboard_screen.dart';

// ──────────────────────────────────────────────────────────────────────────────
// REALM LOADING SCREEN
// Shown every time the user logs in, preloads dashboard data while playing
// a retro RPG loading animation.
// ──────────────────────────────────────────────────────────────────────────────
class RealmLoadingScreen extends StatefulWidget {
  const RealmLoadingScreen({super.key});

  @override
  State<RealmLoadingScreen> createState() => _RealmLoadingScreenState();
}

class _RealmLoadingScreenState extends State<RealmLoadingScreen>
    with TickerProviderStateMixin {
  late AnimationController _progressController;
  late AnimationController _heroController;
  late Animation<double> _progressAnim;

  Timer? _statusTimer;
  Timer? _navigationTimer;
  int _statusIndex = 0;
  int _tipIndex = 0;

  static const _statusMessages = [
    'LOADING YOUR PROFILE...',
    'LOADING QUEST LOG...',
    'PREPARING AVATAR REWARDS...',
    'SYNCHRONIZING HABIT DUNGEON...',
    'SHARPENING YOUR SWORD...',
    'ENTERING THE REALM...',
  ];

  static const _tips = [
    'Completing daily quests\nprotects your streak!',
    'Unlock a new avatar every\n10 levels, up to level 50!',
    'Main quests yield massive\nXP to level up faster.',
    'A HARD quest earns\n+150 XP toward your next avatar!',
    'Complete quests daily to\nbuild an unstoppable streak.',
    'Use Streak Freeze Potions\nto protect your progress.',
  ];

  @override
  void initState() {
    super.initState();

    // Smooth progress bar animation — 2 seconds
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _progressAnim = CurvedAnimation(
      parent: _progressController,
      curve: Curves.easeInOut,
    );

    // Hero bounce animation
    _heroController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);

    _progressController.forward();

    // Cycle status text every 350ms
    _statusTimer = Timer.periodic(const Duration(milliseconds: 350), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _statusIndex = (_statusIndex + 1) % _statusMessages.length;
      });
    });

    // Randomly pick tip
    _tipIndex = DateTime.now().millisecond % _tips.length;

    // Pre-fetch dashboard data in background
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.wait([
        context.read<DashboardProvider>().fetchDashboard(),
      ]);
    });

    // Navigate after minimum 2.4s for full animation experience
    _navigationTimer = Timer(const Duration(milliseconds: 2400), _navigate);
  }

  void _navigate() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const DashboardScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    _navigationTimer?.cancel();
    _progressController.dispose();
    _heroController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PixelColors.bgCanvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // ── Game Title ────────────────────────────────────────────────
              Text(
                '⚔ PIXEL RPG ⚔',
                style: PixelFonts.title(size: 14, color: PixelColors.gold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'HABIT REALM',
                style: PixelFonts.label(size: 9, color: PixelColors.bevelLight),
                textAlign: TextAlign.center,
              ),

              const Spacer(flex: 1),

              // ── Animated Hero Sprite ───────────────────────────────────────
              AnimatedBuilder(
                animation: _heroController,
                builder: (_, __) {
                  return Transform.translate(
                    offset: Offset(0, _heroController.value * -8),
                    child: _buildHeroSprite(),
                  );
                },
              ),

              const Spacer(flex: 1),

              // ── Status Text ───────────────────────────────────────────────
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  _statusMessages[_statusIndex],
                  key: ValueKey(_statusIndex),
                  style: PixelFonts.label(
                      size: 7, color: PixelColors.xpBlueBright),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),

              // ── Segmented Loading Bar ──────────────────────────────────────
              AnimatedBuilder(
                animation: _progressAnim,
                builder: (_, __) {
                  final progress = _progressAnim.value;
                  return Column(
                    children: [
                      _buildLoadingBar(progress),
                      const SizedBox(height: 8),
                      Text(
                        '${(progress * 100).toInt()}%',
                        style:
                            PixelFonts.label(size: 8, color: PixelColors.gold),
                      ),
                    ],
                  );
                },
              ),

              const Spacer(flex: 1),

              // ── Adventurer Tip Box ────────────────────────────────────────
              _buildTipBox(),

              const Spacer(flex: 2),

              Text(
                'PRESS START TO TRACK HABITS',
                style: PixelFonts.label(size: 7, color: PixelColors.textMuted),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroSprite() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: PixelColors.bgCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: PixelColors.bevelGold, width: 2),
        boxShadow: [
          BoxShadow(
            color: PixelColors.gold.withValues(alpha: 0.4),
            blurRadius: 14,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Pixel character
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Head
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: const Color(0xFFf4d03f),
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(color: Colors.black, width: 1),
                ),
                child: const Center(
                  child: Text('😊', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(height: 1),
              // Body
              Container(
                width: 28,
                height: 18,
                decoration: BoxDecoration(
                  color: const Color(0xFF2563eb),
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(color: Colors.black, width: 1),
                ),
              ),
              const SizedBox(height: 1),
              // Legs
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1e3a8a),
                      borderRadius: BorderRadius.circular(1),
                      border: Border.all(color: Colors.black, width: 1),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1e3a8a),
                      borderRadius: BorderRadius.circular(1),
                      border: Border.all(color: Colors.black, width: 1),
                    ),
                  ),
                ],
              ),
            ],
          ),
          // Sword
          Positioned(
            right: 8,
            top: 16,
            child: RotationTransition(
              turns: const AlwaysStoppedAnimation(-0.15),
              child: Container(
                width: 4,
                height: 26,
                decoration: BoxDecoration(
                  color: const Color(0xFFd0d0d0),
                  borderRadius: BorderRadius.circular(1),
                  border: Border.all(color: Colors.black, width: 0.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingBar(double progress) {
    const segments = 20;
    final filled = (progress * segments).round();

    return Container(
      height: 16,
      decoration: BoxDecoration(
        color: PixelColors.bgCardDark,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: PixelColors.frameOuter, width: 2),
        boxShadow: const [
          BoxShadow(
              color: PixelColors.bevelDark,
              offset: Offset(2, 2),
              blurRadius: 0),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Row(
          children: List.generate(segments, (i) {
            final isFilled = i < filled;
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 80),
                margin: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  color: isFilled ? PixelColors.gold : PixelColors.bgCanvas,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildTipBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PixelColors.bgCard,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: PixelColors.bevelGold, width: 1.5),
        boxShadow: const [
          BoxShadow(
              color: PixelColors.bevelDark,
              offset: Offset(2, 2),
              blurRadius: 0),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text('💡', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(
                'ADVENTURER TIP',
                style: PixelFonts.label(size: 7, color: PixelColors.gold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _tips[_tipIndex],
            style: PixelFonts.body(size: 16, color: PixelColors.textBright),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
