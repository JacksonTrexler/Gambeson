# w56-perf-and-tools (track G)

Card: 1 AI turn-time regression, 2 skill scaling sweep (heal/buff/cc), 3 tools (skill.py tag, unit.py --pack), 4 range loops, 5 F269 rest (opt-in simultaneous orders).
Start: suite count TBD. Tools: S/w56/perfwrap.py (wrap funcs with #PERF accumulators, scratch), S/w56/bis.sh (bisect a commit with busy_fight 15).

## 1 Perf: readings
- Nightly busy_fight unit turn p95 (here): 12-12 03:00 57.9 / 49.3 ms (15v15 / 20v20), 12-13 03:00 78.2 / 79.2. Nightly runs 03:00, so the regression is between eb7f5c3f (12-12 16:11) and d0600b24 (12-12 23:28): waves 50-52.
- Baseline now (1dcff0ce, this machine, w56-busy-base.log): 15v15 mean 34.2 p95 83.4 max 139.0; 20v20 mean 37.4 p95 81.9 max 126.5. Fights deterministic (n=268 / 355 unit turns, same as the 12-13 nightly): compare n + alive_at_end for "no behaviour change".
- Instrumented profile (inclusive, 2 sizes x 2 seeds): AI.act 23.5 s; Battle.read 8.9 s (29k calls, 0.30 ms); Perception.unit 4.4 s (18.6k); AI._strike 9.4 s.
