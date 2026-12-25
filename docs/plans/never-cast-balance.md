# never-cast-balance: Brain Drain and Haluca (queue card w81-never-cast-balance, ?837/?841/?854)

Goal: the AI casts Brain Drain and Haluca where they are for, by numbers in `Skills/*.tres` only (no `AI.gd`, no behaviour file). Cloud thread, Godot 4.8-stable headless.

## Method
- Skill-use sim: `Tests/sims/skill_use.gd -- n=10 scenarios=<one>`, the six scenarios run side by side (10 seeds each; held/cast summed). Same seeds every run.
- Probe: `Tests/sims/why_unused.gd -- <skill>` (score against Strike and Hex, what one turn does).
- Real-bar trace (scratch, not committed): `skill_use.gd` with a hook before each side's turn printing, for every holder, AP, Energy, funding, reach to the nearest foe and every hostile skill's `AI.score()`, plus what it then used.
- Duels (scratch, not committed): 3v3 level 1 warlocks, side A's units also hold X, 60 seeds, sides alternate; `ctrl` = A holds nothing extra. A `fog` variant paints 60 foliage and tall grass tiles in the middle and sights nobody at the start.
- `Tests/sims/ai_sim.gd` (named in the card) has no scenario that draws these skills, so it measures nothing here; skill_use is the sim that does.

## Readings
- Real bars (trace, choke): a warlock holding Brain Drain or Haluca also holds Death (4 to 5), Numbing (4), Sting (3.6), Grievance (3.2) and Hex (2.2 to 3.0). Brain Drain scores 0.36; Haluca 2.20 to 2.36. Brain Drain's range is 2.2 at rank I (rank range), and its holders stood 3 tiles off for several rounds (no reach). Haluca is cast once a foe is Hexed and Energy is left; it is out of Energy (cost 2) most later turns.
- Brain Drain, made castable: `cohen_up` (rank I impact 2.5, so up to 3 turns) took its probe score 0.36 -> 2.16 (beats Hex), and with a range knob x2 (range 3.2) the sim cast it 11 of 178 held. But the duels: holders win 47% as it is (2.0 casts a fight), 28% tuned (3.75 casts). In fog: ctrl 45%, as it is 37% (1.9 casts), tuned 23% (3.5). Every cast of it is a worse turn than the alternative, sighted or not: a side's memory goes only when no living member keeps it (F132), so in a small fight it takes almost nothing. Valuing or pricing it up makes the AI play worse (w85-ai-debuffs found the same with the price).
- Haluca: `cohen_up` (rank I check +3, turns 3 + cha) took its probe score 2.20 -> 2.36 (beats a fresh Hex), but moves its check and turns in five rule tests that use Haluca as the fixture (check_test, haluca_test, route_test, sweep_test spells out `lasts()` without knobs). Cost 2 -> 1 alone did as well in the sim (10 of 168 vs 11 of 164 with both) and touches no test.

## Calls
- [T0] `Skills/haluca.tres` cost profile "high ap, high cost, flat rank" -> "high ap, moderate cost, flat rank": cost 2 -> 1 Energy (0.5x, inside the band), AP 3 kept. Precedent: w84-balance moved its AP 4 -> 3 for the same reason (Hex + Haluca in one turn); the trace showed Energy, not AP, is what runs out.
- [T1] Brain Drain: no change. Numbers can make the AI cast it (above), but its casts lose fights, sighted or in fog, so never casting it is right at rank I today. What it needs is not a number: either a worth that reads what forgetting would take from that foe (a `worth` key in its behaviour's `foresee`, as ?412 did for Grievance and Paranoia: sightings the foe's side would lose, scouts and readers, hidden allies) or an effect that does more at rank I (a design call). Card below; this card's rules (Skills only) kept it out.
- [T1] `cohen_up` on Haluca not kept: the same casts as the cost change, with five rule tests moved. Note for whoever touches knobs: `sweep_test.test_actives` spells out `Skill.lasts()` without `irank()`, so any skill with `turns_per_rank` and a rank-impact knob fails it (a harness gap, not fixed here).

## Results
Skill-use sim (6 scenarios x 10 seeds, held/cast), main e33e6084 -> after:
| Skill | base | after |
|---|---|---|
| Haluca | 186/6 (3.2%) | 168/10 (6.0%) |
| Brain Drain | 201/0 | 185/0 |
| Hex | 308/77 | 295/76 |
| Death | 220/47 | 212/41 |
| Numbing | 112/24 | 107/24 |
| Grievance | 364/39 | 371/39 |
| Strike | 3504/900 | 3478/887 |
Never cast (held > 0): 19 -> 19, the same list. Held counts move a little because the fights differ.

Haluca by scenario (base -> after, cast): choke 5 -> 7, water 0 -> 2, long 1 -> 1, open 0 -> 0, fog 0 -> 0.

Duels (3v3 level 1 warlocks, A also holds X, n=60, A wins % / casts a fight): ctrl 53 / 0; Haluca 53 / 3.0 -> 47 / 3.8 (inside n=60 noise, about 6 points; not dominant).

DIGEST (busy_fight 10 n=3): 1735063056 -> 1735063056 (busy_fight draws no Haluca). Timing: no AI code changed; this cloud machine reads OVER on both runs (it is slower than the Mac the budget is set on).
flow_watch: not run (its party and squads hold no Haluca).
Suite: 16277 checks, 1 failed (1613 tests): `ideas_test.test_ideas_budget` (a 4.2 ms desk frame), which fails the same on main on this machine. `skill.py check` ok.

## Left
- w-brain-drain-worth: Brain Drain's AI worth from what forgetting takes (behaviour `foresee` worth key, as ?412), or a stronger rank I effect (design). Measure with the fog duel above; today its casts lose 8 points in fog.
- sweep_test's spelled-out `lasts()` ignores rank-impact knobs (see Calls).
