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
