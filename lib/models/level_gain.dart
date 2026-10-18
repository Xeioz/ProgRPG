import 'avatar_reward.dart';

class LevelGain {
  final int revision, fromXp, toXp;
  final String avatar;
  final List<AvatarReward> unlocked;
  const LevelGain(
      this.revision, this.fromXp, this.toXp, this.avatar, this.unlocked);
  int get fromLevel => fromXp ~/ 500 + 1;
  int get toLevel => toXp ~/ 500 + 1;
  LevelGain merge(LevelGain other) => LevelGain(
      other.revision,
      fromXp < other.fromXp ? fromXp : other.fromXp,
      toXp > other.toXp ? toXp : other.toXp,
      other.avatar,
      {
        for (final reward in [...unlocked, ...other.unlocked]) reward.id: reward
      }.values.toList());
}
