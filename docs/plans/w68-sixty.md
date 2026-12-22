# w68-sixty: hold 60 fps with 40+ units

Goal: render_fight 1% low ~60, no frame > 33 ms but loading; soak digest unchanged; busy_fight unit-turn p95 not worse.
Gauge: `godot --path . -s Tests/sims/render_fight.gd -- secs=60` (M3, 1920x1080 window, vsync on; the display runs 120 Hz, so idle frames
are 8.3 ms and "fps average" reads past 60). Numbers per step from 40-60 s runs with temporary #PERF accumulators (removed).

## Numbers
| step | fps avg | 1% low | frame p95 ms | max ms | frames > 16.7 |
|---|---|---|---|---|---|
| baseline (w67 HEAD) | 67.0 | 4.9 | 50.7 | 781 | 502 of 4019 (12.5%) |
| 1 Bonds turn tick | 68.7 | 6.0 | 50.8 | 343 | 320 of 2750 |
| 2 AI turns paced (Pace) | 86.1 | 10.4 | 24.7 | 278 | 233 of 3444 |
| 3 HUD refresh in one read stretch | 93.1 | 15.0 | 21.3 | 293 | 232 of 3727 |
| 4 HUD: touched units only while busy | 94.6 | 14.0 | 19.0 | 223 | 226 of 3787 |
| 5 HUD used-line and Undead witness reads in one stretch | 95.8 | 17.2 | 19.5 | 268 | 241 of 3834 |
| 6 player's opening looks over frames | 96.5 | 20.9 | 19.6 | 106 | 239 of 3860 |
| 7 amortized unit looks (2 ms), 100 ms throttle, AI slice 4 ms | 99.3 | 23.2 | 19.1 | 109 | 281 of 3973 |
| 8 end_turn paced; final (60 s, Necromancer on its own AI) | 99.4 | 26.2 | 18.4 | 129 | 412 of 5968 (6.9%) |

Where the time went (baseline #PERF, 60 s): Battle.read 56k calls, 0.33 ms each (18.8 s); an AI turn 42 ms mean / 182 max (its first
_reads 18 ms); HUD refresh 54 ms (one view 0.72 ms x 45 units); end_turn 250 mean / 840 max, of it Bonds._on_turn 631 ms
(Command.skilled per pair per member, O(n^3)) and the player's 23 opening looks at once 165 ms.
- AI turn per unit (hud.act, in one frame) 42 mean / 182 max -> paced, slices of 4 ms (1660 of ~1900 slices within 6 ms).
- HUD refresh 54 mean -> 9 (a busy refresh: unit looks <= 2 ms, side panel 2.3, bar 0.7, card 0.5, fog 0.3, tip 0.4).
- end_turn 250 mean / 840 max -> Bonds 631 -> 3 ms; looks 165 -> 0 (over frames); the rest paced.
- A cast 30 -> 17 ms mean (HUD's used line read outside a stretch: 13 -> 2.4 ms).
- soak (30 seeds): "Lancin 27, Nemes 3 | turns 10-20 | digest 3094063823" before and after. busy_fight DIGEST 3687007581 before and after;
  unit turn 15v15 mean/p95/max 28.2/71.2/120.4 -> 26.3/66.6/113.8, 20v20 30.1/68.9/106.8 -> 29.8/70.4/107.4 (noise); side end_turn
  20v20 38.0/94.3 -> 28.9/63.2.

## What still blocks 60 (final run)
Frame histogram (ms:count): under 12: ~5150; 12-16: ~150; 16-24: ~430; 24-32: ~90; 32+: ~40. The tail is atomic work a frame can't split:
1. **A cast** (Battle.cast: rolls, reactions, signals, floaters): 17 ms mean, 30-96 ms worst. Reads inside it run outside a stretch
   (effects change mid-cast): ambushes(), _hurt_by(), _note_attack(), view() in listeners, 0.4-1.5 ms each.
2. **AI weighing steps without a point inside**: _approach() 6-14 ms, _pick() up to 11 ms, travel() 6-20 ms (Undead witness, follow-ups).
   Breathing inside them makes them coroutines, and the tests call them (and read their result) directly: a `whole` twin each, or a
   cheaper Battle.read, is the next step.
3. **A read**: 0.2 ms in a stretch, 0.3-0.7 outside; Perception.unit ~0.15 (of it t.kit 0.14 a stretch per target), synergized() and
   _plain() stats per read. A read cache per (viewer, unit, version) needs a version that every state change bumps; there is no choke
   point for it (cells, effects, suspicion, zones, marks...), so it was not built (a stale read would move the AI: soak would catch some,
   not all).
4. **HUD refresh** ~9 ms each 100 ms while others act (side panel 2.3 ms, unit looks 2 ms budget); every frame was worse (15% of frames
   over 16.7) because it shares the frame with an AI slice.

## Calls
- Pacing is a GDScript coroutine on the main thread (Scripts/Pace.gd), not WorkerThreadPool: Battle and Unit aren't thread-safe and
  signals fire deep inside a turn; tried a thread with strict hand-off (Thread.set_thread_safety_checks_enabled(false)): the engine
  still refuses add_child() off the main thread (summons, floaters, deaths), so it can't run a turn.
- `AI.act()` / `Battle.end_turn()` stay plain calls (Pace.whole(): the coroutine never waits, returns at once); the HUD calls
  `AI.act_paced()` / `Battle.end_turn_paced()` at pace > 0. Points (`await Pace.breathe()`) only in _act, _full, _restless, _reads_paced
  and end_turn's steps; phase helpers the tests call stay plain.
- Slices: Pace.SLICE_MS 4 (6 left ~15% of AI frames over 16.7 with a refresh). HUD SHOW_MS 2, SWEEP 4, TOUCH_NEAR 5 tiles: guesses.
- HUD while busy: only units touched (walk: walker and neighbours of from/to; use: caster, target and units within 5 tiles; a unit
  raised; every unit on a turn change or new eyes), a few more each refresh in turn (SWEEP), the rest read as last looked at
  (_last_view); targets() empty while others act. Readouts can lag a beat; the player's own turn refreshes everything as before.
- Throttle kept at 100 ms (was 250), not removed: see blocker 4.
- The player's side's opening looks now also go one a frame (lazy_looks for every side in a watched battle); the HUD holds the
  player's turn (busy) until they're done.
- HUD `_refresh()` and its used line run in a read stretch (Unit.begin_read): they only read.
- Undead.witness reads first (one stretch), then checks in the same order: a check changes nothing another unit's read depends on.
- Skeleton: the AI did weigh it (AI._summon) but the Necromancer had int 5 (mod -3): Skeleton's soft cap (rank 3 + int mod) was 0, every
  body raised would be Disturbed at once, worth nothing in hand. Data fix: Necromancer intelligence 16 (cap 6). It now raises on its
  own (6 bodies in the 60 s run, plus the rest of the field's summoners); render_fight no longer force-casts. The rule was already
  generic and tested: summon_test.test_ai_raises_host (mutation BODY 0: 2 checks fail).
- render_fight counts the units the Necromancer raised; combat_test prints a digest of every battle's log (soak compare).

## Tests
- combat_test.test_paced_turns_decide_alike: a 5-turn museum battle paced (Pace.slice_ms 0: a frame at every point) gives the same AI
  log and per-turn unit states (HP, cell, timed effects) as whole turns. Mutations: a read skipped after a frame in _reads_paced (fails);
  timed effects not ticked when paced in end_turn (fails).
- Suite: 15430 checks, 0 failed (1418 tests) (from 15428 / 1417). skill.py, unit.py check ok; launch log clean.
