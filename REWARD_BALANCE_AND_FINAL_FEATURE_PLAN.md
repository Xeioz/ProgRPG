# Reward balance and final feature plan

Planning date: October 22, 2026.
Baseline: ProgRPG 1.8.1+18, approved main branch update.
Status: planning document only. No app logic, storage, XP values or reward requirements are changed by this document. The current APK remains under user testing.

## 1. Product direction

ProgRPG should reward recorded progress and make the next useful action clear. Strictness means predictable eligibility, consistent history and protection against duplicate payouts. It does not mean punishment for rest days or making every achievement harder.

Keep XP, levels, existing avatars and progress badges. Do not add a shop, extra currencies, equipment stats, random drops, reward expiry or XP deductions for missed habits. Proposed titles are cosmetic and must not generate more XP.

The system can verify its own records and elapsed time; it cannot prove that a self-reported task was meaningful or that a running timer represented concentration. Do not present personal tracking as independently verified work.

## 2. Verified current reward behavior

| Area | Current behavior |
| --- | --- |
| Quest completion | Easy: 30 XP; Medium: 75 XP; Hard: 150 XP. |
| Focus sessions | Less than five whole active minutes: no Focus XP. Otherwise, floor(whole active minutes x 2.5). A continuous 5-minute session earns 12 XP; 10 minutes earns 25; 30 minutes earns 75; 60 minutes earns 150. |
| Pauses and breaks | Excluded from active Focus reward time. Busy and Open sessions do not earn session XP. |
| Levels | 500 XP per level. Player level is floor(total XP / 500) + 1. |
| Avatars | Existing cosmetic unlocks at levels 10, 20, 30, 40 and 50. Ownership remains permanent after corrections or XP reversal. |
| Completion corrections | Invalidated completion XP is reversed; eligible recompletion restores the original award instead of repeatedly adding another reward. Daily eligibility is per occurrence/date. |
| Existing badges | First Step: positive quantity progress; Project Finisher: one completed Main quest; Focus Apprentice: 60 recorded Focus minutes; Consistent Adventurer: Daily completion on seven distinct dates. Existing badge ownership is permanent. |
| Planning actions | Editing targets, writing reflections, equipping cosmetics and linking a quest do not independently award XP. |

Focus reward values are versioned. These examples describe the current progression policy; legacy saved sessions retain their existing handling.

### Two legitimate reward sources

A linked Focus session may earn session XP and also bring an eligible quest to completion, earning its separate completion XP. That is the existing design, not a duplicate payout. For example, a 30-minute Focus session can earn 75 session XP and complete a Medium quest for another 75 XP. Repeated session-end commands must never award either component again.

Do not silently remove this combined reward or change rates during final UI polish. First audit realistic workflows and agree whether the current balance needs adjustment. Preserve existing earned balances if future rates change.

## 3. Agreed fairness rules to preserve

1. A completion award belongs to a particular quest or Daily occurrence. Duplicate taps, retries, restore and timer recovery cannot create extra awards.
2. Pauses and breaks cannot inflate active effort or Focus XP. Minutes/hours quests use linked timer contributions; pages, repetitions and other self-reported units remain ordinary quantity logs.
3. Reopening, correcting or raising a target can invalidate completion XP. Recompletion restores the original eligible award. Difficulty edits cannot inflate a previously awarded completion.
4. Deleting a quest preserves the existing earned XP/reward/history rules. Do not add automatic XP deductions on deletion.
5. Already-earned cosmetics remain permanent, while displayed progress toward unearned rewards follows corrected records.
6. No XP for creating more quests, editing targets, adding notes, writing reviews, claiming cosmetics or changing a schedule.
7. Rewards must explain their threshold and what counts. A locked reward should distinguish completed records, active time and distinct dates.
8. Do not introduce daily XP caps, inactivity penalties or expiring rewards without a separate explicit decision.

## 4. Proposed reward improvements

### Phase R1: clearer reward progress and a balance audit

First inspect which progress indicators already exist in Rewards and improve only missing or unclear information. Show the next avatar threshold, the remaining levels/XP and the requirements/progress for locked badges. Retain the themed unlock feedback and reduced-motion behavior; do not repeatedly celebrate the same unlock after refresh or restore.

Audit short and long Focus sessions, linked Focus plus completion rewards, multiple Daily quests, midnight boundaries, target/difficulty changes, corrections, deletion and restore. Session fragmentation can change rewards because each session has a five-minute minimum and integer rounding; explain that behavior and decide separately if it needs adjustment. Do not change it merely to make grinding harder.

Acceptance: every displayed requirement agrees with storage; duplicate activity cannot pay twice; a previously unlocked cosmetic survives corrections; new UI does not invent bonuses or alter existing balances.

### Phase R2: three optional achievement titles

These are proposals, not current titles or replacements for existing badge rules.

| Proposed title | Eligibility | Integrity rule |
| --- | --- | --- |
| Quest Finisher | 10 distinct completed Main quests | Count each quest ID once. Reopening/recompleting the same quest cannot increase the count. Use retained parent completion records when a completed quest has been deleted. An eligible completion must still be valid at first grant. |
| Focus Adept | 10 accumulated active Focus hours | Use exact recorded active milliseconds, not session counts or rounded display values. Exclude Busy/Open, breaks and pauses. |
| Habit Veteran | Daily quest completion on 30 distinct local dates | Each date counts at most once, regardless of the number of quests. With future schedules, only scheduled occurrences qualify. These dates need not be consecutive. |

Offer one optional equipped achievement title below the profile name while keeping the level number visible. Keep it distinct from existing level-based rank labels. Equipping or unlocking grants no XP. Grant each title once, retain ownership, include it in backups and evaluate existing eligible history on upgrade. Historical qualification may unlock silently during migration/restore rather than replay celebrations.

Do not introduce minimum quest duration or mandatory milestone counts for Quest Finisher: the existing records do not prove task difficulty. Distinct quests reduce one reward loop but cannot prevent a user from inventing trivial projects. State this limitation honestly.

Acceptance: threshold-minus-one/exact/above-threshold tests; distinct IDs/dates; deleted completed quests; invalidated completion before grant; migration; duplicate refresh; backup round trips; permanent ownership; profile display at large text sizes.

## 5. Habit Schedule remains a separate proposal

The initial scope is Every day or Selected weekdays for Daily checkbox and quantity quests. Existing quests migrate to Every day. New quests use the selected schedule from creation; edits to existing schedules take effect tomorrow and must say so before saving. Require at least one day.

- Only scheduled occurrences count toward obligations, misses and completion percentages. No scheduled quests means a rest-day/empty state, not 0% productivity.
- Show today's scheduled habits; keep others available in Manage with their next scheduled day.
- Preserve historical dates, targets, schedules, rewards and completion results when a schedule changes. Tomorrow-effective edits cannot erase an unfinished obligation today.
- A linked timer spanning midnight records effort on both dates. Quantity contributions require an eligible scheduled occurrence. Unscheduled effort still remains time evidence.
- A future per-habit streak would count consecutive scheduled occurrences. This is a separate display/metric proposal: do not silently reinterpret the existing overall streak.
- Weekly targets and badges must use the same definition of an eligible Daily occurrence. Calendar project deadlines remain distinct from recurring habit schedules.

This requires coordinated migration, reconciliation, statistics, UI, timer and backup work. It is not a small visual adjustment and should have its own branch and test release if selected.

## 6. Additional ideas, ranked by usefulness

### A. Pinned next action - strongest small addition

Refined proposal: **Priority Quest**. The user explicitly chooses the quest or unfinished Main milestone that needs attention. Surface one compact pixel-framed panel below the player summary and above the quest sections. No new quest copy, new XP or separate completion state. Include the preference in backups.

The panel shows the quest title, its parent project when a milestone is selected, deadline context when available, the current amount or completed-stage count, and the selected next action. Use Start linked timer and View quest actions; show View active timer when starting would conflict with an existing session. A milestone selection links the timer to its existing parent quest: do not imply that the current timer storage measures time for an individual stage.

Add Pin as priority in quest details and an accessible action on eligible milestone rows. Replacing an existing pin requires a short confirmation naming both items; Change priority and Unpin stay available. Do not rely on long-press as the only way to discover the action. Pinned Main/Side quests remain selected across days until completion, deletion or explicit replacement. A pinned Daily quest refers to today's occurrence and expires at the local day boundary; it must not silently select tomorrow's fresh occurrence. Future scheduled habits should only be selectable for an eligible occurrence today.

When the selected milestone completes or is deleted, clear the pin and offer Choose next action. Do not silently select another milestone. Completion/reopening still follows the existing quest rules; reopening does not automatically restore an old pin. Reference stored IDs so edits update the card without copying history. Reconcile invalid references after restore, migration or deletion. Unpinning must never stop a timer or discard its effort.

Why: the app records a lot of information; a single chosen next action helps translate it into work. Risk: the dashboard is already dense. Use one compact panel and avoid automatic priority guesses or an additional task list. Keep other due/overdue quests discoverable even when a long-term project is pinned. Selecting a priority is an intention, not evidence that the work was performed.

Difficulty, importance and urgency are different concepts. The current `TaskPriority` values are presented as Easy/Medium/Hard and drive completion XP; do not reuse that field for importance. Main is a quest category, not an automatic importance ranking. A short Side task due today may need attention before a difficult Main project. First release: an explicit manual pin plus existing deadline information, without adding another priority-level selector or automatic ranking model.

Acceptance: one active pin; confirmation before replacement; no XP for pin/unpin; existing rewards unchanged; no duplicate completion state; correct parent/stage progress; active timer conflicts; edited titles and deadlines; completion, reopening and deletion; Daily midnight expiry; local-date/time-zone reconciliation; backup restoration with missing IDs; landscape and large text. Empty state should invite Choose priority quest without forcing a selection.

### B. Personal quest templates - useful for repeated setup

Allow Save as template and an optional Duplicate quest action. Reuse title, details, difficulty and compatible tracking configuration. New copies start with zero progress, pending completion and no reward, timer link, notes/history or weekly target. For one-off quests, clear deadlines by default and ask the user to choose a new date. Templates themselves grant no XP.

Why: supports routines beyond the six built-in examples. Risk: duplicates can clutter the list and encourage unnecessary quest splitting. Keep templates user-managed; do not automatically generate many quests. Implement after schedules if schedule fields are likely to change the template format.

### C. Backup freshness reminder - reliability improvement

Show the date of the last successful manual export and an optional, dismissible reminder after meaningful new activity. Open the existing backup workflow; do not claim that saving inside the app protects against uninstall/device loss. Track only an export that actually completes, and explain that exports are local files without cloud sync.

Why: the product stores substantial personal history offline. Risk: repeated reminders become noise and the indicator can imply protection when the exported file has been moved/deleted. Label it Last export, not Data secured; keep it opt-in and avoid adding background permission requirements just for this feature.

## 7. Recommended release decision

1. Finish user acceptance of 1.8.1 and fix confirmed defects first.
2. Review reward clarity and existing progress indicators. Keep the current XP formula unless the audit demonstrates a concrete imbalance.
3. If time permits only a small addition, choose Pinned next action. If recurring every-day obligations are the main usability problem, choose Habit Schedule instead and allow the larger testing effort.
4. Add the three cosmetic titles only after agreeing their criteria and retention rules. They are motivational polish; scheduling and next-action clarity address tracking behavior more directly.
5. Defer personal templates and backup freshness reminders if they threaten final acceptance. Keep shops, social ranking, cloud accounts, new currencies and equipment systems outside this release.

Documentation approval does not authorize implementation of every idea in this backlog. Select one coherent next scope after current APK testing.

## 8. References from existing applications

Research date: October 22, 2026. These are official product/help descriptions, not a claim that their apps were installed or usability-tested during this review. The adaptations below are design recommendations for ProgRPG, not measured retention outcomes.

| Product | Documented pattern | Proposed adaptation |
| --- | --- | --- |
| Todoist | Its Today guidance recommends identifying important tasks and using priority to make them prominent. | Keep deliberate selection visible near the top. Use one Priority Quest initially, rather than copy its complete priority system. |
| TickTick | Its official changelog documents pinning important tasks to the top and an urgency/importance matrix. | Keep importance distinct from deadlines and XP difficulty; manual pinning can solve the immediate problem without a new matrix page. |
| Amazing Marvin | Super Focus Mode displays one task at a time and can show a session timer and progress. | Carry the selected Priority Quest into the existing linked timer flow. Do not add another timer or automatically start it. |
| Strides | It distinguishes habits, numeric targets, averages and milestone projects, and describes pace against a target date. | Show evidence suited to the selected quest: quantity for numeric targets, stage counts for milestones and deadline context. Do not turn all projects into time percentages. |

Official sources:

- Todoist, [Plan your day with the Today view](https://www.todoist.com/help/todoist/get-started/plan-your-day-with-the-today-view-UVUXaiSs).
- Todoist, [Set a priority](https://www.todoist.com/help/articles/set-a-priority-in-todoist-Wy82Jp).
- TickTick, [Official changelog](https://ticktick.com/public/changelog/en.html).
- Amazing Marvin, [Super Focus Mode](https://help.amazingmarvin.com/amazing-marvin/super-focus-mode-sfm).
- Strides, [Goal and habit tracking](https://www.stridesapp.com/?itemName=Strides) and [Help Center](https://www.stridesapp.com/help/).

### Optional later improvement: pace for dated numeric targets

For a cumulative quantity goal with a deadline, show an understandable remaining amount per remaining local day, with the day-count convention stated. Example: 40 pages remaining over four available days means an average of 10 pages per day. This is a planning estimate, not a promise or extra XP condition. Do not apply linear pace to checklist stages with unknown effort, Daily quantities that reset, or projects without a meaningful total. Defer this until the Priority Quest flow has been tested.

Recommended sequence from this research: Priority Quest first; Habit Schedule if daily recurrence remains a practical problem; reward clarity/titles after the balance audit. Personal templates, backup freshness and numeric pace remain optional later items.

## Evidence inspected

- `lib/models/progression_policy.dart`: quest rewards and current Focus XP formula.
- `lib/providers/gamification_provider.dart` and `lib/models/avatar_reward.dart`: level and avatar threshold mapping.
- `lib/services/local_progress.dart`: reward accounting and permanent avatar ownership.
- `lib/services/weekly_progress_storage.dart`: existing badges and weekly metrics.
- `PHASES_FIVE_SIX.md` and `FINAL_QUEST_MANAGEMENT.md`: accepted progression/deletion behavior and validation limits.
