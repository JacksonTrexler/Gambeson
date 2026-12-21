# w75-command-rank

Goal: the user's 2026-12-21 "Hold" .. "command complexity" lines (docs/agents/answers-2026-12-21.md): Command rank, Command range,
complexity; basic command skills on a commanded ally's bar; Marching Orders; the Command skill; implied tags.
Starting suite: 15479 checks, 0 failed (1424 tests).

## Calls
1. Command rank = what cha_for() computed, renamed: `Command.rank(u)` (instance: + stand-ins + bond), `Command.rank_of(l, u)` (static:
   commanding mod + command_mod - despise). `cha()`, `cha_for()`, `cha_of()` are gone (renamed everywhere, tests too): one source.
2. Faction despise: new `Faction.despises: Array[StringName]` (tags; a side despises another by naming a tag that side carries in
   `Faction.tags`, a race likewise). Each of the two sides that despises the other costs DESPISE = 1 Command rank. No faction uses it yet
   (data for the user / lore). A Faction field, not a mechanic.py thing: there is no tool for faction fields (unit.py writes factions).
3. Command range = rank + the `command` stat (the "range only" increase), at least 1: the old reach logic, unchanged in shape, now
   documented as derived.
4. Command complexity = rank + int mod / 2 (toward 0). Below 0: basic commands only (no move, no skill); 0: moves; n: slots 1..n.
   Caps (allies a turn, orders each) stay on rank. test_commanding_stat's slots row updated (int +2 adds a slot).
5. Caching: no separate cache. rank() reads Unit.stat()/mod(), already cached per read stretch; wave 76's perf builder measures a
   dirty-set cache first (host reading). Recorded as the "cached" part.
