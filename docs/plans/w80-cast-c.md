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

## Timings / digests
(below)
