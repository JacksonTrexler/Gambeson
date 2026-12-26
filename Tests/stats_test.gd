extends Test

# Statistics (Scripts/Stats.gd): a table that stays one size however many events, buckets by patch and week, and a battle's signals
# landing in the right counters, wins and losses by side.

var DIR := "user://stats_test_%d" % OS.get_process_id()  # (a folder per run: concurrent suites share user://)


func _clean() -> void:
	for fn in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, fn])
	Stats.now_unix = -1
	Stats.persist = false
	Stats.sink = Callable()
	Stats.root = DIR


func test_bounded() -> void:
	_clean()
	var t := {}
	var rng := RandomNumberGenerator.new()
	for i in 50000:
		Stats.add_use(t, "skill:s%d" % (i % 5), rng.randi_range(0, 300))
	ok(t.size() == 5, "50000 uses are 5 rows (%d)" % t.size())
	var hist := 0
	var hits := 0
	var uses := 0
	for k in t:
		ok(t[k].size() == Stats.row_size(), "a row never grows (%s: %d)" % [k, t[k].size()])
		uses += t[k][Stats.USES]
		hits += t[k][Stats.HITS]
		for i in range(Stats.FIELDS, t[k].size()):
			hist += t[k][i]
	ok(uses == 50000 and hist == hits, "every use counted once, every hit in one histogram bucket (%d, %d of %d)" % [uses, hist, hits])
	var many := {}
	for i in 5000:
		Stats.add_use(many, "skill:k%d" % i, 7)
		for j in i % 7:
			Stats.add_use(many, "skill:k%d" % i, 7)
	Stats.persist = true
	Stats.store(many, 3)
	var path := Stats.path_of(Stats.patch(), Stats.week_of(Stats._now()))
	var b := Stats.load_bucket(path)
	var kb := FileAccess.open(path, FileAccess.READ).get_length() / 1024.0
	ok(b.rows.size() == StatsTuning.current().max_rows and b.games == 3, "5000 rows keep only max_rows (%d, %d games)" % [b.rows.size(), b.games])
	ok(kb < StatsTuning.current().max_bucket_kb, "a full bucket is under its budget (%.0f KB)" % kb)
	var least := 99999
	for r in b.rows.values():
		least = mini(least, r[Stats.USES])
	ok(least >= 3, "the kept rows are the most used (least kept: %d uses)" % least)
	_clean()


func test_buckets() -> void:
	_clean()
	Stats.persist = true
	var tune := StatsTuning.current()
	var keep := tune.keep_weeks
	var total := tune.max_total_kb
	var day := 86400
	var mon := (4 + 2900 * 7) * day  # a Monday 00:00
	ok(Stats.week_of(mon) == Stats.week_of(mon + 6 * day + 86399) and Stats.week_of(mon + 7 * day) == Stats.week_of(mon) + 1, "a week runs Monday to Sunday")
	var t := {}
	Stats.add_use(t, "skill:strike", 5)
	Stats.now_unix = mon
	Stats.store(t, 1)
	Stats.now_unix = mon + 3 * day
	Stats.store(t, 1)
	ok(Stats.buckets().size() == 1 and Stats.load_bucket(Stats.path_of(Stats.patch(), Stats.week_of(mon))).rows["skill:strike"][Stats.USES] == 2, "one week, one bucket, summed")
	Stats.now_unix = mon + 7 * day
	Stats.store(t, 1)
	ok(Stats.buckets().size() == 2, "next week, a new bucket")
	ok(Stats.mine(1).rows["skill:strike"][Stats.USES] == 1 and Stats.mine(2).rows["skill:strike"][Stats.USES] == 3, "mine(weeks) reads this week, or the last few")
	Stats.now_unix = mon + (keep + 3) * 7 * day
	Stats.store(t, 1)
	var old := Stats.buckets().filter(func(e: Array): return e[1] == -1)
	ok(old.size() == 1 and Stats.buckets().size() == 2 and Stats.load_bucket("%s/%s" % [DIR, old[0][2]]).rows["skill:strike"][Stats.USES] == 3, "buckets past keep_weeks roll up into one 'old'")
	var other := Stats.path_of("9.9", Stats.week_of(Stats._now()))
	Stats.save_bucket(other, Stats.load_bucket(Stats.path_of(Stats.patch(), Stats.week_of(Stats._now()))))
	ok(Stats.mine(1).games == 1, "another patch's bucket is not this patch's meta")
	tune.max_total_kb = 0
	Stats.prune()
	ok(Stats.buckets().size() == 1, "past the total cap the oldest go, the newest stays")
	tune.max_total_kb = total
	tune.keep_weeks = keep
	_clean()


func test_battle() -> void:
	_clean()
	var seen := {}
	Stats.sink = func(t: Dictionary, games: int): seen.t = t; seen.games = games
	var s: Stats = b.get_node("Stats")
	var a := v(1)
	var foe := v(3)
	foe.hp = 3
	b.used.emit(a, strike, foe, 4)
	b.used.emit(a, strike, foe, 0)
	foe.hit(2, [&"physical"], a)
	foe.hit(99, [&"physical"], a)  # dies, last hurt by a: a's kill
	ok(not foe.is_inside_tree() or foe.hp <= 0, "the foe fell")
	b.escape(a)  # Lancin walks out: it won
	ok(seen.games == 1 and s.done, "the battle's end flushes once")
	var t: Dictionary = seen.t
	var sk: PackedInt32Array = t["skill:strike"]
	ok(sk[Stats.USES] == 2 and sk[Stats.HITS] == 1 and sk[Stats.DAMAGE] == 4 and sk[Stats.KILLS] == 1, "skill row: uses, hits, damage, kill (%s)" % [sk])
	var wins := 0
	var losses := 0
	for k in t:
		wins += t[k][Stats.WINS]
		losses += t[k][Stats.LOSSES]
		if k.begins_with("role:") or k.begins_with("unit:"):
			ok(t[k][Stats.FIELDED] > 0, "%s was fielded" % k)
	ok(wins > 0 and losses > 0, "both sides got a result (%d wins, %d losses)" % [wins, losses])
	ok(s.cost_us / maxi(s.events, 1) <= StatsTuning.current().event_budget_us * load_factor(), "an event costs under its budget (%d us each over %d)" % [s.cost_us / maxi(s.events, 1), s.events])
	_clean()


func test_credit() -> void:
	_clean()
	var seen := {}
	Stats.sink = func(t: Dictionary, games: int): seen.t = t
	var s: Stats = b.get_node("Stats")
	var killer := v(1)
	var helper := v(2)
	var foe := v(3)
	var stale := v(4)
	foe.hp = 40
	stale.hp = 40
	foe.hit(1, [&"physical"], helper)
	b.used.emit(killer, strike, helper, -6)  # killer heals helper: 6 healed
	foe.hit(1, [&"physical"], killer)
	foe.hit(999, [&"physical"], killer)  # helper hurt it this turn: an assist
	stale.hit(1, [&"physical"], helper)
	s._turn += StatsTuning.current().assist_window + 3  # helper's blow is now stale
	stale.hit(999, [&"physical"], killer)  # no assist
	b.escape(killer)
	var t: Dictionary = seen.t
	var assists := 0
	var healed := 0
	var lived := 0
	for k in t:
		if k.begins_with("unit:"):
			assists += t[k][Stats.ASSISTS]
			healed += t[k][Stats.HEALED]
			lived += t[k][Stats.SURVIVED]
	ok(assists == 1, "one assist: the recent damager, not the stale one or the killer (%d)" % assists)
	ok(healed == 6 and lived > 0, "healing done and survivors counted (%d healed, %d survived)" % [healed, lived])
	var rows := t.keys().filter(func(k: String): return k.begins_with("scenario:") or k.begins_with("difficulty:"))
	ok(rows.size() == 2 and t[rows[0]][Stats.FIELDED] == 1, "the battle fielded one scenario row and one difficulty row (%s)" % [rows])
	ok(Stats.row(t, "role:x").size() == Stats.row_size() and Stats.ROW > Stats.FIELDS + StatsTuning.current().hist_bounds.size(), "the new counters sit past the histogram")
	_clean()


func test_meta_view() -> void:
	var t := {}
	for i in 30:
		Stats.add_use(t, "skill:strike", 3)
	Stats.row(t, "role:fighter")[Stats.FIELDED] = 30
	Stats.row(t, "role:fighter")[Stats.WINS] = 21
	Stats.row(t, "role:fighter")[Stats.LOSSES] = 9
	var m := Stats.meta({games = 30, rows = t}, 20)
	ok(m.size() == 1 and absf(m["role:fighter"].rate - 0.7) < 0.001, "win rate is wins over decided games, and rows under min_games are left out")
	var text := StatsView.lines({games = 30, rows = t})
	ok("Fighter 70%" in text and "Strike 30" in text, "the view lists the top numbers, by name (%s)" % text)
	ok(StatsView.named("skill", "no_such_skill") == "no_such_skill" and StatsView.named("skill", "strike") == "Strike", "a skill shows its name; an id with no file stays as it is")
	ok(StatsView.lines({games = 0, rows = {}}).ends_with("nothing yet"), "an empty store says so")


# Util/stats_report.py turns a bucket into one static report.html with Chart.js (the nightly report, Util/NIGHTLY.md).
func test_report_html() -> void:
	var out := ProjectSettings.globalize_path("user://stats_report_test")
	var o := []
	var code := OS.execute("python3", ["-I", ProjectSettings.globalize_path("res://Util/stats_report.py"), "--out", out, "--meta", ProjectSettings.globalize_path("res://Tests/fixtures/stats_fixture.json"), "--stats-dir", out + "/none"], o)
	ok(code == 0, "stats_report.py ran: %s" % str(o))
	var f := FileAccess.open(out + "/report.html", FileAccess.READ)
	var text := f.get_as_text() if f else ""
	ok("chart.umd.min.js" in text and "wr_skill" in text and "fighter" in text and "Survivability" in text, "report.html has Chart.js and the fixture's rows")
