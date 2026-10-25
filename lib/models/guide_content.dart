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
      'Your progress starts here',
      'Home brings together today’s quests, your level and XP. Pin one priority quest to keep your most important goal in view.',
      0,
      'player'),
  GuideStep(
      'create',
      'Turn an intention into a quest',
      'Use the plus button to create a Daily habit, Main project or Side goal. Choose a checkbox, a measurable quantity, or milestones for a Main project.',
      0,
      'create',
      example: 'DAILY · Read 10 pages'),
  GuideStep(
      'reminders',
      'Choose when to be reminded',
      'A Daily reminder uses a clock time, such as lunch at noon. Main and Side reminders follow their deadlines. Permission is requested only when you enable a real reminder.',
      0,
      'create',
      example: 'DAILY REMINDER · 12:00 PM'),
  GuideStep(
      'timer',
      'Focus on real effort',
      'Link a time-based quest to fill in its remaining duration. Focus pauses when interrupted unless you enable background continuation. Breaks earn no XP. Saved activities can Continue as a new session or Stop without losing recorded progress.',
      1,
      'timer',
      example: '30 min target − 10 recorded = 20 min remaining'),
  GuideStep(
      'stats',
      'See what is improving',
      'Quest Progress measures completions. Time & Focus measures recorded time. Choose a period, inspect a chart category, and use weekly targets and reviews to plan your next step.',
      3,
      'stats'),
  GuideStep(
      'calendar',
      'Plan your bigger goals',
      'The calendar shows dated Main and Side quests. Unscheduled goals remain available in their own view. Daily habits reset each local day; completed Main and Side goals stay complete.',
      2,
      'calendar'),
  GuideStep(
      'menu',
      'Keep your progress safe',
      'Menu contains avatar rewards, audio settings and Backup & Restore. Export a backup to keep a copy of your progress. Tutorial & Guide lets you replay this tour or read a short lesson whenever you need it.',
      4,
      'menu'),
];

class GuideLesson {
  final String id, title, icon;
  final List<({String title, String text})> pages;
  const GuideLesson(this.id, this.title, this.icon, this.pages);
}

const guideLessons = [
  GuideLesson('quests', 'Quests & progress', 'daily', [
    (
      title: 'Choose a purpose',
      text:
          'Daily is for a repeating habit. Main is for a larger project and supports ordered milestones. Side is for a personal goal. Templates are starting points; edit them to suit your own routine.'
    ),
    (
      title: 'Choose how to measure it',
      text:
          'Checkboxes record completion. Quantities record an amount such as pages or repetitions. Time-based quantities use linked timers rather than manual time logging. Choose a target you can realistically work toward.'
    ),
    (
      title: 'Keep one priority',
      text:
          'Pin the quest that matters most from its details. Work on that first. Completing a quest moves it into Completed today after its XP animation; expand that section to review or undo.'
    ),
    (
      title: 'Review past progress',
      text:
          'History separates Daily, Main and Side records. Daily entries preserve each day. Main and Side history opens the actual quest for review or reopening. Reopening reverses its completion reward; it does not grant extra XP.'
    ),
  ]),
  GuideLesson('reminders', 'Reminders & permissions', 'bell', [
    (
      title: 'Daily clock reminders',
      text:
          'Set a time in Create/Edit Daily Quest. Finishing early skips today’s alert while tomorrow remains scheduled. Change the time or turn it off whenever your routine changes.'
    ),
    (
      title: 'Project deadlines',
      text:
          'Main and Side reminders warn before their deadlines. The calendar helps you see upcoming dates. A reminder is a prompt to act; it never completes a quest for you.'
    ),
    (
      title: 'Check the phone settings',
      text:
          'Notifications and precise alarms need Android permission. Reminders has a diagnostic view and a test alert. Approximate alarms can be delayed. Android Force stop can prevent alerts until you reopen the app.'
    ),
  ]),
  GuideLesson('timers', 'Timers & saved activities', 'timer', [
    (
      title: 'Choose a mode',
      text:
          'Focus is interruption-sensitive by default. Busy counts down work outside the app. Open records elapsed time without a fixed target. Keep screen awake prevents automatic timeout during Focus; manual lock still works.'
    ),
    (
      title: 'Link the right quest',
      text:
          'Minute and hour targets fill the remaining countdown automatically. Other units do not convert into time. Active linked time advances the time target when the session is saved. Breaks do not advance it.'
    ),
    (
      title: 'Pause, break and end',
      text:
          'Pause keeps the current session ready to Resume. Break records rest separately. End & save finishes the record and pays any earned reward. Only active Focus effort earns timer XP.'
    ),
    (
      title: 'Continue or Stop',
      text:
          'Continue activity creates a new session and keeps the old record. The saved list lets you choose among several activities. Stop removes one from that list while keeping recorded time and XP. Undo can restore it.'
    ),
  ]),
  GuideLesson('stats', 'Statistics & weekly review', 'stats', [
    (
      title: 'Completion is different from time',
      text:
          'Quest Progress counts completed work. Time & Focus counts recorded effort, with breaks shown separately. One long session does not automatically mean every related goal is complete.'
    ),
    (
      title: 'Read the period',
      text:
          'Choose Day, Week or Month and check the displayed dates. Tap chart categories for details. A day without scheduled Daily quests is different from a missed habit.'
    ),
    (
      title: 'Turn evidence into a plan',
      text:
          'Choose a weekly target that you can measure. Review your wins, blockers and next step. Adjust the plan using your records rather than chasing XP alone.'
    ),
  ]),
  GuideLesson('planning', 'Calendar & planning', 'calendar', [
    (
      title: 'Give projects a date',
      text:
          'Add an appropriate Main or Side deadline, then inspect it in the calendar. Unscheduled goals have a separate list so they do not disappear just because they lack a date.'
    ),
    (
      title: 'Keep the daily plan manageable',
      text:
          'Daily habits repeat. Main and Side quests stay complete after finishing. Use the priority card for what matters next and leave enough space for rest.'
    ),
  ]),
  GuideLesson('rewards', 'Rewards & keeping a backup', 'rewards', [
    (
      title: 'Earn rewards through progress',
      text:
          'Quest completion and qualifying active Focus effort earn XP. Level milestones unlock avatars. Repeating an already recorded action does not pay the same reward again.'
    ),
    (
      title: 'Keep a separate copy',
      text:
          'Progress is stored on this device. End your active timer, open Menu → Backup & Restore, and export a backup somewhere you control. A tutorial demonstration never creates tasks, time records or rewards.'
    ),
  ]),
];
