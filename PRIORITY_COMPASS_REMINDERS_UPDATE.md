# ProgRPG 1.9.0: Priority Quest, navigation and compass statistics

Date: October 22, 2026. Branch: `codex/priority-compass-reminders`.

## 1.9.1 chart refinement

Following phone review, cardinal letters and displayed percentages were removed. Quest counts now appear directly on their colored ring segments. The total appears once inside the circle, in larger gold type. The category list explains completed Daily occurrences and completed Main/Side quests. Timer segments use short durations rather than raw milliseconds, with full recorded-time detail retained below. Tiny segments leave values in the detail list to prevent overlapping labels. Category colors, underlying totals, tap selection and tracking calculations are unchanged.

Moving Home to the center navigation position remains a proposal awaiting the user's decision; this patch does not rearrange navigation.

Reminder test fixtures now use a relative future baseline because the notification plugin validates scheduled instants against the real wall clock.

Refinement verification: 13 targeted reminder/chart/timer-layout tests passed, including 320-pixel, 390-pixel, landscape and enlarged-text configurations; Flutter analyzer reported no issues. The other 12 priority/inbox/navigation checks passed in the preceding focused run (its four reminder failures were the fixed-date fixture issue corrected above). Android delivery acceptance remains pending.

Test APK: `releases/ProgRPG-1.9.1-chart-refinement.apk`. Package `com.example.progress_tracker`, version 1.9.1/code 20 and the existing signing certificate were verified after the final build. File checksum is supplied in the neighboring `.apk.sha256` file.

## Delivered scope

### 1. Android deadline reminders

Main and Side quests retain one reminder 15 minutes before their deadline. Daily habits do not receive deadline reminders. New short-deadline quests receive one immediate due-soon alert. Completion, deletion and deadline changes cancel or replace obsolete registrations.

The Reminders page includes an expandable Phone Reminders panel with app permission, channel state, exact/approximate timing, pending Android registration count, next reminder and last scheduling attempt. Actions open Android notification/channel settings, request notification or precise-alarm access, show an immediate test, schedule a one-minute test and copy diagnostics. Approximate alarms may arrive late.

Notification payloads identify the quest and profile. Tapping a quest reminder opens its progress page after startup initialization. Missing or inaccessible quests produce a safe fallback message. Opening a notification never awards progress or XP. An active timer is paused before leaving it for the quest.

Scheduling operations are serialized. A bounded device-only ledger records registration/immediate/error state by profile, quest and deadline. Permission failures are surfaced without preventing task saving. Restore resets this device ledger and rebuilds registrations. The existing native reboot/update receivers and bundled reminder chime are retained.

Important delivery boundary: a successful Android registration is not a delivery receipt. If a previously registered alarm has passed and disappeared, the app cannot distinguish a dismissed notification from a lost alarm. It avoids replaying that known registration. Previously blocked or never-registered reminders can catch up once while the deadline remains future. This favors avoiding repeated alerts; actual delivery must be checked on a phone.

### 2. Dashboard and centered navigation

The fixed top header keeps its own layout space. The player card retains Today and XP, with secondary player metrics behind Player stats. The bottom pixel navigation is centered, capped at 340 logical pixels, with transparent surrounding space. All five destinations retain at least 48-by-48 logical-pixel targets. Enlarged text uses a selected-page label with labeled icon targets to avoid an oversized two-row navigation bar. Scroll content includes bottom clearance.

### 3. One Priority Quest

Choose an existing unfinished quest or unfinished Main milestone; creating a pin does not duplicate the quest. Replacing a pin requires confirmation, and stale replacement requests are rejected. The card shows current task progress, deadline and optional next milestone, with linked-timer, details, change and unpin actions.

Main/Side priorities persist across days. A Daily priority expires at the next local day. Completing or deleting its source clears the pin; reopening the completed task does not resurrect it. Unpinning removes only the preference and does not stop a timer. The reference is stored in existing per-profile metadata, included in backup, and validated on restore/read. No database schema migration is required.

### 4. Pixel compass charts

Quest distribution uses completed Daily occurrences (blue), Main quests (red) and Side quests (yellow) in the selected period. It measures completion counts, not effort or productivity. Daily pending/missed/completed results remain separately visible.

Timer distribution uses recorded Focus (blue), Busy (red), Open (orange) and Break (yellow) time in the selected period. Pauses are excluded; break time is explicitly included. Existing time history and daily graphs remain available.

Both charts use an original stepped pixel rim, cardinal directions and selection needle. Tap a segment or labeled legend to inspect it. Percentages are rounded for display; segment proportions use original totals. Zero-data and single-category states are supported. Labels and counts supplement colors. There is no decorative spinning animation.

## Automated verification

Tests cover permission/channel failure, UTC alarm times, precise/approximate modes, one-minute test retention, duplicate suppression, catch-up, alarm cancellation and launch payload validation. SQLite tests cover pin replacement, current titles, daily expiry, completion/reopen, milestone and parent deletion, backup/restore and malformed references. Widget tests cover pin selection, linked timer/details navigation, unpinning, 48-pixel navigation targets, chart selection, empty/single-category data and period navigation. Layout configurations include 320 and 390 pixel portrait widths, 844-by-390 landscape and text scaling up to 200 percent.

Desktop tests exercise scheduling through a mocked native notification channel; they do not establish notification delivery or sound playback on Android hardware.

Verified on October 22, 2026:

- Full regression suite: 201 tests passed.
- Final focused suite: 25 tests passed, including notification-tap routing to the correct quest and safe rejection of another profile's quest.
- Flutter analyzer: no issues found.
- Rendered dashboard and compass captures inspected; portrait, large-text and landscape layout tests passed.
- Release APK built successfully: `releases/ProgRPG-1.9.0-priority-compass-reminders.apk` (arm64-v8a, armeabi-v7a, x86_64).
- APK metadata verified: `com.example.progress_tracker`, version 1.9.0, version code 19.
- APK signature verified against the existing certificate: SHA-256 `b98301f0e74685247729cbe4b12b2bd1335bcecf0adbb4a3519f12a945084633`. A separate APK file checksum is supplied beside the APK.
- Physical-phone notification and upgrade acceptance: pending the user's test.

## Phone acceptance checklist

1. Install the signed update over the previous APK; retain saved progress.
2. Open Reminders, expand Phone Reminders, allow notifications, and check the quest channel is enabled and audible.
3. Show the immediate test. Schedule the one-minute test, leave the app normally, and record arrival time. Repeat with the screen locked. Approximate timing can delay delivery.
4. Create Main/Side deadlines more than 15 minutes away, then test edits, completion and deletion. Confirm only the current reminder remains.
5. Deny then re-enable notifications; test the one-time catch-up before the deadline. Repeat with the channel disabled. Record precise-alarm permission state.
6. Tap a notification while open and after normal app closure. Confirm the correct quest opens and progress does not change. Test a deleted quest's old notification.
7. Reboot with a future reminder and check delivery. Distinguish removing from Recents from Android Force Stop, which can prevent scheduled app work until the app is opened again.
8. Test priority replacement, next-day Daily expiry, backup/restore and unpinning during a timer. Check portrait, landscape, keyboard and large text layouts.

## Deliberately unchanged

XP/reward formulas, reward catalog, shop removal, strict time tracking, interruption-sensitive Focus defaults and existing weekly targets/reviews. Reward expansion and Habit Schedule remain proposals, not features in this release.
