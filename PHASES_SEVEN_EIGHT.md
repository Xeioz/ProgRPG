# Phases 7–8: usable navigation and timer-driven time targets

Version **1.7.0+16**, branch `codex/phases-seven-eight-timer-integrity`.
Builds on the tested Phase 5–6 prototype. Phase 9 sound changes are deferred.

## Phase 7 — layout and navigation

- Dashboard and feature headers have a solid, pinned background, including the status-bar surroundings. Scrolling content cannot show through the header's margins.
- Quest calendar moves from the oversized dashboard button to an accessible calendar icon in the top bar. Menu calendar access remains available.
- Bottom navigation reserves its own layout space. Its stepped frame remains inset; content can scroll to the last item without sitting underneath it.
- Active landscape sessions use the clock/progress and controls in two columns when width permits, including paused and break states. Both bars are hidden during active landscape sessions.
- Embedded landscape timers offer **Pages** while paused or on a break. Navigation does not end or reset the session. Running sessions expose Pause first. System Back pauses a running session, then returns to Quests when paused.
- Short panels and enlarged text can scroll independently. Standalone timers retain explicit End & save and Back confirmation behavior.
- Immersive presentation is released when an embedded timer is covered by a navigation action.

## Phase 8 — time-entry integrity and interruption behavior

- Quantity targets using minute/minutes/min/mins/hour/hours/hr/hrs, ignoring case and surrounding spaces, are timer-driven. The policy is shared by task UI and storage.
- Their primary action is **Start linked timer**, **Resume session**, or **View active timer**. An existing session retains its original link; opening another quest never silently retargets it.
- Linked sessions apply active time only when ended/completed, excluding pauses and breaks. Completed time targets can receive further measured sessions without earning duplicate completion XP.
- Other units, such as pages or repetitions, retain manual logging. Checkbox and milestone behavior is unchanged.
- The storage API rejects new manual time entries and reserves timer request keys for the timer's internal transaction. Hiding a button is not the enforcement mechanism.
- Existing manual time and completion XP remain intact. Time history distinguishes **Recorded by timer** from **Self-reported • legacy**. Corrections may reduce or delete an entry, never increase it or move it to another date. Corrections reconcile completion XP without rewriting measured session effort or replaying an old session.
- No schema migration or destructive data conversion is required. Existing schema 9 backups remain compatible.
- Quest progress messages belong to the quest route and are removed before opening the timer or editor. Undo remains available on the quest route; corrections remain available in history.
- **Keep screen awake during Focus** defaults on and is saved locally. It uses Android's foreground window flag, only while Focus runs on a visible timer page. Pause, break, end, backgrounding, page exit and provider disposal release the request.
- This flag prevents automatic display timeout; it does not unlock the device or override deliberate locking. Keeping the screen lit uses more battery.
- Strict interruption-sensitive Focus remains the default and requires Resume after interruption. **Continue Focus in background** remains a separate, explicit opt-in. Busy/Open background rules remain unchanged.
- Timer measurement is evidence of elapsed active session time, not proof of a person's activity or attention.

## Phone test checklist

1. Install over the previous prototype without uninstalling; confirm profile, XP, quests, weekly plans and history remain present.
2. Scroll dashboard and features. Confirm the header stays solid and the bottom items scroll above the navigation.
3. Open the calendar from the new header icon and from Menu.
4. Start Focus and rotate. Pause, enter a break, Resume, and End & save. Confirm clock, progress and essential controls stay accessible. While paused/breaking, use Pages to visit Stats/Create/Menu and return to the same session.
5. Repeat landscape with larger system text and the phone's status/navigation insets.
6. Create a minutes target. Confirm it has no manual Log progress action. End a linked short session and check its amount and effort history. Break time must not count.
7. Check an old manually logged time quest. Its amount/XP should remain, with a self-reported label. Try reducing/deleting a record; increasing or changing its date must fail.
8. Log a pages target, then open its timer or leave its page. Progress recorded must disappear. Manual pages logging and Undo should still work.
9. Run Focus past your normal automatic screen timeout with screen-awake on; it should stay lit. Pause and confirm normal timeout returns. Test the option off, deliberate power-button lock, switching apps and background continuation separately.

Automated layout and lifecycle tests do not replace physical-device checks of Android screen timeout, lock behavior, OEM battery policy or installation compatibility.
