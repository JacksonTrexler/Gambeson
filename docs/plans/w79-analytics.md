# w79-analytics (queue card w-analytics, F289 (5))

Goal: flat-file analytics, Python-first; first table = the AI's use of each skill in mock battles; flag never/rarely used.

## As built
- `Scripts/Analytics.gd` (class_name Analytics): `Analytics.rec` null = off (no listener, `begin`/`finish` return at once). `watch(b)` listens to `Battle.used` (existing signal; Battle/AI untouched), `begin(u)`/`finish(u)` bracket one AI turn, `flush(seed)` returns JSON lines.
- `Tests/sims/field.gd` (shared by the sims): `open()` calls `watch`, `play()` brackets each `AI.act`. No cost to other sims (rec null).
- `Tests/sims/skill_use.gd`: the arena sim for this table. Two sides of random classes (all Roles but monster), each unit gets 8 random actives from its class's WHOLE tree (meta_sim only gives open tier-1 skills, so deep skills would never be held). Writes `reports/analytics/<date>/ai_skill_use.<tag>.jsonl`.
- `Util/analytics.py` (stdlib): `skill-use`, `nightly [--out]` (md section + `ai_skill_use_summary.csv`), `delegates` (metrics.csv by model/effort; the second table, cheap), `check`.
- `Util/ANALYTICS.md`: layout, schema, how to add a table. `Util/nightly.sh`: step "ai skill use" (`ANALYTICS_N`, default 16 seeds) + the section appended after the PROPOSE block (format untouched). `Util/NIGHTLY.md` updated.
- `Tests/analytics_test.gd` (3 tests, 6 checks): off costs nothing; a real Strike cast records held/cast/idle/units and flushes one schema line; `tool_check("analytics")` (this is the verify hookup: verify.sh's tool loop is in `.claude/`, not edited; the suite runs the check instead).

## Calls
- [T0] MIN_HELD 30 unit-turns, RARE_RATE 2% casts per held turn, 14-day window, 8 skills per unit, 5v5, 25 rounds, 16 nightly seeds: knobs in `analytics.py` / sim args.
- [T1] "held" = an active (not passive) on the hotbar, not disabled, at the start of the unit's AI turn; "idle" = held turn with no cast of it that turn (a cast outside the unit's own turn, e.g. a reaction, counts as cast only).
- [T1] Weekly: the nightly runs daily and the reader windows 14 days, so weekly roll-ups come from the same files; no separate weekly job.
- [T1] metrics.csv: early rows have result `ok` (counted as landed in the table; the check allows it).
- [T2][taste] Sample CSV committed at `docs/plans/w79-analytics-sample.csv` (30 seeds, one day) as data for the AI card; `reports/` stays gitignored.
- [T2][taste] No `.claude/` edit: verify's tool list omits analytics; the suite test covers it instead.
- No T3.

## Tests
- Mutations: watch listens while off (`if true`) -> off test crashes; idle never counted -> fails; Python classify never/rare swapped -> check fails; `idle > held` rule removed -> check fails (after widening the self-test to every row rule; the first version was vacuous because the made-up row carried a `day` key, caught by this mutation).
- No existing test changed.

## Sample run (30 seeds, 5v5, 8 skills each, ~2 min)
Output: `reports/analytics/2026-12-21/ai_skill_use.local.jsonl` (gitignored; in this worktree) and `docs/plans/w79-analytics-sample.csv`. 85 skills held, 29 never cast in 30+ held unit-turns, 0 rarely, 43 fine, 13 too few.
Never cast, most held first: Pratfall, Starbridge, Snare, Gank, Starpanel, Shields Up!, Starnest, Generator, Startile, Starway, Mirror Image, Darkstone, Heckle, Jape, Interdict, Stun, Lurch, Pray, Fogbank, Death, Beastshape, Well Up, Fireball, Humble, Flamewall, Clairvoyance, Haluca, Brain Drain, Megaheal.
Caveat for the AI card: an open 24x20 grass arena with a few units; terrain, summon, stance and buff skills may have no target or no use here, so "never" = needs a look, not necessarily a bug. Fireball, Stun, Pray, Megaheal, Death never cast stand out.

## Undone
- Not in verify.sh's tool loop (`.claude/`); no weekly-specific job; meta_sim itself does not record (skill_use is its own sim).
