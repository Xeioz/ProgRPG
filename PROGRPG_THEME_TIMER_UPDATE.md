# ProgRPG theme and Focus update — 1.3.0+11

## Shared interface

The Android launcher label, Material app title, loading screens and dashboard brand are ProgRPG. The package ID and database filename stay unchanged so existing installations retain their identity and data.

The dashboard has a centered, fixed ProgRPG header with the same bronze stepped frame as the floating navigation. Narrow/large-text layouts place the three actions on a second row. The header remains fixed while quests scroll.

Shared RPG borders now style feature-page headers, native Material cards, chips, action buttons, dialogs and sheets. PixelCard uses the same layered parchment/bronze frame as the dashboard. Stats, Timer setup, Rewards, Menu, quest creation/editing, history, reminders, backup and profile flows retain readable text and system scaling. Menu now has a fixed themed header.

## Timer rules

- New Focus sessions pause on interruption by default. The setup switch is **Continue Focus in background**, off by default. An explicit opt-in persists the existing wall-clock behavior for that session.
- Default Focus pauses on app interruption/screen lock and never auto-resumes. On reopen it recovers paused and excludes time away. Rotation changes presentation without restarting or pausing the session.
- Existing sessions retain their stored strict/background setting and reward policy. No active session or history is silently converted.
- Running sessions show a dedicated timer view with a large responsive countdown and essential controls. The shell navigation is hidden for running Focus, Busy and Open. Pause or Break restores it; Back from a running timer pauses first.
- Portrait and landscape have separate layouts. Normal landscape places the large clock/progress beside the controls and requests Android immersive mode. Pausing, ending, returning to portrait or disposing the page restores system bars. System-bar behavior still needs Android-device verification.
- Session completion uses active time divided by the session target. Breaks and pauses do not advance it. Open-ended sessions show elapsed time with no fabricated percentage. Timed breaks show their separate remaining time while preserving session progress.
- Break selection can scroll and uses the available sheet height in landscape. Short displays and large text can scroll instead of clipping essential controls.
- Active recovered sessions open on the Timer tab; default recovered Focus still requires manual Resume.

The existing per-second display projection, 15-second checkpoints, transactional single payouts and reward policies remain. Android can terminate the process without a final lifecycle callback; the most recent uncheckpointed foreground interval can be lost (typically up to 15 seconds with healthy IO). Recovery never treats the entire time away as default Focus activity.

## Validation and release acceptance

Analyzer: clean. Automated suite: **100 tests passed**.

Validation includes storage/reward/migration regressions, default Focus interruption and recovery tests, background opt-in, navigation hiding/restoration, same-session rotation, fixed centered branding, 320/390-pixel portrait, 844x390 landscape, large text and keyboard layouts. Rendered page previews are inspected locally.

No physical phone or usable emulator is connected. Verify Android launcher naming, actual screen lock/app-switch/call interruptions, process-kill recovery, system-bar restoration and notification delivery on a device. Widget tests cannot establish OEM lifecycle or background restrictions. Main is not promoted by this update.
