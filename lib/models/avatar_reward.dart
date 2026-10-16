class AvatarReward {
  final String id, name, asset, description;
  final int level;
  const AvatarReward(
    this.id,
    this.name,
    this.level,
    this.asset,
    this.description,
  );

  int get requiredXp => (level - 1) * 500;
}

const avatarRewards = [
  AvatarReward(
    'milestone_adventurer',
    'Novice Adventurer',
    10,
    'assets/avatars/adventurer.png',
    'Every adventure begins with showing up.',
  ),
  AvatarReward(
    'milestone_ranger',
    'Forest Ranger',
    20,
    'assets/avatars/ranger.png',
    'Steady steps lead beyond familiar paths.',
  ),
  AvatarReward(
    'milestone_mage',
    'Ember Mage',
    30,
    'assets/avatars/mage.png',
    'Small sparks of effort become a lasting flame.',
  ),
  AvatarReward(
    'milestone_knight',
    'Shadow Knight',
    40,
    'assets/avatars/knight.png',
    'Discipline carries you through the difficult days.',
  ),
  AvatarReward(
    'milestone_guardian',
    'Dragon Guardian',
    50,
    'assets/avatars/guardian.png',
    'A guardian forged through patience and practice.',
  ),
];

AvatarReward? avatarRewardFor(String id) {
  for (final reward in avatarRewards) {
    if (reward.id == id) return reward;
  }
  return null;
}
