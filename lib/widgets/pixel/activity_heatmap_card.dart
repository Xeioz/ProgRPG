import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/realm_theme.dart';
import '../../models/weekly_boss.dart';
import '../../theme/pixel_theme.dart';
import 'pixel_widgets.dart';

/// 12-week interactive pixel-RPG activity heatmap.
/// Fully aligned to the active RealmPalette (both dark realms and Parchment Light).
class ActivityHeatmapCard extends StatefulWidget {
  final DateTime asOf;
  final Map<String, HeatmapDay> days;
  const ActivityHeatmapCard({
    super.key,
    required this.asOf,
    required this.days,
  });

  @override
  State<ActivityHeatmapCard> createState() => _ActivityHeatmapCardState();
}

class _ActivityHeatmapCardState extends State<ActivityHeatmapCard> {
  String? _selectedKey;

  List<Color> _paletteLevels(RealmPalette palette) => palette.isLight
      ? const [
          Color(0xFFE5DAC2),
          Color(0xFFA7D3AF),
          Color(0xFF56A86E),
          Color(0xFFD09C28),
          Color(0xFF9A660F),
        ]
      : [
          palette.barTrack,
          const Color(0xFF1F5440),
          const Color(0xFF2E915B),
          const Color(0xFFC99D32),
          palette.accent,
        ];

  String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final palette = context.realm;
    final levelColors = _paletteLevels(palette);
    final today =
        DateTime(widget.asOf.year, widget.asOf.month, widget.asOf.day);
    final currentWeekStart = today.subtract(Duration(days: today.weekday - 1));
    final gridStart = currentWeekStart.subtract(const Duration(days: 11 * 7));

    final activeDays = widget.days.values.where((d) => d.score > 0).length;
    final selectedDay =
        _selectedKey == null ? null : widget.days[_selectedKey];
    final selectedDate =
        _selectedKey == null ? null : DateTime.tryParse(_selectedKey!);

    return PixelCard(
      padding: const EdgeInsets.all(16),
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
                '12-WEEK QUEST HEATMAP',
                style: PixelFonts.label(size: 14, color: palette.accent),
              ),
              Text(
                '$activeDays active days',
                style: PixelFonts.label(
                  size: 14,
                  color: PixelColors.emerald,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              const cols = 12;
              const gap = 5.0;
              final available = constraints.maxWidth - 24;
              final cellSize =
                  ((available - (cols - 1) * gap) / cols).clamp(13.0, 28.0);
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        for (var row = 0; row < 7; row++)
                          SizedBox(
                            width: 18,
                            height: cellSize + gap,
                            child: Center(
                              child: Text(
                                row == 0
                                    ? 'M'
                                    : row == 2
                                        ? 'W'
                                        : row == 4
                                            ? 'F'
                                            : '',
                                style: TextStyle(
                                  fontFamily: 'Monocraft',
                                  fontSize: 10,
                                  color: palette.textMuted,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 6),
                    for (var col = 0; col < cols; col++) ...[
                      Column(
                        children: [
                          for (var row = 0; row < 7; row++)
                            _buildCell(
                              gridStart.add(Duration(days: col * 7 + row)),
                              today,
                              cellSize,
                              gap,
                              palette,
                              levelColors,
                            ),
                        ],
                      ),
                      if (col < cols - 1) const SizedBox(width: gap),
                    ],
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                selectedDate == null
                    ? 'Tap any tile to inspect day'
                    : '${DateFormat('MMM d').format(selectedDate)} · ${selectedDay?.quests ?? 0} quests · ${selectedDay?.focusMinutes ?? 0}m focus',
                style: PixelFonts.body(
                  size: 14,
                  color: selectedDate == null
                      ? palette.textMuted
                      : palette.accent,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Less ',
                    style: TextStyle(
                      fontFamily: 'Monocraft',
                      fontSize: 10,
                      color: palette.textMuted,
                    ),
                  ),
                  for (final color in levelColors)
                    Container(
                      width: 11,
                      height: 11,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: color,
                        border: Border.all(
                          color: palette.border.withValues(alpha: 0.45),
                          width: 0.8,
                        ),
                      ),
                    ),
                  Text(
                    ' More',
                    style: TextStyle(
                      fontFamily: 'Monocraft',
                      fontSize: 10,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCell(
    DateTime date,
    DateTime today,
    double size,
    double gap,
    RealmPalette palette,
    List<Color> levelColors,
  ) {
    final future = date.isAfter(today);
    final key = _dayKey(date);
    final entry = widget.days[key];
    final level = future ? 0 : (entry?.level ?? 0);
    final selected = _selectedKey == key;

    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: GestureDetector(
        onTap: future
            ? null
            : () => setState(() => _selectedKey = selected ? null : key),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: future
                ? palette.bgCanvas.withValues(alpha: 0.5)
                : levelColors[level],
            border: Border.all(
              color: selected
                  ? palette.textBright
                  : future
                      ? palette.barTrack.withValues(alpha: 0.4)
                      : palette.border.withValues(alpha: 0.35),
              width: selected ? 1.8 : 0.8,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}
