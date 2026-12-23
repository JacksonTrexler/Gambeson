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

## 3. cast_paced() (stage C point 1, w80-cast-c.md): measured, built
- Measured (busy_fight 15v15 n=2 rounds=8, temporary #PERF probes, M3), per cast reaching the plan: gates 0.22 ms, payment
  (decay, rebate, pay_for, luck, facing) 1.73, the `cast` moment 0.77, `attacked` reactions 0.79, rolls 1.25, plan 0.15; pre-apply
  5.0 ms mean, 7.8 max (x4 on the target: 20 / 31 ms, over a 16.7 ms frame and over Pace.SLICE_MS 4 ms here); apply 3.8 mean,
  10.6 max; a whole cast 8.6 mean, 20 max. The w80 skip read only plan_landing (0.05 ms); the work before it is now the cost.
- Built: `Battle.cast_paced()` (journal entry as cast(); `Pace.paced` over `_act_cast`), `cast()` runs `_act_cast` through
  `Pace.whole` (never waits: AI, tests, replays unchanged); `_act_cast` awaits `_cast`; `_cast` breathes at 4 points (after payment,
  after the `cast` moment, after the `attacked` reactions, before the plan). Apply stays whole in one frame; each step stays atomic
  (rng order identical: test_paced_cast).
- HUD: the player's order casts (`_run` &"use" on a unit) go through `_order_cast()`: watched, `cast_paced` with `resolving` set
  (inputs pressed meanwhile are held and given again after it; the clock charges nothing); pace 0, whole. `_quick_run` awaits `_run`
  (its quick exhaustion lasts the cast).
- Digests unchanged; mean turn 29.3 ms (base 31.2: noise). `_cast` 243 non-blank lines (4 breathes, the probe-free count).
- Tests: cast_plan_test.test_paced_cast (Strike, Spike, Hex, Heal: paced rolls and lands as whole, over frames); clock_test.
  test_paced_order (resolving: no seconds charged, a press held and given again). Mutations: cast_paced as spreading -> energy
  differs, fails; breathes off -> "paced over 0" fails; clock guard off -> 25.0 charged, fails; input hold off -> fails.

## 4. Level Down reads Skill.roll_bonus
- `level_drain.gd` opts() takes ri and adds `roll_bonus + roll_per_rank x ri` (take() and odds(): forecast and roll agree);
  describe_as shows a non-zero bonus as slay.gd does. Level Down's roll_bonus is 0: digests unchanged (94031950, 1817119192).
- Test: last_stand_test.test_death_roll_bonus -> test_stand_in_roll_bonus (Death and Level Down rows: forecast follows, -100 never
  takes, +100 takes every roll, the describe). Mutation: the term off in opts() -> 2 checks fail.
- Duel (S/duel86.gd, n=60, 3v3, A holds Level Down, cleric): L1 13%, L5 3% (casts/fight 2.4 / 3.5). Not dominant: weak.
  Probe (copies, not kept): roll_bonus +4 -> L1 8% / L5 2%; +8 -> 7% / 3%. The roll is not what holds it back; roll_bonus stays 0.

## 5. Gist lead slot
- `Gist.Parts.lead(phrase)`: inserts before the effects' phrases (leads keep their own order). link, respec, level_drain, engulf,
  investigated lead. Snapshot: 9 skills' gists change (Coordinate, Meditate, Level Down, Coalescing, Disguise Self, and Hide, Clever
  Disguise, Invisibility, Vanishing Act through investigated.gd), each now identical to its pre-fold text (S/w82, S/w82b snapshots).
  Describe lines unchanged. gist_test row (Coordinate); mutation lead -> add fails it.

## Calls
- [T1] Hook named `chain_hits()`, not `strikes()`: `Behaviour.strikes()` is Opportunist's (a reaction's skill).
- [T1] The chain branch's landing tail (land/miss, expose, cover, kill, striding, used, hurt_by, struck) stays in `_cast`, as the
  stands_in() branch's does: the behaviour owns its rolls, Battle owns the landing (one place for `used`).
- [T1] Slam Jam's contest gate stays on jam.gd (`contests` switch): it gates jam's interrupt, not a status of its own; joining
  would split jam into two behaviours for no reader.
- [T1] contest_rider's "$contest/$rank/$s" filled with String.format("$_"), as save_status's `says`.
- [T1] cast_paced built: the card's condition holds (pre-apply 5.0 ms mean on the M3, 20 ms on the target, over a frame). Stage C's
  "plan step only" shape would save nothing (plan 0.15 ms); the steps before it are the cost, and they pace safely between them: the
  HUD takes no order and the clock stops while one resolves, so nothing else touches the battle in the frames let go (Pace's rule).
- [T1] Only the player's unit-target orders are paced. Tile casts (cast_at), choice casts (_pick_choice) and the AI's casts stay
  whole: the AI casts from ~20 synchronous helpers (pacing them is a coroutine cascade through AI.gd); next if render_fight shows AI
  cast frames as the remaining spikes.
- [T1] Inputs during a paced cast are held and replayed (Input.parse_input_event), not dropped: the user's F281 "if player clicks at
  1 second mark, they did something at 1 second mark".
- [T1] Level Down is weak in duels (13% / 3%), not dominant; the card's "if dominant" tune does not apply. See Next.
- [T1] Gist lead applies to all five investigated.gd skills, not only Disguise Self: their pre-fold gists also led with it.
- [T0] `chain_hits`, `contest_rider`, `cast_paced`, `resolving`, `lead`, `RESTRIKE_AT`, `RESTRIKES`: code names, no ` ??`.

## Next
- Level Down loses duels at any roll bonus (3-13%): what a drained level is worth (its effect, AP and cost) is the look, a number-only
  tuning card (it was in the never-dominant set).
- Pace the AI's casts (AI.gd's ~20 synchronous `b.cast` sites) if render_fight still shows AI cast frames as the spikes; tile casts
  (`cast_at`) the same way if one measures over a frame.

## Final
- Suite 16016 / 0 failed (1550 tests); soak 16192 / 0; reverse 16016 / 0. skill.py check, mechanic.py check ok. Launch: only the
  known "resources still in use" line. Digests unchanged throughout (combat 94031950, busy_fight 1817119192).
