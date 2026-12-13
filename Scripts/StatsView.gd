class_name StatsView
extends VBoxContainer

# Settings: the top numbers of Stats, one list a kind. A dropdown picks whose games: this week's, every
# week's, or the shipped sim meta (Tuning/meta.json). Minimal on purpose.

const SOURCES := ["My games this week", "All my games", "Sim meta (shipped)"]

var pick: OptionButton
var body: Label


func _ready() -> void:
	var panel := VBoxContainer.new()
	add_child(panel)
	pick = OptionButton.new()
	pick.focus_mode = FOCUS_NONE
	for s in SOURCES:
		pick.add_item(s)
	pick.item_selected.connect(func(_i: int): show_top())
	panel.add_child(pick)
	body = Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(body)
	var open := Button.new()  # the nightly report (Util/NIGHTLY.md), a static page the browser shows
	open.text = "Open report"
	open.focus_mode = FOCUS_NONE
	open.pressed.connect(func(): open_report())
	panel.add_child(open)
	show_top()  # the tab is the Stats page: its numbers are there to read, not behind a second "Stats" button (w53)


func source(i: int) -> Dictionary:
	match i:
		0: return Stats.mine(1)
		1: return Stats.mine(0)
	return Stats.shipped()


# The newest reports/nightly/<date>/report.html (dated folders sort by name), or "" if none; the browser opens it.
static func latest_report() -> String:
	var root := ProjectSettings.globalize_path("res://reports/nightly")
	var days := Array(DirAccess.get_directories_at(root))
	days.sort()
	days.reverse()
	for d in days:
		var f := "%s/%s/report.html" % [root, d]
		if FileAccess.file_exists(f):
			return f
	return ""


func open_report() -> void:
	var f := latest_report()
	body.text = "No report yet: run Util/nightly.sh" if f == "" else "Opened " + f
	if f != "":
		OS.shell_open(f)


func show_top() -> void:
	body.text = lines(source(pick.selected))


# What a stat key (a skill, class or item id) is called on screen: its resource's name (a skill's shown name, ?? included), else the id as it is.
static func named(kind: String, id: String) -> String:
	match kind:
		"skill":
			var sk := Skill.by_id(id)
			return sk.title() if sk else id
		"role", "item":
			var path := "res://%s/%s.tres" % ["Roles" if kind == "role" else "Items", id]
			var r: Resource = load(path) if ResourceLoader.exists(path) else null
			return String(r.get("name")) if r and r.get("name") else id
	return id


# The text of the lists for a bucket: most used skills, kill, assist, healing and survival by class, win rates by scenario and difficulty, and win rates for skills, classes and items (past min_games).
static func lines(b: Dictionary) -> String:
	var tune := StatsTuning.current()
	var out: Array[String] = ["%d games" % b.games]
	if b.rows.is_empty():
		return out[0] + ": nothing yet"
	out.append("Most used skills: " + ", ".join(Stats.top(b, "skill", Stats.USES, tune.top_n).map(func(r: Array): return "%s %d" % [named("skill", r[0]), r[1]])))
	out.append("Hardest hitting skills: " + ", ".join(Stats.top(b, "skill", Stats.DAMAGE, tune.top_n).map(func(r: Array): return "%s %d" % [named("skill", r[0]), r[1]])))
	for line in [["Most kills", Stats.KILLS], ["Most assists", Stats.ASSISTS], ["Most healing", Stats.HEALED], ["Most damage taken", Stats.TAKEN], ["Most damage mitigated", Stats.MITIGATED]]:
		var rows := Stats.top(b, "role", line[1], tune.top_n)
		var shown := rows.filter(func(r: Array): return r[1] > 0).map(func(r: Array): return "%s %d" % [named("role", r[0]), r[1]])
		out.append("%s (by class): %s" % [line[0], ", ".join(shown) if not shown.is_empty() else "none yet"])
	var lived := Stats.top(b, "role", Stats.SURVIVED, tune.top_n)
	out.append("Survival (by class): " + ", ".join(lived.filter(func(r: Array): return r[2][Stats.FIELDED] > 0).map(func(r: Array): return "%s %.0f%% over %.1f turns" % [named("role", r[0]), 100.0 * r[2][Stats.SURVIVED] / r[2][Stats.FIELDED], float(r[2][Stats.TURNS]) / r[2][Stats.FIELDED]])))
	for kind in ["scenario", "difficulty"]:
		var wr := Stats.top(b, kind, "rate", tune.top_n)
		if not wr.is_empty():
			out.append("%s win rates: %s" % [kind.capitalize(), ", ".join(wr.map(func(r: Array): return "%s %.0f%% of %d" % [r[0], 100.0 * r[1], r[3]]))])
	for kind in ["role", "skill", "item"]:
		var top := Stats.top(b, kind, "rate", tune.top_n, tune.min_games)
		if not top.is_empty():
			out.append("Best %s win rates: %s" % [kind, ", ".join(top.map(func(r: Array): return "%s %.0f%%" % [named(kind, r[0]), 100.0 * r[1]]))])
	return "\n".join(out)
