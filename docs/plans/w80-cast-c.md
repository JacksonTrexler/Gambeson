# w80-cast-c: the turn clock and rendering never wait on resolution (queue card w-cast-c; review-cast-composition.md Stage C; F281)

Goal (the user, F281): an input counts at the moment it's made, whatever the device; resolution and drawing never eat the player's seconds nor
delay the next input; out of time is out of time; drawing catches up. Seeded results unchanged.

## As built
- `Scripts/TurnClock.gd` (class `TurnClock`, code class): what `HUD.clock` is charged, from real time (usec passed in). `tick(now)` each frame
  (`HUD._process`): the time since the last frame. `stamp(now)` in `HUD._input` on a key/button/click going down: the input's own time, the
  earliest it could have been made (the last frame's start: the engine reads input once a frame and gives no event timestamp; probed, 4.8 has
  none). `order()` on a logged step of the player's side (`Journal.logged` -> `HUD._stamp`): charges up to that stamp, then holds the clock
  across `HOLD_FRAMES` (2) frame starts: the frame that resolved it and the one drawing its outcome. `restart()` as the turn's clock is set.
- `HUD._tick_clock(delta)` unchanged in shape; `_process` feeds it `turn_timer.tick(now)`, not `delta`.
- Presentation queue in HUD: `_show(piece)`; `_log()` (the log box append; a beat's lines still collect at once) and every HUD floater
  (`_float_text()`, was `overlay.float_text()`, 18 sites) go through it. Watched (pace > 0): pieces a cast makes are held until
  `Battle.cast_applied` (new signal: the outermost cast()/cast_at() is over, before any interrupt it granted opens), then `play_shows()` plays
  them oldest first, `PLAY_MS` (2 ms) of each frame, at least one a frame: it catches up. Unwatched (pace 0: tests, sims): at once, so the
  suite and the digests see no change. A floater whose unit went meanwhile is dropped.
- `Battle.casting()`: a cast is under way.

## Calls
- [T1] No event timestamps in Godot 4.8 (ClassDB probe: no time/stamp method on InputEvent or Input; agile flushing off and mobile-only). An
  input's time is the earliest it could have been: the last frame's start. Errs to the player by at most one frame, never against a slow device.
- [T1] "Out of time": the clock charges every real second between orders (slow frames included: they're real thinking time); only the
  stretch from an order's input to the start of the frame after the one drawing it is held. A click made before the deadline but read in a
  late frame is taken (it is handled before that frame's tick).
- [T1] `cast_paced()` not built: it doesn't fit yet. Measured (render_fight, #PERF): `plan_landing` 0.05 ms a cast (4 of 27 casts reach it);
  the cost is in the gates, rolls, the `&"cast"` reaction moment (2.6 ms) and apply-time listeners (apply 7.7 ms), which draw rng and fire
  reactions inline and must stay atomic (spec: apply within one frame). Slicing the plan step saves nothing until Stage B lifts the gates into
  the plan. The clock's hold already keeps a heavy cast frame off the player's seconds; the input guards and the Journal/undo, Reflex and
  quick-cast paths are untouched (casts stay synchronous).
- [T1] Floater and log text are still computed at the moment (reads of what the player's side sees then); only drawing is queued. Deferring
  `_tell_used`'s reads would read the board after the cast and break beat grouping (`_beat` lines). `_taken`/`_healed` keep their
  call_deferred lifetime: they're read synchronously inside the cast, so the queue doesn't depend on them.
- [T0] `PLAY_MS` 2.0, `HOLD_FRAMES` 2.
- [T0] `TurnClock`, `cast_applied`: code names, not player-facing: no ` ??`.

## Tests (Tests/clock_test.gd, 3 new)
- test_input_time: a click read 250 ms late is charged at its 1 s mark; the cast's resolution and drawing frames charge nothing; thinking
  charges again. Mutations: stamp = read time -> fails; HOLD_FRAMES 0 -> fails; tick charging a nominal 1/60 s -> fails.
- test_on_schedule: real time through slow frames; an order holds two frames only; the turn ends on schedule. Mutations: HOLD_FRAMES 0 ->
  fails; nominal 1/60 tick -> fails.
- test_show_queue: watched, a cast's show is held mid-cast, waits after it applies, the next order is taken meanwhile, and it catches up.
  Mutations: no hold while casting -> fails; `_show` always immediate -> fails.
- Paced-vs-whole: n/a (no cast_paced; see Calls).

## Timings / digests (M3, machine shared with other builders' sims: noisy)
- render_fight secs=60 (1% low / max frame ms): before 9.3/283, 11.2/292, 13.0/282 (three runs); after 11.6/301, 10.6/360. Noise: the max
  frames are AI act frames (AI scoring, 62-69 ms mean process), not casts. Per cast (#PERF, removed): cast 25.4-27.2 ms mean, 81-101 max
  before; 27.7 / 93.6 after. HUD inside a cast: `used` 2.6 ms (its line's reads), `hp` 1.0 ms, floater creation 0.17 ms, log append 0.01 ms:
  drawing was never the cost, so queuing it changes no frame; it makes drawing catch up instead of resolution waiting on it, and the
  clock's hold keeps any heavy cast frame off the player's seconds.
- busy_fight 15v15 n=2 rounds=8: DIGEST 2780140116 before and after; mean unit turn 30.0 -> 30.5 ms, with a skill 45.8 -> 46.4 (noise).
- combat_test digest 1964445086 before and after.
- Suite: base 15759 / 0 failed; branch 15772 / 0 failed; soak 15948 / 0; reverse 15772 / 0. skill.py check ok; launch: only the known line.

## Next (not built)
- `cast_paced()` once Stage B lifts the gates into the plan (then breathe between planning reads; apply stays atomic). Threads (point 4) later.
- The cast's own cost (gates, `&"cast"` moment 2.6 ms, apply listeners, the HUD `used` line's reads 2.6 ms) is the frame-time lever.

## Fix (w80-cast-c-fix): render_fight's Necromancer raised 0 in some runs
- Cause: not the clock or the show queue. The AI's planning budget (`AI._out_of_time()`, `AiTuning.leader_ms`/`unit_ms`) read wall
  time, and a paced turn's wall time includes the frames `Pace.breathe()` lets go (drawing). A slow frame cut a turn's lookahead (the claims
  in `_claimed`), the battle went another way, and the Necromancer never raised. Base 577a3740 did it too (raised 0 in 1 of 3 runs);
  5dc4e221 0 in 3 of 6. Bimodal: 6 raised / 82 units or 0 / 64.
- [T1] Fix: `Pace.work_ms()`, real time less the frames paced work let go (`Pace.waited_usec`); the budget reads it. Same spirit as the
  turn clock: drawing never spends anyone's time. render_fight after: raised 6 in 4 of 4.
- Test: combat_test.test_paced_budget_is_work_time (a paced breath over an 80 ms frame spends none of a 50 ms budget). Mutation: budget on
  `Time.get_ticks_msec()` -> fails.
