# Analytics (flat files)

Sims write JSON lines, Python reads them (`Util/analytics.py`, stdlib only). No database; `reports/` is gitignored.

## Layout
`reports/analytics/<YYYY-MM-DD>/<table>.<tag>[.<scenario>].jsonl`: one JSON object per line, one file per run and scenario (`tag`: `nightly`, `local`, a branch...; a file with no scenario is the `open` field, as every file was before scenarios). Derived CSVs sit beside them (`ai_skill_use_summary.csv`, written by `analytics.py nightly --out`). Each table's fields and types are `SCHEMAS` in `Util/analytics.py` (the check enforces them) and `v` (schema version) in the row.

## Tables
- `ai_skill_use` (`Scripts/Analytics.gd`, written by `Tests/sims/skill_use.gd`; the scenario is in the file name, not the row): per seed and skill: `held` unit-turns the skill was on an AI unit's bar (an active, not switched off), `cast` times used (`Battle.used`), `idle` held unit-turns with no cast of it, `units` unit-fights holding it.
- Delegate metrics (read only): `docs/agents/metrics.csv` by model and effort (`analytics.py delegates`).

## Scenarios (`SCENARIOS` in `Tests/sims/skill_use.gd`, `scenarios=a,b|all`, default `open`)
The open grass 5v5 cannot use skills that need a map or a situation, so each scenario sets one up and draws the skills it is for first (`focus`, with class `bias`): `open` (as ever), `choke` (a wall across the middle with a two-tile gap: Snare, Flamewall, Fogbank, Shields Up!, Gank), `water` (a pond with a ford and tall grass on the banks: Well Up, Flamewall, Fogbank, Beastshape), `long` (units start hurt, 40 rounds, clerics and warlocks about, a god for each Pray: Pray, Humble, Beastshape), `fog` (foliage and tall grass, nobody sighted at the start: Clairvoyance, Brain Drain, Darkstone, Gank), `stars` (two islands over an astral void gap, a lit startile and panes on each, units Powerful and full of Power: the six Star skills). `skills=N` draws, `rounds`, `hurt`, `hidden`, `xs`, `power` are per scenario.

## Record from Godot
`Analytics.rec = Analytics.new()` turns it on; null (the default) is free: no listener is connected, `begin`/`finish` return at once. `Analytics.watch(battle)` counts casts, `Analytics.begin(u)` / `finish(u)` bracket a unit's AI turn (`Tests/sims/field.gd` does both for every sim built on it), `rec.flush(seed)` returns the JSON lines. A new table: add its schema to `SCHEMAS`, write its rows, add a section to `analytics.py nightly`.

## Read
- `python3 Util/analytics.py skill-use [--days 14] [--min-held 30]`: across seeds, days and scenarios, skills the AI **never** casts (held `MIN_HELD`+ unit-turns, cast 0) and **rarely** (cast per held turn under `RARE_RATE`), then a per-scenario table and what only a map unlocked. **Never used counts a skill only if it was cast in no scenario where it was held** (held and casts are summed over every scenario's rows), so a skill that only a map lets the AI cast is not flagged; `ai_skill_use_summary.csv` has one block per scenario (`all` first).
- `python3 Util/analytics.py check`: layout and schema of everything on disk plus a self-test of the rules (the suite runs it: `Tests/analytics_test.gd`).
- `Util/nightly.sh` runs the sim (`ANALYTICS_N`, default 6 open-field seeds, then two of the five maps by day of year, `ANALYTICS_SC_N` 3 seeds each: ~100 s, the step's old budget) and puts the "AI skill use" and delegate sections in `reports/nightly/<date>/summary.md`.

The policy it serves (the user, F289): the AI uses every skill in a reasonable, organic way at 20/80 effort; a "never used" row is data for an AI card, not a bug by itself (a skill may be held but have no target in a small arena).
