# w55-content-and-rules (track G)

Baseline: 15125 checks, 0 failed (1358 tests) (the run caught my new test: 15128 / 2 failed on the old rule = a mutation check for item 1).

## Calls
- 1: `_spent_key` is always `id:unit name` (was side-wide except Gossip). Study counts (cha/wis mod) are per unit too (they were already read from the unit's own mods). Same target twice: per unit now. HUD call unchanged (uses_left signature same).
- 2: `item.py --mystery "LEVEL:text"` added (Mystery sub-resources); tres.literal quotes `per_mod` as StringName and `attack_stats` as a list (the tool wrote strings). 4 items, AI names `??`: Vesper Blade ?? (enchanted weapon, 2 mysteries, alabaster), Pilgrim's Mail ?? (honed armor, 1, alabaster), Warded Signet ?? (enchanted ring, 2, astral_princess), Unmarked Relic ?? (epic trinket, the unidentified relic: 3 mysteries L1-3, no effects, icor). Mystery texts are flavour only (no rule claims). Display: Item.describe already lists "??? (level N)" so no card item for U.
- 2 (loot): Warded Signet ?? went to alabaster, not astral_princess: items_test.test_loot sums that table's shares to 100 +-1 and a 9th entry rounds to 102.
- 3: tagged `bond` (hand edit of tags, skill.py has no tag edit): Pet, Heel, Stay (Tamer commands), Wildcaller (Ranger passive); Sic left (an attack order). Friendship Disc (rare, already bond) and Heavy Duty Grooming Kit were in no loot table: both now in alabaster w1 (rarity pull makes the rare one rare). Card display of Bond rank: backlog for U.
- 4: the Dean (named halfling, meadows) carries Life by the Gavel (a book: compliant, Ramut), hand-edited `pack` line in Scenes/dean.tscn (unit.py has no pack option; bulwarker/scrapper were hand-set the same way). to_dict writes `pack` via Save.item_out, from_dict restores it only if the key is there (an old save keeps the scene's). Test books_test.test_pack_round_trip (mutation: dropping `pack` from to_dict fails it).
- 5: XP shares reach a stack's riders (they stand in the fight on a tile; under the old `$Units.get_children()` they already did, so no behaviour change) - now `units_in(u.cell, XP_NEAR, where, exact, riders)`. Test battlestack_test.test_riders_share_xp (mutation: riders=false -> 1 paid, fails).
- 6: `units_in(cell, r, ...)`: `r` may be a Callable(Unit)->float (a reach each unit's own; INF = taken at any distance, the or-clause); with a Callable `where` is asked first (the dearer reach is read only for who it keeps). Folded: `evaluators`, `lure_cost`, `_sap` (re-checks is_alive in the body: the old loop asked as it went), `spring` (`x == by or near`), `pop` target scan. Left inline: `_link` (afflict/drive shove units between iterations: an eager list would change who qualifies), Perception brood aura (needs each unit's k, not a list), Doom reached (a falloff, not a radius), pack_hunt followers (free_strike in the test), spread/_scan (mutate suspicion as they go). Test battlestack_test.test_units_in_per_unit_reach; the folded rules are covered by their own tests (suite green).
- 7: knob `AiTuning.calm_reach` (4 tiles; 0 = old: only a foe in sight). On a calm turn `_radiate` plans a skill tagged `friendly_fire` (Doom: the tag already says it touches others) only when a foe its side last made out (`Battle.last_seen`) is within the reach, else only self-only readying skills (Dread) are on the table; their worth is the unchanged foresee/Valuation. "Foes it knows of" = last_seen, not located reads (a position it has). Test doom_test.test_calm_radiate (mutation: stirs = true fails it).
- 8: knob `IllusionTuning.fooled_share` 0.75 (was a fixed 1.0 in Mirage.weight; known_share stays 0.5). mirage_test.test_walkers_weigh_what_they_know updated to the knob (fooled = mean x fooled_share) plus a check that fooled < 1 and >= known. Only the tile walk weighs Illusion Damage in the AI today, so that is the one site.
- 9: `_held_fx` keeps the cache for the last two bar states while `_filling` (`_fx_old`, `_fx_old_bar`; swap back on a return), other staleness (epoch, cell, ground, steady) drops both. Test equip_test.test_held_effects_window (mutation: no swap-back fails it).
- 10: Tests/sims/skill_scaling.gd (3 s; not in the suite) + a `skill scaling` step in Util/nightly.sh (the file is .sh, the backlog said nightly.py) that greps its `PROPOSE` lines into summary.md under "Proposed knob changes (report only)". Metric: Battle.damage_range avg / Unit.ap_cost at ranks 1-5 x all core stats 8/14/20, against the median of every hostile damaging skill (35) in that cell; proposed when the mean standing is off 1 by > band (0.75) or the top rank's standing drifts from rank 1's by > drift (0.75): a `skill.py knob <id> --impact <x>` line (x = current coefficient / standing, clamped 0.4x-2.5x, 0.05 steps). Only skills with damage_range are covered (heals, buffs and cc are not measured: a backlog line). It edits nothing (git status clean after a run). Call: first-run leads are crude (10 of 35 proposed with the defaults), the knobs (band, drift) are args.
- 11: F269 Beasts ?? path exists (Roles/monster.tres:60, Trees/monster_beasts.tres, monster_test PATHS) and is tested: marked. The "allies resolve orders together" half is still open (backlogged).

## Done
- [x] 11 F269 checked
- [x] 10 nightly scaling sim
- [x] 9 _fx_bar window
- [x] 8 mirage worth
- [x] 7 priest calm turn
- [x] 6 units_in per-unit reach
- [x] 5 _share riders
- [x] 4 NPC book + pack save
- [x] 3 Bond
- [x] 2 mysteries items
- [x] 1 prep uses per unit (test_uses_per_unit)

## Next
2 mysteries items, 3 Bond, 4 NPC book + pack save, 5 _share, 6 units_in, 7 priest unease, 8 mirage weight, 9 _fx_bar, 10 nightly, 11 F269 check
