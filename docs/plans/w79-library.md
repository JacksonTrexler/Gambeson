# w79-library (queue card w-library, F286): phase 1

Goal: Libranium (a rare Librarium drop), the Library (a walkable home-area place, sealed until 2 Libranium are spent), builds planned on the standard skills screen seen through dust, saved, loaded onto a party unit.
User's words (2026-12-22, `docs/agents/answers-2026-12-22.md`): "librarium: rare drop from completion libranium: a precious metal used to enhance libraries. 2 to unlock library in home area (not demo menu its new kind of like gamut's tower)". Sheet 2026-12-21 F286: "Plan and save builds; once upgraded, run configurable battle simulations with saved builds against collected bestiary entries. A thin bestiary for now. It uses the standard skill UI, colour-shifted and dimmed to look older and dustier."

## As built
- `Items/libranium.tres` (`item.py new --human`, consumable/rare/tag metal, no ??): a stash item, counted by file (`Builds.libranium()`). Nearest precedent: Hearts/charts are stash consumables; no currency exists.
- `Dungeon.prize: Loot` + `Dungeon.windfall(rng)`, rolled in `Dungeon.arrive()`; `Loot/libranium.tres` `chance` 0.15 is the knob; `Dungeons/librarium.tres` sets it. Listed among the Librarium's drops (`entries(&"drops")`, after the charts).
- `Librarium.gd` now calls `Dungeon.arrive(battle)` instead of its own copy of the first half (so it gets the prize, charts and `Game.place`).
- `Game.library` ({open, builds}) in the save (`library` key; additive, VERSION stays 2); reset in `Game.reset()` and Tests/run.gd.
- `Builds.gd`: `unlock()` (spends `LibraryTuning.cost` Libranium), `record`/`keep`/`forget`, `fits`/`load_onto` (same class, level pays for the spending; the leader's `Game.equipped` follows), `plan_unit`.
- `Library.gd` + `Scenes/library.tscn`: hall (13x9) with a lectern (sealed gate, then the desk) and an exit, walked like the tower; `Entry` has a Library button (visible with a roster) -> scene.
- `LibraryDesk.gd`: list (plan per roster member, builds with bar icons, Load per fitting member, Edit, X) and the plan screen: the HUD scene's own skills screen (`SkillTree`, repacked at runtime, so it stays the standard one) on a bare unit at the member's level, with name, Save, Reset, Back.
- Shots (`docs/agents/img/w79-library/`): hall, gate (2 / 2 with the Libranium icon), desk (plan per member, a saved build with bar icons, Load, Edit, X), build screen (the skills screen, dusty, Save/Reset in its heading row). The plan screen is scaled 0.9 (`LibraryDesk.FIT`): the skills screen is already taller than the HUD's room for it (the HUD's Adventurer page clips its heading too: an existing quirk, left).
- Dust: `Scenes/UI/dust.gdshader` over the whole Library (screen texture: fade to old paper, dim, vignette, speckle); numbers in `Tuning/library.tres` (`LibraryTuning`).
- Tests: `Tests/library_test.gd` (drop, unlock + save, build round trip, desk). Mutation spot-checks below.

## Calls
- [T0] cost 2 (user), drop chance 0.15, dust fade 0.55 / dim 0.74 / grain 0.05, tint (0.86, 0.74, 0.52): knobs in `Loot/libranium.tres`, `Tuning/library.tres`.
- [T1] The home area does not exist yet; the Entry screen is the hub that reaches Gamut's Tower (its Scenario choice). The Library is reached by an Entry button (not a scenario entry in the demo's scenario list), a scene of its own like the tower. When the overworld arrives it moves to a door there.
- [T1] Libranium is a plain stash Item, not a new currency field on Game: saves, drops, spoils, victory screen already carry items; the unlock counts them.
- [T1] "Home area ... sealed": the scene is always enterable; its gate shows the held/cost count (icon + `n / 2`), Unlock spends. A sealed place stays visible on the Entry rather than hidden.
- [T1] A build is a class's plan (learned, purchases, trees, picks, bar) and loads only onto a roster member of that class whose level's points (level - 1) cover its spending. Level, XP, items stay the member's.
- [T1] Hotbar: a plan's bar is what the unit's auto-equip arranges as it buys (as in play); the desk shows it as icons. Arranging the bar by hand inside the plan is not built (follow-up).
- [T1] `Dungeon.prize` is a generic field (a Loot a dungeon may drop on a win) rather than a Librarium-only knob in `LibrariumTuning`: any dungeon can take a windfall.
- [T2][taste] Dust as a screen-space overlay (one shader) rather than a modulate on the skills screen: it colour-shifts (greyscale toward tint), vignettes and speckles the whole place, UI included.
- [T2][taste] Names: "Library" (user's), "Libranium" (user's), "Sealed" (hall label), build default names "<Class> <n>": no ??.
- [T3] ASK: is the Library's door an Entry button for now, or should it be a scenario entry or a door in a tower-like hub? (built as the button; one-line change either way.)

## Follow-ups (not phase 1)
- [ ] Library upgrade path (what Libranium "enhances": spend more Libranium for levels of the Library).
- [ ] Battle simulations of saved builds against bestiary entries (configurable).
- [ ] The bestiary (thin: collected monster entries, from Knowledge).
- [ ] Arrange the hotbar by hand in a plan.
- [ ] A shared walkable-hall base for `GamutsTower` and `Library` (stepping, walk_to, pad repeat are duplicated).
- [ ] Move the Library door to the home area when it exists.

## Mutation spot-checks
(filled below)
- windfall ignoring `chance` (always drops): `test_drop` fails (rate, and the zero-chance case).
- Save dropping `library`: `test_unlock` (stays open through the save) and `test_build` (the save keeps it) fail.
- `unlock()` spending nothing: `test_unlock` fails (spends the cost; nothing more spent).
- `fits()` ignoring level: `test_build` fails (fits / a member that can't is untouched).
- `load_onto()` not carrying the bar: `test_build` fails (the leader's bar is the build's).
