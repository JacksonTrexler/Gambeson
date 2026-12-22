# w79-risk-death: the risk icon (F287) and Certain Death (F288)

Cards w-risk, w-certain-death (`docs/queue.md`). Sources: F287/F288 in `follow-up.md`, `docs/agents/answers-2026-12-20.md`, readings in
`docs/agents/answers-2026-12-22.md`. Baseline: 15370 checks, 1 failed (1444 tests): `skills_test.test_wiring` (ambush_fusillade gist lint), transient:
gone on the next run. Final: 15397 checks, 0 failed (1449 tests). All five mutations caught (S/w79-mut.sh).

## As built
- `Scripts/Risk.gd` (class_name Risk): `shows(u)` (wis mod > 0), `band(fail)` (5 bands), `of(u, success, key, over, severity)` (through
  `Prediction.blur()`), `spent()` / `harm()` (severity), `colour(band, severity, colorblind)`, `pattern(band)` (6x6: outline, dots, stripes,
  crosshatch, solid).
- `Scripts/CertainDeath.gd` (`Battle.death`): **the one entry point** `CertainDeath.believes(u, lo, hi, key, over)`; `believed()`; `bias(u)` =
  unease x unease_bias + Wary x wary_bias + `u.stat(&"foreboding")`; `walk_loss()`, `stay_loss()`, `stay_fatal()`; `dares(u, key)` (wis check,
  once per key a turn, emits `Battle.balked`); `gate()`.
- `Scripts/RiskTuning.gd` + `Tuning/risk.tres`: every number and both ramps.
- Effect stat `foreboding` (`Util/mechanic.py stat`): a share more harm believed. **For w-death-skills:** the Dread status is an Effect with
  `stat=foreboding` (scaled against wis in its own behaviour); the sharpening skill lowers the belief's error, one line in `believed()`
  (`r.spread * blur_share`: multiply by a sharpness read the same way).
- `Battle`: `signal balked(u)`, `var death`, `_dares_walk()` at the head of `travel()` (after `_acting`): the expected path
  (`walk(..., true)`), its believed loss, the gate. Covers the player's walks, commanded walks and every AI move (orders included).
- `HUD`: `risk` / `risk_of(it, spend)` (in `_replan()` after the guess), `skulls` (refresh), `_on_balked` (a floating skull), balks stop
  `_run`'s use path and `_move`. `Overlay`: `_risk_icon()`, `_skull()`, HP-bar skulls; brackets draw plain while a band shows.
- `Icons/UI/skull.png` (`Util/icon.py glyph skull --shape skull`, new `skull` shape). Help: `docs/help/board.md` (Risk, Certain Death).
- Test `Tests/risk_death_test.gd` (5 tests, one per seam).

## Calls
- [T1] Severity: a skill's failure = a miss, costing `spend_weight` x its share of AP or Energy; a walk's = the harm it expects against its HP
  (1 = death). Both max'd for a walk-and-strike. -- alt: counter-blows as severity, once a counter estimate exists.
- [T1] A walk's chance of failing = 1 when it expects any harm (traps and fire are sure), else 0: its brightness carries how bad. -- alt: chancy
  hazards (siphon `fail`) as a partial chance.
- [T1] An attack whose Defense can't be made out (wavering brackets) or whose guess is still confirming gets no band (no made-up chance).
- [T2][taste] Risk icon: a 8 px square in the tile's top-right corner, dark backing, band-coloured outline and pattern; patterns denser with
  risk so it reads colourless. Skull: white on black (black is the ramp's last word), pulsing.
- [T2][taste] While a band shows, the odds brackets draw plain (the icon carries the odds: one signal). Without wis the brackets keep their bands.
- [T1] No colourblind preset exists in Settings; the existing High contrast switch swaps to a blue-to-red CVD-safe ramp. Patterns always show.
- [T1] "Convinced" (F288 default): self-aware -> where `aware_edge` sits in the confirmed range (1 = its high end, "reaches its HP"); others ->
  the middle of the blurred range. Off by `blur_share` of its spread by a keyed die (same estimate, same answer). Uses `over` 0 so the skull
  shown is exactly the one the gate rolls on.
- [T1] Paranoia = Wary (Paranoia's effect, `Unit.wary()`); anxiety = `u.unease`. Both bias multiplicatively: a false skull needs some harm
  foreseen. -- alt: an additive share of HP (Dread may want a skull from nothing; one line in `believed()`).
- [T1] Belief reads the unit's own tile reads (`Battle.read(u, c)`), not the player's side's `tile_view`; a hidden trap costs nothing in its eyes.
- [T1] Losses counted: walk hazards (`Battle.hazard()`: traps, fire, marks, at_end, a failing bridge). Not counted: foes' replies, wounds already
  ticking on it. No skill today costs its caster HP, so `cast()` has no gate; when one does, `death.gate()` in cast's head.
- [T1] One check per action key a turn: a balk can't be re-rolled by clicking again; a pass isn't re-rolled either.
- [T1] The check rolls on `Battle.rng` (a real check, `Battle.check()` defensive wis, flat standard DC).
- [T1] Skulls on HP bars: the player's side only (others' beliefs are theirs).
- [T0] bands 0.15/0.35/0.6/0.85; dim 0.4; spend_weight 0.5; size 8; aware_edge 1.0; blur_share 0.5; unease_bias 0.1; wary_bias 0.25;
  difficulty standard; skull_size 9 -- all `Tuning/risk.tres`.
- [T1] Stat name `foreboding` (a stat has no shown name, so no ??) -- noted for the todo docs.

## Tests (mutation spot-checks)
- test_band_from_estimate: `Risk.of` reading the true chance (no blur) -> "a blurry eye misreads" fails.
- test_pattern_per_band: band 3 = band 2's pattern -> "its own" and "inks more" fail.
- test_skull_is_belief: `bias()` returning 0 -> false skull checks fail.
- test_balk_pays_nothing: no memo in `dares()` -> "no second roll" fails.
- test_ai_ordered_check: `_dares_walk()` call removed from travel -> balk checks fail.

## Undone
- Elixir channeling (part 2). A screenshot check of the icon (optional). Risk on area skills cast on a tile (no target chance) shows only
  spend severity at band 0.
