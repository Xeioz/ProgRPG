import 'package:flutter/material.dart';

import '../../theme/pixel_theme.dart';
import '../pixel/craft/rpg_craft.dart';
import '../pixel/pixel_icon.dart';
import 'guide_companion.dart';

/// Quiet, dismissible 4-realm Pip tip plaque; static Pip avoids an endless ticker.
class PipHint extends StatefulWidget {
  final String message;
  const PipHint({super.key, required this.message});
  @override
  State<PipHint> createState() => _PipHintState();
}

class _PipHintState extends State<PipHint> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    final craft = context.craft;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: RpgCraftFrame(
        style: RpgCraftStyle.woodInset,
        padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: craft.cardIndigoDeep,
                border: Border.all(color: craft.goldMid, width: 1.4),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const TickerMode(
                enabled: false,
                child: GuideCompanion(size: 32),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  widget.message,
                  style: PixelFonts.body(
                    size: 14.5,
                    color: craft.insetText,
                  ).copyWith(height: 1.45),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Dismiss Pip tip',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: () => setState(() => _dismissed = true),
              icon: PixelIcon(
                Icons.close,
                size: 16,
                color: craft.insetText.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
