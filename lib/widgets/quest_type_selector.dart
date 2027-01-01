import 'package:flutter/material.dart';

import '../models/task.dart';
import 'pixel/craft/rpg_craft.dart';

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
        builder: (context, constraints) {
          final stacked = MediaQuery.textScalerOf(context).scale(14) > 21;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in QuestType.values)
                SizedBox(
                  width: stacked
                      ? double.infinity
                      : (constraints.maxWidth - 16) / 3,
                  child: Semantics(
                    label: '${type.name} quest category',
                    selected: value == type,
                    button: true,
                    child: RpgCraftButton(
                      label: type.name.toUpperCase(),
                      style: value == type
                          ? RpgButtonStyle.ropeGoldActive
                          : RpgButtonStyle.indigoChip,
                      compact: true,
                      fontSize: 13.5,
                      onPressed: () => onChanged(type),
                    ),
                  ),
                ),
            ],
          );
        },
      );
}
