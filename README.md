# ProgRPG

Offline Flutter goal and quest tracker with a pixel-RPG interface and name-only local setup.

See [FINAL_MOTION_POLISH.md](FINAL_MOTION_POLISH.md) for the 1.15.0 Final candidate: finite chart and progress animations, reduced-motion support, reward progress and matching notification branding.

See [REMINDER_RELIABILITY.md](REMINDER_RELIABILITY.md) for the 1.14.0 reminder test release: native Android quest alarms, retained receiver diagnostics and the background-delivery acceptance procedure. See [PIXEL_GUIDE_ONBOARDING.md](PIXEL_GUIDE_ONBOARDING.md) for the optional Pip tutorial.

See [FINAL_QUEST_MANAGEMENT.md](FINAL_QUEST_MANAGEMENT.md) for 1.8.1: confirmed deletion from Edit Quest, unsaved-edit protection, safe return navigation and final acceptance checks.

See [PHASES_FIVE_SIX.md](PHASES_FIVE_SIX.md) for the 1.6.0 test release: linked timer contributions, weekly targets, reflections and permanent cosmetic progress badges.

See [PHASE_FOUR.md](PHASE_FOUR.md) for the 1.5.0 test release: Main quest milestones, journal/timeline, deadline calendar and themed level-up feedback.

See [PHASES_ONE_TO_THREE_PROGRESS.md](PHASES_ONE_TO_THREE_PROGRESS.md) for the 1.4.0 test release: measurable quests, Daily templates, app-wide Monocraft typography, launcher identity and audio testing.

See [UI_AUDIO_POLISH.md](UI_AUDIO_POLISH.md) for the latest layout, fonts, potion charts, opening animation and bundled audio.

See [PROGRPG_THEME_TIMER_UPDATE.md](PROGRPG_THEME_TIMER_UPDATE.md) for the current app-wide RPG theme and interruption-sensitive Focus rules.

See [DASHBOARD_REDESIGN.md](DASHBOARD_REDESIGN.md) for the RPG dashboard preview.

## Current features
- Daily quest recurrence at local midnight with preserved completed/missed history.
- Local productivity scores, Player Stats, daily/weekly/monthly charts.
- Main/side quests with deadline reminders and an unread reminder inbox.
- Persistent XP, reversible completion rewards and permanent milestone avatars.
- Compact pixel navigation with Timer, Stats, central Home, Calendar and Menu; quest creation is available from the top bar.
- Five original pixel avatars unlocked at levels 10–50, with a collection and equip screen.
- Android backup export and validated restore, with a pre-restore recovery copy.
- Copyable startup diagnostics and a release build that checks the existing signing identity.
- A shared quest editor, direct editing from quest details and a compact home summary.
- Focus that pauses on interruption by default, explicit background continuation, immersive running layouts and timer checkpoints instead of per-second database writes.
- Early level titles, balanced new Focus rewards and date-bounded statistics/history paging.

Focus, Busy, Open, and Break timers are implemented with local session records, Focus rewards, and a separate Time & Focus statistics view. Shop has been replaced by milestone avatar rewards. See PROGRESSION_UPDATE.md for current navigation and progression behavior; TIMER_CHANGELOG.md documents the original timer implementation and device-testing limitations.

See [PHASE_THREE.md](PHASE_THREE.md) for readability, accessibility, UI cleanup and validation limits. See [PHASE_TWO.md](PHASE_TWO.md) for the current timer rules, progression policy, shared quest flows and schema-6 migration. The earlier changelogs describe previous releases.

## Development
Use Flutter with the Dart SDK constraint from pubspec.yaml. Run `flutter pub get`, `flutter analyze`, and `flutter test`. Android builds require a compatible JDK and Android SDK. Use `tools/build-android.ps1` with the preserved private signing configuration; release builds require `PROGRPG_SIGNING_PROPERTIES`. The existing signing identity is still a local testing signer; signing files are not committed. See [PHASE_ONE.md](PHASE_ONE.md) for backup behavior, build instructions and the device promotion gate.

No APK or signing secrets are included. Read STATS_CHANGELOG.md and DAILY_REMINDERS_CHANGELOG.md for feature behavior and validation notes.
