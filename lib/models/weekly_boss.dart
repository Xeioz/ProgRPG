class WeeklyBossSpec {
  final String id;
  final String name;
  final String asset;
  final List<String> taunts;
  final List<String> pausedLines;
  final List<String> enragedLines;
  final List<String> criticalLines;
  final String defeatedLine;
  final int maxHp;

  const WeeklyBossSpec({
    required this.id,
    required this.name,
    required this.asset,
    required this.taunts,
    required this.pausedLines,
    required this.enragedLines,
    required this.criticalLines,
    required this.defeatedLine,
    this.maxHp = 1000,
  });
}

/// 3 unique monthly-cycle pixel bosses, each with its own personality & taunts.
const weeklyBossRoster = <WeeklyBossSpec>[
  WeeklyBossSpec(
    id: 'iron_golem',
    name: 'Iron Moss Golem',
    asset: 'assets/bosses/boss_golem.png',
    taunts: [
      'Still staring at your screen? Bet you check your phone in 3 min.',
      'My stone armor laughs at your "5-minute break".',
      'Ooh, scary... did you just open the timer without starting it?',
      'Go scroll social media instead. I dare you.',
    ],
    pausedLines: [
      'Ooh, "just a quick pause"? Sure buddy, see you in 45 minutes!',
      'Paused already?! Tell your group chat I said hi!',
      'Haha! My moss grows faster than your focus streak!',
      'Take your time stretching... I\'m definitely not laughing at you.',
    ],
    enragedLines: [
      'Hmph! That Focus block actually chipped my moss!',
      'Stop finishing dailies—you\'re cracking my runes!',
      'Okay, okay, you\'re locked in... annoying!',
    ],
    criticalLines: [
      'Wait—my stone core is fracturing! Pause already!!',
      'N-no! One more sprint and I\'m rubble!',
    ],
    defeatedLine: 'Crumbled... beaten by pure discipline!',
  ),
  WeeklyBossSpec(
    id: 'void_drake',
    name: 'Crimson Void Drake',
    asset: 'assets/bosses/boss_drake.png',
    taunts: [
      'You call THAT focus? One notification and you\'re toast!',
      'Just pause the timer—you know you want a snack.',
      'Ten bucks says you lose concentration before minute 10.',
      'My scales are tougher than your excuses!',
    ],
    pausedLines: [
      'AHAHA! Paused! Go grab that snack—you totally "earned" it!',
      'Blink and you lose! One "quick check" turns into an hour!',
      'Wait, stopping already? My wings weren\'t even warm yet!',
      'Sure, pause the fight—TikTok won\'t watch itself!',
    ],
    enragedLines: [
      'Grrr! Who taught you to actually stay off your phone?!',
      'Ow! Those focus minutes are burning my wings!',
      'Quit completing quests, mortal—it\'s getting hot in here!',
    ],
    criticalLines: [
      'No way... my wings are giving out! Take a break, please!',
      'One more minute and I\'m grounded for good!',
    ],
    defeatedLine: 'Skies cleared... out-focused by a human!',
  ),
  WeeklyBossSpec(
    id: 'rune_lich',
    name: 'Phantom Rune Lich',
    asset: 'assets/bosses/boss_lich.png',
    taunts: [
      'Hehehe... why work now when "tomorrow" exists?',
      'Look at your other tabs. Aren\'t they calling your name?',
      'Just 2 minutes of doomscrolling won\'t hurt... right?',
      'Your procrastination fuels my staff!',
    ],
    pausedLines: [
      'Hehehe... yes! Hit Pause! Let the "5-minute break" consume you!',
      'Paused? Oh good, let me summon 17 unread notifications for you!',
      'Why resume now when "in a few minutes" sounds so much nicer?',
      'Classic! Pausing right when things get productive!',
    ],
    enragedLines: [
      'Tch! Your focus aura is disrupting my spell!',
      'Stop checking off tasks—my mana is draining!',
      'Impossible... you ignored every distraction?!',
    ],
    criticalLines: [
      'My staff is flickering! Don\'t finish this session!!',
      'B-banished by a checklist?! Noooo!',
    ],
    defeatedLine: 'Vanished... your focus broke the curse!',
  ),
];

class WeeklyBossStatus {
  final WeeklyBossSpec boss;
  final int dailyCount;
  final int projectCount;
  final int milestoneCount;
  final int focusMinutes;

  const WeeklyBossStatus({
    required this.boss,
    required this.dailyCount,
    required this.projectCount,
    required this.milestoneCount,
    required this.focusMinutes,
  });

  int get dailyDamage => dailyCount * 35;
  int get questDamage => projectCount * 80 + milestoneCount * 45;
  int get focusDamage => (focusMinutes ~/ 15) * 25;
  int get totalDamage => dailyDamage + questDamage + focusDamage;
  int get hpRemaining => (boss.maxHp - totalDamage).clamp(0, boss.maxHp);
  double get hpFraction =>
      boss.maxHp == 0 ? 0 : (hpRemaining / boss.maxHp).clamp(0.0, 1.0);
  bool get defeated => hpRemaining == 0;

  static WeeklyBossSpec bossForWeek(DateTime weekStartDate) {
    final dayOfYear = weekStartDate
        .difference(DateTime(weekStartDate.year, 1, 1))
        .inDays;
    final index = (dayOfYear ~/ 7) % weeklyBossRoster.length;
    return weeklyBossRoster[index];
  }
}

class HeatmapDay {
  final String dayKey;
  final int quests;
  final int focusMinutes;

  const HeatmapDay({
    required this.dayKey,
    required this.quests,
    required this.focusMinutes,
  });

  int get score => quests + (focusMinutes ~/ 25);

  int get level {
    if (score <= 0) return 0;
    if (score == 1) return 1;
    if (score <= 3) return 2;
    if (score <= 5) return 3;
    return 4;
  }
}
