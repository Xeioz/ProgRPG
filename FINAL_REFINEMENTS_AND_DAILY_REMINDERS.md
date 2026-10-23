# ProgRPG 1.12.0 — Daily reminders and final activity refinements

Date: October 23, 2026. Branch: `codex/daily-reminders-activity-polish`.

## Daily reminders at a chosen time

Create/Edit Daily Quest has an optional Daily Reminder card. Pick a local clock time, change it later, or turn it off. The value is stored separately from the daily reset/deadline as minutes after midnight, so a lunch reminder at 12:00 PM does not become a project deadline. Existing quests start with reminders off. The time is also visible on Daily cards and in quest details.

Android schedules the recurring notification through the existing local-notification system with the phone's named time zone and the bundled reminder chime. It does not need an open Flutter timer to fire. Existing reboot/package-update receivers remain responsible for restoring registered alarms. Normal process closure is different from Android's Force stop action, which can prevent app alarms until the app is reopened.

Before the chosen time, completing that day's quest moves the next notification to tomorrow while retaining daily recurrence. Undoing completion before the chosen time makes today's reminder eligible again. Passed times are scheduled for tomorrow rather than replayed immediately. Editing the title/time replaces the registration; disabling or deleting the quest cancels it. Notification taps use the existing owner-checked quest route. Daily reset and notification time remain separate.

The native Android bridge supplies the current time-zone name. On app resume, reconciliation refreshes registrations if that zone changes. A time-zone change while the app stays closed is not claimed to be handled by a separate custom receiver in this release. The system follows its normal handling of daylight-saving transitions and nonexistent/ambiguous local times. Unit tests explicitly verify noon across a daylight-saving transition.

Phone notification permission and channel settings still apply. Exact timing uses Android's precise-alarm permission when granted; otherwise scheduling is approximate. The existing Reminders diagnostics and precise-alarm controls show this distinction. Automated registration tests do not establish that a physical phone displayed or sounded an alert.

## Saved activities, Continue and Stop

Timer keeps a persistent Saved activities list, accessible even after restarting the app. It contains named ended sessions, latest first, with pagination, mode, saved date, recorded active minutes, XP and quest attribution. This is a manual activity list; it never starts another activity automatically.

Each entry offers Continue activity and Stop activity. Continue creates a new session, preserving the old time/reward record. It retrieves the selected entry's own quest link, even when that entry is older than the most recently used timer, and recalculates a time quest's remaining quantity. Only after the new session and link are successfully created does one database transaction remove the old entry from the saved list. Failed or duplicate continuation cannot silently discard the old activity or start a second active timer.

Stop activity removes an ended activity from the saved list. It does not erase timer history, quest contributions, XP, statistics or rewards. Undo restores the saved entry. Active sessions must use the existing Pause/End session controls. Paused sessions still Resume their current record. Successful starts clear stale snackbars so Stop/Undo messages do not linger over a running timer.

Existing prototypes are migrated without turning every historical session into a queued activity: the previous latest session for each user stays eligible, and older historical sessions remain recorded. New ended sessions can coexist in the saved list until continued or stopped.

## Completed Main and Side quests

Main and Side checkbox completions retain the existing XP animation, then leave their active dashboard sections. Each category has its own expandable Completed today group for review and reopening. Daily behavior is retained. At midnight, completed Main/Side quests stay complete and move out of today's group; they do not reset like Daily quests.

History retains the separate Daily/Main/Side views. Main and Side rows now open the actual quest details/progress page, allowing review or reopening after the completion day. Returning refreshes the history list and Stats. Past Daily rows stay read-only occurrence records, protecting today's quest from accidental changes to yesterday's snapshot.

## Pixel medallion refinement

The chart is redrawn around the selected C reference: a circular pixel-stepped silhouette, thin layered gold rim, inner gold outline and dark center well, gold total, compact center caption, centered badge/title/divider, and a narrow aligned legend. The old broad octagonal bezel and repeated explanatory block are removed. Legend entries retain 48 dp tap targets, while selected entries reveal details. Empty/single/tiny categories remain supported, and data still determines segment sizes.

Quest colors: Daily blue, Main red, Side yellow. Timer colors: Focus blue, Busy red, Open orange, Break yellow. Both medallions share geometry and spacing. The charts remain live drawings; no numbers are baked into an image asset.

## Data compatibility

SQLite schema 10 adds nullable `tasks.daily_reminder_minute` and the saved-list `timer_sessions.activity_open` flag. Upgrades preserve quests, quantities, rewards, recorded time and history. Backups export schema 10 and accept schemas 5–10, supplying safe defaults to older backups. New values are validated on write and backup inspection. Saved activity queries and changes enforce user ownership.

## Release recommendation

Keep the feature scope fixed while testing this release on the phone. Prioritize: a reminder with the app closed, early completion and undo, reminder edits/off, reboot delivery, precise-alarm permission denial/recovery, several saved activities, Stop/Undo, continuation of an older linked activity, and midnight handling for each quest category. This gives more confidence in the final product than adding another tracking feature now.

Validation: all 218 regression tests passed; static analysis reported no issues. Targeted reminder/chart/timer checks passed 15 tests. New coverage includes the Daily reminder editor, recurrence and permissions, schema-9 migration, legacy backup import, saved activity ownership and Stop/Undo, atomic continuation, all-category completion folding, next-day behavior and reopening Main quests from History.

Release verification: ProgRPG 1.12.0 (23), package com.example.progress_tracker; signature verified against the existing certificate b98301f0e74685247729cbe4b12b2bd1335bcecf0adbb4a3519f12a945084633. APK SHA-256: ccfd5ad8fdecc85bda40c76bb4f2220b79ec38eada48d8b1caee10ba0ee76961. Artifact: releases/ProgRPG-1.12.0-daily-reminders-saved-activities.apk. Actual phone notification delivery remains a device test.
