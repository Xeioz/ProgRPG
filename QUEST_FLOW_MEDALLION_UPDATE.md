# ProgRPG 1.11.0 — Quest flow and medallion refinement

Date: October 23, 2026. Branch: `codex/quest-flow-medallion-refinement`.

## Home and navigation

The fixed header plus remains the global Create quest action. The duplicate button between the header and player card is removed; contextual creation actions in empty quest sections remain.

Main missions now show their parent goal, mission title, description, real quantity or milestone progress where configured, deadline, XP and a details/progress affordance. Checkbox missions retain their completion control. A lone Main card is centered within a maximum 500 dp width; a lone Side card is centered within a maximum 400 dp width. Multiple cards remain horizontally browseable, with a vertical Main layout for enlarged text.

Stats, Menu and Timer no longer reserve an opaque bottom SafeArea above the root floating navigation. Scrollable content paints behind the navigation's outer margins and retains bottom clearance so the last item can be reached. The navigation box itself stays opaque for readability. Running and landscape active timer presentation remains unchanged.

## Completed Daily quests

A successful completion leaves its card in the active list until the existing 1.1-second XP animation finishes. The card then moves into the collapsed **Completed today** section. Expanding that section supports review and reopening through existing controls. No task or earned history is deleted by this presentation change. The next local day restores pending Daily quests through the existing daily reconciliation. Initially loaded completed cards do not replay XP animations.

## Completion history

A ruled pixel logbook replaces the history glyph previously resembling Refresh. History has Daily, Main and Side category selectors. Daily history queries the per-day `daily_entries` title snapshots, retaining previous completions after resets and quest deletion. Main and Side history queries completed tasks of the selected type. Filtering precedes pagination and all queries enforce current-user ownership. Request generations prevent a slower response from an earlier selected category replacing the new category. Main/Side history continues to represent retained completed tasks; this release does not introduce an independent archive for deleted Main/Side quests.

## Timer linking and continuation

Selecting or initially opening a minute/hour quantity quest fills its countdown from `target - quantity`. The current task is re-read before starting, including Daily reconciliation, so stale totals or midnight cannot silently reuse an old remaining target. Fractional hours and minutes retain millisecond precision. Non-time units and checkbox/milestone quests retain manually chosen durations; no guessed conversion is made.

Linked time targets use Focus or Busy countdowns. Choosing a time quest while Open is selected switches to Focus, and Open is unavailable while that time link is selected. The UI explains this. One countdown is capped at 180 minutes; longer outstanding targets use successive blocks. Completed time targets cannot start another linked countdown until they have remaining progress again. Removing the link restores a normal 30-minute setup.

**Continue activity** on a saved ended session creates a new session with the previous mode, label, sound, background preference and still-valid quest link. For a time quest its fresh outstanding target takes precedence. For an unlinked countdown the remaining duration is rounded up to whole minutes, with a one-minute minimum; a completed countdown can be repeated with its original duration. A completed session is labeled **Repeat activity**. A missing linked quest requires a new selection rather than silently recreating or relinking it.

Old session identifiers, recorded time, contributions and paid rewards are preserved. New sessions start at zero elapsed time and reward only newly recorded effort. Paused sessions continue to use **Resume** within their original session. Break time does not advance quest quantity.

## Medallion charts

Both chart sections use a dynamic pixel medallion based on the selected C reference: stepped gold bezel, dark center, highlighted total and numbers inside sufficiently large segments. Compass ticks, directional letters and needle decoration are removed. Compact unboxed category rows retain 48 dp tap targets and detailed selected-category text; very small segment values remain available there. Empty and single-category data are supported. Quest colors remain Daily blue, Main red and Side yellow. Timer colors remain Focus blue, Busy red, Open orange and Break yellow. Chart segments reflect actual filtered records, not a static generated image.

## Verification and device checks

New regression coverage checks completion animation and folding, same-day reopening, next-day reset, centered single Main/Side cards, category separation, retained Daily snapshots, pagination, user isolation, fractional targets, sub-minute continuation, three-hour blocks and idempotent rewards across separate sessions. Existing navigation, notification, layout, backup, timer and progression tests also run.

Physical-device testing is still needed for the final visual preference, real Android notifications/audio and lifecycle behavior. A successful desktop widget test does not establish those device results.

Verified: all 208 regression tests passed. The focused flow/design/navigation run passed 14 tests, including narrow layouts, landscape and 200% text scaling.

Release verification: static analysis found no issues. The signed APK is version 1.11.0 (22), package com.example.progress_tracker, with the existing certificate fingerprint b98301f0e74685247729cbe4b12b2bd1335bcecf0adbb4a3519f12a945084633. APK SHA-256: 4c88868f623541b5a439b9df17d82e0364398a54d04d0c297c37d2d061924be0. Local artifact: releases/ProgRPG-1.11.0-quest-flow-medallion.apk.
