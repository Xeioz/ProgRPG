# Progression update — 1.1.0

Branch: `codex/major-progression-update`, based on `dashboard`.

## Navigation and quests

- Rounded floating rectangular navigation: Quests, Timer, central Create action, Stats, Menu. Gold border and pixel typography retain the existing visual style.
- The bar respects the system gesture area, reserves space below page content, and hides when the keyboard opens. Create opens the quest form as a route and returns to the previous tab.
- Shop is removed. Quest management remains available from each section's pencil and the creation page's management action.
- Daily/Main/Side labels are centered across the screen independently of the pencil. Creation, management and editing share the same quest-type selector; editing uses a framed card and pixel save button.
- Timer and both statistics views use the existing local records. Stats refresh when revisited. Focus pauses on a tab change or opening Create and requires explicit resume; Busy/Open continue. Android Back from a tab returns to Quests. Standalone Timer routes retain their existing end-session confirmation.

## Avatar milestones

Five original static transparent pixel avatars unlock at levels 10, 20, 30, 40 and 50. The existing 500 XP per level remains unchanged: level 10 needs 4,500 total XP; each subsequent reward is 5,000 XP later. This first collection ends at level 50.

Rewards is accessible from Menu and the dashboard. Locked avatars appear as silhouettes, and the dashboard shows XP remaining to the next unlock. Equip an unlocked avatar to use it on the dashboard and profile; the original hero remains selectable. Previously owned avatar cosmetics are retained.

Unlocks happen in the same SQLite transaction as quest or Focus XP awards. Reopening a quest never removes an unlocked avatar; completing it again cannot duplicate ownership. Existing players receive all eligible milestones when their player state loads. No database schema replacement is needed: permanent ownership uses the existing per-profile inventory.

Gold is hidden from quest rewards, dashboard, profile, timers, statistics, notifications and loading tips. Existing balances, historical payouts and reversal accounting remain stored for compatibility. No purchase controls remain in the app.

## Art

The five PNGs are in `assets/avatars/`. See `AVATAR_ART.md` for the exact prompts and generation method. These are cosmetic unlocks with no XP boosts or other gameplay effects.

## Validation

- Flutter 3.47.7 / Dart 3.13.5: static analysis reports no issues.
- All 68 tests passed. After the final Stats-return adjustment, both navigation integration tests passed again and analysis remained clean.
- Added coverage for milestone thresholds, permanent ownership through undo/redo, existing high-level profiles, locked equipment, Focus payout, transactional rollback, profile isolation and hidden-tab Focus starts.
- Navigation and equip flows verified at 320px with 1.3x text and at 390px, including centered headings, system-bottom padding, Focus pause, Busy continuity and Stats refresh after closing Create.
- Rendered previews reviewed in `build/timer-review/` and `build/ui-review/`. The test renderer does not provide all device emoji glyphs; generated avatar PNGs render correctly.
- Windows tests ran through the workspace's short path to avoid a Flutter native-hook quoting issue. Plugin setup reported a Windows Developer Mode requirement for symlinks; analysis and tests succeeded without changing that setting.

Physical Android checks are still needed for gesture insets, keyboard transitions, app-switch/lock-screen timer pausing, notification alarms and performance on the target phone. No GitHub push has been made.

## Android startup packaging fix (1.1.1+6)

The first 1.1.0 APK was built after incomplete plugin setup. Its generated Android plugin registrant was absent, and R8 removed the unreferenced SQLite plugin. This prevents opening local storage, including on a fresh install. Desktop tests use SQLite FFI and did not detect the missing Android registration.

Run `flutter pub get` successfully before building. For Android-only builds on Windows without Developer Mode, set `$env:FLUTTER_WINDOWS = 'false'` in the build shell to skip desktop symlink setup; this does not change global Flutter preferences. Build with `flutter build apk --release`. The Android pre-build check now rejects a missing or incomplete storage plugin registrant.

The corrected APK uses the same local test signing key as 1.1.0, with an increased version code so it can update that installation. No database reset or data deletion is part of this fix.
