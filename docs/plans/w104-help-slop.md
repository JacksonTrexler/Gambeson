# w104-help-slop: Help kit page, Sound Lab fade row, slop and drift hunt (2026-12-25)

Cards: w94-help-kit (?881), w92-sound-lab-fade (?873), the Friday slop hunt. Branch `w104-help-slop`. Requirements read: R18/R19 (no instruction text; a mark and a word), R13 (one kit).

## Facts first
- `docs/help/builders.md` already existed (w98-polish-ui); it lacked Jump to a tool, the "!" / "?" glyphs and the focus word, and what Start from opens.
- Marks: `Form.mark` draws "!" (bad, red) or "?" (warn, amber); the word shows beside it while the row has focus (`Form.show_word`) and as its tooltip. Save needs only a name (`Builder._save`).
- Jump: `Form.TOOLS` gives a Cue field "Lab" and a Texture2D field "Icon"; `ForgeShell.jump` saves, opens the Sound Lab hosted over the forge or the Icon tab; Back returns to the same tab and field.
- Start from: a `StartButton` opening the Picker (blank pinned first, then recents, type to filter); one `Start from` History event.
- ?873 was already fixed by w98-polish-ui (`SoundLab.WIDE_GRID` 440: two slider columns at 480/504/512 design px); `.ui-check/before/sounds-wide.png` shows Fade out at 1080p in view.
- Baseline suite: 16925 checks, 2 failed (1697 tests): `forge_shell_test.test_the_crucible_lists_the_last_five_drafts`, which passes alone (29 checks, 0 failed): suite-order / shared user:// leak, not this branch.

## Calls
- [T1] The kit page stays `builders.md` (no new page): it is the kit's page, the index lists it. Added Jump to a tool, the glyphs, Start from's list; Save needs only a name.
- [T1] `crucible.md` gains "Recent drafts" (the row under the tiles was undocumented).
- [T1] ?873: no layout change (already fixed); added `sound_lab_test.test_sliders_two_columns_on_desktop_widths` so a width regression shows (mutation: WIDE_GRID 560 -> 3 fails, reverted).
- [T1] Crucible: tiles and recent drafts in a ScrollContainer under the title; `ui_check` ERROR offscreen (480x307 on 480x270, recents cut at 1080p) gone. Alternative (smaller tiles) rejected: 7 tiles in one row would need 60 px tiles and the names would not fit.
- [T2][taste] Slop sweep of Scenes/UI, Scripts/Builders, Home.gd, ArenaScreen.gd, Crucible.gd, SoundLab.gd: no instruction sentences, no duplicated hover text (every tooltip is a key or a word); nothing to cut. Kept: "Its class can learn it" (a checkbox label), the Ring tooltip.
- Drift: the forge pages (crucible, skillforge, worldforge, soulforge, allforge, journeyforge, sounds) checked against code names (button labels, tabs, keys, FORGES rows, Home's Venture on): all current except the missing Recent drafts.

## Needs the user (nothing done)
- Validator words in `ContentCheck` read vague: "bad gist", "bad clout", "knob misfit", "density unfit", "no cost", "says nothing". Not touched (sibling `w104-pattern-lift` holds ContentCheck). A rename pass wants direction on the vocabulary.
- No Help page covers Home or the Arena screen (the banner, saved starter, presets). A page needs the user's say on its scope and name.
- Previews in the forges show the game's own descriptions (ui_check "prose" NOTE: "Strikes an adjacent enemy, dealing minor damage."): a game-text matter, not forge slop.
- ui_check: `skillforge` state "couldn't reach this screen" (ERROR state, before and after, not from this branch).

## Shots
before `.ui-check/before` (wide, portrait, four_three; sounds, crucible, skillforge, worldforge, soulforge, allforge, journeyforge, home, forge_shell, skill_builder): `UI-CHECK 14 errors, 834 warnings, 15 notes`. after `.ui-check/after`: `10 errors, 834 warnings, 15 notes` (the offscreen crucible error gone; the rest: portrait window 1170x2104 per state and the skillforge state).
Seen: `.ui-check/after/crucible-wide.png` (scroll bar on the right, Back in view), `.ui-check/before/sounds-wide.png` (Fade out in view).
