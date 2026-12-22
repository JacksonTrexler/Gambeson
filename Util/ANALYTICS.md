# Analytics (flat files)

Sims write JSON lines, Python reads them (`Util/analytics.py`, stdlib only). No database; `reports/` is gitignored.

## Layout
`reports/analytics/<YYYY-MM-DD>/<table>.<tag>.jsonl`: one JSON object per line, one file per run (`tag`: `nightly`, `local`, a branch...). Derived CSVs sit beside them (`ai_skill_use_summary.csv`, written by `analytics.py nightly --out`). Each table's fields and types are `SCHEMAS` in `Util/analytics.py` (the check enforces them) and `v` (schema version) in the row.

## Tables
- `ai_skill_use` (`Scripts/Analytics.gd`, written by `Tests/sims/skill_use.gd`): per seed and skill: `held` unit-turns the skill was on an AI unit's bar (an active, not switched off), `cast` times used (`Battle.used`), `idle` held unit-turns with no cast of it, `units` unit-fights holding it.
- Delegate metrics (read only): `docs/agents/metrics.csv` by model and effort (`analytics.py delegates`).

## Record from Godot
`Analytics.rec = Analytics.new()` turns it on; null (the default) is free: no listener is connected, `begin`/`finish` return at once. `Analytics.watch(battle)` counts casts, `Analytics.begin(u)` / `finish(u)` bracket a unit's AI turn (`Tests/sims/field.gd` does both for every sim built on it), `rec.flush(seed)` returns the JSON lines. A new table: add its schema to `SCHEMAS`, write its rows, add a section to `analytics.py nightly`.

## Read
- `python3 Util/analytics.py skill-use [--days 14] [--min-held 30]`: across seeds and days, skills the AI **never** casts (held `MIN_HELD`+ unit-turns, cast 0) and **rarely** (cast per held turn under `RARE_RATE`).
- `python3 Util/analytics.py check`: layout and schema of everything on disk plus a self-test of the rules (the suite runs it: `Tests/analytics_test.gd`).
- `Util/nightly.sh` runs the sim (`ANALYTICS_N`, default 16 seeds) and puts the "AI skill use" and delegate sections in `reports/nightly/<date>/summary.md`.

The policy it serves (the user, F289): the AI uses every skill in a reasonable, organic way at 20/80 effort; a "never used" row is data for an AI card, not a bug by itself (a skill may be held but have no target in a small arena).
