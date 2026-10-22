# Dashboard, Priority Quest and phone reminders: execution plan

Date: October 22, 2026.
Baseline: ProgRPG 1.8.1+18 on main. Implementation is on `codex/priority-compass-reminders`, targeting 1.9.0+19. See `PRIORITY_COMPASS_REMINDERS_UPDATE.md` for delivered behavior and verification. Physical-phone reminder delivery remains an acceptance gate.

## Decisions to carry forward

- Use a compact, centered pixel navigation box at the bottom. Transparent space surrounds a solid dark interior; the screen header remains fixed in its own layout space.
- Rebalance the dashboard before adding one user-selected Priority Quest.
- Treat external deadline reminders as a reliability issue in existing functionality, ahead of cosmetic changes.
- Redesign the Quest and Timer Stats circular charts as original pixel compass charts, using the agreed category/mode colors.
- Preserve current XP, reward eligibility, quest tracking and timer interruption rules. Reward titles and Habit Schedule remain separate proposals.

## What inspection established

`NotificationService` already requests notification permission, schedules Main/Side deadline notifications, uses a high-importance reminder channel with the bundled chime, and chooses exact or inexact scheduling according to Android permission. The manifest declares POST_NOTIFICATIONS, SCHEDULE_EXACT_ALARM and receivers for scheduled notifications, reboot and package replacement.

The in-app inbox is stored independently of Android delivery. An inbox entry therefore does not establish that a system notification was scheduled, displayed or heard.

The task urgency badge uses a 60-minute due-soon threshold. Persisted phone reminders default to 15 minutes before a deadline. This difference can make an expected notification seem missing; show its actual reminder time explicitly instead of implying the badge triggers delivery.

Reconciliation catches failures without showing a persistent reminder-health state. The scheduler returns early for a pending quest whose reminder instant has passed, even before checking whether Android still has its alarm registered. That is intended to preserve a delayed alarm but needs a defined catch-up path for permission recovery or missing alarms. These are code findings, not proof of the specific failure on the user's phone.

Notification initialization currently has no quest notification-response callback or cold-start quest routing. Tapping a deadline notification should become an intentional route into its quest instead of merely opening the app.

## Phase 1: make phone reminders observable and reliable

### 1A. Establish a reproducible failure

Inspect app-level notification permission, the quest-reminder channel's state/importance, precise-alarm permission, the next calculated reminder instant and OS pending registrations. Separate a simple Show test notification action from a Schedule test for one minute action: immediate display alone does not establish background scheduling.

The diagnostic view should show useful plain-language states: Notifications allowed/blocked; Reminder channel enabled/disabled/silent; Precise reminders enabled/approximate; Next reminder time; Last scheduling attempt and any error. Registered with Android does not mean delivery has been observed. Provide Copy diagnostics and relevant system-settings shortcuts without exposing private quest descriptions unnecessarily.

### 1B. Define deadline behavior

- Initial production scope: one reminder, 15 minutes before a Main/Side deadline. Display that exact time in reminder settings or quest details.
- Saving a future deadline within 15 minutes produces one immediate due-soon alert, provided notification permission is granted. Keep creation confirmation separate so it cannot be mistaken for the deadline alert.
- Do not add a second at-deadline alert or repeated overdue alerts in this first fix. Extra timing presets can follow after delivery is proven.
- Use Android-owned scheduled local notifications. Internet accounts, push servers and a permanently running Dart timer are unnecessary for local quest deadlines.
- Notification text identifies the quest and due time, with the existing bundled reminder chime. Android controls the surrounding system appearance; the notification cannot be styled like an in-app pixel frame.
- Tapping opens the corresponding quest after startup/profile/database initialization, whether the app is already open or cold-started. It never completes a quest or awards XP. A deleted or inaccessible quest leads to a safe fallback with a clear message.

### 1C. Scheduling integrity

Keep task saving independent of permission success, but clearly report when phone reminders are unavailable. Request permissions in the context of enabling reminders rather than repeatedly on every background refresh.

Keep precise alarms optional, with a truthful approximate fallback if access is declined. Show the distinction between notification visibility, sound/channel settings and scheduling precision. Exact-alarm access alone cannot enable a blocked notification channel.

Reconcile on app resume, relevant permission changes, deadline edits and restore. Preserve the native reboot/update rescheduling path and test it in the built APK. On completion, deletion or deadline change, cancel obsolete registrations and ensure only the current reminder remains.

If a reminder time has passed but the quest is not overdue, reconcile it without cancelling an existing valid delayed alarm or producing a duplicate. If permission is newly granted or the alarm is missing, permit one catch-up alert under an explicit task/deadline identity. Persist enough state to prevent repeated alerts on every resume. Never infer delivery solely from an inbox row or a successful scheduling API return. Define migration for any new persisted status.

### Phase 1 acceptance

Automated tests cover time calculation, permissions, failure reporting, cancellation, duplicate reconciliation, catch-up, edited deadlines, restored schedules and notification routing. Native/plugin behavior must also be tested; mocked calls alone cannot prove delivery.

Physical-phone checks: immediate test; scheduled one-minute test while backgrounded; screen locked; normal removal from Recents; permission denied then granted; reminder channel disabled/silent; precise alarms denied then granted; reboot with a future alarm; deadline edited; quest completed/deleted; notification tap while app open and cold-started. Distinguish Force Stop from normal backgrounding, and record Android version/manufacturer and observed delay.

Gate: demonstrate an external deadline notification under normal background/locked-screen conditions on the user's phone, or identify the specific OS/device restriction with actionable evidence. Do not call the issue fixed solely because a desktop test passed.

## Phase 2: dashboard hierarchy and compact navigation

### Dashboard arrangement

1. Fixed top bar, outside the scrolling content and below the status-bar safe area.
2. Compact player summary: avatar, name, level, XP and a short Today completion summary.
3. Priority Quest region, added in Phase 3.
4. Daily, Main and Side quest sections.
5. Centered bottom navigation above the system navigation/gesture inset.

Move detailed secondary player metrics behind an accessible expand action or their existing Stats/Rewards destination; do not show duplicate expanded grids by default. Preserve quick access to the avatar collection. Use a real working placeholder/empty state for the Priority Quest region, not fake completed progress.

Start with 16 logical-pixel side margins/card padding, 24 between major sections and 8-12 between related elements. Pixel border geometry adds visual thickness; tune spacing after rendering, rather than assuming token values alone guarantee a good layout. Keep titles and controls readable instead of shrinking text to force a fit.

### Navigation specification

- Retain Quests, Timer, Create, Stats and Menu, with Create in the middle.
- Center a content-sized box. Start with an approximate maximum width of 340 logical pixels; available width, text scale and actual touch-target measurements take precedence. Use at least 16-pixel screen margins when space permits.
- Use the shared stepped RPG frame with dark opaque interior and a transparent outer host. Transparency outside the box is different from translucent buttons/text.
- Maintain at least 48 by 48 touch areas per action. Default portrait uses icons and short labels, with the active destination clearly selected and Create slightly emphasized.
- Do not promise that a narrower box alone gives more vertical room. Its height and frame padding must also be reduced carefully.
- At narrow widths or enlarged text, allow the box to widen and labels/layout to grow. Do not recreate the current very tall wrapped layout as a fixed overlay that covers the page. Resolve the large-text alternative from measured previews; retaining readable controls is the acceptance criterion.
- Reserve scroll clearance equal to the rendered navigation height plus its gap and bottom inset, so the final quest and all buttons can be brought fully above the box. Use one shared calculation, not unrelated fixed padding values in every screen.
- In running Focus, hide app navigation as before. In paused/break landscape, prioritize timer controls and use a compact page-navigation affordance or sheet if the full bar would obscure controls. Preserve pause/end behavior and deliberate navigation; do not auto-hide essential session controls.
- Hide bottom navigation when the keyboard is open, following existing behavior.

### Phase 2 acceptance

Compare before/after dashboard previews at 320/390/430 logical-pixel widths, landscape, two-times text and keyboard-open forms. Verify fixed-header spacing, long titles, empty and busy lists, system insets, last-card clearance, five navigation actions, screen-reader labels/selection and paused/break timer controls. The layout must remain usable before the Priority Quest card is introduced.

Gate: approve the revised layout preview and APK independently of new pinning behavior.

## Phase 3: Priority Quest

One explicit user-selected existing quest or unfinished Main milestone appears below the compact player summary. Pinning represents importance; existing deadline context represents urgency. Do not reuse Easy/Medium/Hard difficulty or increase XP for a pin.

### Flow and content

Pin as priority is visible in quest details and eligible milestone actions. The empty card offers Choose priority quest. Selecting another item confirms replacement. The card shows title, optional parent/next milestone, actual amount or completed-stage count, and due context. Keep long descriptions in quest details.

Use one main timer action and let tapping the card open details. A milestone's timer links to the parent quest under the existing storage model; do not claim stage-level time attribution. An existing active session offers View active timer instead of silently replacing it or starting a second session. Include Change and Unpin as discoverable secondary actions.

Main/Side pins persist across dates; Daily pins bind to today's occurrence and expire at local midnight. Completion/deletion clears an invalid pin. Completing a selected milestone offers Choose next action rather than automatically selecting another. Reopening does not automatically restore an old pin. Unpinning never ends a timer or erases effort. Deadline edits and title changes are reflected through stored IDs. Validate backup/migration references and safely clear missing sources.

### Phase 3 acceptance

Test pin, cancel replacement, replace, unpin, no reward side effects, quantity updates, milestone completion/reordering/deletion, parent deletion, active timer conflicts, Daily midnight expiry, time-zone/local-date changes, restored/deleted IDs and enlarged-text card layout. Other urgent quests must stay discoverable, not disappear because a major project is pinned.

## Phase 4: pixel compass charts for Quest and Timer Stats

### Agreed color mapping

| Quest category | Color | Timer mode | Color |
| --- | --- | --- | --- |
| Daily | Blue | Focus | Blue |
| Main / Major | Red | Busy | Red |
| Side | Yellow | Open | Orange |
| Not applicable | Not applicable | Break | Yellow |

Use these colors consistently in chart segments, legends and selected-segment details. Main is the existing stored quest category; Major refers to the same category, not a fourth type. Choose visibly distinct orange and yellow shades with dark separators. The mapping communicates category/mode, not success, failure or urgency; keep those statuses separately labeled. It does not automatically recolor every completion/error state elsewhere in the app.

### Shared visual treatment

Build an original pixel compass appearance inspired by the requested Minecraft-like direction: a restrained stepped rim, clearly separated circular data segments, subtle direction marks and a readable center. Use code-native drawing to keep it sharp at different sizes. Avoid copying game textures or adding ornamental detail that reduces the chart's usable area.

If a needle is included, it points toward the selected segment and is described as a selection indicator. It must not continuously rotate or imply navigation, a running timer or progress toward a goal. Reduced-motion settings skip selection animation. If a slice is too small to select reliably, its full legend row remains a usable alternative with at least a 48-by-48 logical-pixel target.

### Timer Stats chart

- Preserve Day/Week/Month and existing period navigation.
- Chart Focus, Busy, Open and Break durations as shares of total recorded time in the selected period. Focus/Busy/Open use active recorded time; pauses do not become another time category. Break is explicitly separate from productive/active work.
- Center label: Total recorded time, with a formatted duration. Show active time separately when useful; never label a total that includes breaks as Focus or productive time.
- Legend rows show mode, duration and percentage. Selecting a segment or row highlights it and displays its exact recorded duration; short display rounding must not invent or lose stored time.
- Use the existing saved-record/checkpoint policy for in-progress sessions. Do not introduce per-second database writes merely to animate a Stats chart.

### Quest Stats chart

First inspect the current chart and data queries so the redesign does not silently replace a different metric. Recommended explicit metric: Completed quests by category in the selected period. Daily counts completed occurrences; Main and Side count their valid completed quests using existing history/correction rules. Explain that distinction beside the chart.

The center shows a completion count, not a mixture of XP, time and amounts. Show category names, counts and percentages in the legend. This is the distribution of recorded completions; it is not an overall completion rate or an effort comparison. Many small Daily completions can dominate the chart without representing more effort than one Main quest.

Do not combine completed, missed and pending statuses with Daily/Main/Side slices; those are different dimensions. Keep existing habit-completion rates, time statistics and useful potion-tube trends available under their own labels. This scope updates circular breakdown charts; it does not replace every graph with a compass.

### Empty, boundary and accessibility behavior

- No recorded time/completions: show an unfilled neutral compass and a clear empty message, with no invented slices or misleading 100% fill.
- A single nonzero category occupies the full data ring and remains labeled. Zero-value categories stay visible in the legend without false-sized slices.
- Explain whole-percent rounding if displayed values do not total exactly 100. Derive slice geometry from unrounded data.
- Provide readable text values, semantic labels and selection outlines, so color is never the only cue. Direction letters and decorative artwork should not clutter screen-reader output.
- Grow/reflow the legend and center text for enlarged text and narrow/landscape screens. Keep chart selection available through the legend; do not shrink labels until they fit.

### Phase 4 acceptance

Verify all category colors, distinct red/orange/yellow appearance, period totals, break exclusion from active time, saved-checkpoint behavior, completed Daily occurrence versus Main/Side counts, correction/deletion-history rules, zero/single/tiny slices, selection/needle correspondence, rounding, semantics, reduced motion and responsive layouts. Inspect rendered Quest and Timer previews before packaging. No XP, reward or underlying progress rules change as part of visual redesign.

Gate: user review of both compass charts with representative nonempty and empty periods.

## Phase 5: release gate

Run relevant focused tests, full regression and static analysis. Export an upgrade backup, build using the preserved package/signing identity, verify version/certificate and test an in-place installation. Recheck notification cancellation after deletion, scheduled alerts outside the app, timer layouts, Priority Quest persistence and both compass chart totals together.

Deliver a test APK after Phase 1, a layout review after Phase 2, a Priority Quest test build after Phase 3, compass previews after Phase 4 and the integrated release candidate after Phase 5. Keep main at the accepted version until the relevant test build is reviewed and promotion is authorized. A phase is not complete when its required phone acceptance evidence is still missing.

## Risks and limits

Notification permission, channel settings, approximate alarms, Doze, manufacturer restrictions and Force Stop can affect results. Do not promise every heads-up banner, sound or exact second of delivery. Show the actual available behavior and troubleshooting path. Do not use broad battery exemptions or repeated alarms as a substitute for diagnosing scheduling.

Compact navigation can reduce discoverability and cannot use tiny touch targets. An extra priority card can undo the space savings; keep it compact and the player summary secondary. A pin does not prove work, so no reward boost is attached.

Habit scheduling, achievement titles, personal templates, backup reminders and pace estimates stay outside this execution scope unless explicitly selected later.

## References

- Android Developers: [Notification runtime permission](https://developer.android.com/develop/ui/views/notifications/notification-permission).
- Android Developers: [Notification channels](https://developer.android.com/develop/ui/views/notifications/channels).
- Android Developers: [Schedule alarms](https://developer.android.com/develop/background-work/services/alarms).
- Current implementation: `lib/services/notification_service.dart`, `lib/services/daily_progress.dart`, `lib/screens/reminder_inbox_screen.dart`, `lib/screens/dashboard_screen.dart`, `lib/screens/quests_home_screen.dart`, `android/app/src/main/AndroidManifest.xml`.
- Related proposal: `REWARD_BALANCE_AND_FINAL_FEATURE_PLAN.md`.
