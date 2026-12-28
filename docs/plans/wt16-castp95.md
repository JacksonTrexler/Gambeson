# wt16-castp95 (card wt-ai-cast-p95, ?967): AI turns that cast, p95 under 200 ms at x4

Goal: busy_fight 20v20 "unit turn using a skill" p95 <= 200 ms at x4 (<= 50 ms M3) without changing decisions.
Proof: busy_fight DIGEST, ai_sim (default seeds, 27 SIM lines) diff, combat soak digest (30 seeds), full suite.

## Base (381b0d74, M3)
- busy_fight 20 n=2: skill turns p95 63.7 (255 x4), all turns p95 49.4; DIGEST 12167374.
- soak digest 1155142943; ai_sim 27 SIM lines saved (scratchpad wt16c/aisim-base.sim).

## Profile (before; temporary timing wrappers, wt16c/wrap.py)
- A cast ~6.4 ms. Reads outside any stretch: 2012 of them at 0.52 ms (in a stretch 0.16): suspect/spread 606, hit_tags in cast_of 390,
  roll_attack 425, _on_taking_hit 224, _caught 152... every read inside a cast was its own epoch (Journal put the turn's stretch by).
- Slowest 5% of skill turns (67 ms): suspect/spread ~10 ms, other out-of-stretch reads ~5, _pick 10.6, _line_up 7.5, react 2.7, _on_died 2.3.
- Upper bound: casts in one plain stretch (unsafe, no hooks): skill p95 48.1; DIGEST and soak still matched but ai_sim's restless line moved.

## Calls
1. [T1] **A cast is one stretch of its own** (Journal.HELD = cast, cast_at; `Unit.hold_action()`): turn-level, so every hooked change
   (`Unit.changed()`) ends what was found before it; what a cast reads between its changes is found once.
2. [T1] **`Unit.planning()`** (reading past an action's level) replaces `reading > 0` / `== 0` in `Battle._passed()` and `_begin_use()`:
   a real check or use inside a cast's stretch still wakes passives (Harmony), a read or forecast doesn't, as before.
3. [T1] **Hooks added** (changed() after the change): AP (pay, pay_move, absorb_ap, regain, refund, react_cast's lent pool, Sprint, pet,
   summon_per_rank), afflict after the status lands (was only before it: _log_harm read in between), refit (max HP), level_up, uses_turn,
   wrongs, ambush_rolls, unease (Anxiety).
4. [T1] **verify mode finds missing hooks**: in a turn's or action's stretch, `Unit._stamp()` (hp, energy, stores, the effect key, suspicion,
   AP, unease, uses, wrongs...) taken as a unit's held values begin is checked on each later hit, and `Battle.read()` is compared with a fresh
   read (`Read.differ()`); either counts in Unit.fx_stale (`run.gd verify`, busy_fight `verify`: STALE must be 0).

## Done / next
- see As built.
