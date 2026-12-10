# w40-suggestions (card C; F184)
Goal: suggestions beyond heals, a glow toggle in Settings, meta advice on more screens if cheap.
## Built
- Offensive already covered by w38 (Suggestion._strike = AI._strike weighing, foe red glow); no change.
- Support: with no heal to give, `Suggestion._boon` picks an ally lacking a boon (AI._support's order and test; lifted `AI._gives(u)` shared by both). Shown as the friend (green glow). Sound = true (planner's own pick).
- Settings: "Suggestion glow" CheckButton (HUD `suggest_glow`, Prefs `suggest_glow`, default on); `SuggestionTuning.enabled` stays the designer master switch.
- Test: suggestion_test.test_boon (mutation: ally filter -> false fails it).
## Calls
1. Boon only when no heal is wanted (heals first); in reach only; ally lacking the effect; not self (no glow on self).
2. Boon soundness always true (no new knob).
3. Glow toggle built in code beside HandOver (no tscn edit); label "Suggestion glow" (plain description, no ??).
## Undone
- Meta advice on build/unlock screens beyond skills screen: not cheap (class/tree/unit-build screens have no shared choice list); left.
- Shots: scratchpad shot_w40-suggestions/ (attack-suggestion.png, settings-toggle.png).
