# w80-quickcast (queue: w-quickcast; the user's F281 answer, 2026-12-22)

"A that sounds fine as long as using a skill isn't too many clicks, default cast (retap / press 4 twice etc.) should use unit AI guess to targeting based on behavior of controlled unit, reduce universal exhaustion penalty for skills used this way (spam exhaustion penalty applies as usual)".

## Readings
- Exhaustion (Scripts/Exhaustion.gd) had one pressure: own uses / SAME + same-kind others / IN_KIND + any others / ANY, / Stamina. Own repeats = the spam part; others = the universal part. Split into `spam(s)` and `universal(s)`; `of()` sums them.
- The planner's per-skill target choice already existed non-casting as `Suggestion` (the glow: `_strike/_heal/_boon`), so the quick cast aims where the glow points. Area blows had only the casting `AI._blast()`.
- A HUD intent (`intent(cell)` -> `_run()`) already covers reach, aim, order taking, refusal: the quick cast builds the intent for the pick's tile, no new cast path.
- Slot 0 is preselected on every unit, so "second press" must mean the player's own: `HUD._tapped`.

## As built
- `Exhaustion.QUICK := 0.5` (knob); `Exhaustion.quick: Skill` set by the HUD for the length of the cast: `of(s)` takes `universal(s) x QUICK` for that skill, spam in full; the use is counted whole.
- `Suggestion.aim_for(b, u, s, cmd)`: Unit (foe, ally) or Vector2i (area tile) or null; gated by the same clarity thresholds as the glow; no guesses spent.
- `AI._blast(..., only, probe)`: weigh one skill, fill `probe` instead of casting (no scoring change).
- `HUD.quick_cast()`, `quick_here(c)`, `_quick_run()`; `use_slot` second press; `PadControls.confirm()` on the unit's own tile with a player-picked skill.
- Paths: key twice and tap/click twice share `use_slot`; mobile's tap is the same click; the pad's confirm on its own unit.
- Help: `docs/help/hotbar.md` "Quick cast", one clause in `controls.md`.

## Calls
- [T0] QUICK = 0.5 of the universal pressure (a knob in Exhaustion.gd, like SAME/IN_KIND/ANY).
- [T1] One combined penalty existed: split into spam() and universal(), `of()` unchanged for a non-quick cast (exhaustion_test passes untouched).
- [T1] A self skill's second press (existing retap) also takes the quick rate: same gesture, same rule.
- [T1] Target = the Suggestion planner (what the glow shows), not `AI._pick()`: same weighing, non-casting, per-skill via an `only` filter; area via `AI._blast` probe. Skills the planner has no per-skill choice for (traps, zones, summons, commands, choice/strategy skills) refuse with "No target for X": nothing spent. Sibling w80-ai-zones' scoring is untouched; when it teaches the planner those skills the quick cast follows.
- [T1] No walking: the pick must be in reach from where the unit stands (the glow's own rule).
- [T1] A second press on an aimed area skill used to step back out of aiming; it now casts (Esc / right-click / cancel still step back).
- [T2][taste] Pad confirm on one's own unit with a picked skill quick-casts instead of rest/stand-down; with no skill picked (the unit's start slot) it is as before. Refusal word via `_refuse` (floats "No", gold note line).
- [T2][taste] A commanded unit's pick is throttled by clarity like the glow: a faint leader gets "No target".
- No new Skill.gd field; no AI scoring change; no instruction text in the UI.

## Tests (Tests/quickcast_test.gd, segment ui)
- second press casts at the planner's pick (key, tap, pad), the first only selects.
- no target: nothing spent or counted, note, no order.
- quick exhaustion: spam unchanged, universal at QUICK, paid cost, use counted whole.
- area tile and heal ally.
Mutation spot-checks (each failed the test, then reverted): planner picks first foe not best (pick); QUICK ignored, and QUICK on spam too (exhaustion); `again` for `twice` (first press casts); pad branch off; no-target refusal removed; quick mark left set.
Suite: start 15732 checks, 0 failed (1502 tests); end 15759 checks, 0 failed (1506 tests). skill.py check ok; launch log only the known "resources still in use".
