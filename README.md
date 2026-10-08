# ProgRPG

Offline Flutter goal and quest tracker with a pixel-RPG interface and name-only local setup.

## Current features
- Daily quest recurrence at local midnight with preserved completed/missed history.
- Local productivity scores, Player Stats, daily/weekly/monthly charts.
- Main/side quests with deadline reminders and an unread reminder inbox.
- Persistent XP/gold and reversible completion rewards.

Focus, Busy, Open, and Break timers are implemented with local session records, Focus rewards, and a separate Time & Focus statistics view. See TIMER_CHANGELOG.md for behavior and device-testing limitations. The original store remains a prototype; several item effects are not implemented.

## Development
Use Flutter with the Dart SDK constraint from pubspec.yaml. Run `flutter pub get`, `flutter analyze`, and `flutter test`. Android builds require a compatible JDK and Android SDK. The current Android release configuration uses a local testing signer; signing files are not committed.

No APK or signing secrets are included. Read STATS_CHANGELOG.md and DAILY_REMINDERS_CHANGELOG.md for feature behavior and validation notes.
