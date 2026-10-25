# ProgRPG Final — 1.15.0 (26)

This release packages the existing progress tracker with finite pixel motion and consistent notification branding. The installed application remains named ProgRPG; the deliverable is `releases/ProgRPG-Final.apk`.

## Motion and interaction

- Quest and Time & Focus medallions reveal their recorded segments over 550 ms. Selecting a category updates the highlighted center and its accessible detail. Legends preserve the exact recorded values.
- Potion charts fill to their actual totals with a brief finishing sparkle. Empty charts remain empty.
- Quest bars interpolate real changes, including downward corrections; initial bars show their actual progress immediately. Summary counts animate visually while accessibility semantics expose the final values.
- Main quest milestones identify the next unfinished stage. Milestone changes and priority selection receive a brief confirmation outline.
- Calendar agenda changes use a short fade without duplicating actionable controls. Pixel buttons have pressed feedback and retain their disabled/saving guards.
- Locked badges show progress against their existing requirements. Earned badges remain permanent; no reward rules, XP amounts or eligibility thresholds change.
- Empty chart, calendar and weekly-target views include dismissible, static Pip tips.

Animations finish immediately when reduced motion is enabled or their page is hidden. Unchanged chart values do not replay merely because a provider rebuilds or the user returns to a retained tab. No perpetual chart animation, extra sound or additional database writes are introduced by the motion itself. Stats discard superseded load responses before publishing them.

## External notification identity

The notification card uses the same full-color staircase-and-flag artwork as the app. Android's small status icon uses a matching white silhouette on transparency, as required by the system notification format. This applies to native Daily/deadline reminders, reminder tests and Flutter timer/task notifications. Android and the phone manufacturer control the final notification layout and icon tint.

The notification artwork is explicitly retained during resource shrinking. Native scheduling, receiver recovery, cancellation, reminder channels and notification tap routing remain as in the user-tested 1.14.0 reminder reliability release.

## Acceptance on the phone

Desktop verification: all 246 Flutter tests passed, all 6 native reminder timing tests passed, Flutter analysis reported no issues, and the chart's partial/final rendered captures were reviewed. Regression coverage includes saved progress, reminders, timers, navigation, tutorial recovery, narrow layouts and enlarged text. The new tests cover finite motion, reduced motion, hidden pages, corrections, final accessibility values, chart selection, saving guards, read-only badge progress and notification asset retention.

Release APK built successfully. Packaged metadata confirms `com.example.progress_tracker`, version `1.15.0`, build `26`, and label `ProgRPG`. Both notification icon resources and the native reminder receivers remain in the release APK. The certificate SHA-256 remains `b98301f0e74685247729cbe4b12b2bd1335bcecf0adbb4a3519f12a945084633`, matching the existing testing installation.

APK SHA-256: `6a513911bd638a464b9e4b46e8f2de47cf96c04f8486efc1130a2f08023a2154`. A checksum sidecar is supplied beside the local APK. APKs and private signing files are not committed.

Install over the existing application to preserve progress. Verify one Daily reminder and the one-minute test while the app is backgrounded, and inspect the new icon in the notification shade. Check the chart motion, category selection, quest corrections, milestone updates, period switching and reduced-motion setting. Existing on-device reminder delivery was confirmed for 1.14.0; this desktop build cannot establish how the new icon renders on a particular phone.

“Final” identifies the release candidate filename, not a claim that every device or accessibility combination has been physically tested. Keep future work focused on defects found during acceptance rather than expanding the feature set.
