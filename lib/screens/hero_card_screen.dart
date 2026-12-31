import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../models/avatar_reward.dart';
import '../models/progression_policy.dart';
import '../models/weekly_progress.dart';
import '../providers/auth_provider.dart';
import '../providers/gamification_provider.dart';
import '../services/database_service.dart';
import '../services/hero_card_export.dart';
import '../theme/pixel_theme.dart';
import '../widgets/pixel/pixel_icon.dart';
import '../widgets/pixel/pixel_widgets.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import '../widgets/pixel/rpg_frame.dart';
import '../widgets/player_avatar.dart';

class HeroCardScreen extends StatefulWidget {
  const HeroCardScreen({super.key});

  @override
  State<HeroCardScreen> createState() => _HeroCardScreenState();
}

class _HeroCardScreenState extends State<HeroCardScreen> {
  final _cardKey = GlobalKey();
  bool _exporting = false;
  int _completedQuests = 0;
  int _focusMinutes = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSummary());
  }

  Future<void> _loadSummary() async {
    try {
      final db = context.read<DatabaseService>();
      final sql = await db.database;
      final completed = (await sql.rawQuery(
        "SELECT COUNT(*) AS n FROM tasks WHERE user_id = ? AND status = 'completed'",
        [db.currentUserId],
      ))
          .single['n'] as num;
      final timers = await db.timerTimeRecords();
      final focusMs = timers
          .where((r) => r['mode'] == 'focus')
          .fold<int>(0, (sum, r) => sum + ((r['milliseconds'] as num?)?.toInt() ?? 0));
      if (mounted) {
        setState(() {
          _completedQuests = completed.toInt();
          _focusMinutes = (focusMs / 60000).round();
        });
      }
    } catch (_) {
      // Optional lifetime totals fall back gracefully to 0.
    }
  }

  Future<void> _exportPng() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) return;
      if (!mounted) return;
      final gam = context.read<GamificationProvider>();
      final filename = 'ProgRPG-Hero-Lvl${gam.level}.png';
      final result = await exportHeroCardPng(
        bytes.buffer.asUint8List(),
        filename,
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(result)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not export Hero Card. Please retry.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final gam = context.watch<GamificationProvider>();
    final palette = gam.palette;
    final frameColor = gam.frameTrim.color;
    final heroName = (auth.user?['name'] ?? 'ADVENTURER').toString().toUpperCase();
    final focusHours = (_focusMinutes / 60).toStringAsFixed(1);

    return Scaffold(
      appBar: RpgAppBar.adaptive(
        context,
        title: Text(
          'HERO CARD',
          style: PixelFonts.title(size: 12, color: palette.accent),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RepaintBoundary(
                key: _cardKey,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  color: palette.stageBg,
                  child: RpgFrame(
                    ornate: true,
                    trim: frameColor,
                    background: palette.bgCard,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              'PROGRPG · GUILD SHEET',
                              style: PixelFonts.label(
                                size: 14,
                                color: palette.accent,
                              ),
                            ),
                            Text(
                              palette.name.toUpperCase(),
                              style: PixelFonts.label(
                                size: 14,
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            PlayerAvatar(id: gam.equippedAvatar, size: 84),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    heroName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: PixelFonts.title(
                                      size: 18,
                                      color: palette.textBright,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'LVL ${gam.level} · ${ProgressionPolicy.title(gam.level)}',
                                    style: PixelFonts.label(
                                      size: 14,
                                      color: frameColor,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${gam.xp} XP · ${gam.gold} GOLD',
                                    style: PixelFonts.label(
                                      size: 14,
                                      color: palette.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        PixelProgressBar(
                          value: gam.levelProgress,
                          fillColor: palette.secondary,
                          height: 12,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${gam.xpInCurrentLevel} / 500 XP to Level ${gam.level + 1}',
                          style: PixelFonts.body(
                            size: 14,
                            color: palette.textMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _statTile(
                              'STREAK',
                              '${gam.streak}d',
                              palette.warning,
                              palette.bgCanvas,
                              palette.border,
                              palette.textMuted,
                            ),
                            _statTile(
                              'FOCUS',
                              '${focusHours}h',
                              palette.positive,
                              palette.bgCanvas,
                              palette.border,
                              palette.textMuted,
                            ),
                            _statTile(
                              'QUESTS',
                              '$_completedQuests',
                              palette.accent,
                              palette.bgCanvas,
                              palette.border,
                              palette.textMuted,
                            ),
                            _statTile(
                              'AVATARS',
                              '${gam.unlockedAvatars.length}/${avatarRewards.length}',
                              palette.secondary,
                              palette.bgCanvas,
                              palette.border,
                              palette.textMuted,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'EARNED BADGES (${gam.progressBadgeIds.length}/${progressBadges.length})',
                          style: PixelFonts.label(
                            size: 14,
                            color: palette.accent,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final badge in progressBadges)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.bgCanvas,
                                  border: Border.all(
                                    color: gam.progressBadgeIds.contains(badge.id)
                                        ? palette.accent
                                        : palette.border.withValues(alpha: 0.4),
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  '${gam.progressBadgeIds.contains(badge.id) ? '★' : '◇'} ${badge.title}',
                                  style: PixelFonts.label(
                                    size: 14,
                                    color: gam.progressBadgeIds.contains(badge.id)
                                        ? palette.accent
                                        : palette.textMuted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              PixelButton(
                label: _exporting ? 'RENDERING PNG…' : 'DOWNLOAD HERO CARD PNG',
                icon: PixelIcon(
                  Icons.download_outlined,
                  color: palette.textBright,
                ),
                color: palette.accent,
                onPressed: _exporting ? null : _exportPng,
              ),
              const SizedBox(height: 10),
              Text(
                'Exports a crisp 3× Retina PNG character sheet ready to share.',
                textAlign: TextAlign.center,
                style: PixelFonts.body(size: 14, color: palette.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statTile(
    String label,
    String value,
    Color accent,
    Color bg,
    Color border,
    Color labelColor,
  ) =>
      Container(
        width: 140,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: border.withValues(alpha: 0.7)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: PixelFonts.label(size: 14, color: labelColor),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: PixelFonts.title(size: 18, color: accent),
            ),
          ],
        ),
      );
}
