# Dashboard fixes — October 8, 2026

Branch: dashboard, based on the tested timer release. Scope: dashboard completion feedback and the approved due-soon reminder correction. No APK built in this phase. Major Quest layout remains for later planning.

- Completed daily titles now have a visible strikethrough alongside the existing green checkmark.
- Successful dashboard quest completion displays an in-app message with earned XP/gold. Reopening or failed saves do not show success. Existing level-up feedback remains.
- Newly created main/side quests due within 15 minutes (including exactly 15) notify immediately. Longer deadlines retain the 15-minute advance reminder. Changed deadlines use the same rule; title-only edits and refreshes do not replay the immediate notice. Already-stored reminder times are preserved until a deadline change.
- Pending reminders already queued by Android are preserved during unrelated updates instead of being cancelled after their scheduled time has passed.

Validation: 57 Flutter tests passed, including exact 15-minute boundary, immediate delivery routing, unchanged-edit suppression, database/inbox consistency, and existing timer/statistics regressions. Source analysis clean. Android heads-up display/sound still depends on notification permission and Do Not Disturb. Completion feedback here is in-app; no new completion notification in the phone tray.
