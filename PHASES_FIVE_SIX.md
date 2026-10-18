# Phases 5–6 — Linked effort and weekly progress

Version: **1.6.0+15**. Test branch: `codex/phases-five-six-progress`.

This builds on the accepted Phase 4 work. Main is unchanged while the new APK is tested.

## Phase 5: connect time to progress

- Timer setup has **Link to a quest**, searchable pending quests, Change and Remove actions. The picker loads 100 results at a time.
- Full quest pages have **Work on this quest**, opening a timer with that quest selected. A standalone timer owns Focus visibility while its route is open; the underlying dashboard cannot pause it merely because the dashboard's Timer tab is not selected.
- A session's link is fixed when it starts. Recovery retains the same attribution. Existing active sessions keep their original link.
- Focus, Busy and Open record **active time**. Pauses and breaks do not advance quantity. The existing strict Focus default, background opt-in and checkpoint behavior remain in place.
- Ended/completed linked sessions add an effort entry to quest history and a Recorded Effort summary by timer mode.
- Quantity quests using `minute`, `minutes`, `min`, `mins`, `hour`, `hours`, `hr` or `hrs` advance automatically on session end. Matching is case-insensitive when interpreting units. Converted quantities are rounded to two decimal places; exact milliseconds remain in effort records.
- Other units such as pages or repetitions record effort without inventing an amount. Checkbox quests and milestone stages still need explicit completion.
- Time is split across local dates using the timer's existing daily records. A Daily time quest can therefore receive contributions on both sides of midnight, against each date's saved target.
- A deleted quest, changed tracking method/unit/recurrence, or cancelled Daily occurrence does not receive an incompatible quantity entry. The ended session retains its effort attribution.
- Session end, timer reward, contribution records and eligible quantity completion reconcile in one SQLite transaction. Repeated end/recovery commands cannot duplicate a contribution or payout.
- Correcting/deleting an automatically generated quantity entry recalculates quest XP through the existing correction flow. It does not change measured timer effort or cause the timer to apply itself again.
- Focus XP follows the existing policy. Quest completion XP remains a separate, reversible completion award. Linking itself creates no extra timer XP. Busy and Open still earn no session XP.
- Avoid manually logging the same time that an automatically linked time quest will receive.

## Phase 6: weekly targets, reviews and cosmetic achievements

Open **Weekly Progress** from Menu, or **Weekly targets & review** in Quest Progress Stats.

### Targets and evidence

- Weeks run Monday–Sunday in local time. Navigate past/current/future weeks and return with This week.
- Plan Focus minutes, Daily completions, Main/Side completions, completed milestone stages, or a particular quantity quest's amount.
- One target is allowed per global metric or per quantity quest per week, with a maximum of 20 targets. Amounts use the existing positive-number/two-decimal validation; completion counts use whole numbers.
- Targets reflect recorded activity for the selected week, including activity before the target was created. They do not change the underlying quest target.
- Current and future targets can be edited/removed. Past targets are read-only. Progress corrections can update historical results; targets are not frozen achievement claims.
- Copy previous week targets brings forward missing targets without replacing existing plans. Incompatible or deleted quantity quests are skipped. Revisions reset for the new week.
- Quantity targets protect their quest's unit/tracking/recurrence from later incompatible changes, even when no quantity entries exist yet.
- The week summary separates Focus minutes, Daily completions/scheduled occurrences in elapsed days, Main/Side completions and milestone counts.
- Previous-week totals provide context. The current week is explicitly partial, while the previous comparison covers a full week. Running timer totals use saved checkpoints.
- Measurable progress stays separate by quest. Different units are never added together into a meaningless overall amount.

### Reflection

- Wins, Blockers and Next step fields support up to 2,000 characters each. At least one field must be nonempty.
- Current and past reviews can be edited, with optimistic revision checks to prevent stale overwrites. Future weeks cannot be reviewed before they start.
- Saving a reflection or changing a target grants no XP. Reviews are local and included in backups.

### Progress badges

Four permanent cosmetic achievements appear in Weekly Progress and Rewards:

1. First Step — record a positive quantity contribution.
2. Project Finisher — complete a Main quest.
3. Focus Apprentice — record 60 active Focus minutes.
4. Consistent Adventurer — complete Daily quests on seven distinct dates.

Badges are derived from stored activity and granted idempotently. Existing activity can qualify after upgrading. Once earned, badges remain collected through corrections, like existing avatar ownership. They have no additional XP, claim action or shop price. Target changes and reflection writing cannot farm rewards.

## Data and release behavior

Schema 9 adds timer attribution/contributions, weekly targets/reviews and progress badges. It does not alter legacy timer reward policies. Existing quests, milestones, quantity history, timers, XP and avatars remain intact.

Backups export schema 9 and accept schemas 5–8 through in-memory migration. New records are validated for ownership, attribution relationships, known metrics/badges, local Monday week keys and revision/value constraints. Restore still writes a recovery copy and reserves archived quest IDs, including linked effort and weekly targets. Older APKs do not understand schema 9; preserve a pre-update backup if you need to return to an older build.

The APK retains `com.example.progress_tracker` and the preserved signing certificate. Build outputs and private signing files are excluded from Git.

## Validation and phone acceptance

Validation: **144 distinct automated tests passed** across the full regression suite and a focused rounding check. Static analysis is checked before packaging, and the release APK uses the preserved signing identity.

Automated coverage exercises linked time conversion, midnight splits, break exclusion, duplicate end calls, deleted/incompatible quests, reversible completion XP, route visibility, target revisions, read-only past plans, copying, review edits, cosmetic badges, schema 8 upgrade/import, backup round trips and small/enlarged-text/landscape UI flows. Rendered planning, reflection and timer previews are inspected before delivery.

Test on your phone:

1. Install over 1.5.0 and confirm existing progress and milestone data remain intact.
2. Create a time-based Daily quantity quest, link a short Busy/Open session and end it. Check its automatic amount, effort summary and history. Do not also log that time manually.
3. Link a pages/checkbox/milestone quest and confirm it gains effort without automatic completion or fabricated quantities.
4. Start Focus from a quest page. Verify Pause/Resume, default interruption pause, explicit background continuation, landscape presentation and session-end feedback.
5. Set a weekly Focus target and quantity target. Log/complete work, then verify the targets and separate units. Correct an entry and verify recalculation.
6. Write and edit a weekly review with the keyboard open. Navigate weeks, copy targets forward and confirm old plans are read-only.
7. Check earned/locked progress badges and existing avatar equip behavior.
8. Export and restore a new backup. Test actual Android alerts, sound and an interruption/reopen on the device.

Desktop tests cannot establish physical-device installation, notification/audio delivery or Android lifecycle behavior. Those remain part of your APK test.
