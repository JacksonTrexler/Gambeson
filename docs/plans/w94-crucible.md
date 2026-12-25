# w94-crucible (card of docs/plans/forges.md; section 5, L1, D1)

## Requirements met (docs/plans/forges-requirements.md)
- R1 Home option "Crucible" (the anvil, `Home.CRUCIBLE` (3,-3)); R2 forges lockable, never in debug (`CrucibleTuning.open(forge, debug)`).
- R3 forge names as given, no ` ??`; R10 the hub is also the dev-tool launcher (`./gforge`, `god build crucible`).
- R15/R16 easy, controller friendly: tiles are Buttons (arrows/D-pad, Enter/A, Esc/B); R56/R58 sounds come from UiFeel, nothing per button; audition buttons carry `ui_silent`.
- R18 no caption or instruction sentence on either screen; how-to in `docs/help/crucible.md`.
- Facts: Sound Lab already hosts embedded (`closed` signal); Builder `back_scene` is an export (default entry); `Pad.back(e)` is the cancel test; `SceneTree.change_scene_to_node` exists.

## Calls
- [T1] Hub opens the Sound Lab hosted (in place, a Back button over a ground; `closed` or B/Esc returns), as the lab was built to; no lab edit beyond `ui_silent`.
- [T1] "Each tool's way back returns to the hub": the four builder scenes carry `back_scene = Crucible.SCENE`; the test makes every later forge scene (non-hosted, scene exists) do the same, so a forge card that forgets fails it.
- [T1] `CrucibleTuning.locked` = every forge shut at once (the Crucible "door"); `gates` rule words other than `open` count as unmet until D1 adds rules (`met()`).
- [T1] Home returns by `Home.come_back_from(cell)` / `Home.arrive` (generic); replaces `back_from_library` (Library.gd one line).
- [T1] Home labels all sit 18 px over their mark (the bench's moved up 4 px).
- [T1] A locked tile's press is the error click (meta `ui_cue` = `ui_error`) and opens nothing; no sentence.
- [T2][taste] Tile icons drawn in code (spark, mountains, flame, speaker, window, lock), per-forge tints; the forge's glow breathes and embers rise. Name "UI builder" is a plain label of the existing tool (no ??).
- [T2][taste] Back button 33 design px tall so it taps at 44 pt on a phone.
- Seams: recent-drafts row waits on Drafts (w93-kit-edit): it goes under `grid` in `Crucible._ready`. The Stash row (w96) is one row in `Home.features()`. Journeyforge/Allforge: set their scenes in `Crucible.FORGES` (`Scenes/Forges/journeyforge.tscn`, `allforge.tscn` guessed). A battle entered by Try it returns to the builder scene, whose `back_scene` is the hub.

## Done
Home features table (cell, label, mark, open) with Crucible third; hub + scene; tuning; `./gforge`, `Util/god`/`god.ps1`; `ui_silent` on Play/As UI/As hit/As cue; `docs/help/crucible.md` + index; `Tests/crucible_test.gd` (4 tests, 15 checks); `ui_check.gd` states `home`, `crucible`.

## Shots
`S/shot_crucible/before` (home, 8 sizes: `UI-CHECK 1 errors, 0 warnings`), `after` / `after2` (home + crucible). Only error: portrait window is 1170x2104 on this Mac (OS limit). Left: portrait text-small on Back (known, F292).

## Mutation spot-checks
each broken then reverted, each caught by crucible_test: debug bypass removed (test_lock), gate ignored (test_lock x2), back to the wrong cell (test_back x2), an audition button not silent (test_audition), the anvil row opening the Library (test_door).

## Suite
Start 16277 checks (1 failed: skills_test.test_wiring, a brood-gist lint from the base, passes on a later run). End 16295 checks, 0 failed (1617 tests). Launch log: only the known 'resources still in use'. `skill.py check` ok, `help.py check` ok. Locked tile art not looked at in a shot (the default is all open).
