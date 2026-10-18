# Phase 3 — readability, accessibility and UI consistency

Candidate: **1.2.1+9**, on `codex/production-readiness-fixes`.

## Changes

- Bundled AppSans for reading text, form fields, labels and controls. PressStart2P remains on major headings and stat numbers. Labels have a 14 logical-pixel minimum; reading text has a 16 logical-pixel minimum. System text scaling remains enabled.
- Brighter muted/error text. Muted text contrast is checked against both canvas and card backgrounds. This is targeted contrast coverage, not a claim that every possible visual state has been audited.
- Shared rounded Material cards, chips, dialogs, button styles and 48-pixel minimum button targets. Navigation labels grow to 14 pixels and reflow into two rows when their available width/text size requires it; Create remains centered in the first row.
- Quest category selectors wrap vertically at large text sizes and no longer shrink text with FittedBox. Category explanations remain in the shared quest editor.
- Progress bars announce a label and percentage; the reusable quest checkbox now uses the native keyboard/focus/checked-state behavior and a minimum 48-pixel target. Chart day targets are widened to 56 pixels.
- Large-text Stats summary cards stack vertically. The ring label is shortened to avoid cramped text; the surrounding section and explanation retain the habit completion meaning. XP progress is labeled as progress within this level.
- Menu profile metadata wraps. Removed duplicate four-column metrics and the static theme pseudo-setting; Stats remains the detailed overview. Edit name uses the normal foreground instead of a destructive red cue.
- Backup instructions prioritize export/restore. The local pre-restore recovery option is expandable and explicitly explains replacement/uninstall limitations. Files remain unencrypted with a 20 MB limit and active-session guard.
- Setup explains habits, XP, avatars, local storage and backups. Edit name uses contextual copy instead of repeating onboarding.
- Realm loading now waits on actual dashboard readiness with a failure message and Retry. Removed fabricated progress, cycling status messages and animation controllers. A failed fetch no longer advances into an empty dashboard.
- Removed unreachable login/register screens, the unused HTTP API client, unused provider authentication/session mutation paths, and direct google_fonts/http dependencies. Legacy database fields and migration/profile restoration remain for existing users. Fonts are bundled and work offline.

## Validation

- Flutter analyzer: no issues.
- Full automated suite: **97 tests passed**.
- Android release build succeeded; signing certificate matches the preserved identity.
- Local artifact: `releases/ProgRPG-1.2.1-phase-three.apk`.

Automated checks cover small portrait widths (320/390), 2× text at 320 pixels, landscape 844×390, keyboard-reduced editor viewports, navigation, full Stats content, timer continuity, avatar equipment, semantic checked/progress states and loading retry. Existing storage, backup, migration, recurrence and reward tests remain in the release gate.

Rendered widget previews are saved under ignored `build/ui-review/` and `build/timer-review/`. Widget rendering does not emulate Android's emoji fonts or system document picker.

The signed release must pass `tools/build-android.ps1`: dependency resolution, analyzer, all tests, APK build and existing-certificate verification. APKs remain ignored local artifacts.

## Device acceptance still required

No physical phone or usable emulator was available. Before merging into main, test installing over the current APK without uninstalling; retained progress and startup; Android font scaling and rotation; TalkBack focus order and announcements; keyboard visibility; document export/restore; and timer/background notification behavior. Automated semantics checks are not a complete TalkBack audit. OEM background restrictions and the original pre-key-change installation cannot be verified here.
