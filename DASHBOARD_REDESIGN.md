# RPG dashboard preview — 1.2.2+10

The dashboard uses the supplied RPG reference as its visual direction: dark purple panels, layered bronze/parchment stepped frames, pixel avatar and category artwork, segmented progress bars, centered pixel section headings and a framed floating navigation bar.

- Player panel: display name, level/title, today's daily completion, level XP, streak, daily completion count, total XP and avatar ownership. Daily counts use current daily quest occurrences, not unrelated pending project tasks.
- Daily quests: parchment-framed rows with a pixel category icon, readable title, optional description, XP and a high-contrast completion square.
- Main quests: bronze-framed horizontal project cards; large text switches to full-width stacked cards. Details and editing retain their existing flow.
- Side quests: crystal icons and parchment frames with the existing horizontal discovery/detail flow.
- Default hero and navigation artwork are drawn directly in Flutter; existing earned avatar PNGs remain equipped and available. No fictional equipment controls or fake goal progress are introduced.
- Navigation has transparent surroundings with page content behind it; the Scaffold's extended-body inset lets content scroll above the floating bar. Labels and controls retain text scaling and usable tap targets.

This preview changes presentation only. The agreed Focus interruption defaults, dedicated timer running view, and measurable goal/milestone model are later work. The carried-forward phase fixes retain current timer behavior.

Validation: analyzer clean; all 97 automated tests passed, including active-page scrolling at 320/390 pixels, 2× text, landscape navigation, timer continuity and avatar equipment. Rendered dashboard previews were visually inspected. Physical installation, Android rendering and TalkBack still require device acceptance. The dashboard branch carries the previously completed reliability phases before this visual update; main is unchanged.
