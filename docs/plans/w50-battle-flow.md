# Battle flow: a design review (w50-flow)

The user, 2026-12-12: "any ways to simplify and improve battle flow from design perspective?" Read off the code as it stands (HUD `_act_alone`, `end_turn`, `_hand_over`, `Command.idle`, Battle `turn`/`end_turn`/interrupts, `docs/plans/pace.md`). HUD.gd is track U's file this wave, so wins that live there are specified, not built.

## What already works
- The enemy side acts together (`HUD.together`): every unit plans in a frame, walks overlap, the turn ends when the last walk lands; kin (herd, pack, pet and keeper) never wait on one another when `together` is off.
- The player's side: a spent unit hands the focus on (`hand_over`), unordered allies act on their own as the turn ends (`Command.idle()`), a hurry key runs paced shows x4, a turn clock ends the turn.
- Free actions (reactions, interrupts) are queued and open one after another (`Battle.grant_interrupt`): one beat per cause.

## Friction, ranked by payoff

| # | Friction | Where | Fix | Built |
|---|---|---|---|---|
| 1 | **End-turn friction.** When every unit is spent (`Command.can_order` false for all) the player still presses Space; the turn clock runs on. Most common dead click, every turn. | HUD `_hand_over`/`end_turn` | After an order, if no party unit can order and no interrupt is open: a short "End turn?" prompt-less auto-end after a knob delay (`Settings.auto_end`, default on, 0.6 s, cancelled by any input, never while an interrupt is open or a preview is armed); the clock shows "done". | no (HUD): backlog, Q |
| 2 | **Turn-change band waits.** `TRANSITION` 1.0 s on every side change, 2-4 sides a round, plus `pace` 0.45 s end-of-turn wait; the player cannot act during none of it but also cannot skip it except by holding F. | HUD consts | Move `TRANSITION`, `SIGN_HOLD(S)`, end wait into `Tuning/hud.tres` (`HudTuning`) so they are knobs, and shorten the band to 0.6 s when the side did nothing visible (no walk, no blow). Any click or key skips it. | no (HUD): backlog |
| 3 | **Unreadable enemy phase.** Followers' blows (Pack Hunt, Opportunist, Chaser) and group moves come in one burst. | Overlay/log | One signed beat per cause: the cause's passive already signs (`Battle.passive`); next, a camera nudge or a shared "beat" line grouping a cause's blows. | partly: a pack is one beat (below); grouping line: backlog |
| 4 | **Idle units.** A unit with no foe in sight or in plan still costs a paced wait when `together` is off, and a frame when on. | HUD `_act_alone` | Skip the wait for a unit whose `AI.act` produced no log and no walk (`AI.act` returns a log: empty = nothing to show). | no (HUD): backlog |
| 5 | **Clicks per attack.** select unit, pick skill slot, click foe = 3; `keep_slot` and the primary-attack click on a foe (`_primary`) already cut it to 1-2. | HUD | Fine. Next: after a kill, auto-advance to the next foe in reach when the slot is kept. | no |
| 6 | **Confirmation steps.** The forecast "confirm" ring (`Prediction.confirm`) gates a new guess by hover time. Intended (a rule, not friction); but it also gates the AI-sides' preview. | HUD | Leave. | no |
| 7 | **Interrupt pauses.** The player's own interrupt (Final Act, Chaser) blocks the AI's `_interrupted()` frame loop. | HUD | Fine. | no |
| 8 | **Coordinated groups walk one at a time in the code's order.** A pack/pet/assault should read as one beat. | AI | A pack (shared `pack` tag), a keeper and its pets, and two pets of one keeper are kin (`AI.kin`/`in_groups`): adjacent in order, no wait between; Pack Hunt's followers strike as free actions inside the cause's cast. | yes |

## Built
- Pack Hunt (new reaction moment `&"struck"`, Battle `_struck()`): a pack's blows land in sequence inside one cast; every delay it has is a knob (`Tuning/pack.tres`).
- `AI.kin()` / `in_groups()` generalised: kin = same kind, a pack (tag from `PackTuning.tags`, knob `as_one`), a keeper and its pet (both ways), or two pets of one keeper. Previously a keeper's pet only followed its keeper, and packs not of one class were not grouped.
- `Battle.free_strike(u, foe)`: one rule for "first active, hostile, reaches, payable" (Opportunist and Pack Hunt used two copies).

## Bigger redesigns (questions)
1. **Auto-end the turn** when nothing is left to order (#1): default on, or opt-in? It removes the commonest dead click but takes "wait, I want to rest/hold" moments away unless the delay is cancellable.
2. **One group beat per cause** (#3): a single "Pack Hunt: 3 blows" log line and one camera framing instead of per-blow floating numbers. Needs the UI track's log/Overlay.
3. **Simultaneous player turns for allies:** the player's non-leader allies could resolve their orders in one beat at turn end (not one at a time) - a flow change for `Command.idle()` and the order-of-blows rules (an ally's kill opening a path for another).
4. **Skippable enemy phase:** a Settings "Fast enemy turns" that sets `pace` to 0 and `TRANSITION` to 0.3 (the hurry key held for you).
