<p align="center">
  <img src="assets/branding/progrpg-icon.png" alt="ProgRPG Icon" width="112" />
</p>

<h1 align="center">ProgRPG</h1>

<p align="center">
  <strong>Turn Real-Life Productivity Into a Living 16-Bit RPG Adventure</strong><br />
  An offline-first handcrafted pixel-art habit, quest, and focus tracker built with Flutter, SQLite, and Native Android Kotlin.
</p>

<p align="center">
  <img alt="Flutter 3" src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white" />
  <img alt="Dart 3" src="https://img.shields.io/badge/Dart-3.x-0175C2?style=flat-square&logo=dart&logoColor=white" />
  <img alt="SQLite v10" src="https://img.shields.io/badge/SQLite-Schema%20v10-003B57?style=flat-square&logo=sqlite&logoColor=white" />
  <img alt="Offline First" src="https://img.shields.io/badge/Offline--First-100%25%20Local-14452F?style=flat-square" />
  <a href="https://github.com/Xeioz/ProgRPG/actions"><img alt="Android APK Build" src="https://img.shields.io/github/actions/workflow/status/Xeioz/ProgRPG/ci.yml?label=CI%20%26%20APK&style=flat-square" /></a>
</p>

---

## Why ProgRPG?

Most productivity apps feel like spreadsheets or chores — they only **document** what you finished or missed, and after a week they start feeling flat and lifeless.

**ProgRPG** (*Progress RPG*) was built with a different philosophy: **being productive should feel creative, emotional, and genuinely fun to play — not just recorded.** Instead of checking off sterile rows, your real-world habits, focus sprints, and long-term projects drive a handcrafted 16-bit fantasy realm:

- **Every real effort has visible weight:** Completing habits and running active Focus sessions chips away at a **Weekly Boss** live, levels up your Hero, unlocks new **Realm Themes**, and earns **Avatar Aura Borders** you can mix and match anytime.
- **Deadlines feel alive:** Your **Living Quest Calendar** warns you with animated red pixel flames when a quest is due soon, marks missed deadlines with cracked stone tombstones, frames major quests in difficulty-tiered relics, and celebrates cleared days with glowing runic magic circles.
- **A companion that actually helps:** **Pip**, your floating pixel spellbook guide, speaks through a classic JRPG portrait-left dialogue bar — cheering you on, suggesting tailored Daily/Side/Main quests in one tap, walking you through an interactive tour, and calming down for the day whenever you tap **`Got it`** on an urgent alert.
- **Honest, private, and 100% offline-first:** Zero accounts, zero cloud lock-in, zero ads, and zero pay-to-win gimmicks. Your progress lives locally in SQLite (`v10`) with portable JSON Backup & Restore.

---

## App Preview

### Core Adventure Loop

| Home HUD & Priority Quest | Live Focus Battle Timer | Living Quest Calendar | Pip JRPG Companion (Parchment) |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/home-quests.png" alt="ProgRPG Home HUD" width="210" /> | <img src="docs/screenshots/timer-focus.png" alt="ProgRPG Focus Timer" width="210" /> | <img src="docs/screenshots/living-calendar.png" alt="ProgRPG Living Quest Calendar" width="210" /> | <img src="docs/screenshots/pip-companion.png" alt="Pip JRPG Dialogue Bar" width="210" /> |

### Bosses, Realms, Aura Borders & Guild Stats

| Weekly Boss Ambush | Selectable Avatar Borders | Forest Shrine Quest Board | Guild Chronicle & Stats |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/boss-ambush.png" alt="Weekly Boss Ambush" width="210" /> | <img src="docs/screenshots/rewards-borders.png" alt="Selectable Avatar Aura Borders" width="210" /> | <img src="docs/screenshots/quest-board-forest.png" alt="Forest Shrine Quest Board" width="210" /> | <img src="docs/screenshots/player-stats.png" alt="Guild Chronicle Stats" width="210" /> |

---

## Core Systems & Features

### 1. Three Quest Classes + Pip Quest Ideas
- **Daily Quests:** Repeating habits framed in braided rope & organic pixel vines, with automatic local-calendar midnight rollover and streak protection.
- **Main Quests:** Flagship story projects styled as royal scrolls supporting ordered **Milestones**, measurable quantities (`pages`, `reps`, `minutes`, `hours`), and a pinned **Priority Quest** spotlight on Home.
- **Side Quests:** Quick one-off wins, errands, and skill drills presented on stitched bounty parchment.
- **Contextual Pip Suggestions:** Stuck on what to add? Switch between `DAILY`, `MAIN`, or `SIDE` inside **Create Quest** (or tap Pip on Home → **Quest idea**) to cycle curated quest ideas and pre-fill a quest in one tap.

### 2. Pip — Interactive Pixel Spellbook Companion
- **Classic JRPG Portrait-Left Dialogue Bar:** Shared across the floating companion, the 7-step interactive tour, and the Field Guide Academy — adapting cleanly to all 4 realm themes.
- **`"Got it"` Calm-Down Control:** When a deadline is close or overdue, Pip waves a crimson-damask alert. Tap **`Got it`** and Pip sighs in relief and hushes that urgent reminder for the rest of today so you can focus in peace.
- **Interactive Tour & 7 Field Guide Lessons:** Step-by-step onboarding and bite-sized guides covering quests, Weekly Bosses, timers, the Living Calendar, reminders, stats, realms, and backups — without ever modifying your real save data.

### 3. Focus, Busy, Open & Break Timers + Weekly Boss Battles
- **Weekly Boss Encounters:** A pixel-art Boss guards the guild each week. Completing quests and logging active **Focus** minutes deals live damage to its HP bar; falling behind can trigger a dramatic **Boss Ambush** (`STRIKE BACK` or `DODGE`).
- **4 Distinct Timer Modes with Ambient Area Effects:**
  - **Focus:** Interruption-sensitive deep work with battle sparks, live Boss damage, and automatic linked-quest credit.
  - **Busy:** Counts down real-world work away from the screen with warm lantern fireflies.
  - **Open:** Freeform count-up logging with drifting starlight sands.
  - **Break:** Sanctuary emerald aura with floating pixel leaves — tracks rest separately and awards zero XP to keep progression honest.
- **Portrait & Landscape Battle Layouts:** Clean borderless countdown with balanced spacing and 3D forged CTAs (`PAUSE`, `RESUME`, `TAKE A BREAK`, `END SESSION`).

### 4. Living Quest Calendar
- **Red Pixel Flames:** Animated fire particles highlight days with quests due within 48 hours.
- **Cracked Stone Tombstones:** Overdue deadlines stand out visually so missed goals never hide in plain sight.
- **Quest Type × Difficulty Relics:** Easy, Medium, and Hard Main/Side quests render with distinct bronze, arcane crystal, and crowned gold frames.
- **Runic Magic Circles:** Completing every quest scheduled on a day lights up a glowing runic circle with drifting leaves.

### 5. Four Handcrafted Realm Themes & Selectable Avatar Borders
- **4 Custom-Crafted Palettes:** Switch freely between **Midnight Guild**, **Parchment Light** (day mode), **Forest Shrine**, and **Ember Forge** — every frame, braided rope, carved button, and icon harmonizes automatically.
- **Selectable Avatar Aura Borders:** Unlock new aura frames as you level up (`Stitched Parchment`, `Braided Rope`, `Emerald Vines`, `Arcane Crystal`, `Winged Crown`, `Mythic Dragonflame`) and **equip any previously unlocked border anytime**, or leave it on **Auto (Highest)**.

### Unlockable Pixel Avatars

Avatars unlock permanently as lifetime XP crosses level milestones (undoing a quest never strips earned avatars):

| Level 10 | Level 20 | Level 30 | Level 40 | Level 50 |
| :---: | :---: | :---: | :---: | :---: |
| <img src="assets/avatars/adventurer.png" alt="Novice Adventurer" width="72" /> | <img src="assets/avatars/ranger.png" alt="Forest Ranger" width="72" /> | <img src="assets/avatars/mage.png" alt="Ember Mage" width="72" /> | <img src="assets/avatars/knight.png" alt="Shadow Knight" width="72" /> | <img src="assets/avatars/guardian.png" alt="Dragon Guardian" width="72" /> |
| **Novice Adventurer** | **Forest Ranger** | **Ember Mage** | **Shadow Knight** | **Dragon Guardian** |

---

## Try It Right Away

### Option 1: Download the Android APK
Every push to `main` automatically builds an installable Android APK via GitHub Actions:
1. Open the [**Actions** tab](https://github.com/Xeioz/ProgRPG/actions) and click the latest green workflow run.
2. Scroll to **Artifacts** and download **`ProgRPG-APK`**.
3. Unzip and install the APK on your Android device.

### Option 2: 1-Tap Demo Realm
On first launch, tap **`Try Demo Realm (Lvl 22)`** on the welcome screen to immediately explore a fully populated hero profile — complete with a Level 22 `Forest Ranger`, 7-day streak, pinned milestone quest, Weekly Boss encounter, Focus sessions, Living Calendar markers, and unlocked realms & aura borders.

---

## Architecture & Performance

ProgRPG renders its entire 16-bit UI procedurally on crisp pixel grids using a custom Flutter **Craft UI Kit** (`RpgCraftFrame`, `RpgCraftButton`, `PixelCanvas`) — with color-batched `Path` drawing, `RepaintBoundary` isolation, zero 60fps offscreen blur passes, and retro-quantized sprite cadences for smooth Android performance.

```mermaid
flowchart LR
  UI["Handcrafted 16-Bit Craft UI<br/>(Home, Quest Board, Living Calendar, Focus Timer, Pip JRPG Bar, Stats, Rewards)"]
  State["Provider State Layer<br/>(Auth, Dashboard, Task, Timer, Gamification, Goal)"]
  DB["DatabaseService (SQLite v10)<br/>Modular Storage Parts + Transactional Reversible XP"]
  Native["Native Android Kotlin Layer<br/>(Exact AlarmManager, BootReceiver, SAF Backup, Retro Audio)"]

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
├── models/                       # Goal, Task, TimerSession, WeeklyBoss, RealmTheme, PipSuggestions, GuideContent
├── providers/                    # Auth, Dashboard, Goal, Task, Timer, Gamification state controllers
├── screens/                      # Home, Quest Board, Living Calendar, Focus Timer, Stats, Rewards, Tutorial, Backup, Menu
├── services/                     # DatabaseService (SQLite v10), DemoRealmSeeder, Native Alarms, Retro Audio
├── theme/                        # PixelTheme, 4 Realm Palettes, PixelFonts (PressStart2P, VT323, Monocraft)
└── widgets/                      # Craft UI Kit (RpgCraftFrame/Button/PixelCanvas), PipOverlay, PipDialogueBar, BossCard
android/                          # Native Kotlin exact reminder alarms, BootReceiver, and SAF backup channels
test/                             # 250+ unit, storage, accessibility, audio, timer, tutorial, and visual audit tests
tools/                            # Android release build script & retro audio cue generator
```

---

## Running Locally

### Prerequisites
- Flutter SDK `3.x` (Dart `>=3.2.0 <4.0.0`)
- Android Studio / SDK for Android builds, or Visual Studio C++ Desktop workload for Windows desktop builds

### Install & Run

```bash
flutter pub get
flutter run
```

Run on Windows desktop (automatically uses `sqflite_common_ffi`):

```bash
flutter run -d windows
```

### Run Analyzer & Test Suite

```bash
flutter analyze --no-pub --no-fatal-infos
flutter test --no-pub
```

### Signed Release Android Build

```powershell
# Produces a signed release APK/AAB via tools/build-android.ps1
.\tools\build-android.ps1
```

---

## License & Credits

Created by [**Xeioz**](https://github.com/Xeioz) to make personal growth feel like an adventure worth playing every day.  
Bundled pixel fonts are distributed under their respective OFL licenses in `assets/fonts/`.
