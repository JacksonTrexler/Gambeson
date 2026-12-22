# w83-home (cards w-home, w-library-builds; F286)

Goal: Home (walkable caravan wagon) between the entry screen and the Library / Venture on; Library open by setting; lettered builds per roster unit, swapped in PREP.
User's words (follow-up.md F286): "library is a place a unit can go from home, home is where a unit decides what to do next, it's a spacious, though when starting out empty caravan carriage / wagon. only library and 'venture on' are home options at present. library will be locked later but leave it open for now." / "select party unit options from roster, and create lettered builds for them to use as presets during preparation. available build options is unit int mod (lowest 0) + library level. A would be a units default build until swapped".
Baseline: 15915 checks, 0 failed (1524 tests).

## As built
- `Scripts/Home.gd` + `Scenes/home.tscn`: WalkHall 13x7 wagon; door (west) -> Library, driver's bench (east) -> panel "Venture on" / Back; Esc -> entry. Entry's Library button is now Home (`%Home`, `open_home`, sets `Home.next_scene` to the picked scenario). Library's Out returns to Home (`Home.back_from_library`). `Home.set_out()` = the Continue starter (Entry._continue uses it).
- `LibraryTuning.locked` (false). `Builds.level()` is >= 1 when not locked; Libranium still raises it.
- Lettered builds: `Builds.count/slots/letter/pick/at/letters/made/affords/swap/make/swap_member`; entry/unit dict keys `builds` (Array, {} = not made) + `build` (index). `Unit.builds/build`, `to_dict/from_dict` carry them (live KEYS written back into letters()[build]), `Unit._take_kit` shared with from_dict, `Unit.take_build()` live swap.
- Desk: a row of letter buttons per roster unit (slots), made ones full, current gold; opens the plan screen for that letter (Save, Use, Reset; no name).
- PREP: `Battle.swap_build(u, k)` (journalled action, `build_swapped` signal); `PhaseBox.show_builds` letters under the Preparing box for the selected party unit (leader else), >1 made only.

## Calls
- [T1] Gate: `LibraryTuning.locked` (default off); off, `Builds.level()` is 1 at least (so the level-1 `+1` of the build count holds), `unlock()` and the gate stay for when it is on. Existing gate tests turn it on.
- [T1] Letters live in the roster entry / `Unit.to_dict()` (`builds`, `build`), not in the named-build list (`Game.library.builds`, still the Library's shared presets and the sim desk's source). The unit's own KEYS are the letter it is in; `letters()` writes them back, so anything learned in battle stays with its letter.
- [T1] Swap-back question (record): a PREP swap persists (the chosen letter stays the unit's build; A is only the default until swapped, the user's words), it does not restore after the battle. The old letter is kept as it stood.
- [T1] A letter whose points the unit's level can't pay is greyed in PREP and refused by `swap_build`/`Builds.make`.
- [T1] Count uses the class's int stat at the desk (roster entries hold no live stats); PREP needs no count (only made letters).
- [T1] Esc on Home goes to the entry screen (party and settings live there); no drawn exit, since the user named only two options.
- [T1] Venture on = Continue's flow (`Home.set_out()`, prep true) into the scenario the entry screen had picked (`Home.next_scene`); the bench asks (Venture on / Back) rather than leaving on a step.
- [T1] PREP letters sit in the Preparing box (`PhaseBox.show_builds`), for the selected party unit else the leader, only when 2+ letters are made; letters only, no sentences.
- [T2][taste] Home is a 13x7 plank floor with a door, a bench, a bedroll and a lantern, drawn by `_draw_marks` (no new PNG); the nouns "Home" and "Venture on" are the user's, no `??`.
- [T3] ASK: none.

## Mutation spot-checks
- Gate ignoring the setting (`level()` without `locked`): test_home and test_letters fail.
- Count taking a negative mod (`maxi(int_mod + level, 1)`): test_letters fails (count(-1) at level 3).
- `swap_build` without the PREP check: test_prep_swap fails.
- `Builds.make` not applying to the letter it is in (A default): test_letters crashes on A's kit (fails).
- Venture on without `set_out()`: test_home fails.

## Tests
`Tests/home_test.gd` (test_home, test_letters, test_prep_swap); `Tests/library_test.gd` test_unlock turns the lock on for its gate. Suite 15915 -> 15937 checks, 0 failed.

## Undone
- Named builds list is untouched (Plan row stays beside the letter rows); not merged into letters.
- Shots: `docs/agents/img/w83-home/` (home, home-bench, desk-letters, prep-a, prep-b; seen).
- Not built: Librarium studies, units' own ideas (w-library-ideas).
