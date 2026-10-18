# Phase 1: reliability and data protection

Branch: `codex/production-readiness-fixes`. Candidate: 1.1.2+7.

## Implemented

- Android document picker export and restore; no broad storage permission or server upload.
- Versioned JSON envelope, SHA-256 integrity check, schema/column/type/state validation and a 20 MB input limit. The checksum detects corruption, not forgery. Files are private plaintext, not encrypted.
- All database tables (profiles, quests, progression, daily history, timer history and reminder records) are included. Active sessions must be ended first. Legacy preferences are migrated into player state before exporting.
- Restore requires confirmation, writes a flushed pre-restore recovery file, and replaces rows in one SQLite transaction. Constraints/relationship failures roll back. Provider/navigation state is recreated after restore, and old notifications are cancelled and reconciled.
- Recovery files are per database and stay in app storage; export them if needed. They are overwritten on the next restore and are not a durable off-device backup. New installations can create a profile, then restore from Menu > Backup & restore.
- Shared task lists no longer store a screen filter. Older fetch responses/errors are discarded; reads cannot overwrite committed mutations. Lists are immutable to consumers. Fetch and mutation state are separate and duplicate same-task mutations are blocked.
- Startup retry has a loading state and categorized, copyable diagnostics. Reports exclude SQL values and filesystem paths and are retained locally when preferences are available.
- Removed cosmetic sound/haptic switches and unsupported potion tip. Timer sound remains per session. Menu version comes from the installed Android package.
- Release signing is explicit and the build script checks the expected public certificate fingerprint before publishing an APK locally.

## Build

Private signing properties must remain outside Git (the workspace copy is in `.tools/signing`):

```properties
storeFile=C:/private/path/existing-key.jks
storePassword=your-existing-store-password
keyAlias=your-existing-alias
keyPassword=your-existing-key-password
```

Run `tools/build-android.ps1` with `-FlutterRoot`, `-JavaRoot`, `-AndroidSdk`, and `-SigningProperties`. It runs dependency setup, analysis, all unit/widget tests, release build, signature verification and SHA-256 output. `GRADLE_USER_HOME` can point to an existing cache. Failed commands stop the pipeline. The Flutter desktop flag is changed only within the build process to avoid Windows symlink setup for Android-only builds.

The preserved key matches v1.1.1. It is still the original **test** signing identity, not a newly provisioned production key. Keep an external private backup of the key and configuration; replacing it prevents upgrades to existing installs. Do not upload either to GitHub.

## Verification and promotion gate

Automated tests cover round-trip persistence after database reopen, avatars and timer records, corrupt/incompatible files, transactional rollback, recovery-write failure, active-session rejection, stale fetches, mutation races and sanitized diagnostics. A widget test covers export cancellation and 320px/2x text layout.

Run `flutter test integration_test/android_storage_test.dart -d <test-device>` on an Android emulator or dedicated test device. It exercises actual Android storage plugins, native package metadata and persistence using a separate database. It does not automate the Android file picker or establish upgrade compatibility by itself.

Before merging this phase to main:

1. On a test device, install v1.1.1 and create quests, XP, avatar ownership and a finished timer session.
2. Install v1.1.2 over it **without uninstalling**. Verify startup and all saved state; force-stop/relaunch and check again.
3. Export to Downloads, cancel another export, restore the file, then verify records and the recovery-copy export.
4. Try a damaged file, cancel restore confirmation and deny/cancel file access. Existing progress must remain intact.
5. On a separate fresh install, create a profile and import the exported backup. Confirm totals, dates and reminders.
6. Exercise recovery from insufficient storage and interrupted restore on a disposable emulator. Never clear real user data to test this.

Device-only results must be recorded explicitly. A successful build or desktop test is not proof of phone startup, file-picker behavior, process-death durability or upgrade behavior.

## Local results — October 17, 2026

- Static analysis: no issues. Full unit/widget suite: 79 passed.
- Backup-screen render tests: both passed; reviewed the 390px preview and tested 320px at 2x text scale.
- Release APK: `releases/ProgRPG-1.1.2-phase-one.apk`, 64,693,872 bytes. Version 1.1.2 (7), minimum Android API 24; arm64-v8a, armeabi-v7a and x86_64.
- APK signature verified and matched the v1.1.1 certificate. Release mapping retains MainActivity, GeneratedPluginRegistrant, SQLite and shared-preferences plugins.
- The initial release attempt caught a device-test plugin incorrectly retained by `--no-pub`. The release script now builds with dependency/tooling setup enabled; the corrected release build succeeded.
- No Android device was connected. Hardware virtualization is disabled on this host, so the Android smoke test, OS document-picker flow and in-place upgrade remain unverified. Do not promote this candidate to main until the device checks above pass.
