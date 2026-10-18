# ProgRPG 1.3.1 — layout, potion charts and app audio

- Feature headers now use one inset, status-bar-safe frame matching the dashboard. Large text expands the header.
- Timer setup and quest inputs have larger gaps, floating labels, centered presets/difficulty controls and centered completion feedback.
- Period controls are centered. Habit and time charts use code-drawn pixel potion tubes; fill and stacked colors retain the original data and day-selection semantics. Empty tubes mean zero/no data, not fabricated progress.
- Monocraft supplies Minecraft-style titles and timer digits. AppSans remains for body text. Monocraft is independently authored by Idrees Hassan and distributed under SIL OFL 1.1; its license ships in assets/fonts/Monocraft-OFL.txt. Source: https://github.com/IdreesInc/Monocraft
- Android reminders and timer alerts use original bundled PCM chimes. New notification-channel IDs apply the new sound to newly scheduled alerts. Android volume, silent mode, DND and channel preferences remain authoritative.
- Menu > App Audio offers reminder preview and opt-in soft clicks for primary pixel buttons, navigation and quest categories. Clicks default off. Native SoundPool is released with the activity.
- Opening animation uses a bobbing potion and moving pixel lights, with real initialization status and a 1.2-second minimum intro. Reduced-motion users get a static scene. Load errors remain recoverable through Retry; saved data is not reset.

## Device checks

Verify an upgrade install, notification permission and a newly scheduled main-quest due reminder; listen to timer alerts and the Menu preview. Check silent/DND behavior, click opt-in persistence and cold-launch animation. Inspect safe-area placement on the phone. Hardware notification/audio behavior cannot be established by widget tests.
