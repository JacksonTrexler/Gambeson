# w26-rng: seeded fights must repeat

Goal: same seed, same fight, same check count.

## Findings
- Could NOT reproduce the suite's count varying on origin/main (4bd7457) in a worktree: 3 runs 12129, then 12129 under 6 and 24 busy loops, from a copied path, `reverse`, and with 7 / 1000 instance ids burnt first (per-test counts diffed, 1133 tests, all identical). The 12148 / 12080 / 12101 seen in the main tree are likely other sessions editing that tree mid-run (not RNG); unconfirmed.
- Wave 25 added no b.rng draw that runs a variable number of times: Battle._caught (one wis check per failed hostile use), Wary/Hypervigilance, Grievance save, AI._make_way check all roll on b.rng in a fixed order; the HUD asks every frame only unrolled things. AI plans restore rng.state.
- Real determinism leaks found (outcomes that depend on allocation order, not the seed):
  1. Perception.noticed (Grievance, subtle) hashed viewer/caster `get_instance_id()`.
  2. Bonds.seen hashed instance ids (and sorted StringNames: StringName `<` compares memory addresses, so `[u.name, o.name].sort()` order moves run to run; sort as Strings).
  3. Perception.scramble (Haluca, read by the AI too) seeded from instance ids.
- Left alone: Unit._pick_alias (persona alias, global `pick_random`, older than W25, text only, never b.rng); HUD `randi_range` spinning dice (display); Ranks tie-break by instance id (creation order: stable); real-time HUD turn clock (off in tests).

## Calls
- One helper `Battle.luck(key: Array) -> float` ([0,1) from the hash of names/strings; on Battle because Bonds -> Perception would make a script cycle). `Perception._chance` now uses it (its values changed; no test moved). Names, not a battle seed: fixed per viewer/caster/skill, same every fight.
- Rolls proper stay on `b.rng` (set `b.rng.seed` and it repeats): no side rng needed.
- Persona alias left random (call for the user: derive from the unit's name?).

## Tests
- `perceive_test.test_seeded_repeats`: a seed plays Hex's failed-skill catch 12 times the same (hp, wrongs, suspicion, rng.state; both caught and not seen); fresh units of the same names (instance ids burnt between) get the same scramble, noticed and Bonds.seen answers. Mutations: Bonds/Perception back to instance ids fails it; `_caught` on `randi()` fails it.

## Counts (full suite, per-test counts diffed, temporary CNT print not committed)
- before (4bd7457): 12129 x3 (+ x5 more under load/perturbation/reverse, all 12129)
- after: 12131 x3 (ids burnt 37/74/111 before the run; identical per test; +2 = the new test); `soak` 12307 x2; 0 failed.
- skill.py check ok; launch: only "8 resources still in use".
