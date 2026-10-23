# ProgRPG 1.10.0: approved pixel icons and centered Home

Date: October 23, 2026. Branch: `codex/pixel-icons-home-navigation`.

## Navigation and creation

The bottom destinations are Timer, Stats, Home, Calendar and Menu, in that visual order. Home remains the initial screen and Android Back destination. Its internal page identity remains stable; a restored active timer still opens Timer. The center house icon opens Home rather than creating a quest. A labeled Create quest button near the top of Home opens the existing Daily/Main/Side form and refreshes Home on return. A fixed plus shortcut in the Home header remains available after scrolling; both creation actions share a guard against duplicate route opening.

Calendar is a persistent destination with retained month/filter selection and a reload on return. Its lists include clearance for the floating navigation. The duplicate calendar shortcut was removed from the Home header. Stats refreshes when revisited. Leaving a running timer still pauses it; running and landscape-active timers retain the existing immersive presentation. The paused landscape Pages menu uses Home, Calendar, Stats and Menu.

## Icon family

The approved image concept was converted into a transparent production atlas: house, hourglass, rising bars, calendar, gear, plus, Daily checklist, Main sword/banner, Side question scroll, Rewards chest, XP star, streak flame, bell, profile, pencil, trash, play, pause, stop and back. Rewards and Side Quests use distinct silhouettes. The original blue Daily/red Main/yellow Side visual identities are retained.

The atlas is decoded once per process (approximately six megabytes of decoded RGBA pixels). Explicit per-icon alpha bounds prevent neighboring sprites from being clipped into controls. Drawing preserves aspect ratio and uses nearest-neighbor filtering. Neutral inactive colors and disabled opacity are applied without changing the stored assets. Existing control tooltips, semantic labels, click behavior and button hit areas remain intact. Directional, refresh, pin, lock and other supporting app controls use small pixel glyphs. Native Android permission dialogs, notification system UI and framework-owned picker controls remain platform UI.

Both the illustration and atlas are original generated assets based on the user's approved reference, not extracted Minecraft assets. The chart design has not changed in this update; the chart concept choice is separate from icon approval.

## Launcher

The launcher uses three ascending gold platforms with a cyan flag. Existing Android mipmap densities are regenerated, adaptive foreground art is padded for mask safety, and the Android themed-icon and notification-status silhouettes follow the same steps-and-flag motif. The profile, signing identity, database schema and saved progress are unchanged. Launcher artwork is generated through the explicit `EXPORT_BRANDING` test flag, which is not enabled during normal regression runs.

## Verification

Checks include real rendered artwork at 24 and 48 pixels; distinct Rewards/Side sources; Home centered with usable navigation targets; Home creation; Stats refresh; timer pause/break/session continuity; priority selection; notification routing; Calendar/Back behavior; landscape; and text scaling up to 200 percent.

- Full regression suite: 203 tests passed.
- Focused icon/navigation suite: 10 tests passed.
- Flutter analyzer: no issues found.
- Rendered icon sheet and Home captures inspected.
- Shared artwork is preloaded in the test configuration before individual fake-async widget tests, mirroring app startup.
- Final release APK built successfully: `releases/ProgRPG-1.10.0-pixel-icons-home-navigation.apk` (arm64-v8a, armeabi-v7a and x86_64).
- Package verified: `com.example.progress_tracker`, version 1.10.0, version code 21.
- APK signature verified against the existing certificate (`b98301f0e74685247729cbe4b12b2bd1335bcecf0adbb4a3519f12a945084633`). File checksum is supplied alongside the APK.
- Physical launcher appearance and on-phone interaction remain device acceptance checks.
