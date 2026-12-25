# w96-allforge: Allforge v1, the Item, Appearance and Icon tabs (forges.md 6 Allforge row, 1, 7)

Branch `w96-allforge`. Starting suite (36967ba1): 16654 checks, 0 failed (1663 tests).

## Requirements and facts (dense; R ids from forges-requirements.md)
- R8 Allforge = equipment and items incl. armor appearance. User: "allforge (equipment and items, armor appearance)". R9 in-game Add to game publishes to `user://content/items`, a source run writes `res://Items`.
- R11 composable atomic parts; R13 one ForgeShell, Try it the one primary action; R18/R19 no instruction text, marks + counts.
- R20-R25 every pick is one ForgeLog event titled by its atom; a recipe replays on blank to the same item; rewind = cursor.
- R26-R28 hidden id and Keyed in resource metadata (no Item.gd field); R27/R36 expanded props open in a debug build or with the Allkey, a save with one off what it was copied from is Keyed.
- R31/R37 output passes `ContentCheck.problems("item")` and `Util/item.py check` (an item written by Add to game in a source run was checked: ok, inline parts included).
- R62-R66 PR 8 owns figures, rigs, UV pieces and the Tavern's dresser: no second dresser, no file of PR 8's, no new rendering. The seam is `AppearanceBuilder.mounts` (as `LookSeam.mounts`).
- R69 a hub row is id, name, scene, tint, kinds; every forge scene's `back_scene` is the hub (`crucible_test` checks every row; one check here ties the row).
- R75 a tab names itself by class (`ItemBuilder` "Item", `AppearanceBuilder` "Appearance"): a `TAB_NAME` const in a base class clashes in its child, so neither has one. `ForgeShell.pages` is `Array[Control]`; the Icon tab is a tool mounted from the shell.
- Facts: armor must lend an equipment skill (`Skills/armor.tres`, "no equipment"); `ContentCheck` has no name rule for items (the builder adds "no name", "name taken"); a player's missing icon is a warn. `Item.parts` hold `SpritePart`s: the older kind (`Parts/<slot>/`, no sidecar: Paperdoll's) and the component kind (`Assets/parts-sample/`, with a sidecar: PrefabDoll's, which leaves the older kind out). Ramps exist only on a `PrefabDoll` (`ramps`), not on an item.
- Siblings (not mine): worldforge-maps (Arena, ArenaSetup, Locale, ScenarioBuilder, worldforge.tscn), scenarios (Scenario, Entry, role.py), soul-species (Race, LookBuilder, LookSeam).

## Files
New: `Scripts/Builders/ItemBuilder.gd`, `AppearanceBuilder.gd`, `Scenes/Forges/allforge.tscn` (ForgeShell `allforge`: Item, Appearance, Icon), `docs/help/allforge.md` (+ one `index.md` line), `Tests/allforge_test.gd`.
Edited: `Scripts/Forges/Crucible.gd` (Allforge row: `kinds = ["item"]`; the scene path was already right), `Util/ui_check.gd` (states `allforge`, `allforge_look`, `allforge_icon`), `Assets/content/known_tags.json` (regenerated: new `&"word"`s: slots, `torso`...).

## Calls
- [T1] **One item, one history across Item and Appearance** (Soulforge's `lead()` pattern): the Appearance tab extends `ItemBuilder`, borrows the first tab's item and history, so undo from any tab undoes the same history and one recipe holds every pick. Name, drafts, Save, Add to game, Try it are the lead's.
- [T1] **Atoms are chips and pickers above the generic form** (as `SkillCompose`, kept in `ItemBuilder.extend_form`, no extra file): Slot, Rarity, Rank chips; `+ Effect` (Picker over `Catalogue.of(&"Effect")` plus a pinned Blank), `+ Lends` (Picker over skills), `Emblem` (Picker: the symbols and every coloured tag, None pinned) and scope chips. Each is one `Form.atom` event: "Slot", "Rarity", "Rank", "Effect", "Lends", "Emblem", "Scope". The generic form below shows only the export groups the slot uses (armor: Armor, Emblem; weapon; trinket; consumable: Trinket (potions), Book, Knowledge, Study; key: none) and skips name, slot, rarity, rank, parts and mysteries.
- [T1] **Slot change keeps armor honest**: armor lends `Skills/armor.tres` (its Defense); picking armor puts it there, any other slot takes it off, each its own event ("Lends"), so undo is exact.
- [T1] **Expanded options are values, not props**: legendary and mythic rarity, a rank past 3 (`FREE_RANK`) and the key slot. The kit's seam greys whole props, which would lock common to epic too, so the chips carry the gate (`open_to`: dimmed, no focus, a "Key" tooltip) and `_keyed()` is overridden: Keyed when one is held that the item it was copied from (`_origin`, else blank) did not have, `Content.mark_keyed`. `Expanded.open(forge)` is the one gate; a copy of a shipped item with nothing moved is not Keyed (test).
- [T1] **The key slot is a debug build's alone** (`Expanded.debug`), not the Allkey's: a key an item makes could carry another forge's id and open it (a player with the Allkey would mint the rest). Brief said "key in debug only"; the Keyed mark is set anyway.
- [T1] **Ramps are baked from the part's source with the doll's own pass**: no item field holds ramps and the wearer's doll recolors an item's part by its own ramps, so an item's ramp is applied to its part's pixels (`PartOps.recolor`, the pass `PrefabDoll._px` runs) and the part that comes of it (inline `ImageTexture`, sidecar copied) names its `from` (the source file) and `ramps` (material -> name) in its `sidecar`, and nulls the baked materials' tones so the wearer's ramps leave them be. Another ramp, or Original, bakes again from `from`, so nothing is lost; the Appearance tab reads the ramps back from the parts (no builder state: undo, redo, resume and replay need none). The log holds the pixels (ForgeLog encodes an inline `ImageTexture`); a recipe with a baked part is a few KB. No new rendering code.
- [T1] **Ramps show only for component parts** (a sidecar names materials); the older kind has none to pick. An armor set (`Parts/sets/`) fills its slots at once, in the ramps the item already wears. A slot picked again replaces its part; an accessory is one slot here.
- [T1] **The doll preview is the existing one**: `ItemBuilder.preview_doll()` = `Dolls/prefab_duelist.tres` (a copy, on the body picked) when any part is a component, else a `Paperdoll` with `Parts/head/human_tan-ai`; the unit wears the item (`Unit.equip`), `DollLook.frames(u)` dresses it (the game's own glue), animated by a Timer on its "waiting" frames. The body chips (`LookSeam.bodies()`) are a preview's choice, no event. `preview_doll` lives on `ItemBuilder` (the parent): a parent naming its subclass is a compile cycle.
- [T1] **Try it** puts a unit of the class picked (`level`, foes, faction as Skillforge) wearing the item on that doll against foes; a consumable sits in its trinket slot (how a potion is used from it: `Battle._act_use_item`).
- [T1] **Add to game**: source run writes `Items/<id>.tres` and, when it has none, the placeholder icon (`IconBuilder.placeholder`, the mark) so `item.py check` holds at once; the Icon tab replaces it. A game publishes to `user://content/items/` after ContentCheck's bad count is 0. "name taken": a shipped `Items/<id>.tres` (a copy may keep the name it came with), or another player file; the file last written is exempt (a second publish of its own name).
- [T1] **A copy is a new thing**: `adopt()` drops the ` ??` on the name (a person makes it now) and the `gid`; Keyed stays.
- [T1] **ContentCheck unchanged** (w94-validators' file): the item rules are item.py's twin as they were; the name rules and nothing else are the builder's.
- [T1] **Crucible row**: the scene path was already `allforge.tscn`; `kinds = ["item"]` added (a draft's kind is `item`, so Recent resumes the forge).
- [T2][taste] Names: "Allforge" (the user's, no `??`), tabs "Item", "Appearance", "Icon"; chip words are the enum words. No tag or class made up.
- [T2][taste] `Util/god` untouched (siblings edit it): no `./gall` script; the hub opens the forge.
- [T0] `FREE_RANK` 3, `MAX_RANK` 6 (chips), `PREVIEW_SCALE` 3.

## As built
- `ItemBuilder` (Item tab, also the lead): `set_slot/set_rarity/set_rank`, `add_effect/open_effects`, `lend/open_skills`, `set_emblem/set_scope/open_emblems`, `open_to`, `expanded_used`, `_keyed`, `check` (+ name rules), `wearer`, `preview_doll`, `try_it`, `save_draft`, `add_to_project`, `publish`, the `lead()` sharing methods.
- `AppearanceBuilder`: `catalogue/part_entries/slots` (static), `original/ramps_of/materials_of/recolored` (static), `set_part/set_armor_set/set_ramp`, `open_slot/open_sets`, `mounts` (static seam: Callables `(box, item, builder)`), preview doll + body chips.
- `Tests/allforge_test.gd`: 4 tests, 35 checks (publish + ContentCheck + Content.find + Try it wear + recipe replay + rewind; expanded gate + Keyed; mount seam + doll; hub row + back_scene).

## Mutation spot-checks (each failed the named test, reverted)
rarity gate always open (expanded test: 2); ramp not applied (publish test: bake, pixels, doll); `_keyed` never marks (Keyed: 2); `_pick` not recording the atom (titles, recipe, rewind: 5); `kinds` removed from the hub row (hub test).

## Shots (`.ui-check/after` in the worktree; local)
`UI-CHECK 3 errors, 476 warnings, 8 notes in 24 captures -> .ui-check/after/report.md` (allforge, allforge_look, allforge_icon at the 8 sizes). The errors are the OS giving 1170x2104 at portrait (one a state, as every forge). Warnings are tap-small and text-small, the builders' classes (tab strip 25 pt, buttons 20 pt at landscape). The one prose NOTE is the item's own description in the preview (as the skill detail's). Looked at wide and portrait of the Item and Appearance tabs and wide of Icon: tabs over one bar, chips coloured and dense, the scope chips under the emblem, the doll animated on a body chip row, the ramp chips in their ramp's light tone. Fixed after looking: scope chips greyed until an emblem is held; ramp chips take their lightest tone (dark ramps were unreadable); effect lines read `Effect.title()`.

## Not done
- Loot tables in-game (D2). A dye (any colour) ramp: `PartData.ramp` takes "#hex" and `recolored` would bake it, no picker yet. `Util/god` / `gall`. The UV pieces and the dresser (PR 8) mount through `AppearanceBuilder.mounts`.
- `python3 Util/help.py check` fails on the base too ("stale: terms.md"); not mine, left.
