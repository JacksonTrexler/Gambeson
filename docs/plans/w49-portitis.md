# w49-portitis (F266, card B)
User: "portitis prevents external summons (e.g. creature from one plane enters into a new one abruptly) from moving immediately by restricting AP / dex mod on the first turn or so, dependent on extreme blurred con check."
## Readings
- w48: Portitis was a lasting `helpless` status on every summon_per_rank unit, a Con save each turn (`_overcome`, `overcome` bear).
- Check.blurred(tags,[vs]) gives the share 0..1 of a `blurry` effect that lands; Hybrid.dc(rung, word, rank) eases by stat count; AP: `ap` stat scales general+wis pools, `dex_ap` the dex (move) pool (Unit._pools).
## Calls (questions)
1. External = tag `planar ??` (mechanic.py tag, kind condition so a modifier can name it; shown "Planar ??"), set on arrival by `summon_per_rank.external` (data flag, true on Summon Demon). Skeleton, Theseus, Meadow Portal unit no longer get Portitis (conjured/raised are local). Astral/void arrivals: no summon skill exists for them; any later arrival calls `Battle.portitis(u)` on a `planar` unit.
2. Effect = two statuses shown as one "Portitis" (no `cc` bear: forced_test ties cc to hard stops): `ap` -25%/rank and `dex_ap` -25%/rank (dex mod's move AP). Not helpless. "dex mod" read as the dex AP pool, not the Dex score/Defense.
3. One save at arrival (not each turn): Con, rung "extreme" (= impossible, flat 30), rank 0, blurred. share = Check.blurred; ranks = ceil(share x 4); turns = max(ceil(share x 2), 1). Clear pass (share 0) = no Portitis. Knobs in Tuning/stack.tres (StackTuning): portitis_difficulty, portitis_rank, portitis_check (a hybrid word eases it), portitis_turns (2).
4. Removed: `_overcome`, the `overcome` bear on Portitis (the `overcome` Effect stat of Coyote is separate, untouched).
## As built
Effects/portitis.tres (ap), portitis_dex.tres; Battle.portitis(); summon_per_rank.external; Scripts/Tags+Glossary (planar); StackTuning knobs.
## Tests
summon_test.test_portitis rewritten: skeleton not planar/unaffected; demon planar with both effects, not helpless; trivial rung = none; non-planar untouched. Mutation (planar guard removed) fails it; reverted.
