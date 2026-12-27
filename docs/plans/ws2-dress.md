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

## Tests

## Done / next
