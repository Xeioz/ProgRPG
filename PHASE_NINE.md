# Phase 9 — RPG completion audio

Version **1.8.0+17**, branch `codex/phase-nine-rpg-audio`.
Built on the tested Phases 7–8 update. Main remains unchanged for prototype testing.

## What you can hear

- **Quest complete:** an original 0.48-second ascending cue for the first completion of a checkbox quest, quantity target, or complete milestone parent. Each new Daily occurrence is eligible again. Partial quantities and individual milestone stages stay quiet.
- **Focus complete:** an original 0.90-second cue when the Focus countdown reaches its target. Pause, resume, break, and ending early do not play this completion cue.
- **Level up:** an original 1.25-second fanfare for reaching a new highest level. Undoing and re-earning the same level cannot replay it. Crossing multiple levels in one action plays one fanfare.
- One live action chooses one enabled cue: **level → Focus → quest**. If its highest-priority category is muted, another eligible enabled category can play. A timer's per-session sound switch controls the Focus cue; quest and level preferences remain separate.
- Menu → **App Audio** has independent switches and previews for all three cues. New completion cues default on; optional button clicks remain off by default. Sound preferences persist locally.
- Existing bundled deadline reminders, break alarms, and Busy timer chimes remain available. The app does not download sounds or use Minecraft recordings.

## Android playback and notification ownership

- Foreground strict Focus, quest and level cues use bundled PCM assets through a managed native SoundPool. They work without notification permission, subject to the phone's media volume and sound policy.
- Native effects check foreground/window visibility, media volume, ringer mode and Do Not Disturb. They do not raise system volume or change phone settings. Leaving the activity cancels pending playback and stops the effect; returning does not resume old effects.
- Sample loading has one bounded pending request and a two-second timeout. A lower-priority click cannot replace a pending fanfare. Playback/load failures are reported by preview controls and never roll back saved progress.
- Focus with background continuation uses Android's scheduled notification as its completion-sound owner, including while the app is open. It does not also play a direct native cue. Busy retains notification ownership too. Related quest/level native cues are suppressed for these completed countdowns to avoid competing sounds. Their progress and visual celebrations still update.
- Foreground strict Focus posts a silent completion notification because its direct cue owns the sound. Recovered sessions do not play late completion sounds. Delivered background completion notifications are preserved rather than sounded again on resume.
- Focus completion uses a dedicated notification channel (`progrpg_focus_chime_v3`) with the new bundled cue. Android channel settings remain user-controlled. See [Android notification channels](https://developer.android.com/develop/ui/compose/notifications/channels).
- Native loading and lifetime handling follow [Android SoundPool](https://developer.android.com/reference/android/media/SoundPool). This phase's native effects target the Android APK.

## Progress integrity and compatibility

- First-completion cues are queued inside the existing reward transaction. Failed/rolled-back writes cannot queue success sounds. Existing reward records prevent undo/recompletion from creating another cue.
- A small pending cue marker and per-profile level high-water mark use existing `app_metadata`; no schema migration is required. Sound claims consume markers once, including when a category is muted.
- Quiet startup, refresh and restore discard stale markers and establish the level baseline. Sound history is not replayed when opening the app or importing a backup. The high-water mark is retained through supported backups.
- No completion/XP formulas, timer interruption policy, quantity restrictions, or previous progress are changed.
- Original files can be regenerated with `python tools/generate-feedback-audio.py`. They are mono 44.1 kHz, 16-bit PCM with short attack/release envelopes and no external samples.

## Validation and phone checks

The existing **151 tests** and **18 targeted audio tests** pass. They cover first completion, Daily rollover, quantity/milestone thresholds, undo/recompletion, rollback, cue priority, mute persistence, backup restore, timer completion/early ending, background ownership, playback errors and responsive settings. Dart static analysis and APK signing/resource checks are performed before delivery.

No phone is attached; automated/native compilation checks cannot confirm speaker output, Bluetooth routing, OEM notification delivery or the relative loudness on your device.

1. Install over 1.7.0 and confirm your profile and progress remain intact.
2. In Menu → App Audio, preview each cue with media volume audible. Preview the reminder, then use **Test notification sound** to check the separate notification path. Permission failures should explain how to enable notifications.
3. Complete a new checkbox quest. Undo and complete it again; it should stay quiet the second time. Check a quantity threshold and the last milestone of a Main quest too.
4. Run a one-minute strict Focus session to completion. Expect one cue, even if phone notifications are denied. Ending a fresh session early should not play the Focus-complete cue.
5. Complete a linked time target that also crosses a new level: expect one level-up fanfare rather than overlapping progress cues.
6. Test each sound switch off and back on. Muted past events should not replay. The timer's own sound switch should still mute its completion cue.
7. With notifications allowed, test a background-enabled Focus countdown while switching apps or locking the phone. Expect the notification cue once and no extra chime when returning. Inexact alarms can be delayed by Android; the existing precise-alarm option remains available.
8. Check silent/vibrate mode, Do Not Disturb, zero media volume, headphones/Bluetooth and leaving the app during a preview. Optional clicks should not interrupt a fanfare.
