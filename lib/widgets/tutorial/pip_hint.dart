import 'package:flutter/material.dart';
import '../../theme/pixel_theme.dart';
import 'guide_companion.dart';

/// Quiet, dismissible guidance; static Pip avoids an endless empty-state ticker.
class PipHint extends StatefulWidget {
  final String message;
  const PipHint({super.key, required this.message});
  @override
  State<PipHint> createState() => _PipHintState();
}

class _PipHintState extends State<PipHint> {
  bool _dismissed = false;
  @override
  Widget build(BuildContext context) => _dismissed
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const TickerMode(enabled: false, child: GuideCompanion(size: 36)),
            const SizedBox(width: 12),
            Expanded(
                child: Text(widget.message,
                    style: PixelFonts.body().copyWith(height: 1.5))),
            IconButton(
                tooltip: 'Dismiss Pip tip',
                onPressed: () => setState(() => _dismissed = true),
                icon: const Icon(Icons.close)),
          ]));
}
