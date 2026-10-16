import 'package:flutter/material.dart';

import '../models/task.dart';
import '../theme/pixel_theme.dart';

class QuestTypeSelector extends StatelessWidget {
  final QuestType value;
  final ValueChanged<QuestType> onChanged;
  const QuestTypeSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (final type in QuestType.values)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: type == QuestType.values.last ? 0 : 8,
                ),
                child: Semantics(
                  selected: value == type,
                  button: true,
                  child: Material(
                    color:
                        value == type ? PixelColors.gold : PixelColors.bgCanvas,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(
                        color: value == type
                            ? PixelColors.bevelGold
                            : PixelColors.bevelDark,
                        width: 2,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onChanged(type),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 16,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            type.name.toUpperCase(),
                            style: PixelFonts.label(
                              size: 8,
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
            ),
        ],
      );
}
