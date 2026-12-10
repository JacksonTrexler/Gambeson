# w39-stats (card B1)
Goal: cheap stats collection (Stats node per Battle), weekly/patch buckets in user://stats/, meta snapshot, shipped Tuning/meta.json from a sim tool, minimal view.
Files: Scripts/Stats.gd, Scripts/StatsTuning.gd + Tuning/stats.tres, Scripts/StatsView.gd, Tests/stats_test.gd, Tests/sims/meta_sim.gd, Battle._ready (one line), HUD settings button, run.gd/field.gd isolation.
## Calls (guesses, tunable in Tuning/stats.tres)
- Collector is a Node child of Battle ("Stats"), listens to used/phase_changed + per-unit taking_hit/died; units seen lazily (first event or battle-end sweep), snapshot of role/unit/behaviour/items/skills at first sight.
- Rows: fixed ints per key "kind:id" (skill, role, unit, item, behaviour); histogram of damage per use (8 buckets).
- Kill credit: victim.last_hit_by, skill = that unit's last used skill.
- Win rate when picked: every skill/role/item/unit carried by a unit counts fielded/wins/losses per unit that side.
- Bucket file user://stats/<patch>_<week>.json, week = (unix_day+3)/7 (Monday-aligned); patch = project version or tuning.patch.
- Caps: max_rows 600/bucket, keep_weeks 8 (older roll into <patch>_old.json), total 2048 KB (oldest deleted).
- Budgets: 0.1 ms/event, 1 MB/bucket (measured below).
## Done / next
- Built: Stats.gd (collector node + store + meta), StatsTuning/Tuning/stats.tres, StatsView (HUD Settings button, 1 insertion in HUD), Tests/sims/meta_sim.gd (writes Tuning/meta.json, 150 fights), busy_fight `stats=off` + STATS line, Tests/stats_test.gd (4 tests), Battle one line, run.gd persist=false, field.gd isolates root.
- Timing busy_fight 15v15 n=3 (M3): on 30.3/29.8 ms mean unit turn vs off 29.7/30.3: noise. Collector: 6 us/event (budget 100), 646 events/3 fights. Bucket: 2.4 KB for 51 rows; capped 1024 KB by test.
- Mutation: week_of offset, histogram increment removed: tests fail as expected.
- Suite: 13841 checks, 0 failed (1250 tests).
## Questions
- Shared online meta later? (no network built)
- Kill credit via last_hit_by + last skill used: ok?
- Meta sim samples random class mixes, 5v5, 4 skills: is that the baseline WR% the user wants (F183)?
- Not done: Entry screen entry (bedlam's area); view is plain text; roles/items/units tallied by file name.
