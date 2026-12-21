# w76-dirty-cache: computed stats cached until their inputs change

Goal (the user, 2026-12-21): computed stats cache until relevant stats/values are dirtied; floated a per-unit dirty list.

## Measured (before)
`Tests/sims/busy_fight.gd -- 20 n=2` (40 units, AI v AI, headless, M3), twice, DIGEST 3592098400 both:
- unit AI turn mean 28.8 ms, p95 68 ms (n=355); side end_turn mean 28.0 ms (n=35); wall 15.1 s.

Temporary #PERF wrappers (profiling-godot note; instrumenter kept at S/perf/instr.py, instrumented copy S/perf/Unit.instr.gd) on stat, mod,
has_tag, scaling, lends/_lends_any, _on_passives, _gather_effects, rank, equipped, items, hooks, defense, unranked; split by inside a read
stretch (Unit.reading > 0) or outside; "ALL" = time at the outermost wrapped call (no double count). Instrumented run total ~17 s
(wrappers add ~40%):
- ALL/in 6.4 s (1.20 M outermost calls, 5 us each) - already cached per stretch.
- ALL/out 4.7 s (258 k outermost calls, 18 us each) = ~28% of AI time: recomputed every call. Biggest: _lends_any/out 1.8 s (169 k),
  stat/out 1.5 s (97 k, 15 us), _on_passives/out 1.3 s (57 k, 23 us), mod/out 1.0 s (15 k, 67 us), rank/out 0.6 s, has_tag/out 0.3 s.
- _fx_key() (the catch-all key): 3 us a build, 162 k builds a fight (stretch starts).
- Sampled callers (1 in 20 outermost loose calls): lends(&"lure") per unit per stride (Battle.lure_cost via units_in) 1743 samples, by far the
  top; Command.rank_of from leaders()/fomented; Temperament via restless/vigilant/attitude; on_passives_tagged from react(); pricing
  (wear_penalty, rungs_of, cost_ap lends).

## Calls
1. **Dirty list rejected as the mechanism; the existing key is the invalidation.** The inputs a unit's effects come from are mutated in place
   (arrays/dicts: timed, learned, hotbar, disabled, ...) at ~100 sites in Scripts and ~850 in Tests (learned 679, timed 106). A dirty list
   needs a call at every one (the per-feature sprinkle the brief forbids) and goes silently stale at any missed site, now or later.
   `_fx_key()` already sees every input (verified suite-wide by `run.gd -- verify`) for 3 us. So: one hook, no per-site calls.
2. **Loose reads become their own stretch.** stat(), mod(), lends(), has_tag() and the on_passives getter, called outside a stretch, open one
   (begin_read/end_read) around themselves, so they use the stretch cache, carried by the key (_carry_fx) when nothing changed. One
   mechanism for both; held() values (Temperament, Command, core) then serve within the call, and go at its end as in any stretch.
