# w85-ai-debuffs: debuff valuation, the Interdict repeat, Ring of Blue Blazes in a loot table

Goal: Humble, Brain Drain, Haluca lose to Hex/Death; the AI recasts Interdict on an Interdicted foe; the Ring is in no table. Files: `Scripts/AI.gd`, `Loot/alabaster.tres`, `Tests/ai_tactics_test.gd`. No behaviour file touched (sibling w85-cast-b4b).

## Readings
- Probe (`why_unused`, level 1, full HP foe): Humble 0.72, Brain Drain 0.36, Haluca 2.20 vs Strike 3.3, Hex 2.3, Death 9.9. Haluca cast 3 times in a turn on the same foe; Interdict 4 times (the `effects[0] in r.effects` penalty was a flat -1 and did not see the foe's own cast).
- Skill-use sim (3 seeds x 6 scenarios): Humble/Brain Drain/Haluca rarely have AP + reach + mana at once (`_pick` probe on 'long': 0 turns with afford and reach both true for Humble/Brain Drain). Their casts barely move whatever the price: harm price 0.15 -> 1.0 (6x): Humble/Brain Drain/Haluca still 0 casts on long/fog/open. The lever is not the valuation.
- Duels (3v3 level 1 warlock, A also holds X, n=60), Brain Drain: harm price 0.15 -> 47% (2.0 casts/fight), 0.25 -> 40% (2.35), 0.4 -> 12% (4.6). Valuing it higher is WORSE play: rank I Brain Drain is a ~24% chance of one lost turn for 4 AP and mana. The old price is about right.
- Humble: `cap = hp - 1%` (min 1 HP) so every cast takes >= 1 HP off the foe at once, no roll, 2 AP, low cost: it is unmissable direct damage plus a heal lock. Base duel 92% (7.0 casts/fight), already dominant before this card; the AI already casts it. Its `foresee` harms (share of max cut x turns) says nothing of that 1 HP.

## Calls
- [T1] Debuff valuation: no change of price. The brief's premise (the AI undervalues) fails the duel evidence above for Brain Drain; Humble is already over-cast. A `harm_worth` knob was built (0.25), measured (Brain Drain 40%, Humble 95%) and removed; `more` stays at `debuff_worth`.
- [T1] Repeat/stacking, generic: a debuff is worth what a cast would ADD to the target: `AI._added(u, r, t, e, lasts)` = lasts less what t bears of it (an effect is one entry on a unit: `afflict()` renews, never doubles): its own side's cast with its turns left (`Applied.by`, `.turns`; a caster knows its own), else read on it (`r.effects`) = a whole course, else all. `AI._renewal()` = mean share over the skill's effects; scales `cc` (so a cc-tagged Interdict) and the effects floor in `score()`; `_debuff()` sums `_added()` for its harmful effects. Replaces `_pick`'s flat -1 on `effects[0] in r.effects`.
- [T1] Item: Ring of Blue Blazes (epic trinket) into `Loot/alabaster.tres` (the mixed trinket/weapon table that already holds the epic Fire Insignia, Unrestrictive Insignia), weight 1 like its other epics. Added through `item.py`'s `add_to_loot` (no CLI verb for an existing item).
- [T2][taste] Tests are two: pricing against a blow (Brain Drain on a foe that saves badly, Humble on a hurt healer, both beat a blow that hardly lands; the knob moves them) and no stacking (Interdict by own cast = 0, read = 0, Hex with 1 of 3 turns left adds 2).
- [T3] ASK: Humble (balance, a number): it is a no-roll 1 HP hit at 2 AP / low cost (92-98% duel wins). Raise its AP/cost, or make the cap leave HP alone? Not touched here (a skill .tres).

## As built
- `AI._added()`, `AI._renewal()`; `score()` computes `fresh` once (cc and the effects floor scale by it); `_debuff()` sums `_added()`; `_pick`'s flat -1 gone. `AiTuning` unchanged. `Loot/alabaster.tres` + Ring (weight 1). Tests: `ai_tactics_test.test_a_debuff_is_priced_as_a_blow`, `.test_a_debuff_does_not_stack`; no existing test changed.
- Mutation spot-checks (each failed, reverted): `more` dropped from `_debuff` (4 fail, incl. `test_debuffs_the_healer_first`); `_added` returning `lasts` (3 fail: own cast, score, turns left).

## Results
Skill-use sim (3 seeds x 6 scenarios, held/cast), base 3a336797 -> after:
| Skill | base | after |
|---|---|---|
| Humble | 30/1 | 31/1 |
| Brain Drain | 48/0 | 48/0 |
| Haluca | 35/0 | 36/0 |
| Hex | 84/22 | 86/22 |
| Death | 35/8 | 37/9 |
| Interdict | 46/4 | 46/4 |
| Strike | 1165/275 | 1167/274 |
Never cast 31 -> 31 (Igna in, Phantasm out: noise).
Duels (3v3 level 1, A holds X, n=60, A wins % / casts per fight), base -> after:
| X | base | after |
|---|---|---|
| Humble | 92 / 7.0 | 95 / 9.6 |
| Brain Drain | 47 / 2.0 | 47 / 2.0 |
| Haluca | 53 / 0.0 | 53 / 3.0 |
| Hex | 58 / 8.6 | 67 / 8.4 |
| Death | 87 / 3.0 | 87 / 3.0 |
| Interdict | 42 / 3.3 | 47 / 1.3 |
Hex 58 -> 67 is inside n=60 noise (about 6 points); casts unchanged. Humble and Death were already dominant at base (not caused here). Haluca now casts (Hex is no longer recast on a hexed foe, freeing the AP) without winning more.
DIGEST (busy_fight 10 n=3): 2584860805 -> 1735063056.
Timing (busy_fight 10 n=3, 3 interleaved pairs): unit turn mean 28.0/26.8/28.2 base vs 28.7/28.6/28.8 after (+2%), p95 66.7/61.4/66.6 vs 63.2/62.0/62.9, max flat. Noise-level; the fights differ (digest).
Suite: 15999 checks, 0 failed (1540 tests). skill.py check, item.py check ok; launch: only the known resources line.
