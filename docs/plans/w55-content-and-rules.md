# w55-content-and-rules (track G)

Baseline: 15125 checks, 0 failed (1358 tests) (the run caught my new test: 15128 / 2 failed on the old rule = a mutation check for item 1).

## Calls
- 1: `_spent_key` is always `id:unit name` (was side-wide except Gossip). Study counts (cha/wis mod) are per unit too (they were already read from the unit's own mods). Same target twice: per unit now. HUD call unchanged (uses_left signature same).
- 2: `item.py --mystery "LEVEL:text"` added (Mystery sub-resources); tres.literal quotes `per_mod` as StringName and `attack_stats` as a list (the tool wrote strings). 4 items, AI names `??`: Vesper Blade ?? (enchanted weapon, 2 mysteries, alabaster), Pilgrim's Mail ?? (honed armor, 1, alabaster), Warded Signet ?? (enchanted ring, 2, astral_princess), Unmarked Relic (epic trinket, the unidentified relic: 3 mysteries L1-3, no effects, icor; its name is plain: a descriptor, no `??` call: shown "Unmarked Relic" is AI-made, so see below). Mystery texts are flavour only (no rule claims). Display: Item.describe already lists "??? (level N)" so no card item for U.

## Done
- [x] 2 mysteries items
- [x] 1 prep uses per unit (test_uses_per_unit)

## Next
2 mysteries items, 3 Bond, 4 NPC book + pack save, 5 _share, 6 units_in, 7 priest unease, 8 mirage weight, 9 _fx_bar, 10 nightly, 11 F269 check
