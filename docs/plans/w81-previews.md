# w81-previews: Intricacy/Long Night in the forecast; quick-cast cost preview

## As built
- Two pure Behaviour hooks, each the half of an existing resolution hook that has no side effects: `adds(b, holder, rank, t)` (damage each landing attack adds; base `striking()` applies it at the hit stage) and `spared(b, holder, rank, d)` (base `hurt()` returns it). Intricacy overrides `adds` (its `striking` and `forecasting` removed), Long Night `spared` (was `hurt`).
- `CastPlan.Blow` carries `adds`, `spare` (target's hooks), `world`, `target`; `landed(n)` = n + adds, then each `spared`; `lo()/hi()` use it per hit. `Battle.blow_of()` fills them when it has a battle and target: `adds` for `skill.attacks()` (as `_strike_hit` runs only for rolled attacks), `spare` only for the `hit` route (direct, siphon, drain skip `hit()`).
- So `damage_range()` (HUD `_hurt()`, AI score) and resolution read the same two functions. AI no longer double counts: Intricacy's `forecasting` is gone (its per-hit bonus is in `damage_range().avg`).
- Quick-cast preview: `Exhaustion.of(s, fast := false)`; `HUD._quick_next(u, i, s)` (selected slot already tapped = a re-tap quick casts); `_refresh_bar` passes it to the slot's exhaustion pips. No text.

## Calls
- [T1] Resolution order unchanged (adds after crit/glance, before mitigation; spared after mitigation): digests untouched. The forecast has no mitigation, so Long Night is applied to the pre-mitigation number (exact where the target mitigates nothing).
- [T1] Molothrus and Interject override `hurt()` with side effects / cast reads: not forecast (no `spared`).
- [T1] The preview is the slot's pips only (the one glanceable number on a slot); the hover's cost drain is for a normal click, not a quick cast.
- [T0] No new tuning, no Skill.gd field, no new names.

## Tests (mutation spot-checks)
- cast_plan_test.test_passives_in_forecast: Intricacy and Long Night move the forecast by exactly what a plain seeded hit lands differently. Mutations: no `adds` in blow_of -> fails; no `spare` -> fails.
- quickcast_test.test_slot_previews_quick: untapped slot full, selected-and-tapped shows quick, other slot full. Mutations: `fast` ignored -> fails; `_tapped` check dropped -> fails.
