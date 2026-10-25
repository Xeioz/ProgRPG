# ProgRPG 1.13.0 — Pip and first-time guidance

## Scope

This update adds an optional first-time tutorial and fixes the in-app message that remained after stopping a saved timer activity. No progression or reward rules change.

## New-profile flow

1. A valid username creates the local profile and its pending tutorial marker in the same SQLite transaction.
2. The existing loading screen waits for real dashboard data. On successful entry, a welcome panel offers **Start tour** and **Skip for now**.
3. Pip, an original animated pixel spellbook, introduces seven steps: Home and priority quests; creating quests; reminders; linked timers and saved activities; statistics and weekly reviews; calendar; Menu and backups.
4. Each step opens the relevant real page and highlights its control. Underlying controls cannot be pressed, focused by keyboard, or explored by a screen reader while the guide is open.
5. Back, Next, Skip and close are available. The last step offers **Finish tour** or **Create first quest**. Creating a quest opens the normal editor and still requires the user's actual input and save.

The examples are explicitly marked **EXAMPLE · NOT RECORDED**. Reading the tour never creates quests, records timer effort, requests notification permission, awards XP or unlocks rewards.

## Existing users and optional lessons

- Existing profiles without a tutorial marker receive no automatic interruption.
- Open **Menu → Tutorial & Guide** to replay the introduction or read one of six optional lessons: quests, reminders, timers, statistics, planning, rewards and backups.
- Each lesson has short pages, Back/Next/Finish and a persistent Read marker.
- Finishing Replay returns to the original page; finishing the new-user introduction returns Home.

## Persistence and interruption handling

- Profile-owned `tutorial_v1_<userId>` metadata stores status, a stable step ID and read lesson IDs. No database schema migration is required.
- Pending and interrupted tours offer Start or Resume on the next eligible app launch. Skipped and completed tours do not reappear automatically.
- Backup/restore includes these records. Missing or malformed optional metadata cannot block access to the app; manual Replay can repair it.
- A running, paused or break timer prevents the introduction from starting. Lessons remain available from Menu when navigation permits.
- Reminder navigation suspends the overlay. Outstanding asynchronous tour operations cannot reopen it after navigation.
- Pip honors reduced-motion settings and ticker visibility. Tutorial panels scroll for large text and small or landscape displays; screen-reader announcements identify each step.

## Saved-activity confirmation fix

The Flutter SDK now makes an actionable SnackBar persistent by default. Merely setting a duration did not dismiss the old Stop message.

- Stop now replaces earlier queued confirmation messages and explicitly expires after four seconds during ordinary navigation.
- A close button and Undo remain available.
- With screen-reader accessible navigation enabled, the message stays available for Undo until explicitly dismissed.
- Leaving Saved Activities, continuing an activity, changing away from Timer, or starting a timer clears the relevant confirmation.
- Stop still removes only the saved activity's continuation card; recorded time, XP and history remain intact.

## Validation and release

Automated checks cover profile creation, existing profiles, resume/skip/finish, lesson merging, backup restore, corrupt metadata, all seven real dashboard steps, large text and rotation, active timer protection, cancellation during asynchronous navigation, banner replacement/timeout/Undo/close, accessible navigation, and leaving the saved-activity screen.

Release: **1.13.0+24**, package `com.example.progress_tracker`, using the existing release signing key. Physical-device installation, animation feel and TalkBack behavior should be checked in the test APK.

Verified October 25, 2026:

- 15 focused checks passed; full regression suite: **230 tests passed**.
- `flutter analyze --no-pub`: no issues.
- Signed release APK built successfully; Android package version is `1.13.0`, code `24`, label `ProgRPG`.
- Signing certificate SHA-256 matches the previous prototype: `b98301f0e74685247729cbe4b12b2bd1335bcecf0adbb4a3519f12a945084633`.
- Test artifact: `releases/ProgRPG-1.13.0-pixel-guide-onboarding.apk`, with adjacent SHA-256 checksum.
