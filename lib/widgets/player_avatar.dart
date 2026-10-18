import 'package:flutter/material.dart';

import '../models/avatar_reward.dart';
import '../theme/pixel_theme.dart';
import 'pixel/rpg_frame.dart';

class PlayerAvatar extends StatelessWidget {
  final String id;
  final double size;
  final bool locked;
  const PlayerAvatar({
    super.key,
    required this.id,
    this.size = 70,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final reward = avatarRewardFor(id);
    final image = id == 'default'
        ? const Padding(
            padding: EdgeInsets.all(4), child: RpgIcon('hero', size: 64))
        : reward == null
            ? Center(
                child: Text(
                  const {
                        'wizard_duck': '🦆',
                        'cyber_knight': '🤖',
                        'golden_slime': '💛',
                        'dragon_master': '🐉',
                      }[id] ??
                      '🧑‍🦱',
                  style: TextStyle(fontSize: size * .5),
                ),
              )
            : Image.asset(
                reward.asset,
                fit: BoxFit.contain,
                cacheWidth:
                    (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
                filterQuality: FilterQuality.none,
                color: locked ? PixelColors.textMuted : null,
                colorBlendMode: locked ? BlendMode.srcIn : null,
              );
    return Semantics(
      label: locked ? 'Locked avatar' : reward?.name ?? 'Player avatar',
      image: true,
      child: SizedBox(
          width: size,
          height: size,
          child: RpgFrame(
              trim: locked ? PixelColors.textMuted : const Color(0xffc99d63),
              padding: const EdgeInsets.all(8),
              child: image)),
    );
  }
}
