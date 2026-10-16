import 'package:flutter/material.dart';

import '../models/avatar_reward.dart';
import '../theme/pixel_theme.dart';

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
    final image = reward == null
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
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
            filterQuality: FilterQuality.none,
            color: locked ? PixelColors.textMuted : null,
            colorBlendMode: locked ? BlendMode.srcIn : null,
          );
    return Semantics(
      label: locked ? 'Locked avatar' : reward?.name ?? 'Player avatar',
      image: true,
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: PixelColors.bgCanvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: locked ? PixelColors.bevelDark : PixelColors.gold,
            width: 2,
          ),
        ),
        child: image,
      ),
    );
  }
}
