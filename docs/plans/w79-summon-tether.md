# w79-summon-tether

Card: `docs/queue.md` w-summon-tether. Spec: `docs/direction/building-blocks.md` "Summon tether".
User words: 2026-12-22 sheet (last section), "any effect that may summon many strong units is tempered by a tumultuous entrancr / thin connection to this world: a druid summoning an enhanced pack of squirrels should be able to go toe to toe with an equivalent level necromancer summoning legions of the dead. composability is key!"; 2026-12-21 sheet: "zombies etc: give them a dazed perm dazed effect / trait indicating a weak connection to their undead mortal coil that an experienced summoner / quality item may mitigate or remove ... dark druids / rangers may summon an undead beast/humanoid companion that does not have this effect."

## As built
- `Scripts/Tether.gd` (static): `bind(cast, unit, planar)` is the one path every summon takes. Sets `raised_by`; planar: tag + `Battle.portitis()` (arrival shock, unchanged); then Dazed on every unit the summoner holds (`held()`: raised_by, alive, not Disturbed, not bonded), steps = `ceil((weight - bears) / weight x max_steps)`.
  - `weight()` = sum of `strength()` = level x per_level + per_body (count x strength).
  - `bears()` = skill impact rank x ease_per_rank + summoner `stat(&"tether_ease")` (new Effect stat: items, passives, statuses).
  - `bonded()` = has a keeper (Pet, squad pets): no tether, no weight.
- Callers: `summon_per_rank.apply_at` (so Skeleton, Summon Demon, Open Meadow Portal, Theseus, Request, Illusion, Projection) and `pet.gd` (bonded: returns 0). `summon_per_rank.in_hand` now delegates to `Tether.held`.
- Dazed: `Effects/dazed.tres` (ap -0.1/step), `dazed_str.tres` (strength -2/step), `dazed_dex.tres` (dexterity -2/step), name "Dazed" (the user's word, no ??), applied lasting at the step count (afflict keeps the max: it only deepens).
- Knobs: `Tuning/tether.tres` / `Scripts/TetherTuning.gd`: enabled, per_level 1, per_body 0, ease_per_rank 1.25, max_steps 8.
- Glossary `dazed` (condition) -> generated Help conditions page; Skeleton-family describe adds "The more it holds, the more Dazed they are".
- Sim: `Tests/sims/ai_sim.gd` scenario `tether` (env `TETHER="k=v ..."` sweeps TetherTuning).

## Calls
- [T1] One shared rule = a static `Tether.bind()` called where a summon is placed (summon_per_rank.apply_at, pet.gd); not a Unit signal, since the summon behaviour already owns the moment and Battle/Unit stay untouched (sibling cards are in Battle).
- [T1] Strength = unit level (the spec's "e.g. level"); per_body knob lets count alone weigh.
- [T1] "Summoner rank" = the summoning skill's impact rank (rank modifiers raise it too), not the summoner's level.
- [T1] Steps are the share of the weight the summoner can't bear, of max_steps (first built as a flat per_step; changed after the sim: a flat step capped out at high rank and favoured whichever side capped first; a share is rank-invariant for per-rank summons, and one strong summon at its own rank comes untethered).
- [T1] Recomputed on each arrival for all the summoner holds; only deepens (afflict keeps the max) - permanent, as the user's "perm dazed".
- [T1] Portitis stays its own arrival shock (Con save, a few turns, keeps name/look); it is now reached through `Tether.bind` for summons. Non-summon arrivals (Incursion, Meadows squads) still call `Battle.portitis` directly. Portitis knobs stay in StackTuning (moving them was churn, no simplification).
- [T1] Undead rule: covered by the shared path - Skeleton's undead are Dazed (3 steps at rank I: weight 2 vs bears 1.25); undead companions are Pets (bonded) and carry none. No undead-specific branch.
- [T1] Dazed is not tagged `cc` (a trait, not control; cc-immunity shouldn't shrug it off).
- [T2][taste] Dazed's colour #9a8fb8 (between Disturbed and Planar).
- [T2][taste] Status name "Dazed" (user's word, no ??). Glossary line: "A summon's thin hold on this world: ...".
- [T0] ap -0.1, str -2, dex -2 per step; per_level 1; per_body 0; ease_per_rank 1.25; max_steps 8.
- [stamp] Consolidation: `summon_per_rank.in_hand()` delegates to `Tether.held()` (one count of a summoner's hand).
- Not built (backlog): a quality item carrying tether_ease (the stat is ready); the AI's summon price (`bodies()`) doesn't yet discount Dazed.

## Sim (ai_sim tether, 8 seeds, squirrels 3/rank vs Skeleton 2/rank, equal rank, summoners out of it, 10 rounds)
- Tether off, rank 3: swarm_wins 1.00, HP left swarm 0.50 / legion 0.00.
- First pass (flat per_step 2, max 4): rank 3 swarm wins 1.00 (0.38/0.00); per_step 1.5: 0.25 (0.25/0.34) but rank 5 swarm 1.00.
- Sweep (share, max 8): ease 1.5 swarm wins 1.00/0.81/1.00 (ranks 2/3/5); ease 1.75 0.38/0.19/0.25.
- As built (share, ease 1.25, max 8): rank 2 wins 0.50 (0.14/0.10), rank 3 0.50 (0.25/0.25), rank 5 0.56 (0.39/0.38); Dazed swarm 5, legion 3.

## Tests (Tests/summon_test.gd test_tether; test_portitis unchanged, now through Tether.bind)
Mutation spot-checks (each failed the named check, then reverted):
- M1 strength() = 1 (no level): "a stronger summon weighs more".
- M2 bears() ignores rank: "a higher rank bears more".
- M3 bonded() false: "a bonded pet: no Dazed, no weight".
- M4 bears() ignores tether_ease: "the new ones come untethered".
- M5 bind skips portitis: test_portitis "a demon is planar and arrives with Portitis".
- M6 only the new summon Dazed: "four in hand: all deeper, the first two too".

## Done / next
Suite at start: 15397 checks, 0 failed (1449 tests) (counts vary per run: base rerun 15370 / 1444).
Final: 15330 checks, 0 failed (1450 tests). mechanic.py, skill.py, help.py check ok; launch log only the known resources line.
Next (backlog): a quality item with tether_ease; AI summon price discounting Dazed.
