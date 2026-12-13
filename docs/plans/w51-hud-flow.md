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
