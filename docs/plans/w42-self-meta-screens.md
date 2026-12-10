# w42-self-meta-screens (card S4, F217)
Goal: the class pick, flex/choice tree pick and the party screen give meta advice like the skills screen (w39-meta-advice).
## Calls (guesses; thresholds stay in Tuning/meta_advice.tres, no new knobs)
- Shared row: `Scripts/BuildChoice.gd` (kind, id, label, skills, ref). Named BuildChoice, not Choice: `Choice` is already the option-row widget.
- MetaAdvice gets `row_of / edge_of / hunch_build / recommend_builds / line_builds`; same int gate (picks), min_edge, min_games, hunch margin.
- Tree has no meta row (Stats keeps role/skill/item/unit rows): a tree reads as its skills' rows together, games-weighted.
- Hunch on a choice has no skill stat: feel = wis mod (0 min) only.
- Entry (class pick): advisor = a unit of the class picked (Battle.from_role), recommends the OTHER classes: line under the row, violet edge ring (Choice.ring) for hunches.
- Tree pick: SkillGrid.open_builds() = pickable roots in choice boxes; line joins the skills line; violet pulsing ring (hunch_trees) on roots.
- Unit-build screen read as the Party screen (PartyPanel): advisor = the leader; line under the count, violet text on members' boxes it has a hunch for (roster index 1+, by class row).
## Tests
- meta_advice_test.test_builds (class row recommended to high int not low, hunch by wis, tree = skills together, thin row silent). Mutation: hunch margin removed -> fails.
## Done
All above. Shots: scratchpad/shots-w42-self-meta-screens/{class-pick,flex-tree-pick}.png.
