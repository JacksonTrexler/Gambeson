# w27-hybrid-checks (card A)
Goal: a check may name several stats. User words: docs/agents/answers-2026-11-30.md (hybrid checks).

## Built
- `Scripts/Hybrid.gd`: stats(word) (stat, short, name or canonical id -> core-order full names), id(), name_of(), all() (57 groups), mode(), combine(), bonus(unit, word, kind, tags), covers(), label(word, viewer).
- `Difficulty.dc(tag, rank, stats := 1)`: each stat past the first = EASE_BY (1) rung down; past trivial, DC -1 each, floor 0. `Check.versus(..., stats)` passes it.
- `Battle._side_mod`: a hybrid word as a check stat (SkillCheck.stat / against, Battle.check) combines the stats' check mods; `hybrid` option may be &"mean"/&"weakest".
- `Unit.check_bonus`: an Effect `check` whose `checks` names a word covers every check in a stat of it.
- `Glossary.kind` calls every group a check word; `Glossary.mod(stat, defending, viewer)` reads a group through Hybrid.label.
- Tags via mechanic.py (--human): fitness, mindfulness, bodymind, bst (term "BST"), endurance, vibe.
- Test: Tests/hybrid_test.gd (rungs; weakest link + sight). Mutation: max instead of min, EASE_BY 0: both fail.

## Calls
1. Default mode weakest link (param DEFAULT_MODE); `mean` per call (`hybrid: &"mean"`); BST's own mode is mean (MODES).
2. Ease = 1 rung per extra stat (EASE_BY param). At/below trivial: DC -1 per extra, floor 0 (not 1).
3. Tag ids use underscores (str_dex_con), shown with hyphens (str-dex-con): mechanic.py requires lower_snake ids.
4. Only the six user names get Glossary terms; the other 51 groups are generated ids (no Glossary entry; Glossary.kind says check). Not AI-named, so no ??.
5. bodymind and bst are both all six stats (same canonical id); name_of(all six) returns the first, bodymind. BST differs only by mean mode.
6. Perception: int < 10 plain "check", 10-14 name, 15+ name plus short stats (thresholds SEE_NAME/SEE_STATS). Only Glossary.mod takes a viewer so far; skill text passes none (name only).
7. Single stat words not touched (short names still go the old route).
8. No Skill.gd field added.
## Undone
HUD readout of a hybrid check does not yet pass the viewer; no skill uses a hybrid yet.
