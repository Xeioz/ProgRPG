class GuideStep {
  final String id, title, text, target;
  final int page;
  final String? example;
  const GuideStep(this.id, this.title, this.text, this.page, this.target,
      {this.example});
}

const introductoryTour = [
  GuideStep(
    'home',
    'Your Guild Hall awaits',
    'Home tracks your Hero level, streak, Weekly Boss HP, and today’s quests. Pin your most important goal as the Priority Quest — and tap me anytime for quest ideas or a quick pep talk!',
    0,
    'player',
    example: 'TIP · Complete quests & Focus sprints to damage the Weekly Boss',
  ),
  GuideStep(
    'create',
    'Forge Daily, Main & Side quests',
    'Tap + to create a Daily habit (resets each day), a Main quest (big project with milestones), or a Side quest (quick one-time win). Use my Pip Idea Strip inside Create Quest to pre-fill a quest in one tap.',
    0,
    'create',
    example: 'DAILY · 25-Min Deep Focus Sprint  |  MAIN · Ship Portfolio',
  ),
  GuideStep(
    'reminders',
    'Smart reminders & calm alerts',
    'Daily quests use a clock reminder; Main and Side quests warn ahead of deadlines. When a deadline gets close, I’ll wave an alert — tap "Got it" anytime to calm me down for the day.',
    0,
    'create',
    example: 'ALERT · Tap "Got it" to hush Pip for today while you focus',
  ),
  GuideStep(
    'timer',
    'Focus on real effort',
    'Link a timed quest to auto-fill remaining minutes. Focus mode chips the Weekly Boss live and pauses if interrupted; Busy tracks offline work; Open counts up freely. Take Breaks to rest — breaks earn no XP.',
    1,
    'timer',
    example: '30 min target − 10 logged = 20 min Focus sprint → Boss HP drops!',
  ),
  GuideStep(
    'stats',
    'Read streaks & real mastery',
    'Quest Progress tracks completions while Time & Focus tracks recorded effort separately. Switch Day, Week, or Month, inspect heatmap tiles and potion tubes, and set weekly targets.',
    3,
    'stats',
  ),
  GuideStep(
    'calendar',
    'Read the Living Quest Calendar',
    'Your calendar brings deadlines to life: red pixel flames warn of quests due within 48h, cracked tombstones mark overdue quests, royal relics highlight hard Main quests, and runic circles celebrate cleared days.',
    2,
    'calendar',
    example: 'FLAME · Due soon  |  TOMBSTONE · Overdue  |  RUNE · Completed',
  ),
  GuideStep(
    'menu',
    'Customize Realms & back up',
    'Open Rewards to switch between 4 handcrafted Realm Themes and equip ANY Avatar Aura Border you have unlocked. Export a Backup regularly, or revisit Tutorial & Guide whenever you need a refresher.',
    4,
    'menu',
    example: 'REWARDS · Midnight Guild, Parchment Light, Forest Shrine & Ember Forge',
  ),
];

class GuideLesson {
  final String id, title, icon;
  final List<({String title, String text})> pages;
  const GuideLesson(this.id, this.title, this.icon, this.pages);
}

const guideLessons = [
  GuideLesson('quests', 'Quests & Pip ideas', 'daily', [
    (
      title: 'Pick the right quest type',
      text:
          '• DAILY: Repeating habits that reset every morning and protect your streak.\n'
          '• MAIN: Multi-step story projects with Milestones and royal relic frames.\n'
          '• SIDE: Standalone one-time wins, errands, or quick skills.\n\n'
          'Not sure where to start? Use Pip’s Idea Strip in Create Quest or tap Pip on Home → "Quest idea" to pre-fill any quest type in one tap.'
    ),
    (
      title: 'Measure progress cleanly',
      text:
          '• Checkbox: One clean tap to finish.\n'
          '• Quantity: Track pages, reps, or minutes. Minute/hour quests link directly to the Focus Timer.\n'
          '• Milestones (Main only): Break big projects into ordered checkpoints so you always know the next action.'
    ),
    (
      title: 'Pin one Priority Quest',
      text:
          'Pin the single quest that matters most from its detail screen so it stays framed at the top of Home. Finished quests tuck neatly into "Completed today" — expand it anytime to review or undo.'
    ),
    (
      title: 'History & honest XP',
      text:
          'History separates Daily, Main, and Side records. Daily logs preserve each date. Main and Side history lets you review or reopen a quest — reopening reverses its completion XP so rewards stay earned.'
    ),
  ]),
  GuideLesson('bosses', 'Weekly Bosses & Pip', 'sword', [
    (
      title: 'Battle the Weekly Boss',
      text:
          'A new pixel Boss guards your guild each week. Completing quests and logging active Focus minutes deals live damage to its HP bar. Defeat it before the week resets for bonus glory!'
    ),
    (
      title: 'Survive Boss Ambushes',
      text:
          'If overdue or neglected quests pile up, the Boss can launch an Ambush on Home! Choose "STRIKE BACK" to jump straight into a quest or Focus sprint, or "DODGE" to regroup without losing progress.'
    ),
    (
      title: 'Calming Pip down ("Got it")',
      text:
          'When a quest is due soon or overdue, Pip panics with an urgent reminder. Tap "Got it" inside Pip’s dialogue bar to calm Pip down — Pip sighs in relief and hushes reminders for that quest for the rest of today.'
    ),
  ]),
  GuideLesson('timers', 'Timers & saved activities', 'timer', [
    (
      title: 'Pick your timer mode',
      text:
          '• FOCUS: Interruption-sensitive deep work with live Boss damage and full XP.\n'
          '• BUSY: Counts down real-world work away from the screen.\n'
          '• OPEN: Counts upward freely with no preset deadline.\n\n'
          'Enable "Keep screen awake" during Focus if you like watching your clock and ambient sparks.'
    ),
    (
      title: 'Link timed quests automatically',
      text:
          'Pick a minute- or hour-based quest before starting — ProgRPG calculates the exact remaining duration. Active Focus time advances your quest automatically when saved. Breaks never count as work time.'
    ),
    (
      title: 'Pause, Break & End Session',
      text:
          '• PAUSE: Freezes the clock and ambient effects so you can resume right away.\n'
          '• TAKE A BREAK: Switches to the emerald sanctuary aura and tracks rest separately (0 XP).\n'
          '• END SESSION: Saves recorded time and pays any earned Focus XP.'
    ),
    (
      title: 'Continue or Stop saved activities',
      text:
          'Saved activities let you Continue with a fresh session while preserving past records, or Stop to remove an activity from your quick list without deleting recorded time or XP.'
    ),
  ]),
  GuideLesson('planning', 'Living Calendar & deadlines', 'calendar', [
    (
      title: 'Read every Calendar tile at a glance',
      text:
          '• RED PIXEL FLAMES: A quest is due within 48 hours — act soon!\n'
          '• CRACKED TOMBSTONE: An overdue quest slipped past its deadline.\n'
          '• DIFFICULTY RELICS: Easy, Medium, and Hard Main/Side quests wear distinct bronze, arcane crystal, and royal gold frames.\n'
          '• RUNIC MAGIC CIRCLE: Every quest scheduled on that day is complete!'
    ),
    (
      title: 'Filter & plan without clutter',
      text:
          'Use the ALL / MAIN / SIDE filter buttons above the calendar to focus your view, and check the Unscheduled list for goals that do not need a hard deadline yet.'
    ),
  ]),
  GuideLesson('reminders', 'Reminders & phone permissions', 'bell', [
    (
      title: 'Daily clock alerts vs. deadlines',
      text:
          'Daily reminders fire at your chosen clock time; finishing early skips today’s alert while keeping tomorrow scheduled. Main and Side reminders warn ahead of their target due date.'
    ),
    (
      title: 'Android notification health',
      text:
          'Exact alarms require Android notification & alarm permissions. Open Menu → Reminders to run a quick diagnostic and send a test alert. Force-stopping the app in Android Settings can pause alerts until reopened.'
    ),
  ]),
  GuideLesson('stats', 'Statistics & weekly review', 'stats', [
    (
      title: 'Completions vs. Focus time',
      text:
          'Quest Progress measures finished quests; Time & Focus measures recorded minutes with Breaks separated cleanly. Compare both across Day, Week, and Month views.'
    ),
    (
      title: 'Turn history into next week’s plan',
      text:
          'Tap heatmap squares and potion tubes to inspect breakdowns, set a realistic weekly target, and capture one win + one adjustment in Weekly Review.'
    ),
  ]),
  GuideLesson('rewards', 'Realms, Avatar Borders & Backups', 'rewards', [
    (
      title: '4 Realm Themes & Avatar Aura Borders',
      text:
          'Open Rewards to switch freely between Midnight Guild, Parchment Light, Forest Shrine, and Ember Forge (unlocking more realms as you level up).\n\n'
          'Inside "Avatar Aura Borders", tap ANY unlocked border (like Braided Rope or Emerald Vines) to wear it anytime — or tap "Use Auto (Highest)" to always show your top tier.'
    ),
    (
      title: 'Export a local backup',
      text:
          'ProgRPG is 100% offline-first — your progress lives on your device. End any running timer, open Menu → Backup & Restore, and export a backup copy regularly. Tutorial examples never alter real progress.'
    ),
  ]),
];
