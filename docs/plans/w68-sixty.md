# w68-sixty: hold 60 fps with 40+ units

Goal: render_fight 1% low ~60, no frame > 33 ms but loading; soak digest unchanged; busy_fight unit-turn p95 not worse.

## Baseline (M3, render_fight secs=60 seed=7, vsync on; before any change)
- fps avg 67.0, min 1.3, 1% low 4.9, frame p95 50.7 ms, max 781 ms, frames > 16.7: 502 of 4019.
- #PERF (60 s): b.read 56k calls 0.33 ms each (18.8 s total!); AI act 42 ms mean, 182 max (ai._reads 18 ms of it);
  HUD refresh 54 ms mean (show_units 43: view 0.72 ms x ~45 units); end_turn 250 mean / 840 max:
  turn_changed emit 646 max = Bonds._on_turn 631 (O(pairs x members) Command.skilled per pair); rest_watch 24-44.
- soak (30 seeds): "Lancin 27, Nemes 3 | turns 10-20 | digest 3094063823", 244 checks 0 failed.
- busy_fight (default 15,20): unit turn 15v15 mean 28.2 p95 71.2 max 120.4; 20v20 30.1 / 68.9 / 106.8; DIGEST 3687007581.

## Steps
1. Bonds turn tick: skilled leaders found once per tick, not per pair (exact). 
