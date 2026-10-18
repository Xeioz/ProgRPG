# ProgRPG 1.4.0 — phases 1–3 test release

This release adds measurable quest progress and editable Daily templates, alongside the app identity and typography update. Phases 4–6 (milestones, linked timer contributions, weekly targets/reviews and new reward systems) remain deferred for user testing.

## Phase 1: identity, typography and audio
- Monocraft now supplies body text, inputs, buttons, navigation and headings. AppSans remains a fallback for unsupported characters. System text scaling remains enabled.
- An original gold staircase/cyan sparkle icon replaces the default launcher icon. Android adaptive layers, a monochrome themed icon, density-specific legacy icons and a notification silhouette are included. Editable SVG alternatives and a comparison are in assets/branding.
- Native launch backgrounds and the animated opener use the new identity; reduced-motion support remains.
- Chime preview now uses MediaPlayer on the media stream instead of racing SoundPool loading. Click playback checks Android's returned stream ID. Original bundled WAVs have stronger levels and smooth envelopes.
- Menu > App Audio includes opt-in clicks, a click test, a media chime preview, a notification-channel sound test and Android notification settings. Notification channels use new versioned IDs for the updated sounds. Android volume, channel settings, silent mode and DND still apply. Native playback must be tested on a real phone; automated tests cannot confirm audible output.

## Phase 2: measurable quests
- Checkbox remains the default. Quantity tracking adds a positive target and unit to Daily, Main or Side quests.
- Log dated positive amounts with up to two decimal places and an optional note. Dates must fall between quest creation and today.
- Quantity cards show amounts and progress. Tap a card or its plus action to open Quest Progress; quantity quests cannot be completed through the checkbox API.
- Progress History supports corrections, deletion and Undo after a new log. Corrections carry a revision to reject stale edits. Duplicate save requests are idempotent and cannot silently change an already-saved amount.
- History loads in pages of 200 entries. Daily history shows each logged date's total and original target. Daily quantities start at zero each local day; previous dates retain amounts, targets and completion history.
- Main/Side quantities accumulate across dates. Bars stop at 100%, while over-target totals remain visible. Completion date follows the first recorded day that reaches the target.
- Completion awards XP once per quest (per date for Daily). Corrections or target increases reverse an invalidated award; recompletion restores its original amount, preventing difficulty/target edits from multiplying rewards. Existing permanent avatar ownership is preserved, as in earlier releases.
- Unit, recurrence and tracking changes are rejected after recorded progress. The UI keeps unit/tracking fixed while editing. Targets remain editable; earlier Daily targets are not rewritten.
- SQLite schema 7 adds progress entries, reward accounting and quantity snapshots. Existing checkbox quests and XP survive migration. Backups export schema 7, validate numeric totals against entries and import schema 5/6 data in memory. Restore retains its pre-restore recovery copy.

## Phase 3: Daily templates
Create > Daily offers Read, Study, Exercise, Practice, Hydration and Routine. Templates fill ordinary editable quests; target examples are not personal recommendations. Existing draft fields require confirmation before replacement. Custom creation remains available in the same form. Daily quests do not request creation-notification permission or schedule reminders. Time templates require manual logging in this release; automatic timer contributions belong to phase 5. All Daily quests repeat every calendar day; weekday scheduling and personal saved templates remain deferred.

## Automated validation

Flutter analyzer is clean. All 115 tests pass, including schema upgrades, old-backup imports, numeric backup validation, reward reversals, duplicate/stale save protection, quiet Daily creation, dashboard quantity mapping, and template/log/Undo flows at normal size, large text and landscape. Android compilation and certificate/resource verification are performed for the delivered APK; phone audio and real-system behavior remain device checks.

## Phone review checklist
1. Export a backup from the previous installed version, then upgrade without uninstalling. Confirm existing quests, XP and avatars remain.
2. Inspect the font in Create, Timer, Stats, Menu, dialogs and the keyboard-open forms; try larger system text and landscape.
3. Create > Daily > Read. Customize the target, create it, log 4 pages and inspect the progress card. Undo, relog, correct and delete an entry.
4. Create a Main quantity quest. Reach its target; increase the target, then complete it again. Verify XP reverses/restores without stacking.
5. On the next day, verify Daily starts at zero. Backdate an entry to its creation day and verify that day's total changes without adding to today's amount.
6. Export/restore a backup with quantity entries. Confirm totals, notes, dates and completion XP.
7. Menu > App Audio: enable clicks and test them; preview the chime with media volume enabled; send a test notification and inspect the reminder channel settings. Test a real future deadline and a timer alert with the app backgrounded.
8. Compare the launcher icon on different masks/wallpapers, including Android themed icons. Review assets/branding/icon-concepts.png for the alternative directions.

Keep this work on codex/measurable-progress until the test build is reviewed. Main retains the previous approved release.
