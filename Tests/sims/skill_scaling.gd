extends SceneTree

# Skill scaling sweep (F261; docs/plans/w55-content-and-rules.md): every damaging skill's expected damage per AP (Battle.damage_range avg / Unit.ap_cost) at ranks 1 to
# RANKS and three investments (every core stat at LOW, MID, HIGH), against the median of all of them at that rank and investment. A skill far above or below the median
# at most cells, or whose standing against the median drifts a lot from rank 1 to the top rank, is proposed a knob (Skill.scaling's `impact` coefficient,
# `python3 Util/skill.py knob <id> --impact <x>`). It only reports: prints `SCALE` rows and `PROPOSE` lines, edits nothing. Run:
#   godot --headless --path . -s Tests/sims/skill_scaling.gd -- [ranks=5] [band=0.75] [drift=0.75] [all]
# `band`: how far (share of the median) a skill's mean standing may sit off 1 before it is proposed a coefficient; `drift`: how far the top rank's standing may
# differ from rank 1's (also a share). `all` prints every skill's row, not only the proposed ones. Util/nightly.sh adds the PROPOSE lines to summary.md.

const FIELD_SCRIPT := "res://Tests/sims/field.gd"
const INVESTMENTS := {&"low": 8, &"mid": 14, &"high": 20}  # every core stat's score
const KNOB_MIN := 0.4  # a proposed coefficient stays within these of the skill's present one (a nudge, not a rewrite)
const KNOB_MAX := 2.5


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	var ranks := 5
	var band := 0.75
	var drift := 0.75
	var every := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ranks="):
			ranks = int(a.substr(6))
		elif a.begins_with("band="):
			band = float(a.substr(5))
		elif a.begins_with("drift="):
			drift = float(a.substr(6))
		elif a == "all":
			every = true
	var f: Variant = load(FIELD_SCRIPT).new()
	f.isolate()
	await f.open(self, 1, 12, 12)
	var u: Unit = f.add(f.lancin, load("res://Roles/fighter.tres"), Vector2i(2, 2), "Sweeper", 0)
	var rows := {}  # skill id -> {cell key "r:inv" -> damage per AP}
	var skills := {}  # skill id -> Skill
	for file: String in ResourceLoader.list_directory("res://Skills/"):
		if not file.ends_with(".tres"):
			continue
		var s := load("res://Skills/" + file) as Skill
		if s == null or s.passive or not s.hostile:
			continue
		var id := file.get_basename()
		for inv: StringName in INVESTMENTS:
			for stat: StringName in Unit.CORE.slice(0, 6):
				u.set(stat, INVESTMENTS[inv])
			for r in range(1, (mini(ranks, s.max_rank) if s.max_rank > 0 else ranks) + 1):
				u.learned.clear()
				u.learned.append(f.slot(s, r))
				u.sync_bar()
				u.refresh()
				var dmg := Battle.damage_range(u, s)
				var ap := u.ap_cost(s, u.funding(s))
				if dmg.is_empty() or ap <= 0.0:
					continue
				rows.get_or_add(id, {})["%d:%s" % [r, inv]] = float(dmg.avg) / ap
				skills[id] = s
	f.close()
	f.clean_up()
	var med := {}  # cell key -> median of the skills' damage per AP there
	var cells := {}
	for id in rows:
		for k in rows[id]:
			cells.get_or_add(k, []).append(rows[id][k])
	for k in cells:
		var xs: Array = cells[k]
		xs.sort()
		med[k] = xs[xs.size() / 2]
	var proposed := 0
	var ids := rows.keys()
	ids.sort()
	for id in ids:
		var stand := {}  # cell key -> this skill's standing: its value over the median (1 = at it)
		for k in rows[id]:
			stand[k] = rows[id][k] / maxf(med[k], 0.0001)
		var mean := 0.0
		for k in stand:
			mean += stand[k]
		mean /= maxf(stand.size(), 1)
		var lo := _mean_of(stand, "1:")
		var hi_rank := 1
		for k in stand:
			hi_rank = maxi(hi_rank, int(k.split(":")[0]))
		var hi := _mean_of(stand, "%d:" % hi_rank)
		var off := absf(mean - 1.0) > band
		var skew := hi_rank > 1 and lo > 0.0 and absf(hi / lo - 1.0) > drift
		if every or off or skew:
			print("SCALE %s: standing %.2f (rank 1 %.2f, rank %d %.2f)" % [id, mean, lo, hi_rank, hi])
		if off or skew:
			var s: Skill = skills[id]
			var now: float = s.scaling.get(&"impact", 1.0)
			var want := now / (mean if off else hi / lo)  # a standing of 2 asks for half of it
			want = snappedf(clampf(want, now * KNOB_MIN, now * KNOB_MAX), 0.05)
			var why := "%.1fx the median across ranks and investments" % mean if off else "rank %d stands %.1fx of what rank 1 does against the median" % [hi_rank, hi / lo]
			print("PROPOSE %s: %s; try `python3 Util/skill.py knob %s --impact %s` (now %s)" % [id, why, id, str(want), str(now)])
			proposed += 1
	print("SCALE summary: %d skills, %d proposed (report only; no knob was changed)" % [ids.size(), proposed])
	quit()


func _mean_of(stand: Dictionary, prefix: String) -> float:
	var n := 0
	var sum := 0.0
	for k: String in stand:
		if k.begins_with(prefix):
			sum += stand[k]
			n += 1
	return sum / n if n > 0 else 0.0
