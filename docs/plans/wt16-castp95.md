# wt16-castp95 (card wt-ai-cast-p95, ?967): AI turns that cast, p95 under 200 ms at x4

Goal: busy_fight 20v20 "unit turn using a skill" p95 <= 200 ms at x4 (<= 50 ms M3) without changing decisions.
Proof: busy_fight DIGEST, ai_sim (default seeds, 27 SIM lines) diff, combat soak digest (30 seeds), full suite.

## Result (M3, busy_fight 20 n=2: 431 unit turns, 178 using a skill; x4 = target)
| | skill turns p95 | skill turns mean | all turns p95 |
|---|---|---|---|
| base 381b0d74 (run 1, quiet) | 63.7 (255) | 32.8 | 49.4 (198) |
| base (run 2, same load as after) | 61.9 (248) | 31.9 | 49.9 (200) |
| after (final, 2 runs) | 46.9-48.4 (188-193) | 26.1 | 39.0-39.5 (156-158) |
DIGEST 12167374 before and after every step; ai_sim 27 SIM lines identical; soak digest 1155142943 before and after.
Margin is thin (~4%): the machine's load moves p95 by ~1-2 ms run to run.

## Profile (before; temporary timing wrappers, scratchpad wt16c/wrap.py)
- A cast ~6.4 ms. Reads outside any stretch: 2012 at 0.52 ms (in a stretch 0.16): suspect/spread 606, hit_tags in cast_of 390,
  roll_attack 425, _on_taking_hit 224, _caught 152: every read inside a cast was its own epoch (Journal put the turn's stretch by).
- Slowest 5% of skill turns (67 ms): suspect/spread ~10 ms, other out-of-stretch reads ~5, _pick 10.6, _line_up 7.5, react 2.7.
- Upper bound: casts in one plain stretch (unsafe, no hooks): skill p95 48.1; ai_sim's restless line moved (a status landed unseen).
- After: slow turns are _line_up (~15 ms: standing on ~25 tiles, Battle.foresee per tile/skill/foe), _pick/score (~11), reads (~20, now in
  stretches but fresh after each change). Next levers if needed: _line_up's per-tile cost, AI.score (0.86 ms a call in slow turns).
- `Displace.moves()`/`Battle.lured()` (w-displace-pure) did not show in the profile.

## Calls
1. [T1] **A cast is one stretch of its own** (Journal.HELD = cast, cast_at; `Unit.hold_action()`): turn-level, so every hooked change
   (`Unit.changed()`) ends what was found before it; what a cast reads between changes is found once. Other actions (walks, end_turn) as before.
2. [T1] **`Unit.planning()`** (reading past an action's level) replaces `reading > 0` / `== 0` in `Battle._passed()` and `_begin_use()`:
   a real check or use inside a cast's stretch still wakes passives (Harmony, First Chair); a read or forecast doesn't, as before.
3. [T1] **Hooks added, each after its change, as `Unit.altered()`** (ends a cast's stretch only; at a turn's level and in planning a no-op,
   so the AI's weighing - a pretend payment in can_stretch() - reads exactly as before): AP (pay, pay_move, absorb_ap, regain, refund, react_cast's lent pool, the interrupt's AP and
   `allowed`, Sprint, pet, summon_per_rank, heel AP), afflict after the status lands (was only before it; _log_harm read between), every
   `timed.erase/clear` (26 sites), hotbar and `disabled` writes, overcharge, refit (max HP), level_up, uses_turn, wrongs, ambush_rolls, unease,
   Downed (dbno), Memories, AP refill, every AP-list edit (Boost...), Applied turns/scale/known_to after afflict, marks/rifts/layers'
   turns, armor/weapon/trinket setters, chant primes spent, stride, a unit's _ready and Battle.bring (summons), can_stretch's swap.
4. [T1] **Suspicion forgets narrowly** (`Battle._doubt_changed()`, `Unit.forget()`): o's and who's held values (trick_rank is held on who per
   viewer) and the planners' located/tile reads go; the rest stands, so spread()'s read before and after each ally told shares one stretch.
5. [T1] **Effects carry across a move onto the same ground** (`Unit._held_fx`): same footing, held alike, same `_fx_key`: the effects stand,
   held values go (they may depend on where it stands). A planner standing on tile after tile (_line_up) no longer gathers them per tile.
6. [T1] **verify finds missing hooks** (`run.gd verify`, busy_fight `verify`): in a cast's stretch, `Unit._stamp()` (hp, energy,
   stores, the effect key, suspicion, AP, unease, uses, wrongs, Downed, memories...) taken as a unit's held values begin is checked on each
   later hit, and every `Battle.read()` is compared with one found afresh (`Read.differ()`); either counts in Unit.fx_stale. busy_fight verify:
   STALE 0; suite verify 0 stale over every file but forge_editor_test and tooling_test (they hang under verify on base too: a
   subprocess; pre-existing) and lent_test's carried-cache stale (pre-existing on base). Every hook in 3 came from it.
8. [T1] Snapshot.SKIP gains `_fx_stamp` (verify bookkeeping; replay_test's round trip compared it under verify).
7. [T1] Tried and dropped (no gain, more risk): forget() in place of changed() for AP/uses/ambush rolls; carrying the cast's last epoch back
   into the turn (Journal.close without a new epoch); a cast continuing the turn's epoch.

## Tests
- `epochs_test.test_cast_stretch_reads_afresh_after_each_change` (verify on: three Strikes and a Hex, no stale read or held value; inside a cast
  a stretch that is no plan). Mutation-checked: pay()'s changed() off (4 stale), planning() as `reading > 0`, HELD empty: each fails.
- Existing `epochs_test.test_turn_stretch_finds_afresh_after_a_change`'s suspicion row covers 4: `who.forget()` off fails it.
- Suite: see As built.

## As built
- Files: Scripts/Journal.gd, Unit.gd, Battle.gd, Read.gd, Anxiety.gd, Downed.gd, Memories.gd, Resolve.gd, AI.gd (one hook);
  Behaviours/sprint.gd, pet.gd, summon_per_rank.gd, snatch.gd; Tests/epochs_test.gd.
- Suite base 19139 checks, 0 failed (1887 tests); final with soak 19319 checks, 0 failed (1888 tests, soak). ai_sim same, soak digest same.
- Commits: 2cf9d4a9, b221ab64, 135851c0, 8260ce29, 0da51b3c.
