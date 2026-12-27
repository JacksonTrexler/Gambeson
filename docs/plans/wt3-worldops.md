# wt3-worldops: WorldOps verbs, `god map` / `god piece`, Set piece and Map tabs as a skin (card in docs/plans/tileparts.md 4, wave 3; 2.2, 2.7)

## Hard requirements and facts (first, one line each)
- The user, 2026-12-27 (verbatim): "players can use tiles to create their own setpieces, maps, scenarios, campaigns"; "agents should be able to use similarly to humans: use hooks that both ui editor humans and agents can call similarly under same though process".
- Meets R20-R25 (each verb one titled event, one undo step, one recipe line; replay from blank), R80 (`god build map|piece --say`, `god map`, `god piece`, `--agent`), R18/R19 (refusals = why + nearest words), R10 (one tool/process: tabs and CLI say the same lines).
- Old titles kept: a set piece stroke "Temple": ["Stone", "Large"] (path `locale`), a map stroke "Moat": ["Stone"] (path `ground`), "Anchor": ["Nemes"] (path `sides`); old recipes (plain events) replay by path, untouched.
- Base: `Ops` instance (`WorldOps.new(setpiece_or_arena, log)`), `expand` hook, `ForgeLog.group`, recipe keyed by `k`.
- Fact: recipe compaction keeps the last event per slot; strokes are cumulative (and a resize crops), so a stroke's every saying must stay a recipe line.
- Fact: two verb slots wanting one title get "Anchor 2" from `ForgeLog._title`; the tabs' titles are shared (every stroke "Moat", both sides' "Anchor").
- Fact: no shipped "temple" set piece; shipped: Pond, Ruin, Shrine, Islet, Point of Interest, Danger Zone, Pillared Hall ??, Stacks ??.
- Hands off: GroundLayer, TileCompose, Battle, Overlay, ScenarioTab, Scenario, RowsView drawing.

## Files
(filled as built)

## Calls
(filled as built)

## As built
(filled as built)
