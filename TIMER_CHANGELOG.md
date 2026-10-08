# Timer phase — October 8, 2026

Approved source implementation for ProgRPG. No APK build or GitHub push in this phase.

## Access and behavior

- Menu > Timer, using the existing pixel fonts, colors, and controls. The Shop and four bottom tabs remain unchanged.
- Focus: 15/30/60-minute presets or a custom 1–180-minute countdown. App inactivity or screen locking pauses Focus; returning does not automatically resume it. Reopening after interruption restores persisted Focus progress paused, without crediting closed-app time.
- Busy: background countdown with a notification-bar chronometer and scheduled completion alert. Elapsed time is reconciled when returning, even if the app process was stopped.
- Open: background stopwatch, with pause, resume, break, and end controls.
- Break: 5 minutes, 10 minutes, or open-ended. Timed breaks alert but never resume the active timer automatically. Time spent waiting to resume stays break time. Pending Focus rewards are preserved.
- One active session per local profile. Focus back navigation asks whether to end and collect rewards. Switching apps merely pauses Focus; it does not pay or reset the session. Busy/Open may continue when navigating away.
- Optional activity label and per-session alarm sound toggle. Notification and precise-alarm permissions are controlled by the phone. The timer provides an explicit precise-alarm permission action; background alerts may be delayed without it. No home-screen widget or notification action buttons in this phase.

## Focus rewards

Only Focus earns timer rewards. Gold is one per completed 10 active minutes. XP is cumulative per session:

| Active minutes | 5 | 10 | 15 | 20 | 25 | 30 | 35 | 40 | 45 | 50 | 55 | 60 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Total XP | 1 | 2 | 3 | 5 | 7 | 10 | 13 | 17 | 21 | 26 | 31 | 37 |

Incomplete five-minute checkpoints do not earn extra XP. Ending at 23 active minutes records all 23 minutes and pays 5 XP / 2 gold. Pauses and breaks do not advance rewards. Target completion or intentional end pays once, atomically with session finalization. New sessions restart the reward progression.

## Statistics and persistence

Player Stats now offers Quest Progress and Time & Focus views. Timer records never complete quests or alter quest productivity/streak calculations. Shared lifetime XP and gold include paid Focus rewards.

Time & Focus includes day/week/month filters, Focus/Busy/Open/Break totals, a stacked daily time chart with selectable daily breakdowns, countdown target completions, early endings, ended Open sessions, and paid rewards. Time is split at phone-local midnight. Session results/rewards belong to their end date. Active sessions contribute persisted time but no paid rewards.

Database schema 5 adds timer_sessions and timer_daily without replacing existing progress. Foreground Focus is checkpointed each second using a monotonic stopwatch; a sudden process kill can lose the last unsaved interval. Busy/Open/break elapsed time uses device timestamps. Manual system-clock/timezone changes during a session are not treated as an anti-cheat system.

## Validation

All 55 Flutter tests passed, including reward checkpoints, break preservation, duplicate payout protection, transactional rollback, restart recovery, background catch-up, midnight splitting, version-4 migration, and existing quest/reminder/statistics regressions. Timer and Time & Focus layouts were tested at 320px with larger text and at 390px; rendered previews reviewed.

Physical Android testing remains pending a separately approved APK build: notification-bar countdowns, alarm sounds, precise-alarm permissions, lock-screen/app-switch pausing, and process termination should be checked on the user's phone. No new packages or media assets were added.
