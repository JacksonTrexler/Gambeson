# w46-stats-metrics (card B, F212)
Goal: kill/assist credit, survivability, raw output, scenario/difficulty win rate in Stats; shown in StatsView.
Files: Scripts/Stats.gd, StatsTuning.gd (+Tuning/stats.tres defaults), StatsView.gd, Unit.gd (blow.raw), Tests/stats_test.gd (test_credit).
## Calls (guesses, tunable in Tuning/stats.tres)
- New counters sit past the histogram (EXTRA=24, ROW=29) so old buckets still read: ASSISTS, HEALED, MITIGATED, SURVIVED, TURNS. Cost: a row is 5 ints bigger in memory, zeros trimmed in JSON.
- Assist rule: on a kill, each unit not on the victim's side (not the killer) that hurt (taking_hit blow.by, damage>0) or debuffed (a used skill with dealt==0 on a foe) the victim within assist_window=4 turn changes (2 a round with 2 sides) gets +1 ASSISTS; assist_heals=true: a healer of the killer (used with dealt<0 on an ally) within the window too. Knobs: StatsTuning.assist_window, assist_heals.
- Healing done = net HP gained (-dealt of a used event), credited to the caster. No Unit change needed.
- Mitigated = round(blow.raw) - blow.damage at taking_hit (Unit.hit blow gains `raw`).
- Survived = alive when the battle ends (escaped counts); TURNS = turn changes lived, from first sight to death or end.
- Scenario/difficulty: rows "scenario:<scene file>" and "difficulty:<gentle|standard|harsh>"; FIELDED per battle, WINS/LOSSES by whether the player's side (battle.player) won; no player: fielded only.
- Per-event cost: assist bookkeeping is a dict write on hit/debuff/heal, a small loop on a death; measured in the stats test budget (100 us).
- Not done: shared meta; view stays plain text (by class only for kills/assists/healing/survival).
