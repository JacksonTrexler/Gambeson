# w87-cast-b-rest: chain.gd owns its loop, contest_rider, cast_paced re-measure; Level Down's roll bonus; Gist lead slot

Cards: w82-cast-b-rest (?831, ?835), w86-level-down-roll (?855), w83-gist-lead (?842).
Check: `S/w87b/dg.sh <tag>` (combat digest, busy_fight 15v15 n=2 rounds=8 DIGEST + mean unit turn, `S/w82/snap.gd` skill
snapshot diffed against base).

## Baseline (base 2e562b38)
- combat digest 94031950; busy_fight DIGEST 1817119192, mean unit turn 31.2 ms. `_cast` 238 non-blank lines, `_chain` 104.

## 1. chain.gd owns its hit loop
- `Battle._chain()` (and `_record()`, chain-only) moved into `Behaviours/chain.gd`: `chain_hits(c, ri, req)` (the new
  `Behaviour` hook, stands_in()'s kind: Battle runs it in place of the attack roll, then lands or misses its behaviours) ->
  `hits(c, r, tags, req, extra, depth)` (the loop; restrikes recurse) and static `record()`. `RESTRIKE_AT` 12, `RESTRIKES` 3 as
  consts there; `PERFECT_HITS`/`PERFECT_HEAL` stay on Battle (HUD, strike_rider read them).
- Battle helpers made public: `_evaluate` -> `evaluate`, `_near` -> `near_miss`, `_swapped` -> `swapped`, `_strike_hit` ->
  `strike_hit` (callers: Battle, investigated.gd, fireball_test).
- `_cast` 238 -> 239 (the chain branch finds its behaviour; `acts` is never null there now, its null guards gone); Battle.gd
  8540 -> 8397 lines.
- Digests unchanged (94031950, 1817119192); mean turn 30.3 ms. Mutations: `row += 1` off -> general_test.test_chain fails;
  restrike gate off -> test_strike_bang fails.

## 2. contest_rider
- `Behaviours/contest_rider.gd`: a blow's caster-vs-foe contest, all data (mine, theirs, save, ties, status, turns, lasting,
  share, key, note, says, term, gist; hooks `tried()`/`won()`). hitch.gd folded into it (`skill.py fold --replace`); snatch.gd
  extends it (tried: a wielded weapon; won: the plunder; answered() kept). Behaviours -1.
- Snapshot identical; digests unchanged; mean turn 29.9 ms. check_test reads `odds_of()` in place of HITCH statics.
  Mutations: `won()` off -> snatch_test.test_disarm fails; `lasting` off -> hitch_test.test_tow fails.

## Calls
- [T1] Hook named `chain_hits()`, not `strikes()`: `Behaviour.strikes()` is Opportunist's (a reaction's skill).
- [T1] The chain branch's landing tail (land/miss, expose, cover, kill, striding, used, hurt_by, struck) stays in `_cast`, as the
  stands_in() branch's does: the behaviour owns its rolls, Battle owns the landing (one place for `used`).
- [T1] Slam Jam's contest gate stays on jam.gd (`contests` switch): it gates jam's interrupt, not a status of its own; joining
  would split jam into two behaviours for no reader.
- [T1] contest_rider's "$contest/$rank/$s" filled with String.format("$_"), as save_status's `says`.
