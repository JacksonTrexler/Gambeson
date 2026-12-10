# w39-meta-advice (card B2)
Goal: a high-int unit recommends from the meta on the skills screen; a high wis + skill-stat unit gets a hunch highlight on unlock / rank-up choices that beat the average win rate.
Files: Scripts/MetaAdvice.gd (static gates), MetaAdviceTuning.gd + Tuning/meta_advice.tres, SkillTree (advice label, choices_of, hunches to grid/wheel), SkillGrid/SkillWheel (`hunches` ring, pulse), Tests/meta_advice_test.gd.
## Calls (guesses, all in Tuning/meta_advice.tres)
- Meta source: this patch's last 1 week if >= 20 own games, else shipped Tuning/meta.json; a skill row needs >= 10 decided games.
- Baseline = games-weighted average win rate of skill rows; "improves win rate" = row rate over baseline (stats keep no per-rank rows, so rank-up uses the skill's row).
- Recommend (int): needs int mod >= 1; names 1 + 0.5 per mod above, max 4; each must beat average by >= 1%. Advisor is the unit whose tree is open. Line "Recommends: unlock X (+17%)" under the heading. Insight is not used for int (the stat itself).
- Hunch: feel = wis mod (>=0) + Insight.over(u, skill.stat()) (1:1 mods, "wis + skill stat mod"); needs >= 1; edge margin 10% - 1% per feel point, min 2%.
- Look: violet ring (#b48cff), pulse by Suggestion's rate/floor, intensity 0.5. Shown on grid and wheel, even with no points to spend.
- Scope: skills screen only (not class/tree choices, items, unit build screens).
## Tests
- meta_advice_test.test_gate (int gate, more int more picks, thin/losing rows ignored, hunch gate and margin by feel). Mutation: min_hunch gate removed -> fails.
## Done
All above. Screenshots in scratchpad/shots-w39-meta-advice/.
