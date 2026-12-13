# w51-hud-flow (track U, wave 51)
Card U: battle flow in the HUD (auto-end, knobs, idle skip, fast enemy, one beat) + legibility bugs. Words: docs/agents/answers-2026-12-12b.md. Baseline: see below.

## Readings
- The shots' "left-clipped" skill names and unit-card subtitle are MarqueeLabel (user's marquee ask 2026-12-08) caught in its END pause (offset=over: left cut). Fix: shrink-to-fit floor, short end pause, "..." at the start rest.
- Panel stylebox is alpha .94 (units ghost through). Windows have no scrim.
- Auto-end: `command.can_order(u)` for every unit on the side false (leader tapped = no AP) and no interrupt, no aim: wait a knob delay, cancel on any key/click.

## Calls (each a ?-question)
(filled as built)

## Done
## Next

## Done (flow)
1. Auto-end (HUD `_check_auto_end`, Settings `auto_end` on; HudTuning.auto_end_delay .9; any key/click cancels; only when pace>0), knobs (transition 1.0, quiet_transition .5 when none of the side is in view, sign_hold(s), end_wait .45), idle skip (`_act_alone`: empty log and no sign = no pause for the next, no end wait if the whole side showed nothing), Fast enemy turns (`fast_enemy`, off; speed() x fast_enemy_speed 3 on other sides' turns).
2. One beat: Battle `interrupt_cause` {by, skill, aimed} + `queued_cause()` (the smallest field: `_cause` set in react_with, filed in the `_interrupts` tuple); HUD holds an AI/aimed cause's blows into one "↳ a · b" line, `beat_framed` -> BattleCamera.acted(foe).
Tests: Tests/autoend_test.gd (auto_end, idle, one_beat); each mutation-checked.
