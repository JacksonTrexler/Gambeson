# w89-cast-fill: the fill as cast time (card 2 of docs/plans/cast-fill-feedback.md)

Goal: casting takes a stat-driven fill charged to the turn clock; clicks stick targets; commits wait for the fill; the turn's end half-bakes.

## Files
- `Scripts/CastFill.gd` (new): per-turn charge per unit + target, seconds()/rate() (R1-R3), impact() (R4), auto/stuck/hover/held state; emits started/progress/ready.
- `Scripts/CastFillTuning.gd` + `Tuning/cast_fill.tres` (new): every number, plus `instant` (the test seam).
- `Scripts/HUD.gd`: `fill`, `fill_event` signal, the "Cast time" section (_fill_start/_fill_click/_fill_recast/_fill_commit/_fill_fire/_fill_back/_half_bake/tick_fill/_show_reticles); hooks in click, right_click, cancel, use_slot, quick_cast, _pick_slot, disarm, _set_selected, end_turn, _order_cast, _run (cast_at), _stamp, _show_ring.
- `Scripts/Battle.gd`: cast()/cast_paced()/cast_at() take `charge` ([target, impact] pairs, journalled only when present); `_set_charge`, `impact_for`, `baked`; read in _cast's strength, `_on_taking_hit`, `_on_being_healed`.
- `Scripts/Effect.gd`: stat `half_bake` (mechanic.py). `Skills/slapdash.tres` (Slapdash ??, skill.py) on `Trees/general_caster.tres`, tier 3.
- `Tests/run.gd`: `CastFillTuning.instant = true` for the suite. `Tests/cast_fill_test.gd` (8 tests).
- Overlay.gd untouched (w89-reticle's real interface merged; my stub dropped before merge).

## Calls
- [T0] Formula numbers per R2 (0.45 / 0.85 / 0.12 / 0.8), extra_slow 0.5 (R3), half-bake t 0.5, cap 0.8, p 1.5, rank_cap_bonus 0 (R4); `full_at` 0.999.
- [T1] *Payoff scaling does not go through `Modifiers.potency`: potency only reaches contingent (Requirement) payoffs, and Strike's chain (and other behaviours) deal damage outside CastPlan. One generic seam instead: Battle reads the outermost cast's charge in the cast's effect strength (effects, behaviours reading strength), every blow by its caster (`Unit.taking_hit` listener) and heals during it (`being_healed`). A reaction's cast inside it lands whole (`_charge_by`). Hit chance untouched.*
- [T1] *Damage/heal x impact rounds, at least 1 where it was more than 0 (as Modifiers.pay()).*
- [T1] *A target the cast wasn't aimed at (a reaction swap, an area's catch) takes the lowest impact of the cast.*
- [T1] *Auto targets are provisional: the first click (or pick) replaces them; for a one-target skill any valid click replaces and commits.*
- [T1] *Hover fills: a valid hovered target fills while there is room; with nothing stuck it fills in the auto's place (the auto pauses). A pick candidate under the pointer fills too. So a plain click-attack with no skill pressed also fills from hover, then commits held.*
- [T1] *One wait (forecast merge): the reticle shows min(fill, forecast wait) for the hovered target; the commit gates on the fill only (the forecast wait never gated actions). ConfirmRing hides while reticles show, stays for move paths.*
- [T1] *Area (cell) casts fill: a cell sticks like a unit, quick cast's cell is the auto; units caught take the cell's impact. Choice casts and strategy pickers don't auto-stick on select (a popup opens); once aimed, hover/click fill as usual.*
- [T1] *Self skills fill: the caster itself is the auto target; pressing again (or clicking itself) commits.*
- [T1] *Turn-end half-bake counts provisional auto targets too (R8: selecting sticks); a target never filled (charge 0) is dropped silently; under 50% fizzles (logged "X's Y fizzles", fill_event fizzled, nothing cast or paid).*
- [T1] *half_bake (R7) is an Effect stat (unit.stat(&"half_bake") > 0), not a property, so items/statuses/gods can grant it. With it an early commit fires at once only when every target is at or past the threshold; under it the commit is held as usual.*
- [T1] *Slapdash ?? on general_caster (casters cast; tier 3 so it is not a first pick: progress_test pins first picks). Tags magical, int.*
- [T1] *Any order of the selected unit (a walk) logged lets go of what is stuck (charge kept); switching unit or slot does too.*
- [T1] *Fill ticks on the frame delta, paused with the clock (Settings, Help, resolving); real time passing meanwhile is what TurnClock charges, so the fill costs clock seconds with no extra code.*
- [T1] *Touch and pad need no new code: a tap is a click after TARGET_HOLD (a double tap still focuses); the pad cursor is the hover (fills), confirm is a click or quick cast (commit), back is cancel (unstick, then disarm).*
- [T1] *Half-baked casts run whole (not paced) so the turn can end under them.*
- [T0] Test seam: `CastFillTuning.instant` (the runner sets it; `_untune` restores it per test, a fill test clears it).

## Tests (Tests/cast_fill_test.gd)
fill time by stat (base, decay^m, floor, cap); extra targets slow; half-bake curve + threshold + rank; held recast fires when full (+ kept progress through right-click unstick/disarm); last-target click commits; Battle charge scales payoff; turn-end half-bake and fizzle; half_bake stat early commit.
Mutation spot-checks (each failed, reverted): extra_slow removed -> extra_targets fails; commit always fires -> held + click tests fail (4); fail threshold removed -> curve test fails.

## Measure
Suite: 16044 checks (1558 tests) at start -> 16132, 0 failed (1582 tests, after merging w89-reticle and w89-feedback). AI paths unchanged (charge empty for every AI cast); seeded combat pins pass unchanged.

## Shots
UI-CHECK turn before `.ui-check/before`, after `.ui-check/after`: 36 findings each, identical (nothing new).
Reticle driven live (S/driver_fill.gd, pad cursor on a foe): `S/shot_w89-cast-fill/fill-a.png` (filling, outline tracing in str red), `fill.png` (locked, full diamond). Seen: the diamond draws under the unit sprite (w89-reticle's call; note for it).

## Done / next
- [x] all of card 2. Undone: cues (w90), Relaxed lock_speed only read (SettingsPanel is w89-feedback's).
