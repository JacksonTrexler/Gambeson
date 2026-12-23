# w84-balance: the skills the AI still never casts (queue card w81-never-cast-balance, ?837/?841; w80-stun-balance ?825)

Goal: Shields Up!, Pray (rank I), Humble, Brain Drain, Haluca, Stun, Interdict become reasonable picks where they are for, none dominant. Numbers only (skill costs, check edge/roll, `Tuning/ai.tres`); no AI code. Rule from docs/queue.md Wave 2: tune by check difficulty, price effects that stop actions high.

## Method
- Skill-use sim: `skill_use.gd -- n=3 scenarios=all` (6 scenarios x 3 seeds; held/cast per skill summed). Same seeds before and after (draws unchanged by tuning).
- Probe: `Tests/sims/why_unused.gd -- <skill>`: score() of the skill vs Strike on one foe, plus the turn it takes. Fast (20 s), used to pick numbers.
- Dominance: scratch duel (not committed): 3v3 level-1 same-class sides, A's units also hold X, B's do not, 60 seeds, A/B side alternating; vs the same with nothing added (`ctrl`) for the positional baseline.
- AI score is absolute (not per AP) and ignores price except affordability and wear: `score() = p * value`; a cc is worth `CC(0.5) * _turn()` where `_turn()` = `turn_blows x best blow` capped at the caster's HP (10 at level 1: so `turn_blows` is no lever at level 1 - tried 2.5, scores unchanged). So hit/save-failure odds p are the lever for Stun, Interdict, Haluca.

## Calls
- [T0] Stun `roll_bonus` -5 -> -3: p 0.30 -> 0.40, score 2.40 -> 3.20 vs Strike 3.30 (a close second: wins vs harder hitters/saves). AP 4, cost 2 kept (it stops a turn: priced high). Applied on the merged `Skills/stun.tres` (its behaviour is `save_status` since w84-cast-b4; only `roll_bonus` touched).
- [T0] Interdict check `edge = 1` (advantage on the caster's roll): p 0.57 -> 0.74, score 2.86 -> 3.68 (Strike 3.30). AP 3 -> 2 ("high ap, very high cost": it blunts, doesn't stop; and the 3 AP turned each cast into a lost strike). Edge 0 left it at 0 casts (loses to Strike at every level 1 foe).
- [T0] Haluca check `edge = 1`: p 0.66 -> 0.81, score 1.78 -> 2.20 (Hex 2.34 on a fresh foe, but Hex's -1 once on the foe lets Haluca follow); AP 4 -> 3 ("high ap, high cost") so Hex + Haluca fit a turn.
- [T0] Shields Up! AP 3 -> 2 ("moderate ap, no cost"): `_guard` runs after the blows and needs the AP left; 10 AP minus a walk and 2 strikes leaves 2-3. Value check already passes at cost 0 (cut x feared > wear).
- [T0] `AiTuning.pray_worth` 3.0 -> 4.5 (Tuning/ai.tres): a prayer nets `3W - 4` at rank I (AP 2 x 1.5, cost 2 x 0.5), so a god with one thing to act on (W = 1) never paid (-1); at 4.5 it nets +0.5 and is cast with the spare AP. Pray's own price unchanged.
- [T1] Humble, Brain Drain: not fixed by numbers. Their only AI value is `_debuff(harms)` = `debuff_worth 0.15 x turn x harms x role`; rank I gives <= 1 harm-turn (Brain Drain 0.36 at full odds, Humble 0.72 on a full-HP foe, more on a wounded one: its cut is the missing HP) against Hex 2.3, Death 9.9, or any blow. `debuff_role` 0.5 -> 1.0: no change in counts (reverted). `debuff_worth` 0.15 -> 0.25: Heckle 0 -> 9/10 and Jape 0 -> 6/10 woke, Igna fell to 0, Humble/Brain Drain/Haluca stayed 0-1 (reverted: moves other skills' picks, not this card's). Humble does fire on a wounded foe (seen casting in `choke`, 1 of 30 held). A real fix is the debuff valuation (code) or rank-II+ play: card below.
- [T1] Pray rank I: the gods' rank-I acts are real but narrow (Ramut: always W 1; Luun: the caster itself while a foe is within 7; Urlo: an ally's unenchanted item; Drael: a debuffed ally; Eros/Sol/Vetruvis: only with a suspecting unit / darkness / a foe within 1 tile). Content gap, not forced: the gap is mostly Eros, Sol, Vetruvis, Drael having nothing near at level 1.
- [T1] Finding (not changed, AI code): the AI recasts Interdict on a foe already Interdicted (`score()`'s `effects[0] in r.effects` penalty doesn't see it: 4 casts in one probe turn, 3.3 casts/fight in the duel). Hence Interdict holders win 42% vs 53% baseline (n=60): the AI over-picks it, it is not dominant. Card: w84-interdict-repeat.
- [T3] ASK: none.

## Results
Skill-use sim (6 scenarios x 3 seeds, held/cast), base f404ad2e -> after:
| Skill | base | after |
|---|---|---|
| Shields Up! | 82/0 | 93/2 |
| Pray | 119/2 | 120/9 |
| Stun | 114/0 | 109/6 |
| Interdict | 39/0 | 46/4 |
| Haluca | 41/2 | 35/0 (noise-level: probe casts it twice; still loses to Death/Numbing/Strike in real bars) |
| Humble | 35/1 | 30/1 |
| Brain Drain | 54/0 | 48/0 |
| Strike | 1167/271 | 1165/275 |
| Hex | 85/23 | 84/22 |
| Death | 41/8 | 35/8 |
Never cast (held >= 1), base 33 -> after 31: out of the list Interdict, Shields Up!, Stun (and Paranoia, noise); in it Fireball (noise: also in the b1/b2 runs; not a skill touched). Still never cast from this card: Brain Drain, Haluca (Humble 1/30). Draws are unchanged by tuning, but held counts move a little (the fights differ).

Dominance duels (3v3 level 1, same class, A also holds X, n=60, A/B alternate; ctrl = A holds nothing extra):
| X | A wins | ctrl | casts/fight |
|---|---|---|---|
| Stun | 50% | 50% | 0.07 |
| Interdict | 42% | 53% | 3.27 (AI recasts it; a drag, not dominant) |
| Haluca | 53% | 53% | 0 in these bars |
| Pray | 55% | 55% | 0 |
| Shields Up! | 82% | 53% | 0.37 |
Shields Up! reads 82% at its OLD price too (3 AP, same seeds): holding it wins whether or not it is cast (casts 0.00 at 3 AP), so the cause is not this card's number. Card: w84-shields-up-baseline (why does a bar holding Shields Up! win 82%?: look at what the `guard` effects/behaviour do to a holder outside a cast).

DIGEST (busy_fight 10 n=3): 1828803917 -> 2584860805.
Tests changed: Tests/stun_test.gd `roll_bonus == -3` (was -5; the rule is the number). No new tests.
Suite: 15979 checks, 0 failed (1535 tests). skill.py check ok; launch: only the known resources line.

## Left
- Brain Drain, Humble, Haluca: need a debuff valuation change (code) or a global `debuff_worth` that also wakes Heckle/Jape (tried 0.25: Heckle 9/10, Jape 6/10, Igna lost).
- Pray at rank I: content gap (above).
- w84-interdict-repeat (AI recasts Interdict), w84-shields-up-baseline (82% duel).
- Starpanel/Starnest/Generator (Power-grid model in the AI): not this card.

