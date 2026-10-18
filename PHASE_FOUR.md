# Phase 4 — Quest planning and themed feedback

Version: 1.5.0+14. Test branch: `codex/phase-four-quest-planning`.

This release stops at Phase 4 for device testing. Phase 5 timer-to-quest links and Phase 6 weekly targets/reviews remain deferred.

## What changed

### Level-up celebrations
- A shared reward event replaces the Home-only checkbox popup. Checkbox completions, quantity logs, milestone completion and active Focus payouts can trigger it.
- Gold stepped frame, current avatar, old/new level, earned XP, animated segmented XP bar and finite pixel sparks.
- Newly unlocked avatars appear in the dialog; equipping remains in Rewards.
- Rapid events are combined. Startup, restoration and quiet refreshes do not replay celebrations. Undo/recompletion does not repeat a level already celebrated during the mounted session.
- Reduced-motion settings skip animation. Dialog contents scroll on smaller screens and enlarged text.

### Quest details and timeline
- Shared description panel with readable line spacing and separate Schedule, Tracking and Reward fields.
- Progress actions appear before the description on the full quest page.
- Checkbox quests can be completed/reopened there. Quantity quests retain dated logs, corrections, deletion and Undo; the Undo window is now 10 seconds.
- Creation, edits, checkbox completion/reopening and milestone actions join quantity entries in a dated history, paged in batches of 200.
- Optional journal notes are append-only in this release, up to 1,000 characters each. They award no XP.
- Legacy quests start their event history with the next recorded action; historical activity is not invented.

### Main quest milestones
- Choose **Milestones** when creating a Main quest, or convert an eligible pending checkbox quest before recording progress.
- Add up to 50 named stages, with optional notes. Edit, reorder, delete, complete or reopen stages.
- The UI shows completed-stage counts. Stage count is not a claim that each stage needs equal effort.
- A nonempty set of fully completed stages completes the parent quest automatically. An empty list stays pending.
- XP is awarded once for the parent quest. Reopening a stage or adding an unfinished stage reverses that award; recompletion restores the original award. Difficulty edits cannot increase an existing award.
- Removing a stage recalculates the remaining stage set. Deleting all stages leaves the parent pending. Unlocked avatar ownership remains permanent.
- Storage transactions, request keys and stage revisions protect against duplicate saves and stale UI actions.

### Deadline calendar and date pickers
- Open **Quest calendar** from Quests or Menu.
- Monday-first month grid, today/selected-date styling, Main/Side markers, overdue counts and selected-day agenda.
- All/Main/Side filters and an optional completed toggle. Daily habits stay in their recurring quest list.
- Unscheduled Main/Side quests have a separate paged list.
- Local-date grouping, month navigation, Today shortcut, portrait scrolling and independent calendar/agenda panels in wide landscape.
- Large text grows calendar cells. Narrow layouts allow horizontal scrolling instead of shrinking text or touch targets.
- Agenda items open the shared full quest page. Pull-to-refresh, return from a quest and app resume reload the calendar.
- Existing date pickers inherit the shared pixel theme.

## Data and upgrade behavior

SQLite schema 8 adds `task_milestones` and `quest_events`. Existing quests, quantity entries, XP, timer sessions and reminders are retained. Backups export schema 8; schemas 5–7 are upgraded in memory on import. Restore validates stage ownership and counts and writes a recovery copy before replacing existing progress. Older APKs do not understand the new schema; keep a pre-update backup if you need to return to an older build.

Main remains unchanged while this build is tested. Commits use the repository's configured Xeioz identity. Release APKs retain the existing package ID and signing certificate to support updating the accepted APK.

## Validation and phone test checklist

Validation result: 130 distinct automated tests passed across the regression run and focused reruns; Flutter analysis reports no issues. Rendered previews of quest details, milestones, calendar, the date picker and level-up dialog were inspected. The signed APK is `releases/ProgRPG-1.5.0-phase-4.apk`.

Automated coverage includes milestone transactions, reversible XP, request/revision guards, backup round trips, schema-7 upgrade/import, local calendar month boundaries, filtering, leap-day grids, all four celebration reward paths and responsive UI interactions.

Before promoting this release, test on your phone:
1. Install over the accepted 1.4.0 APK. Confirm quests, XP and quantity history are retained.
2. Create a Main milestone quest, add two stages, reorder and edit them, then complete both. Confirm one parent XP award.
3. Reopen a stage and add an unfinished stage. Confirm the parent reopens and its XP is reversed, then restored once after completing it again.
4. Open expanded quest details and the full quest page. Add a journal note; verify the history and spacing.
5. Reach a new level through a quest or Focus. Check the new popup, Continue, avatar unlocks when eligible and reduced-motion behavior.
6. Add Main/Side deadlines at month boundaries. Open Calendar, select dates, toggle filters/completed, inspect unscheduled quests and rotate the phone.
7. Choose a deadline with the themed date picker, including with larger system text.
8. Export a new backup and verify restore. Confirm timer interruption behavior and reminders still behave as in the accepted build.

Desktop widget tests cannot verify Android OS notification delivery, real audio output, physical rotation/lifecycle behavior or an in-place installation on the user's device. Those remain part of phone testing.
