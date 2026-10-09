# Dashboard design — October 8, 2026

Approved dashboard interaction update. Source only; no new APK, dependencies, or custom image assets.

- Daily quests remain compact full-width checklist rows; tapping reveals details inline.
- Main Quests now display individual main-type tasks, not goal folders. Two cards per row at normal phone widths, one column for narrow screens or enlarged text. Only one Main quest expands at a time, below its row. Checkboxes complete tasks directly without navigating or expanding them.
- Side quests form a horizontally swipeable card row. Tap for a themed details sheet; complete using each card's checkbox.
- Completed quests remain visible with checkmarks and strikethroughs. Main/Side do not reset at midnight.
- Section pencils open Quest Board management filtered to the relevant category. The Board offers create and edit access. The shared quest editor now uses dark pixel styling. Existing goal relationships and data remain intact, but the dashboard no longer opens the old goal summary page.
- Successful dashboard completion animates the checkbox/card, floats earned XP/gold, and animates progress bars. Routine completion snackbars are removed. Loading already-completed tasks or undoing completion does not replay rewards.
- A level-up dialog follows the completion animation, shows the old/new level, and closes with Continue or an outside tap. No fictional unlock claims. Repeated concurrent completions cannot celebrate the same level twice in the current dashboard session.

Validation: 59 tests passed; analyzer clean. Integration tests cover inline Main details, direct completion, delayed level-up dialog, filtered Board navigation, and no animation replay on initial loading. Narrow/enlarged-text layouts and rendered dashboard/Board/level-up previews reviewed. Existing timer, reminder, and statistics tests remain passing. Physical-device animation review awaits an approved APK build.
