# Final quest management - 1.8.1+18

Branch: `codex/final-quest-management`.

## Phase 1: delete from Edit Quest

- Edit Quest has a separated, red-accented pixel Delete quest action below Save changes. Create Quest has no deletion action.
- Confirmation names the stored quest and explains permanent removal, future reminder cancellation, preserved XP/rewards/past activity, and the absence of an archive. Daily confirmation explains that recurrence stops; milestone confirmation explains removal of its stage list.
- SQLite rejects deletion when the quest is linked to an active session, including paused sessions and breaks. End the session first. The check runs inside the deletion transaction, so starting a timer and deleting cannot bypass the rule through a race between screens.
- Deleting removes the quest from provider lists, cancels the current pending Daily occurrence and future reminder inbox entries, attempts Android reminder cancellation, and refreshes goal summaries. Existing XP, avatar ownership, historical Daily results, quantity entries, quest events, ended timer effort and parent completion records retain their existing preservation rules. The live milestone list is removed with its parent; this does not create an archive of deleted stages or quests.
- Save/Delete are blocked during a pending write. A failed deletion keeps the editor and draft available for retry. An already-missing quest is treated as an idempotent success.
- Notification cancellation failure does not undo an already-committed deletion; the provider reports that the quest was deleted but its phone reminder could not be cancelled.
- Returning to a detail screen for a deleted quest closes that obsolete route and refreshes its caller. Dashboard and calendar reload on return; Stats refreshes when activated. Empty Dashboard categories provide a Create quest action.
- The older Goal Details task list no longer exposes an immediate unconfirmed delete shortcut. Use its Edit action for the shared confirmation flow.

## Phase 2: edit protection

- Back and Android Back prompt only when draft values differ from their initial values. Keep editing retains the draft; Discard changes exits. Reverting changes removes the warning.
- Switching from the embedded Create form to Manage also checks the draft.
- Successful save/deletion leaves without a second discard prompt. Writes block navigation until they complete.
- Title, description, category, difficulty, goal, deadline, tracking and relevant quantity fields participate in change detection. Existing state/controllers retain the draft across rotation and validation/storage errors.
- Tracking/unit restrictions remain enforced by existing storage validation; the editor explains why historical data can restrict changes.
- Drafts are held in memory; this update does not introduce process-death draft recovery or autosave.

## Phase 3: verification and release

Focused tests cover deletion for all supported category/tracking combinations; retained rewards/history and backup restoration; pending Daily cancellation; future notices; notification failures; active/paused/break timer guards; cancel/discard behavior; failed writes and retries; duplicate actions; obsolete detail routes; rotation and normal/enlarged/landscape layouts.

Validation: all **185 automated tests passed**, including 16 new deletion/editing tests. Flutter static analysis reports no issues. The portrait deletion confirmation preview was inspected, and widget tests exercise narrow/enlarged-text and landscape variants. A desktop test cannot establish physical-device notification cancellation, actual Android Back gestures, or an in-place phone upgrade. Those remain acceptance checks for the APK.

Release packaging succeeded on October 21, 2026, after the user changed Smart App Control settings. APK: `releases/ProgRPG-1.8.1-final-quest-management.apk` (version 1.8.1, build 18). Package ID `com.example.progress_tracker` and the preserved signing certificate were verified. The universal APK includes arm64-v8a, armeabi-v7a and x86_64. SHA-256: `030cf9434cf7cb5f2257c4b0b2e41ccd2b6fed81939ffc89ffcf023c4eefbf9d`. The APK and its checksum remain local release artifacts and are excluded from Git. Physical-device upgrade and acceptance checks remain pending.

### Phone acceptance

1. Export a backup from the accepted APK, then install this build over it without uninstalling. Confirm profile, quests, XP, avatars and history remain.
2. Edit Daily, Main and Side quests. Inspect the separated delete button. Cancel once, then confirm deletion. Check Dashboard, Board and Calendar after returning.
3. Delete a completed quest and confirm earned XP/rewards and previous activity remain. Delete a pending Daily quest and verify it does not recur on the next day.
4. Delete a Main/Side quest with a future reminder. Confirm the reminder does not arrive. Inspect the inbox and calendar.
5. Start a linked timer. Try deletion while running, paused and on a break; each must be blocked. End the timer, then delete and verify recorded effort remains in statistics.
6. Change a field, rotate, and press toolbar/Android Back. Keep editing must retain the draft; Discard changes must exit. Open and leave an unchanged editor without a warning.
7. Try enlarged text and landscape with a long quest title and the keyboard open. Verify form scrolling, confirmation actions and error messages remain usable.

No shop, cloud accounts, archive system or additional reward mechanics are included in this finishing release.
