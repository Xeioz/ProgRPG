# ProgRPG: daily quests and reminders — October 7, 2026

Source changes only, authorized by the user. No APK built, installed, or released. Existing release files and version number remain unchanged.

## Behavior
- Explicit daily/main/side types; daily quests repeat at the phone's local midnight.
- Each daily occurrence has a durable dated result. Pending past occurrences become missed, including days when the app was closed. Today's occurrence starts pending.
- Completed daily rewards stay earned after reset. Completing/undoing today's occurrence changes only today's rewards. Stale screens cannot complete yesterday's occurrence after reset.
- Productivity is completed / scheduled daily occurrences * 100. No second missed-day deduction; an unscheduled day has no score. Main/side quests are outside this denominator.
- Menu > DAILY RECORD displays daily completion, missed counts and productivity. Weekly/monthly charts remain deferred.
- Main/side reminders are scheduled 15 minutes before due time; tasks created within that window are scheduled at the deadline. Main/side tasks remain overdue when unfinished.
- The dashboard bell shows unread in-app deadline reminders. Reading a reminder does not complete its task. Inbox state persists locally; future reminders are removed when deadlines change or quests are completed/deleted.
- Inbox notices are scheduled records, not proof of OS delivery. Phone notification delivery requires notification permission. The inbox includes an explicit action to enable precise Android reminders; otherwise scheduling falls back to Android's inexact delivery. System restrictions can still affect delivery.
- Daily quests have midnight reset, rather than a timed main/side deadline reminder. Creation confirmations remain supported.

## Data compatibility
Database version 3 adds recurrence/history/inbox storage without replacing users, goals, tasks or earned totals. Legacy quests with the exact default 'Daily Habit / Routine' marker become daily starting on upgrade day; legacy custom descriptions are not guessed. Use the Quest type selector to convert those explicitly. Completed quests must be reopened before changing type. Deleting a daily quest preserves past history; today's uncompleted occurrence is cancelled and excluded from the score.

## Verification
34 automated tests passed, covering midnight/offline catch-up, data migration, missed-day productivity, stale completion protection, reward preservation, reminder timing/cancellation/read state, name-only setup, and layout checks. Source analysis passed. New Android precise-reminder permission behavior still needs phone testing after a separately approved APK build.

No broad redesign, calendar, weekly/monthly charts, timer, store changes, sounds, or release is included in this batch.
