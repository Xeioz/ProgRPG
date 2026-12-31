import 'package:flutter/material.dart';

class WeeklyBossSpec {
  final String id;
  final String name;
  final String asset;
  final String attackAsset;
  final Color stoneAccent;
  final List<String> taunts;
  final List<String> pausedLines;
  final List<String> stoppedLines;
  final List<String> enragedLines;
  final List<String> criticalLines;
  final String defeatedLine;
  final int maxHp;

  const WeeklyBossSpec({
    required this.id,
    required this.name,
    required this.asset,
    required this.attackAsset,
    required this.stoneAccent,
    required this.taunts,
    required this.pausedLines,
    required this.stoppedLines,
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
    attackAsset: 'assets/bosses/boss_golem_attack.png',
    stoneAccent: Color(0xFF56A844),
    taunts: [
      'Still staring at your screen? Bet you check your phone in 3 min.',
      'My stone armor laughs at your "5-minute break".',
      'Ooh, scary... did you just open the timer without starting it?',
      'Go scroll social media instead. I dare you.',
      'Is that a quest list or a wishlist? Because nothing is getting done!',
      'I have stood here for centuries. You cannot sit still for 25 minutes!',
      'Go ahead, check if you got a new message. Spoiler: you didn\'t.',
      'My moss has better discipline than your morning routine!',
      'Are you focusing or just dramatically sighing at your screen?',
    ],
    pausedLines: [
      'Ooh, "just a quick pause"? Sure buddy, see you in 45 minutes!',
      'Paused already?! Tell your group chat I said hi!',
      'Haha! My moss grows faster than your focus streak!',
      'Take your time stretching... I\'m definitely not laughing at you.',
      'Oh no, did one tiny notification defeat the mighty hero?',
      'Pause button working overtime today, huh?',
      'Need a water break after 2 whole minutes of effort? Adorable!',
      'Don\'t rush back! I love watching your focus bar sit frozen!',
      'Let me guess: "just checking one quick thing" — famous last words!',
    ],
    stoppedLines: [
      'WAIT—you STOPPED early?! Hahaha, victory by forfeit!!',
      'Calling it quits already? My armor didn\'t even get a scratch!',
      'Aww, tired already? Should I tuck you in and turn on cartoons?',
      'Stopped the timer! Another heroic win for procrastination!',
      'That\'s all you had?! Even a pebble hits harder than that session!',
      'Running away from the boss fight?! Don\'t worry, I\'ll remember this!',
    ],
    enragedLines: [
      'Hmph! That Focus block actually chipped my moss!',
      'Stop finishing dailies—you\'re cracking my runes!',
      'Okay, okay, you\'re locked in... annoying!',
      'Hey! Quit ignoring your phone, that\'s cheating!',
      'Ow! Who gave you permission to stay consistent?!',
      'Half my armor is crumbling—take a break already!',
      'Stop stacking streaks! My boulders are trembling!',
      'Fine, you\'re tougher than you look... still won\'t beat me!',
    ],
    criticalLines: [
      'Wait—my stone core is fracturing! Pause already!!',
      'N-no! One more sprint and I\'m rubble!',
      'HOLD ON! Can\'t we talk about this over a 30-minute break?!',
      'My moss! My glorious ancient moss—it\'s falling off!!',
      'PLEASE check just ONE notification! Save me!!',
      'Cracks everywhere! Why are you STILL focusing?!',
      'I\'m literally held together by two pebbles right now!',
      'Mercy! Put the checklist down before I turn to gravel!!',
    ],
    defeatedLine: 'Crumbled... beaten by pure discipline!',
  ),
  WeeklyBossSpec(
    id: 'void_drake',
    name: 'Crimson Void Drake',
    asset: 'assets/bosses/boss_drake.png',
    attackAsset: 'assets/bosses/boss_drake_attack.png',
    stoneAccent: Color(0xFFFF6B35),
    taunts: [
      'You call THAT focus? One notification and you\'re toast!',
      'Just pause the timer—you know you want a snack.',
      'Ten bucks says you lose concentration before minute 10.',
      'My scales are tougher than your excuses!',
      'Why grind quests when your bed is literally right there?',
      'Look at you pretending you won\'t open another app in 60 seconds!',
      'Ooh, big hero setting a timer... let\'s see if you actually finish it!',
      'I breathe fire and you can\'t even survive a silent phone!',
      'Your fridge just whispered your name. Better go check it twice!',
    ],
    pausedLines: [
      'AHAHA! Paused! Go grab that snack—you totally "earned" it!',
      'Blink and you lose! One "quick check" turns into an hour!',
      'Wait, stopping already? My wings weren\'t even warm yet!',
      'Sure, pause the fight—TikTok won\'t watch itself!',
      'Paused?! HA! Your willpower folded faster than a paper plane!',
      'Go ahead, check the fridge again. Maybe new food spawned!',
      'Is the Pause button your favorite RPG skill? Because you spam it!',
      'Take a nice long break... I\'ll just polish my undefeated trophy!',
      'Another pause? At this rate I\'ll retire before you hit 00:00!',
    ],
    stoppedLines: [
      'BWAHAHA! You ENDED the session?! Flawless victory for me!',
      'Retreating already, mortal? My scales are spotless!',
      'Stopped the timer! Tell your quests I said "better luck tomorrow"!',
      'You tapped End Session so fast I almost missed the fight!',
      'Quitting early? Don\'t worry, I won\'t tell Pip... actually yes I will!',
      'Smells like defeat—and it\'s definitely not my dragon breath!',
    ],
    enragedLines: [
      'Grrr! Who taught you to actually stay off your phone?!',
      'Ow! Those focus minutes are burning my wings!',
      'Quit completing quests, mortal—it\'s getting hot in here!',
      'Stop being productive! You\'re ruining my villain monologue!',
      'Half my scales are scorched! Aren\'t you hungry yet?!',
      'Wait—why didn\'t that distraction work on you?!',
      'Back off! Every finished task hits like a dragon slayer!',
      'Tch! Okay, now I\'m actually trying—don\'t blink!',
    ],
    criticalLines: [
      'No way... my wings are giving out! Take a break, please!',
      'One more minute and I\'m grounded for good!',
      'WAIT! Don\'t you want to scroll reels for "just 5 minutes"?!',
      'My fire breath just turned into smoke puffs! Stop!!',
      'How is a mortal this disciplined?! My HP bar is crying!',
      'I\'m hanging on by ONE scale! Hit Pause, I beg you!',
      'Not like this! Defeated by a productive afternoon?!',
      'Okay you win—just kidding, PLEASE stop completing quests!!',
    ],
    defeatedLine: 'Skies cleared... out-focused by a human!',
  ),
  WeeklyBossSpec(
    id: 'rune_lich',
    name: 'Phantom Rune Lich',
    asset: 'assets/bosses/boss_lich.png',
    attackAsset: 'assets/bosses/boss_lich_attack.png',
    stoneAccent: Color(0xFF66D8EE),
    taunts: [
      'Hehehe... why work now when "tomorrow" exists?',
      'Look at your other tabs. Aren\'t they calling your name?',
      'Just 2 minutes of doomscrolling won\'t hurt... right?',
      'Your procrastination fuels my staff!',
      'Start at the top of the next hour instead... it\'s cleaner, right?',
      'Psst... what if you reorganize your playlist before starting?',
      'You\'ve been staring at START for a while. Scared of a little effort?',
      'My dark magic is 90% convincing you to "do it after lunch".',
      'One tiny peek at your messages won\'t ruin your flow... hehehe!',
    ],
    pausedLines: [
      'Hehehe... yes! Hit Pause! Let the "5-minute break" consume you!',
      'Paused? Oh good, let me summon 17 unread notifications for you!',
      'Why resume now when "in a few minutes" sounds so much nicer?',
      'Classic! Pausing right when things get productive!',
      'Mwahaha! My curse of "Wait, let me google one random thing" worked!',
      'Paused again! Your attention span just vanished into the void!',
      'Yes, yes, step away from the quest... the couch awaits you!',
      'Every time you hit Pause, my floating skull grins wider!',
      'Don\'t hit Resume! You might accidentally accomplish your goals!',
    ],
    stoppedLines: [
      'Hehehe... session STOPPED! The curse of Tomorrow claims another!',
      'Ending early? Music to my ancient, skeletal ears!',
      'You stopped the clock! Shall I schedule this for "next Monday"?',
      'Abandoned the ritual halfway! My mana just hit 100%!',
      'Ooh, quitting already? That barely tickled my cloak!',
      'Stopped! Come back when you actually want a rematch, hero!',
    ],
    enragedLines: [
      'Tch! Your focus aura is disrupting my spell!',
      'Stop checking off tasks—my mana is draining!',
      'Impossible... you ignored every distraction?!',
      'Quit locking in! My procrastination hex is bouncing right off you!',
      'My floating runes are cracking—go open another tab already!',
      'Half my curse is broken! Who even finishes their quests?!',
      'Ow! That streak energy is blinding my skull!',
      'Enough! Why won\'t "I\'ll do it later" work on you anymore?!',
    ],
    criticalLines: [
      'My staff is flickering! Don\'t finish this session!!',
      'B-banished by a checklist?! Noooo!',
      'Wait! Tomorrow is STILL an option! Please pick tomorrow!!',
      'My cloak is evaporating! Just ONE tiny scroll break?!',
      'Critical HP!! My ancient dark arts vs... one focused human?!',
      'Stop! One more quest and I\'m getting sent back to the void!',
      'Nooo, my mana is at 1%! Don\'t touch that checkbox!!',
      'I\'m fading away! Currrrse your unstoppable momentum!!',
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
