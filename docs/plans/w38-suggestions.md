# w38-suggestions (card C2; F184)

User, F184: "player unit should indicate their preferred course of action via pulsing, subtle glow on tiles they want to move to and units they'd prefer to use offensive/supportive skills on"; commanded units throttled by their abilities, their cha and the leader's cha and wis; "benefits to trusting a unit's judgement, should it be sound".

## Built
- `Scripts/Suggestion.gd`: `Suggestion.make(b, u, cmd)` = the AI's planner for u as it reads the field (`AI._reads`, `AI.score`, `AI.want`, `AI._best_target`, `AI._approach` with Anticipation depth/breadth): foe (best blow in reach, else the one it'd go after), friend (best heal/mend in reach), tile (where `_approach` walks it, clipped to its walk; only with no strike from here). Prediction ledger snapshot/restored (`Prediction.snapshot/restore`): a free look, no guesses spent.
- Commanded unit: `clarity_of()` = base + 0.5 own cha mod + 0.5 leader command mod (`Command.cha_for`, bond incl.) + 0.25 leader wis mod. Foe needs 1.0, friend 1.25, tile 1.5; glow share = clarity/3 (min 0.35). The leader's own unit: INF, whole.
- Trust: `follow()`: a sound suggestion followed (walked to the tile; used a skill on the foe/friend) adds `trust_bond` 3 bond points leader<->unit, once a unit a turn. Sound: blow worth >= 1.0 / heal want >= 0.25 / tile replies under half the unit's HP. Never for the leader's own unit.
- `Scripts/SuggestionTuning.gd` + `Tuning/suggestion.tres`: all `@export` (enabled, intensity .28, floor_share .45, pulse_rate 1.2/s, colours, clarity numbers, soundness, trust).
- HUD: `suggestion` var, `_suggest()` in `_refresh()` (own turn, selected unit of the player's side), follow hooks in `_on_used` and a `traveled` handler. Overlay: `_draw_suggestion()` pulsing fill + corner brackets.
- Test `Tests/suggestion_test.gd` (2): clarity follows leader cha (mutation: leader cha dropped from clarity -> failed); trust bond once a turn and no guesses spent (mutation: no ledger restore -> failed).
- Screenshots: scratchpad `shots-w38-suggestions/` (tile-suggestion.png, tile-and-target.png).

## Calls (guesses)
1. Glow: gold tile, red foe, green friend; .28 opacity, 1.2 pulses/s.
2. Clarity numbers above (what a commanded unit gets across).
3. Trust = a bond nudge (3 points; rung 25), once a turn; no morale.
4. Supportive = heals/mends only (AI._heal's weighing), not buffs (AI._support); no glow on self.
5. A suggestion shows for any selected unit of the player's side on its own turn, including the leader.
6. Tile only when no strike is possible from where it stands.

## Undone
- Buff/support skills as a supportive suggestion; a settings toggle in the UI (the Tuning `enabled` flag only); no suggestion while another unit is interrupting.
