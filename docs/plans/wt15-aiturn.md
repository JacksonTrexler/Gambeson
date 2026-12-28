# wt15-aiturn (card wt-ai-turn-p95, ?947): 20v20 AI unit turn p95

Goal: 20v20 unit turn p95 <= 200 ms at x4 (<= 50 ms on M3) without changing decisions. Proof: busy_fight DIGEST, ai_sim diff, combat soak digest (30 seeds), suite.
Driver: `Tests/sims/busy_fight.gd -- 20 [phases]` (p50 added; `phases` turns on `AI.phasing`: per-phase ms over all turns and the slowest 5%).
Instrument: `AI._phase("name")` marks in `_act`/`_full` (permanent, one bool check when off; plain Strings so they stay out of known_tags).

## Result (M3, 20v20 n=2, 431 unit turns; x4 = target)
| | p50 | p95 | max | mean |
|---|---|---|---|---|
| before (3da40828), M3 | 28.0 | 76.9 | 133.8 | 34.8 |
| before, x4 | 112 | 307 | 535 | 139 |
| after, M3 (3 runs) | 16.6 | 49.2-49.3 | 94-97 | 21.3 |
| after, x4 | 67 | 197 | 377-388 | 85 |
Turns using a skill: p95 100.1 -> ~64.5 M3 (400 -> 258 x4): still over 200 at x4 (see Residual).
DIGEST 12167374 before and after every step; ai_sim (27 lines) identical; combat soak digest 1155142943 before and after.

## Profile (before)
Slowest 5% turns, ms a turn: strike2 41.3, line_up 17.0, strike1 11.3, reads 5.6. Battle.read was ~45% of all AI time (26.8k reads, 0.26 ms; 0.6 ms outside a stretch). ~140 outermost
`Unit.begin_read()` a turn (helpless<reduced<mod 25%, rank<cost_for, read, stopped<_stunners...): each a new epoch, every unit's held values found again (w56's "epoch economy").
`_line_up` stood on every tile of the walk (~356 tiles, 36 ms a call). A cast ~10 ms (3 cast_of's each with an ambush read, react's per-unit passive scans, pools() x3 per bar refresh).

## Calls
1. [T1] **One read stretch per AI turn** (`Unit.hold_turn()`/`release_turn()` in `AI._act`, after its preamble). Put by (`Unit.suspend()`/`resume()`: reading 0, new epoch after) for:
   every Battle action (Journal.open/close: the journaled action methods are the mutation funnel), each frame a paced turn lets by (Pace.breathe), and the AI's
   own changes outside actions (`AI._change()`: _make_way's check and place, pop, toggles, a book's tweak, sighted). Semantics inside actions are as before (reading 0).
2. [T1] **Safety net `Unit.changed()`**: a change made at the turn's level (no planning stretch of its own open) bumps the epoch: hp, energy, stores, afflict,
   Slot setters, Battle.move, Battle.suspect. Found by the combat soak: `Displace.moves()` (a "pure" foresee) calls `Battle.lured()`, which rolls the song's
   check and takes a suspicion stack off; trick_rank held from before it was stale. With changed() the soak digest matches base. A change inside a planning
   stretch stays the planner's own (Battle.standing()), as before.
3. [T1] `_line_up`: a tile with no foe within (longest reach + LINE_UP_MARGIN) isn't stood on: the same bound `within` already puts on the foes (ground lengthens a reach by no more), so no new assumption.
4. [T1] Exact skips: `rebate()` builds its cast only for a behaviour that overrides `rebate` (`Behaviour.overrides()`, cached `hooks_of`); the cast moment's cast is built only once a reaction is asked (`react(..., make)`); `pools()` held in a stretch; `_show_bars` and `pay_for`'s pricing in a stretch; `_dares_walk`'s weighing in a stretch; brood lenders found once a stretch (`Perception._brooders`); `_carry_fx` skips viewer entries that share anyone's; `_on_passives` finds `unranked()` only when a slot matches; `scaling()` with no tags skips the stand-in loop.
5. [T0] None new.
6. Pre-existing, not changed (would move decisions): `Displace.moves()`/`Battle.lured()` rolls a check and changes suspicion during AI planning (foresee is documented pure). Logged for review, not fixed here.
7. [T1] `_out_of_time()` (AiTuning.unit_ms 50 / leader_ms 200, wall clock) only gates `_claimed`; faster turns can only weigh more claims, never fewer; no digest moved.

## Tests
- `epochs_test.test_turn_stretch_finds_afresh_after_a_change` (table: a status, a switch, suspicion, an action). Mutation-checked: afflict's changed() off,
  Battle.suspect's off, Slot's off, Journal's suspend off: each fails its row.
- No timing test added (the sim prints it; wall-clock asserts are unstable).
- [T1] `Snapshot.SKIP` gains `_fx_epoch`, `_key_epoch`, `_lend_epoch` (the bookkeeping of caches it already skips: replay_test's round trip compared them; restore's
  Unit.invalidate() moves the stretch on regardless).
- Suite: 19305 checks, 0 failed (1885 tests, soak). Base: 19300, 0 failed. skill.py check ok; launch: only "11 resources still in use".

## Residual (p95 at x4 197 vs 200: thin margin)
Slowest turns are 4-5 strikes: each ~1.2 ms pick + ~7 ms cast (casts run outside the turn stretch: every read in one is its own epoch, ~0.6 ms). In a cast:
`_caught`->suspect->spread (before/after reads per ally told, ~3 ms when it fires), chain hits' ambush read per hit, react's reactor sort and passive scans, deaths
(`_on_died` 5.6 ms each). Reads themselves ~0.19 ms in a stretch (Perception.unit: name+defense, _seem, kit, levels, judged: diffuse). Next steps if needed: a
stretch inside casts with changed() on every mutation (needs hooks on terrain/zones/marks/AP too), react's reactor list precomputed, suspect's before-read only for a listener.

## Files
Scripts/AI.gd, Unit.gd, Battle.gd, Journal.gd, Pace.gd, Slot.gd, Behaviour.gd, Perception.gd; Tests/sims/busy_fight.gd, Tests/epochs_test.gd; Assets/content/known_tags.json (pools, rebate).
