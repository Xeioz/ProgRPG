import 'package:flutter/material.dart';

import '../models/task.dart';
import '../theme/pixel_theme.dart';
import '../services/app_sounds.dart';
import 'pixel/rpg_frame.dart';

class QuestTypeSelector extends StatelessWidget {
  final QuestType value;
  final ValueChanged<QuestType> onChanged;
  const QuestTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (context, constraints) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in QuestType.values)
                SizedBox(
                  width: MediaQuery.textScalerOf(context).scale(14) > 21
                      ? double.infinity
                      : (constraints.maxWidth - 16) / 3,
                  child: Semantics(
                    label: '${type.name} quest category',
                    selected: value == type,
                    button: true,
                    child: Material(
                      color: value == type
                          ? PixelColors.gold
                          : PixelColors.bgCanvas,
                      shape: RpgBorder(
                        side: BorderSide(
                          color: value == type
                              ? PixelColors.bevelGold
                              : PixelColors.bevelDark,
                          width: 2,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          AppSounds.click();
                          onChanged(type);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 16,
                          ),
                          child: Center(
                            child: Text(
                              type.name.toUpperCase(),
                              style: PixelFonts.label(
                                size: 14,
                                color: value == type
                                    ? PixelColors.bgCanvas
                                    : PixelColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ));
}
