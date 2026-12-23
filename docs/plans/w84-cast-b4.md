# w84-cast-b4: cast rework Stage B point 4 (fold duplicated behaviours; review-cast-composition.md finding 6; follows w83-cast-b1d.md)

Goal: fold the remaining duplicated families into parameterised components, one commit each: save_status, roll_tweak, transfer,
reaction_strike, then others as time allows. Digests unchanged; texts unchanged unless a T2 wording change is logged.

## Check per fold
`S/w84/dg.sh <tag>`: combat digest, busy_fight 15v15 n=2 rounds=8 DIGEST + mean unit turn, `S/w82/snap.gd` skill snapshot
diffed against base. Then the rule's tests, a mutation, `skill.py check`, `mechanic.py check`.

## Baseline (base f404ad2e)
- combat digest 1964445086; busy_fight DIGEST 2238026440, mean unit turn 31.2 ms. Behaviours 112.

## Folds
1. save_status: stun.gd, numbing.gd, brain_drain.gd -> `Behaviours/save_status.gd` (exports: status, stat, rung, landing, blur,
   already, note, impactful, says, term, gist, gist_key). `skill.py fold --replace <old>` (new: re-points the old behaviour's
   sub_resource/script, drops its exports; a `res://X.tres` --set value becomes an ext_resource). Snapshot identical; digests
   unchanged, mean 31.3 ms. Behaviours 112 -> 110. Tests re-pointed (check_test, numbing_test, brain_drain_test: the instance's
   dc()/blurred(); bag key `afflicted`); brain_drain_test + `already` and blur checks (both mutations survived before: now fail);
   mutation interrupt off -> stun_test fails.
2. roll_tweak: backstab.gd, spike.gd, gank.gd -> `Behaviours/roll_tweak.gd` (needs/unless: the hit tags every number needs;
   rolls_rank, edge_by, bonus_rank, unspent, backed; says, gist). Snapshot identical (Gank's says reads the plain rank, $reach, as
   its fits() does); digests unchanged, mean 31.1 ms. Behaviours 110 -> 108. Tests unchanged but comments; mutations: unless off
   -> gank test_ambush; backed off -> gank test_ai; unspent off -> spike test_unspent; rolls off / needs off -> backstab fails.
3. transfer (partial): slam_jam.gd (extended jam.gd) -> `Behaviours/jam.gd` switches (drains: Jam's Focus drain; contests: the
   str-vs-con-save gate; gives_back: 1/(rank+2) back on a hit). Snapshot identical; digests unchanged, mean 31.1 ms. Behaviours
   108 -> 107. Tests: check_test/slam_jam_test re-pointed; slam_jam_test + "the contest lost: no interrupt" (contests mutation
   survived before, now fails); mutations drains off -> focus_test.test_jam_drains, gives_back off -> slam_jam test_slam.

## Not folded (assessed)
- reaction_strike (opportunist, chaser, final_act): the shared part is one `grant_interrupt` call. Triggers carry their own
  rules (beside: enemy walker, free_strike aim, no limit; crit: once a use, rank a chain, rightmost actives, friction loops,
  forecasting(); fallen: once a battle, `stay`, rank actions, reprisal()). A component would be three code paths behind a
  `trigger` switch: over-abstraction. Kept.
- Command/affinity (telepathy, word_to_the_wise): different command_mod rules (rank in reach + link vs wis capped by the
  ally's). Kept.

## Checkpoint
- Behaviours 112 -> 107 (-stun, -numbing, -brain_drain, +save_status; -backstab, -spike, -gank, +roll_tweak; -slam_jam).
- Digests: combat 1964445086, busy_fight 2238026440 after every fold. Mean unit turn 31.2 (base) / 31.3 / 31.1 / 31.1 ms.
- Skill snapshot (texts, gists, terms, prices) identical after every fold.
- Suite 15979 / 0 failed (1535 tests; start run 16004 / 4 failed, taken while the unused save_status draft was on disk: 3 sweep
  describe fails from it + 1 skills_test gist lint that did not recur); reverse 15979 / 0; soak 16155 / 0. Launch: only the known
  "resources still in use" line. skill.py check, mechanic.py check ok.

## Next
- Layer family (flamewall, fog_bank, well_up, guard, zone): shape x payload, 2 components (finding 6); fog_bank and flamewall
  share a footprint + per-tile lay + ground_afflicts loop. Spawners (request, theseus, pet, illusion, projection, hazard).
  On-hit riders (venomous_sting, heavy_strike).
- Hitch could join a `contest_rider` with snatch's contest half if a third contest rider appears.

## Calls
- [T1] The "transfer" family is not one: energize (AP pairs -> Energy, Overcharge capped at rank x 20% of total resource) and
  energy_transfer (siphoned damage -> Energy, overflow x 20% x rank as Overcharge, no cap) differ in source, timing (apply vs
  dealt) and overflow rule; a component would be two code paths behind a switch. Kept. Jam/Slam Jam were one family by
  inheritance: folded into jam.gd's switches.
- [T0] jam.gd export `gives_back` (Behaviour already has a `refunds()` hook).
- [T1] roll_tweak takes backstab, spike, gank. Bludgeon (blunt-wielder die + Winded's acting/next-turn AP loss), sutemi (lunge
  movement, Off Balance by tiles) and poach (bloodied-and-unaimed advantage, rebate, felled regain) keep their own behaviours:
  their conditions are not hit tags and their payoffs are one of a kind.
- [T1] roll_tweak's needs/unless gate every number it adds (one rule): Spike's guard and bonus now could be tag-gated by data, a
  later "+N damage on ambush" passive is data.
- [T1] hitch, snatch stay out of save_status: they are caster-vs-target contests with their own payoffs (a tow grip; disarm +
  plunder + answered()), not a target's save against a status. Snatch is one of a kind; hitch alone is no family.
- [T1] save_status `landing` carries three old differences together: a rider on a hit (foes only, a SAVE with the hit's tags) vs a
  whole cast on anyone but the caster (plain check, shown as a contest; Brain Drain). Exact for all three.
- [T1] Interrupt on a stop is generic: any save_status whose target is left stopped breaks its attention (was Stun only). Numbed and
  Forgotten don't stop, so it changes nothing today; a later helpless status joins in. Digests unchanged.
- [T1] Describe stays word for word through `says`, a template in the skill's data ($dc, $rank, $s, $rung); a bare one composes a
  line from its parts. Numbing's DC text now includes Density's check shift as Stun's did (same with no modifiers).
- [T1] bag key `stunned` -> `afflicted` (only check_test read it).
- [T0] `save_status`, its exports: code names, no ??.
- [T1] Asphyxia (host decision): stays the condition's own stat (b1d option b) until a second share-of-max-HP effect wants a
  max_hp scale.
