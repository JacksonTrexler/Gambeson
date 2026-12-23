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
(filled as built)

## As built
(filled as built)
