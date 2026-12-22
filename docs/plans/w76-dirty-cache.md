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

## Light re-measure (only stat, mod, lends, on_passives_tagged, has_tag wrapped; original code)
Loose (outside a stretch) outermost: lends 1.11 s (169 k), stat 0.95 s (97 k), mod 0.69 s (15 k), on_passives_tagged 0.19 s, has_tag 0.21 s.
Wrappers still add ~1-1.5 us a call, so the real loose total is ~2 s of ~11.2 s AI time (~18%): the ceiling, if a loose hit cost nothing.

## Prototype (call 2) and result: below the bar, not kept
Built: loose stat/mod/lends/on_passives open their own stretch; dead reading == 0 branches removed (diff below).
- DIGEST 3592098400 unchanged (same decisions); full suite 15741 checks, 0 failed; `run.gd -- verify`: 0 STALE.
- busy_fight 20v20 n=2, twice: unit turn mean 28.3 / 28.5 ms (was 28.8), p95 65 (was 68); end_turn mean 27.1 / 27.2 (was 28.0).
  = ~1-2% of a unit turn, ~3% of end_turn. Under the brief's 10% bar.
- Why so little: a cached loose hit still pays the catch-all key (_fx_key(): 3 us, now 392 k builds a fight, was 162 k) plus the carry,
  against ~7-10 us to recompute. The loose calls are many and individually cheap (lends 7 us); the key eats most of the saving.
- A dirty stamp (no key) would cut a hit to ~1 us, worth perhaps ~8-10% more, but only if every in-place mutation site calls it
  (call 1): not correct by construction, so not taken.
3. **Stopped at the measurement** (brief step 3). Prototype kept below for a later pick-up (e.g. if the key gets cheaper).
4. **Held values (coordinator 2026-12-21: recon_rank, Command.rank, Temperament.of):** no dirty set was built, so nothing changes for them;
   held() values stay per stretch (each stretch start drops them: _carry_fx()), which already covers wisdom/charisma and their effects.
5. Bigger lever seen in passing (not this card): lends(&"lure") per unit per stride (Battle lure_cost via units_in) is the top loose caller;
   a per-stretch "who lends lure" list, or wrapping travel's stride loop in a stretch, would cut it at the source.

Suite at start: 15741 checks, 0 failed (1433 tests). Soak not run: no code shipped (the prototype's DIGEST matched).
`run.gd -- verify` on the prototype also showed 6 failures (path_test.test_steers_round_a_known_trap crash at HUD.gd:3299,
ai_tactics_test.test_far_reads_and_turn) that pass in the normal suite and alone; not chased (verify mode only, prototype not kept).

```diff
diff --git a/Scripts/Unit.gd b/Scripts/Unit.gd
index 3df151ae..ffe7ccb6 100644
--- a/Scripts/Unit.gd
+++ b/Scripts/Unit.gd
@@ -607,9 +607,10 @@ var actives: Array[Skill]:
 # does goes through here, or through equipped() itself.
 var on_passives: Array[Slot]:
 	get:
-		if reading > 0:  # a stretch changes no one's passives (begin_read()): found once, with the effects (_held_fx()), whoever asks (mod() asks it every time)
-			return _held_fx(null).vals[&"on_passives"].duplicate()
-		return _on_passives()
+		begin_read()  # found once, with the effects (_held_fx()), and kept while nothing they come from changes (_fx_key()); mod() asks it every time
+		var s: Array[Slot] = _held_fx(null).vals[&"on_passives"].duplicate()
+		end_read()
+		return s
 
 func _on_passives(tag := &"") -> Array[Slot]:
 	var s: Array[Slot] = []
@@ -620,9 +621,7 @@ func _on_passives(tag := &"") -> Array[Slot]:
 
 # The on_passives that carry `tag` (Battle.react() asks for the reaction tag): outside a stretch the others aren't checked at all.
 func on_passives_tagged(tag: StringName) -> Array[Slot]:
-	if reading > 0:
-		return on_passives.filter(func(x: Slot): return tag in x.skill.tags)
-	return _on_passives(tag)
+	return on_passives.filter(func(x: Slot): return tag in x.skill.tags)
 
 var passives: Array[Skill]:
 	get:
@@ -2515,6 +2514,11 @@ func paused_on(ground_tags: Array[StringName]) -> Array[Skill]:
 # "mul" effects then multiply the total (Stoneskin halves dexterity). As `viewer` sees it: timed
 # effects it saw through (Hide, against an investigator who passed) don't count.
 func stat(s: StringName, tags: Array[StringName] = [], viewer: Unit = null, of: Skill = null, base := 0.0) -> float:
+	if reading == 0:  # a loose read is a stretch of its own: its effects come from the cache, kept while _fx_key() stands (w76)
+		begin_read()
+		var r := stat(s, tags, viewer, of, base)
+		end_read()
+		return r
 	if s == &"unease":
 		return unease  # Anxiety's number as a stat: an effect scales by it (per_stat = unease: Torment)
 	var t: Array[StringName] = []
@@ -2524,10 +2528,8 @@ func stat(s: StringName, tags: Array[StringName] = [], viewer: Unit = null, of:
 		sum = race.size
 	elif s in CORE:
 		sum = get(s)
-	if reading == 0 and not lends(s):
-		return maxf(sum, Bio.granted(bio, s)) if bio and s in Bio.GRANT_STATS else sum  # nothing it carries touches s (lends(): cheaper than gathering every effect to find none)
 	var factor := 1.0
-	for pair in _stat_fx(s, viewer) if reading > 0 else _effects(viewer):
+	for pair in _stat_fx(s, viewer):
 		var e: Effect = pair[0]
 		if e.stat != s:
 			continue
@@ -2777,6 +2779,11 @@ func insightful() -> bool:
 # d20-style modifier: 10-11 -> 0, 12-13 -> +1, 8-9 -> -1. With a skill's tags, stand-in
 # passives may swap the stat (see scaling()).
 func mod(s: StringName, tags: Array[StringName] = []) -> int:
+	if reading == 0:  # (a stretch of its own: stat())
+		begin_read()
+		var r := mod(s, tags)
+		end_read()
+		return r
 	var m := floori((scaling(s, tags) - 10) / 2.0)
 	if s == &"intelligence" and unease > 0.0:
 		m -= Anxiety.dulled(self)  # anxious: it thinks less clearly
@@ -5672,8 +5679,11 @@ var _lend_steady: Variant
 
 
 func lends(s: StringName) -> bool:
-	if reading == 0:
-		return _lends_any(s)
+	if reading == 0:  # (a stretch of its own: stat())
+		begin_read()
+		var r := lends(s)
+		end_read()
+		return r
 	var moved: bool = _lend_at != cell or _lend_ground != footing or _lend_steady != steadied
 	if _lend_epoch != _epoch or moved:
 		if moved or _filling or _lend_keep == null or _lend_keep != _fx_key():  # (the key is the same: what it lends is as it was)
```
