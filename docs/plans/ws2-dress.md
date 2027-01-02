# ws2-dress: wear, hair, garb, hold verbs; the dresser in the Look tab; tint wheel/hex; stage scale (card in docs/plans/soulforge-2.md 3, wave 2)

User, 2026-12-27: "soulforge is high priority"; "agents should be able to use similarly to humans".

## Hard requirements / facts (one line each)
- R20-R25 each verb one titled event, one undo step, one recipe line (`say`); recipe replays from blank.
- R62/R63/R77 one dresser, mounted via `LookSeam.mounts`; no Tavern dresser logic copied (Tavern/UvCatalog/FolkGarb/FolkGrip called read-only).
- R18/R19 refusals are words (`why` + `near`); no instruction sentences in the dresser.
- A1 signature: `make(doll_of: Callable, apply: Callable)`, `apply.call(verb, words) -> bool`, `sync(doll)`, `show_slot(slot)`; never mutates the doll.
- Fact: A1 `FolkDresser` and A2 `UvDoll.put*` setters not on main (e27f16b1): `SoulDresser ??` written, `_folk_put` shim kept.
- Fact: PR 18 (`FolkItems`) not merged: `hold` looks the class up by name (`ProjectSettings.get_global_class_list`), refuses `no_room` without it.
- Fact: PR 18 API: `FolkItems.options(rig)`, `in_hand(p, slot)`, `fits(spec, slot, path)`, `tags(path)`, `MAIN`="weapon", `OFF`="offhand"; PR 18's `Tavern._put` calls `in_hand` itself.
- Fact: recipe compaction keeps the last event per verb key (`k`): a garb key-value event needs its own key, or it would drop earlier ones.
- Fact: baseline needed `--import` first (stale class cache in the copied .godot).

## Files
SoulOps.gd (verbs wear/hair/garb/hold, `_plan` key override), new Scripts/Builders/SoulDresser.gd, LookBuilder.gd (mount, Dress section, wheel/hex row),
UnitStage.gd (whole-number fit scale), Tests/soulops_test.gd (one table test), docs/help/soulforge.md.

## Calls
- [T1] *A1/A2 absent: `SoulDresser ??` (`Scripts/Builders/SoulDresser.gd`) to A1's exact `make(doll_of, apply)`, `sync(doll)`, `show_slot(slot)`; it reads words, on-state and greying from `SoulOps` on a scratch Unit holding the doll, and says every change through `apply`. Duet: adopt it in the Tavern as FolkDresser (one dresser).* Doll mutators stay behind the `_folk_put/_folk_spec/_folk_garb` legacy shim (Duet A2).
- [T1] Mount: `LookBuilder._static_init` appends `SoulDresser.mount` to `LookSeam.mounts`; mounts draw into a "Dress" card (removed when empty). `soulforge_test`'s mount probe now erases only itself (it cleared all mounts: an order leak).
- [T1] Dresser has no beard or tint rows: the Look tab already has Facial hair and Colours (one control per choice); its slots are wear's, hair, hat, robe (and Main/Off hand with FolkItems, replacing weapon/offhand).
- [T1] `garb <hat/robe> <sample/none/own> [key value]`: a sample line always puts the fresh sample; a key-value line keys by the key ("garb robe sleeves") via a `_plan` override (Ops.gd untouched), starts from the worn one when it is that sample, else fresh, so compaction never drops an earlier key and replay ends at the same garb. `hat` holds hats and circlets. Samples go through `UvDoll._ints` (whole numbers whole) so the saved figure round-trips exactly.
- [T1] `wear` reads `UvCatalog.options` by file stem, shown name or sidecar tag; `head` has no `none` (Tavern.KEEP); offhand gated by `FolkGrip.fits` (`no_room`); a two-hander clears the off hand (`FolkGrip.settled`).
- [T1] `hair <style> [ramp]`: Tavern's spec shape (long = long/long; seed 1); ramp defaults to the figure's hair ramp; `hair none` bald.
- [T1] `hold`: `FolkItems` found by name in `ProjectSettings.get_global_class_list()` (compiles without PR 18); words are the catalogue ids ("staff", "orb"), matched by id, stem, shown name or tag; gate `FolkItems.fits`; part via `FolkItems.in_hand`. Without it: `no_room`, empty menu.
- [T1] Hair/garb word menus come from the tables even with no folk figure (an agent asking first); wear needs the figure's rig.
- [T1] Stage: `VIEW` 64 -> 48 (the 32 px cell + PAD 8 each side), zoom = largest whole number fitting the stage width and the panel height less `BELOW`; 3x at wide (was 2x), larger at portrait. The preview column may scroll below the chips.
- [T1] ui_check: a button's icon above its text no longer counts against the text's width (false text-cut on dresser cells); new state `soulforge_dress`.
- [T0] `SoulDresser.THUMBS_KEPT` 256 (thumbnails cached by look); `UnitStage.MIN_SCALE` 2, `MAX_SCALE` 8, `BELOW` 20.
- [T2][taste] Card title "Dress"; hand chips "Main hand"/"Off hand"; dresser cells: picture over name, the worn sample on by id even after its choices change.

## Tests
- `Tests/soulops_test.gd::test_dress_words_and_the_dresser_make_the_same_unit` (table: wear, hair+ramp, garb sample, garb key, garb colour by hex box, hat, hair style): words recipe == dresser cells/picks (state + scene text); `to_dict().figure` round-trips; `hold` refused `no_room` w/o FolkItems (with it: halfling staff, orc holy symbol, off-hand two-hander `no_room`: verified against PR 18, wt29-verifyhold).
- Updated: `soulforge_test` mount probe erases only itself (was `mounts.clear()`).
- Mutations (each failed, reverted): dresser cell doesn't call apply -> 5 fails; `_doll_writes` drops garb -> 3; hold ok without FolkItems -> 1.

## Shots
- before `S/uic-dress/before` (UI-CHECK 3 errors, 322 warnings, 16 captures); after `S/uic-dress/after` (4 errors, 691 warnings, 24 captures incl. new soulforge_dress). Errors are only the known `window` (ultrawide, portrait); warnings are the known portrait small text/taps, more of them from the dresser's controls. Looked at: soulforge_stage-wide (3x stage), soulforge_dress-wide (dresser on Robe, dressed dwarf cleric walking), -portrait, sheet.

## CLI
```
$ Util/god build unit --say "class cleric" ... --say "garb robe clerik-white" --say "hold main staff" --to S/soulcli-dress
garb robe clerik-white: bad_word (cleric-white, cleric-battle, cleric-hooded)
hold main staff: no_room
$ Util/god build unit --say "name Brin Ash" --say "class cleric" --say "species dwarf" --say "figure folk" --say "wear boots boots-tall-ai" --say "hair curly ember" --say "garb robe cleric-white" --say "garb robe cleric-white sleeves long" --say "garb hat mitre-white-gold" --to S/soulcli-dress
added S/soulcli-dress/Scenes/brin_ash.tscn
$ Util/god soul words garb
garment: hat robe
```

## Done / next
- Baseline 18646 checks, 0 failed (1827 tests) (after `--import`).
- Targeted `soul forge look stage ops`: 588 checks, 0 failed (85 tests). unit.py check ok, skill.py check ok (known_tags refreshed), launch log clean.
- Final full suite: 18666 checks, 0 failed (1828 tests) (a first run had 1 fail, ideas_test.test_ideas_budget's timing slice under 4 parallel godot runs; passes alone and on rerun).
- Undone: `hold` with FolkItems untested here (PR 18 unmerged); A2 setter swap (A2 absent); dresser thumbnails cost ~15-40 ms a slot cached on M3 (first draw ~100 ms); `god soul words garb` lists only the first argument (later ones hang on it).
