# w25-ambush-base: ambush as a base mechanic; Backstab; `directional` (2026-11-29)
User (follow-up ?269, 23317a8): "I think `ambush` should be more of a base mechanic: it triggers when attacking out of concealment or a disguise and by default, grants advantage." Sally "+20% damage per rank". Backstab: "Roll damage rank times and take highest when `Ambush`ing from behind (use direction system, whichever way a unit is facing)", martial slayer mid tier, `directional`.

## Reading
- Ambush advantage was only the Ambush skill's contingency (Requirement test=ambush edge=1). `Battle.ambushes()` = concealed / unplaced / unseen, first roll (+ Fusillade).
- Disguise = `Read.deceived` (Clever Disguise trickery >= observer recon; persona front; Conspire): `Perception.unit()`. For a hostile target only trickery counts (suspicion already lowers it).
- Attack rolls built in one place: `Battle.attack_check()` (cast, _chain, Heavy Strike's last roll, attack_odds forecast).
- Damage dice rolled at 3 sites (cast, _chain, plating estimate); forecast `damage_range()` (HUD + AI).

## Calls
1. Base advantage: `attack_check()` adds +1 edge when `tags` has ambush (summed with skill edge, glancing, friction, then clamped to one: advantage and disadvantage cancel; no double advantage). Forecasts and AI follow, they build the same check.
2. Disguise: `ambushes()` also true when `read(target, caster).deceived` and target is no friend of caster. One line in `ambushes()` (Wary/Bonds later add their gate there). Still the first-roll-spent rule, same `ambush_rolls`.
3. Ambush skill: its contingency (test=ambush edge=1, share .3) removed: redundant. It keeps its melee dex blow 1d10/rank + weapon tag, flat rank cost. It now gives nothing beyond a plain Strike-like blow: ask the user what Ambush should add (QUESTION). Requirement test `ambush` kept (generic).
4. Sally: data already 0.2/rank on tag ambush. Text: Effect.value for a per-rank `damage` effect now reads "+20% per rank" at rank I and "+60% (+20% per rank)" above; affects every per-rank damage effect (Interdict, Frenzy, Flamedance, Inner Fire, Wauaw show it too).
5. Tag `directional` (mechanic.py tag --human, kind check, no ??): Backstab carries it. Only a marker for now; no rule reads it (QUESTION: should something, e.g. a Glossary/HUD filter or a rule, read it?).
6. Backstab: crit_range replaced (user's words). Effect stat `crit_range` stays (Discipline/other uses via Effect; nothing in data uses it now). New generic passive hook `Behaviour.rolls(holder, rank, tags) -> int` (damage dice rolled this many times, highest kept; most of all passives wins); Behaviours/backstab.gd returns rank when tags have ambush AND rear. `Battle.damage_dice()` at the 3 damage-roll sites; `Battle.damage_rolls()` static, shared with the forecast; `Battle.best_average()` exact expected best-of-n for `damage_range().avg` (lo/hi unchanged). One roll draws exactly as before, so no seed shifts.
7. Rank I Backstab rolls once = no effect (user's "rank times", taken literally; QUESTION: rank+1?).
8. Backstab stays on Slayer tree and Rogue Blade (placement untouched). Needs the rear: any blow tagged rear by Unit.side_of (cone test, whichever way the foe faces).

## Tests changed (old rule: Backstab = +crit range)
- `Tests/test.gd` `crit_keen()`: a throwaway passive with crit_range per rank; `check_test.test_crit_range_glances`, `chaser_test` (_kit, forecast tests), `fighter_test` (tagged friction) use it instead of Backstab. Same assertions.
- `ambush_test.edge()` now reads attack_check's advantage; Ambush check says "advantage, no skill".
New: `ambush_test.test_base_advantage` (table seam + disguise), `Tests/backstab_test.gd` (rolls table, highest kept, real cast + forecast agree).
Mutations: attack_check +1 off -> 5 fail; disguise term off -> 2 fail; Backstab rolls 1 -> 6 fail; needs only ambush (no rear) -> 2 fail. All reverted.

## As built
Suite 12026 checks, 0 failed (1112 tests; start 11953/1108). skill.py check, mechanic.py check ok; launch log clean (only 'resources still in use').
Also changed: `Tests/aquatic_test.test_rake_trusting` (v(1).wisdom=1: a disguised Siren now ambushes at advantage, drawing different dice, so a doubt check could end the betrayal mid-test); Util/skill.py HOOKS gains `rolls`; Backstab text avoids the word 'rolls' (glossary_test).
Questions: Ambush skill now adds nothing over a plain blow (what should it?); `directional` is a marker only; Backstab I = 1 draw (rank+1?); per-rank damage text now shows on 5 other skills.
