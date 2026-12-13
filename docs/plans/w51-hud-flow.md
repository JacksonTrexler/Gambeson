# w51-hud-flow (track U, wave 51)
Card U: battle flow in the HUD (auto-end, knobs, idle skip, fast enemy, one beat) + legibility bugs. Words: docs/agents/answers-2026-12-12b.md. Baseline: see below.

## Readings
- The shots' "left-clipped" skill names and unit-card subtitle are MarqueeLabel (user's marquee ask 2026-12-08) caught in its END pause (offset=over: left cut). Fix: shrink-to-fit floor, short end pause, "..." at the start rest.
- Panel stylebox is alpha .94 (units ghost through). Windows have no scrim.
- Auto-end: `command.can_order(u)` for every unit on the side false (leader tapped = no AP) and no interrupt, no aim: wait a knob delay, cancel on any key/click.

## Calls (each a ?-question)
1. **Auto-end default ON** (F269 asked). Built as: Settings > Gameplay "End the turn when nothing is left to order" (`auto_end`, default on, in the Reset list); once an order leaves no unit of the side that `Command.can_order` (all tapped by AP, caps, hold), the hint reads "Ending: any key cancels" and End turn reads "Ending turn...", HudTuning.auto_end_delay 0.9 s later the turn ends as End turn does. Any key or click (not the end_turn key) cancels; the next order re-arms it. Only when watched (pace > 0, like the clock), held while Settings/Help are open, never during an interrupt. A leader that starts the turn tapped arms it after the turn band. Limit: "can give an order" is AP-based; a unit with AP it can't spend still holds the turn (backlog).
2. Quiet band: another side none of whose units the player can see gets `quiet_transition` 0.5 s instead of 1.0 (a guess).
3. Idle skip: a unit whose `AI.act` log is empty and showed no sign is no pause for the next (not-together), no frame in together, and a side that showed nothing skips the end wait (`end_wait` 0.45, was `pace`).
4. Fast enemy turns: Settings, default OFF, `fast_enemy_speed` 3.0 folded into `speed()` on other sides' turns, so waits, the band and walks all run x3 (the hurry key held for you; the key still stacks).
5. One beat: a passive-granted interrupt that no one picks (aimed: Pack Hunt, Opportunist; or AI-run: a foe's Final Act) holds its blows (HUD `_log`) and shows one "↳ a · b" line; the cause's `reacted` headline stays; falls and XP lines fold in. Camera: `beat_framed(foe)` once per beat, BattleCamera connects it to `acted()`. Smallest Battle field: `interrupt_cause` {by, skill, aimed} + `queued_cause()`; `_cause` is set in `react_with()` and filed in the `_interrupts` tuple (index 5, appended: old readers unaffected).
6. Skill names: shrink 7 to 6 before they scroll (the w36 "never shrink" is reversed on the host's "better still, fit or shrink"); a name still cut scrolls, resting on its start cut with "..." (MarqueeLabel: start pause 3.5 s, end 0.4 s; `offset()` takes an optional end pause). The card subtitle ("Lv 8 Human Adventurer", 66 px in 54) stays a marquee; a two-line wrap grew the head more than the card has.
7. "Stat triangle cut off" was the scroll clip, not a draw bug: the 2-line intro hint squeezed the card. The hint is shorter, the hexagon min height 40 to 38.
8. Panels opaque (theme Panel alpha 1.0) and a `Scrim` (black .45, no mouse) behind windows over the board (spellbook, skills, settings, help, persona, sheet; not the Party drawer).
9. Size scale `Ui.SIZE_*` (6, 7, 8, 10, 12, 14); Chip 5 to 6, UnitCard's 5 and 4 px marks to 6; clock, die, world labels, card face use it. Left under the floor: the bottom skills-bar card name (`SkillSlot.CARD_NAME_FS` 5: at 6 it meets the key digit) and TickCounter (5).

## Done
## Next

## Done (flow)
1. Auto-end (HUD `_check_auto_end`, Settings `auto_end` on; HudTuning.auto_end_delay .9; any key/click cancels; only when pace>0), knobs (transition 1.0, quiet_transition .5 when none of the side is in view, sign_hold(s), end_wait .45), idle skip (`_act_alone`: empty log and no sign = no pause for the next, no end wait if the whole side showed nothing), Fast enemy turns (`fast_enemy`, off; speed() x fast_enemy_speed 3 on other sides' turns).
2. One beat: Battle `interrupt_cause` {by, skill, aimed} + `queued_cause()` (the smallest field: `_cause` set in react_with, filed in the `_interrupts` tuple); HUD holds an AI/aimed cause's blows into one "↳ a · b" line, `beat_framed` -> BattleCamera.acted(foe).
Tests: Tests/autoend_test.gd (auto_end, idle, one_beat); each mutation-checked.

3. Legibility: Ui.SIZE_* scale, opaque panels + Scrim, marquee ellipsis/shrink, hint shortened (shots: S/shots-w51-hud/{before,after}: 1-intro, 2-battle, 3-autoend, 4-settings, 5-skills, 6-sheet, 7-bottom).
Tests: autoend_test (auto_end, idle, one_beat; mutation-checked), ui_small marquee gets the end-pause check.
Baseline suite: 14777 checks, 0 failed (1332 tests) on dc667b5.
