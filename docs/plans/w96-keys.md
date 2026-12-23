# w96-keys: forge keys, the Fibrous Tonic, key ownership (card of docs/plans/forges.md 6.2; branch w96-keys)

## Requirements met
- R32-R35: Soulkey, Skillkey ??, Worldkey ??, Journeykey ??, Allkey ??, legendary, slot `key`, tagged `key` + forge id; never consumed (no consumer path; test).
- R36: `Expanded.owns(forge)` reads held items for a slot-`key` item carrying the forge tag; `open()` unchanged (debug or owns).
- R37: all seven items through `Util/item.py`.
- R38: Stashkey item (tags `key`, `stash`). The limit itself is the Stash card's (R67).
- R52-R55: Fibrous Tonic, uncommon consumable, `instils = Properties/bearded.tres` (tag `beard`); `Item.instil()` puts the property on a unit's bio and uses it up; humanoid loot tables list it; keys in no table (D4 default).
- R67 respected: no PartyPanel/stash/Game/Save/HUD edits.

## Facts
- Keys are read through `Game.stash` (Array[Item]) in ONE place: `Expanded.held()`; Tonic use-up is one line in `Item.instil()` (`Game.stash.erase(self)`). The Stash card's ItemStore swaps both.
- A unit's property tags merge into `tags` at `_ready` only, so `instil(unit)` also appends the property's tags to `unit.tags` live.
- A scene's Bio is a shared sub_resource: `instil(unit)` duplicates it for the unit before adding the property.

## Seams for the host (copy into forges-requirements.md)
- R72 *Using the Tonic: the Stash or Party screen calls `Item.instil(unit_or_bio) -> bool` (adds `instils` to the bio's properties, tags to the unit, erases the Tonic from `Game.stash`; false if already held or no `instils`). Nothing in PartyPanel/Stash calls it yet.*
- R73 *`Battle._act_use_item` still accepts any consumable, so a Tonic "used" in battle is wasted; the Battle owner should refuse `it.instils != null` (it is a between-battle item, like a Heart).*
- R74 *`Expanded.held()` is the one read of owned keys; the Stash card re-points it at `ItemStore.by_tag(&"key")` (a slot-`key` item tagged with the forge id).*

## Calls
- [T1] Tonic tagged `beard` (the table said none new): gives it the trim colour; has_tag reads worn items only, so no rule sees it.
- [T1] Forge tag first, `key` second in a key's tags: `Item.trim()` takes the first coloured non-plain tag, so each key shows its forge's Crucible tint. All eight tags `--human`, kind `target` (never a skill modifier), colours the Crucible tints; `key` gold, `stash` the book brown, `beard` brown.
- [T1] humanoid tables = astral_princess (human), demonologist, icor (wizard); alabaster (golem) and librarium_* (golems) skipped.
- [T0] Tonic weight: demonologist and icor 1.0; astral_princess 0.4 (about 4% of a drop). items_test.test_loot pins that table's shares summing to 100 +-1 with rounding, and 0.5, 0.6, 0.75, 1.0 all broke it; 0.4 passes with no test edit.
- [T1] item.py: `instils` is its own rule (consumable only), not folded into the book rule (the book rule reads only temper, leans, favours, so an instils-only item already passes it); `--set instils=<property id>` writes an ext_resource; a key slot item must carry the `key` tag.
- [T1] icon.py draws a key (ring bow, shaft, teeth) in the trim for slot `key`.
- [T1] `Item.instil(target)` takes a Unit or a Bio; a Unit gets its own bio copy and the property's tags at once (they join at `_ready` only).
- [T2][taste] Item.describe() for a key: "Key item: opens Soulforge".
- No Stashkey consumer: the limit is the Stash card's (R67).

## As built
- `Scripts/Item.gd`: slot enum `key`; Book group `instils: Property`; `instil()`; key line in `describe()`.
- `Util/item.py`: slot docs, `--set instils=`, two check rules. `Util/icon.py`: key shape.
- Tags `key, soulforge, skillforge, worldforge, journeyforge, allforge, stash, beard` (Glossary, Tags, known_tags.json); `Properties/bearded.tres`.
- `Items/{soulkey,skillkey,worldkey,journeykey,allkey,stashkey,fibrous_tonic}.tres` + icons; Tonic in `Loot/{astral_princess,demonologist,icor}.tres`.
- `Scripts/Forge/Expanded.gd`: `owns(forge)`, `held()`.
- `Tests/keys_test.gd` (test_keys_open, test_tonic, test_loot; 70 checks). Existing tests changed: none.
- Mutation spot-checks (each failed the test, then reverted): owns always false; owns ignoring the forge; Tonic not erased; shared bio not copied (first run passed: villagers have no bio, so the test now shares a Bio on purpose, then failed); key erased on query.
- Suite: start 16477 checks, 0 failed (1648 tests); end 16532 checks, 0 failed (1651 tests). Launch log: only "11 resources still in use at exit".
- Undone: nothing calls `Item.instil` yet (R72), Battle still lets a Tonic be "used" (R73), the Stash read (R74).
