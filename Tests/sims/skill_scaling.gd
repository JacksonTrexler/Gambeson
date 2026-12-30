extends SceneTree

# Skill scaling sweep (F261; docs/plans/w55-content-and-rules.md, w56-perf-and-tools.md): every damaging skill's expected damage per AP (Battle.damage_range avg / Unit.ap_cost),
# every heal's points restored per AP (AI._restores), every buff's effect points (|amount| x rank where it scales x turns it lasts) per AP, and every cc's turns of it per AP
# (KINDS; a crude yardstick for buffs and cc, which mix stats: it ranks a kind against itself, a lead for a person to read), at ranks 1 to RANKS and three investments (every core stat at LOW, MID, HIGH), each against the median of its own kind at that rank and investment. A skill far above or below the median
# at most cells, or whose standing against the median drifts a lot from rank 1 to the top rank, is proposed a knob (Skill.scaling's `impact` coefficient,
# `python3 Util/skill.py knob <id> --impact <x>`). It only reports: prints `SCALE` rows and `PROPOSE` lines, edits nothing. Run:
#   godot --headless --path . -s Tests/sims/skill_scaling.gd -- [ranks=5] [band=0.75] [drift=0.75] [all]
# `band`: how far (share of the median) a skill's mean standing may sit off 1 before it is proposed a coefficient; `drift`: how far the top rank's standing may
# differ from rank 1's (also a share). `all` prints every skill's row, not only the proposed ones. Util/nightly.sh adds the PROPOSE lines to summary.md.
# record=docs/balance/rank-standing.md (the user, 2026-12-28: "keep track of which spells are good / bad at high / low rank | stat scaling, base power and
# scaling should be curved") also writes the record: for every rated skill, its standing against its kind's median at rank 1 and at its top rank, its
# stat lift (low to high investment, against the median lift), the shape of its rank curve and its stat curve (each step's gain, last against first:
# diminishing = curved, even = linear, growing), and a verdict in words. Nightly keeps it current; a person reads it to pick what to tune.

const FIELD_SCRIPT := "res://Tests/sims/field.gd"
const INVESTMENTS := {&"low": 8, &"mid": 14, &"high": 20}  # every core stat's score
const KINDS: Array[StringName] = [&"damage", &"heal", &"buff", &"cc"]  # a skill is rated in every kind it belongs to; a kind is only compared with itself
const KNOB_MIN := 0.4  # a proposed coefficient stays within these of the skill's present one (a nudge, not a rewrite)
const KNOB_MAX := 2.5


func _initialize() -> void:
	call_deferred("_go")


func _go() -> void:
	var ranks := 5
	var band := 0.75
	var drift := 0.75
	var every := false
	var record := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ranks="):
			ranks = int(a.substr(6))
		elif a.begins_with("band="):
			band = float(a.substr(5))
		elif a.begins_with("drift="):
			drift = float(a.substr(6))
		elif a == "all":
			every = true
		elif a.begins_with("record="):
			record = a.substr(7)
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
		if s == null or s.passive:
			continue
		var id := file.get_basename()
		var kinds := _kinds(s)
		if kinds.is_empty():
			continue
		for inv: StringName in INVESTMENTS:
			for stat: StringName in Unit.CORE.slice(0, 6):
				u.set(stat, INVESTMENTS[inv])
			for r in range(1, (mini(ranks, s.max_rank) if s.max_rank > 0 else ranks) + 1):
				u.learned.clear()
				u.learned.append(f.slot(s, r))
				u.sync_bar()
				u.refresh()
				var ap := u.ap_cost(s, u.funding(s))
				if ap <= 0.0:
					continue
				for kind in kinds:
					var worth := _worth(kind, f.b, u, s, r)
					if worth > 0.0:
						rows.get_or_add("%s:%s" % [kind, id], {})["%d:%s" % [r, inv]] = worth / ap
						skills["%s:%s" % [kind, id]] = s
	f.close()
	f.clean_up()
	var med := {}  # "kind:r:inv" -> median of that kind's worth per AP there
	var cells := {}
	for id in rows:
		for k in rows[id]:
			cells.get_or_add(str(id).get_slice(":", 0) + ":" + k, []).append(rows[id][k])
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
			stand[k] = rows[id][k] / maxf(med[str(id).get_slice(":", 0) + ":" + k], 0.0001)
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
			print("PROPOSE %s: %s; try `python3 Util/skill.py knob %s --impact %s` (now %s)" % [str(id).get_slice(":", 1), "%s (as %s)" % [why, str(id).get_slice(":", 0)], str(id).get_slice(":", 1), str(want), str(now)])
			proposed += 1
	var counts := {}
	for id in ids:
		counts[str(id).get_slice(":", 0)] = counts.get(str(id).get_slice(":", 0), 0) + 1
	print("SCALE summary: %d skill ratings (%s), %d proposed (report only; no knob was changed)" % [ids.size(), ", ".join(counts.keys().map(func(k): return "%d %s" % [counts[k], k])), proposed])
	if record != "":
		_record(record, rows, med, ids, ranks)
	quit()


# The record (record=): one table per kind, a row per skill, then the tallies of how its kinds curve. Standing is worth per AP over its kind's median
# in the same cell (rank, investment): 1 is the median. Stat lift is its worth at high investment over low, at rank 1, against the median's lift there.
# A curve's shape is its last step's gain over its first (rank: rank 1 to 2 against the top two ranks, at mid investment; stat: low to mid against mid to
# high, at rank 1): under CURVED it diminishes (curved), over GROWS it grows, between them it is even (linear).
const CURVED := 0.85
const GROWS := 1.15
const STRONG := 1.5  # a standing past this is strong, under 1 / STRONG weak


func _record(path: String, rows: Dictionary, med: Dictionary, ids: Array, ranks: int) -> void:
	var lines: Array[String] = ["# Rank and stat standing (generated: Tests/sims/skill_scaling.gd record=%s; do not edit by hand)" % path, "",
		"Worth per AP against the median of its kind at the same rank and investment (1 = the median). The user, 2026-12-28: \"keep track of which spells",
		"are good / bad at high / low rank | stat scaling, base power and scaling should be curved\". Rank curve: the gain from rank 1 to 2 against the gain",
		"between its top two ranks (mid investment); stat curve: low to mid investment against mid to high (rank 1). Curved: later steps gain less.", "",
		"Investments: every core stat at %s. Ranks 1 to %d (or the skill's cap)." % [", ".join(INVESTMENTS.keys().map(func(k): return "%s %d" % [k, INVESTMENTS[k]])), ranks], ""]
	var shapes := {}  # kind -> {rank shape: n} and {stat shape: n}
	for kind: StringName in KINDS:
		var mine := ids.filter(func(id): return str(id).get_slice(":", 0) == kind)
		if mine.is_empty():
			continue
		lines.append_array(["## %s" % String(kind).capitalize(), "", "| Skill | Rank 1 | Top rank | Stat lift | Rank curve | Stat curve | Reads as |", "|---|---|---|---|---|---|---|"])
		var tally: Dictionary = shapes.get_or_add(kind, {&"rank": {}, &"stat": {}})
		for id in mine:
			var row: Dictionary = rows[id]
			var top := 1
			for k: String in row:
				top = maxi(top, int(k.split(":")[0]))
			var st := func(r: int) -> float:  # its mean standing at rank r over the investments it has a worth in
				var n := 0
				var sum := 0.0
				for inv in INVESTMENTS:
					var k := "%d:%s" % [r, inv]
					if row.has(k):
						sum += row[k] / maxf(med["%s:%s" % [kind, k]], 0.0001)
						n += 1
				return sum / n if n > 0 else 0.0
			var lo: float = st.call(1)
			var hi: float = st.call(top)
			var lift := 0.0
			if row.has("1:low") and row.has("1:high") and row["1:low"] > 0.0:
				var med_lift: float = float(med["%s:1:high" % kind]) / maxf(float(med["%s:1:low" % kind]), 0.0001)
				lift = (float(row["1:high"]) / float(row["1:low"])) / maxf(med_lift, 0.0001)
			var rank_shape := _shape(row.get("1:mid", 0.0), row.get("2:mid", 0.0), row.get("%d:mid" % (top - 1), 0.0), row.get("%d:mid" % top, 0.0)) if top >= 3 else "-"
			var stat_shape := _shape(row.get("1:low", 0.0), row.get("1:mid", 0.0), row.get("1:mid", 0.0), row.get("1:high", 0.0))
			tally[&"rank"][rank_shape] = tally[&"rank"].get(rank_shape, 0) + 1
			tally[&"stat"][stat_shape] = tally[&"stat"].get(stat_shape, 0) + 1
			var says: Array[String] = []
			if lo >= STRONG:
				says.append("strong at low rank")
			elif lo > 0.0 and lo <= 1.0 / STRONG:
				says.append("weak at low rank")
			if top > 1 and hi >= STRONG:
				says.append("strong at high rank")
			elif top > 1 and hi > 0.0 and hi <= 1.0 / STRONG:
				says.append("weak at high rank")
			if lift >= STRONG:
				says.append("leans hard on stats")
			elif lift > 0.0 and lift <= 1.0 / STRONG:
				says.append("barely scales with stats")
			lines.append("| %s | %.2f | %.2f (%d) | %s | %s | %s | %s |" % [str(id).get_slice(":", 1), lo, hi, top, ("%.2f" % lift) if lift > 0.0 else "-", rank_shape, stat_shape, ", ".join(says) if not says.is_empty() else "middling"])
		lines.append("")
	lines.append_array(["## How the kinds curve", "", "| Kind | Rank curve | Stat curve |", "|---|---|---|"])
	for kind in shapes:
		var fmt := func(d: Dictionary) -> String: return ", ".join(d.keys().map(func(k): return "%s %d" % [k, d[k]]))
		lines.append("| %s | %s | %s |" % [String(kind).capitalize(), fmt.call(shapes[kind][&"rank"]), fmt.call(shapes[kind][&"stat"])])
	var f := FileAccess.open("res://" + path, FileAccess.WRITE)
	if f == null:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + path.get_base_dir()))
		f = FileAccess.open("res://" + path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("SCALE record: %s (%d skill ratings)" % [path, ids.size()])


# The shape of a curve from its first step (a to b) and its last (c to d): curved where the last gains less than CURVED of the first, growing past GROWS, else linear.
static func _shape(a: float, b: float, c: float, d: float) -> String:
	var first := b - a
	var last := d - c
	if a <= 0.0 or b <= 0.0 or absf(first) < 0.0001:
		return "flat" if absf(last) < 0.0001 else "-"
	var k := last / first
	return "curved" if k < CURVED else ("growing" if k > GROWS else "linear")


# The kinds s is rated in: a hostile skill that deals damage is damage; one that puts a cc-bearing status on a foe, cc; an ally skill that mends or restores, heal;
# one that puts effects on allies (and restores nothing), buff.
func _kinds(s: Skill) -> Array[StringName]:
	var out: Array[StringName] = []
	if s.hostile:
		if not s.tiers.is_empty():
			out.append(&"damage")
		if s.effects.any(func(e: Effect): return &"cc" in e.bears) or &"cc" in s.tags:
			out.append(&"cc")
	else:
		if s.heals() or not s.behaviours.is_empty():
			out.append(&"heal")
		if not s.effects.is_empty():
			out.append(&"buff")
	return out


# What s at rank r is worth in `kind`, before dividing by its AP (0: nothing measurable, the row is left out).
func _worth(kind: StringName, b: Battle, u: Unit, s: Skill, r: int) -> float:
	match kind:
		&"damage":
			var dmg := Battle.damage_range(u, s)
			return float(dmg.avg) if not dmg.is_empty() else 0.0
		&"heal":
			var got := AI._restores(b, u, s, u)
			var sum := 0.0
			for k in got:
				sum += float(got[k])
			return sum
		&"buff", &"cc":
			var turns := float(maxi(s.lasts(r, u), 1))
			var points := 0.0
			for e: Effect in s.effects:
				if kind == &"cc" and &"cc" not in e.bears and &"cc" not in s.tags:
					continue
				points += absf(e.amount) * (float(r) if e.per_rank else 1.0) * turns if kind == &"buff" else turns
			return points
	return 0.0


func _mean_of(stand: Dictionary, prefix: String) -> float:
	var n := 0
	var sum := 0.0
	for k: String in stand:
		if k.begins_with(prefix):
			sum += stand[k]
			n += 1
	return sum / n if n > 0 else 0.0
