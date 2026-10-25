# ProgRPG 1.14.0 — reminder reliability test release

## Reproduction and acceptance status

On a Vivo Y27 reported as Android 15, notifications and precise alarms were allowed, but a scheduled one-minute test never appeared after pressing Home. An enabled Daily reminder with a future time also had no listed quest alarm. Immediate foreground behavior did not establish background delivery.

The previous diagnostics excluded test alarms from the quest count, excluded Daily reminders from the next-deadline field, and replaced earlier scheduling errors with the latest successful operation. Those limitations prevented an accurate diagnosis. The previously packaged receivers, icon and reminder sound were present; a specific on-device receiver exception was not available.

This release replaces the Android quest/test alarm transport and provides receiver evidence. Physical background delivery on the affected phone remains the acceptance gate. Automated checks and APK compilation do not prove that gate passed.

## Changes

- Android Daily, Main/Side and scheduled test reminders now use a dedicated native `AlarmManager` receiver. Android can execute it without starting Flutter or keeping the Timer/UI alive. Immediate creation/sound tests and timer notifications retain their existing plugin path.
- Persisted primitive JSON records replace reflective plugin notification-model decoding for these alarms. Native scheduling checks exact-alarm access and falls back to approximate timing when unavailable.
- The scheduler acknowledges the alarm ID/time/mode; Dart checks the saved record and PendingIntent token before reporting successful registration. Token presence is explicitly not presented as a delivery receipt.
- Daily scheduling reads the phone's Java time zone directly. It supports custom offset identifiers without requiring a matching Dart IANA database entry. Local calendar days, completion skipping and daylight-saving transitions use calendar arithmetic.
- The native Daily receiver schedules the following occurrence without requiring an app launch. Completing early moves the next reminder to tomorrow; editing replaces its record; disabling or deleting cancels it.
- Native boot, application-update, time-change, time-zone-change and exact-permission receivers restore saved alarms. An explicit completed-day exclusion is retained across restoration. Expired test/deadline alarms are removed; a still-relevant deadline may be caught up after reboot.
- Native registration and persistence run off the activity's UI thread. Losing precise-alarm access causes Daily registration to be refreshed with approximate timing rather than reusing the old mode.
- Upgrading and opening the app reconciles current quest data into the native transport and retires legacy scheduled quest alarms. Manual backup restore clears native registrations and rebuilds them from restored quests.
- Notification taps support cold app launches and an already-running activity, preserving the existing owner/quest routing checks.

## Diagnostics

Phone Reminders now separates:

- Daily alarms, Main/Side alarms and the scheduled test;
- next registered Daily, deadline and test times;
- enabled Daily reminders and future deadlines in quest data;
- alarm token presence;
- the device and battery optimization exemption status;
- retained scheduling errors and bounded scheduling history;
- native receiver events and retained receiver errors.

Native receiver events distinguish `registered`, `receiver_started`, `posted`, restoration and errors. `posted` means Android accepted `notify()`; it does not confirm that a user saw a notification or heard a sound. Logs identify alarm IDs, timestamps and error classes, without copying quest titles into diagnostic reports.

**Refresh and repair alarms** explicitly re-arms current reminders, including a stuck one-shot record whose deadline is still future. Already-consumed one-shots are not replayed merely because the panel is refreshed. **App background settings** opens the Android app-info page, where device-specific battery/background controls can be inspected. The app does not silently change those settings or request a new battery-exemption permission.

## Phone acceptance procedure

1. Install this APK over the existing app, without uninstalling. Open it once so current quests are reconciled.
2. In Reminders → Phone Reminders, confirm **Alarm engine: Native Android AlarmManager v1**.
3. Use **Refresh and repair alarms**. An enabled Daily reminder should have a native Daily record and next time. A pending Main/Side quest with a future deadline should have the corresponding record when its reminder has not already been consumed. Copy diagnostics if the data and registrations disagree.
4. Schedule the one-minute test. Confirm **Test alarm registered: Yes** and its next time before pressing Home and locking the phone. Do not reopen merely to trigger delivery.
5. Repeat with a Daily reminder and a Main/Side quest. Main/Side alerts are normally 15 minutes before their deadline: a deadline 20 minutes away gives a reminder about five minutes away. A deadline already inside that window follows the existing immediate due-soon behavior and is unsuitable as a future-alarm test.
6. Test alarms independently or leave 10–15 minutes between background alerts. Android can rate-limit closely spaced idle alarms even with precise access; a rapid series of one-minute alarms is not an exactness guarantee.
7. Reopen after each test and copy diagnostics. If `receiver_started` is absent, Android did not execute this receiver by the observation time. If it appears with an error, the retained error identifies the failing stage. If `posted` appears, inspect Android notification/channel settings and the notification shade rather than treating registration as the missing step.
8. Verify completion, time edits and deletion suppress the obsolete alert, then test a future reminder across a normal reboot. Force stop is a distinct Android stopped-state restriction and is not the same as pressing Home.

No server, cloud account, foreground service, XP rule or backup schema was added.

## Automated verification

Native timing tests cover Singapore time, custom UTC offsets, completed-day skipping, trigger-time recurrence, year boundaries and daylight saving. Flutter tests cover the real native bridge contract, failed acknowledgements, missing tokens, error retention, separate counts, cancellation, legacy retirement, explicit repair, notification launch routing and narrow/enlarged diagnostics.

The repository's standard native JVM test entry is `cd android` followed by `./gradlew testDebugUnitTest` with test dependencies available. The development host also executed the six pure timing tests directly using its cached Kotlin compiler and JUnit because the Android debug test runtime dependencies were not cached.

Phone delivery acceptance remains unverified until the user tests this APK.

Validation on October 25, 2026: **240 Flutter tests passed**, **6 native JVM timing tests passed**, and Flutter static analysis found no issues. An earlier concurrent build/test run exposed a diagnostics-test cleanup issue and a stalled existing UI test; cleanup was corrected and the complete suite passed on a clean rerun. The release build compiles the actual Android receiver and native bridge; JVM timing tests alone do not exercise Android alarm delivery.

Release APK: `releases/ProgRPG-1.14.0-reminder-reliability.apk`, version **1.14.0+25**, package `com.example.progress_tracker`. Final build succeeded; both native receivers were verified in the APK manifest. The signing certificate matches the previous prototype: `b98301f0e74685247729cbe4b12b2bd1335bcecf0adbb4a3519f12a945084633`.

APK SHA-256: `977e4762cc0b380685ef6abf66491fec678238d1e809de2be68f03f4dc644305`.
