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
