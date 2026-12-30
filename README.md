<p align="center">
  <img src="assets/branding/progrpg-icon.png" alt="ProgRPG Icon" width="112" />
</p>

<h1 align="center">ProgRPG</h1>

<p align="center">
  <strong>Offline-First Pixel-RPG Habit, Quest &amp; Focus Tracker</strong><br />
  Built with Flutter 3, SQLite v10, Custom Pixel Art, and Native Android Kotlin Alarms.
</p>

<p align="center">
  <img alt="Flutter 3" src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white" />
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.x-0175C2?style=flat-square&logo=dart&logoColor=white" />
  <img alt="SQLite v10" src="https://img.shields.io/badge/SQLite-Schema%20v10-003B57?style=flat-square&logo=sqlite&logoColor=white" />
  <img alt="Offline First" src="https://img.shields.io/badge/Offline--First-100%25%20Local-14452F?style=flat-square" />
</p>

---

## Overview

**ProgRPG** turns daily routines, deep-work focus sessions, and multi-stage projects into a structured pixel-RPG progression loop — **with zero cloud lock-in, zero account passwords, and zero telemetry**.

Every quest completion, measurable habit entry, milestone, and strict foreground focus session is persisted transactionally in a local SQLite database (`schema v10`), powering reversible XP accounting, daily calendar reconciliation, weekly reviews, and permanent milestone avatar unlocks.

### 1-Tap Demo Realm
On first launch, tap **`Try Demo Realm (Lvl 22)`** on the setup screen to seed a full local SQLite hero profile with:
- Level 22 progression (`10,750 XP`), `Forest Ranger` equipped, and `Novice Adventurer` unlocked
- A 7-day daily quest streak across checkbox, measurable (`minutes` / `pages`), and multi-milestone quests
- A pinned Priority Milestone quest, 5 completed Focus timer sessions, Weekly Targets & Reflection, and all 4 progress badges

---

## App Preview

| Onboarding & Demo Realm | Home HUD & Priority Quest | Player Stats & Streaks | Badges & Avatar Unlocks |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/onboarding.png" alt="ProgRPG Onboarding" width="210" /> | <img src="docs/screenshots/home-quests.png" alt="ProgRPG Home Quests" width="210" /> | <img src="docs/screenshots/player-stats.png" alt="ProgRPG Player Stats" width="210" /> | <img src="docs/screenshots/rewards.png" alt="ProgRPG Rewards" width="210" /> |

---

## Unlockable Pixel Avatars

Avatars unlock permanently as lifetime XP crosses level milestones (undoing a quest never strips earned avatars):

| Level 10 | Level 20 | Level 30 | Level 40 | Level 50 |
| :---: | :---: | :---: | :---: | :---: |
| <img src="assets/avatars/adventurer.png" alt="Novice Adventurer" width="72" /> | <img src="assets/avatars/ranger.png" alt="Forest Ranger" width="72" /> | <img src="assets/avatars/mage.png" alt="Ember Mage" width="72" /> | <img src="assets/avatars/knight.png" alt="Shadow Knight" width="72" /> | <img src="assets/avatars/guardian.png" alt="Dragon Guardian" width="72" /> |
| **Novice Adventurer** | **Forest Ranger** | **Ember Mage** | **Shadow Knight** | **Dragon Guardian** |

---

## Key Features

- **Three Quest Classes & Tracking Modes**
  - **Daily Quests** with automatic local-calendar midnight rollover & adherence scoring (`completed` / `missed` snapshots)
  - **Main Quests** supporting ordered **Milestones** (with revision checks, reordering, and priority pinning) and **Measurable Targets** (e.g., pages, reps, minutes, hours)
  - **Side Quests** for quick one-off errands and personal skill drills
- **Strict Foreground Focus Timer**
  - Supports **Focus**, **Countdown**, and **Open** modes with break tracking, monotonic foreground clock enforcement, and **Quest Linking** (time sessions automatically credit time-unit quests)
- **RPG Analytics & Weekly Planning**
  - Daily adherence history, Potion/Compass visualizations, Focus time rollups, Weekly Targets (`focus`, `daily`, `quantity`), Weekly Reflections, and Progress Badges
- **Native Android Reliability**
  - Native Kotlin `AlarmManager` + `BootReceiver` scheduling for daily & deadline reminders, MediaStore/SAF document picker for portable JSON backups, and retro synthesized audio feedback
- **Full Backup & Recovery Safety**
  - Versioned JSON export/restore with automatic pre-restore recovery snapshots and full session rebuild

---

## Architecture

```mermaid
flowchart LR
  UI["Flutter Pixel-RPG UI<br/>(Dashboard, Quest Board, Focus Timer, Stats, Avatars)"]
  State["Provider State Layer<br/>(Auth, Dashboard, Task, Timer, Gamification, Goal)"]
  DB["DatabaseService (SQLite v10)<br/>13 Modular Storage Parts + Transactional Rollups"]
  Native["Native Android Kotlin Layer<br/>(Exact AlarmManager, BootReceiver, SAF Backup, Audio)"]

  UI --> State
  State --> DB
  State --> Native
  DB -. "sqflite_common_ffi" .-> Desktop["Windows / Desktop SQLite"]
  DB -. "sqflite" .-> Mobile["Android / iOS SQLite"]
```

### Project Structure

```text
lib/
├── main.dart                     # App bootstrap, SQLite FFI desktop setup, MultiProvider shell
├── models/                       # Goal, Task, TimerSession, AvatarReward, ProgressionPolicy, WeeklyProgress
├── providers/                    # Auth, Dashboard, Goal, Task, Timer, Gamification state controllers
├── screens/                      # Quests Home, Board, Calendar, Timer, Stats, Rewards, Weekly Progress, Backup, Menu
├── services/                     # DatabaseService + 13 modular SQLite parts, DemoRealmSeeder, Native Alarms, Audio
├── theme/                        # PixelTheme, PixelColors, PixelFonts (PressStart2P, VT323, Monocraft)
└── widgets/                      # PixelCard, PixelButton, RpgAppBar, Compass/Potion charts, Guided Tour
android/                          # Native Kotlin reminder alarms, boot receiver, and SAF file channels
test/                             # 50+ unit, storage, accessibility, audio, timer, and widget layout tests
tools/                            # Android release build script & retro audio cue generator
```

---

## Getting Started

### Prerequisites
- Flutter SDK `3.x` (Dart `>=3.2.0 <4.0.0`)
- Android Studio / SDK for mobile builds, or Visual Studio C++ Desktop workload for Windows desktop builds

### Install & Run

```bash
flutter pub get
flutter run
```

Run on Windows desktop (uses `sqflite_common_ffi` automatically):

```bash
flutter run -d windows
```

### Verify Quality & Tests

```bash
flutter analyze
flutter test
```

### Release Android Build

```powershell
# Produces a signed release APK/AAB via tools/build-android.ps1
.\tools\build-android.ps1
```

---

## License

Developed by [Xeioz](https://github.com/Xeioz). Fonts bundled under their respective OFL licenses in `assets/fonts/`.
