# Phase 2: everyday usability and local performance

Candidate: 1.2.0+8. Branch: `codex/production-readiness-fixes`.
Includes Phase 1's backup/restore, diagnostics and explicit signing configuration.

## Quest and dashboard flows

- The large player panel is replaced by a compact avatar, current title, level and XP summary. Detailed statistics remain in Stats; avatar progress remains in Rewards.
- Daily habits appear higher on the home screen. Task titles use larger body text. The profile action is a labelled icon button; inert equipment slots are removed.
- Create and edit share `TaskFormScreen`, including quest type, difficulty, optional goal and deadline controls. A first quest creates a Quest Log if needed. Daily quests do not ask for a deadline, and converting a daily quest to a one-off task clears its generated daily deadline.
- Saving returns immediately to the previous list with feedback. Quest details open editing directly; Board remains available for management and uses a lazy list. Side-quest details close before opening the editor so they cannot show stale data after saving.
- Startup navigation follows the dashboard fetch rather than a fixed 2.4-second animation delay.
- Navigation and action buttons use bundled Roboto (OFL licence in `assets/fonts/Roboto-OFL.txt`). Pixel headings and game visuals remain. Inactive navigation contrast is increased. Standard button semantics, focus behavior and minimum 48px dimensions replace the custom gesture-only button.
- At large text sizes, navigation reflows to two rows with Create centered in the first row. This uses more vertical space rather than shrinking text. Normal-size navigation retains five destinations in one row.
- The daily percentage is labelled Habit Completion, not Productivity; it still measures scheduled daily quests only.

## Timer and progression rules

- New Focus sessions use Normal Focus by default: they continue through tab changes, screen lock and backgrounding. Start, pause, break and end state are persisted. On reopening, elapsed wall-clock time catches up, capped at the chosen target.
- Strict Focus is explicit and optional. It pauses when Timer is left or the application loses foreground activity, requires manual resume, and uses foreground stopwatch time. Strict sessions are recovered paused after process termination.
- Display ticks project elapsed time in memory. Database checkpoints occur at most once every 15 seconds during foreground counting, plus lifecycle transitions, commands and completion. Repeated checkpoint ticks are coalesced. Normal sessions recover from their persisted wall-clock anchor. An abruptly killed Strict session can lose the uncheckpointed segment; under healthy storage this is up to 15 seconds. There is no guarantee of an OS callback before a force-stop.
- Background completion notifications are scheduled for Normal Focus as well as Busy. Actual delivery depends on Android permissions and scheduling; no foreground service was added.
- New Focus awards use whole active minutes: no XP below 5 minutes, then `floor(minutes × 2.5)`. Examples: 5 minutes = 12 XP, 30 = 75 XP, 60 = 150 XP. Break and paused time earn nothing; payout remains atomic and happens once on end/completion.
- Existing sessions retain their prior reward version and strict behavior. Existing XP, gold balances, history and avatar ownership are preserved. New Focus rewards do not add hidden gold. Quest XP remains 30/75/150, centralized in `ProgressionPolicy`.
- Early titles are Habit Initiate at level 2 and Quest Regular at level 5. Avatar unlocks remain levels 10, 20, 30, 40 and 50. With three medium quests and one 30-minute Focus session per day, the first avatar is 15 days from zero XP. This is an example, not a required pace or a validated retention target.
- Backward clock adjustments during running ticks do not cause already-counted intervals to be counted again. Normal Focus trusts the device clock; Strict Focus is available for foreground-only counting.

## Storage and migration

- SQLite schema 6 adds `strict` and `reward_version` to timer sessions and indexes for user/status and date-range queries. Existing rows default to the legacy rules. No destructive schema replacement is used.
- Previous schema-5 backups are upgraded in memory when imported. Historical completed/cancelled daily entries remain supported.
- Restore reserves IDs referenced by archived quest rewards/history so new quests cannot reuse deleted quest IDs and overwrite their achievements.
- Task updates and completion look up one task by ID instead of fetching the whole collection.
- Daily reconciliation batches historical inserts/updates and recalculates each affected goal once. Counts and rewards remain idempotent.
- Statistics request the selected day/week/month. SQL groups daily time records; overdue counts use an aggregate query. Historical ranges reload when changed; hidden statistics tabs skip periodic work.
- The home query omits older completed one-off quests. The history action in Stats opens completed history, which loads 50 rows per page in SQL order with explicit Load more and retry controls. Daily occurrence history remains in the daily records. A selected statistics period can still contain many sessions; this is date-bounded rather than an arbitrary truncation of totals.

## Validation and device gate

Automated coverage includes Normal Focus background recovery and single payout, Strict Focus behavior, checkpoint write frequency, legacy reward preservation, schema-5 upgrade and backup import, history paging, direct editing, 2x text navigation and long absences.

On the development machine, 20 daily habits over 365 missed days reconciled in approximately 678 ms while preserving one original completion and exactly 7,299 missed occurrences. This is a desktop SQLite benchmark, not an Android performance measurement.

Before promotion to main, test on Android:

1. Export a backup, then install this candidate over v1.1.1 or v1.1.2 without uninstalling. Verify the profile, quests, XP, avatars and timer history.
2. Check that an already-active legacy Focus session remains strict and keeps its original reward policy.
3. Start Normal Focus, change tabs, switch applications and lock the phone. Reopen after the target; verify one payout and correctly capped time. Check notification delivery with and without exact-alarm permission.
4. Start Strict Focus and repeat those transitions; verify it pauses and never resumes automatically. Test process termination on a disposable profile.
5. Create/edit all quest types, remove deadlines, convert daily to main, and open editing from side-quest details. Verify a completed quest edit does not award additional XP.
6. Import a Phase 1 backup and verify history and totals. Exercise backup cancellation and invalid files again after migration.
7. Check small screens, largest text settings, TalkBack and landscape. Full design-system consolidation remains Phase 3.

No connected Android device is available on this host, and hardware virtualization is disabled. These device results must not be inferred from desktop tests or successful APK compilation.

## Local results — October 17, 2026

- Final release gate: static analysis reports no issues; all 90 unit/widget tests passed.
- Direct editing, Board management, completion-history navigation, timer controls and avatar equip passed at 320px and 390px. Navigation also passed at 320px with 2x text scaling and Create centered.
- The long-absence benchmark repeated at approximately 0.67 seconds. Tests verified checkpoint write bounds, clock rollback, one-time payouts and old session/backup compatibility.
- APK `releases/ProgRPG-1.2.0-phase-two.apk`: version 1.2.0 (8), 64,993,259 bytes, minimum Android API 24; arm64-v8a, armeabi-v7a and x86_64.
- Signature verified against the existing certificate. APK contents include the bundled readable font and its licence; release mapping retains the native database and preferences registration.
- Rendered UI previews were reviewed. Widget-renderer emoji limitations do not establish how emoji appear on a real phone.
- Device upgrade, screen-lock/process-death behavior, notification delivery and post-migration file-picker flows remain pending. The candidate has not been merged to main.
