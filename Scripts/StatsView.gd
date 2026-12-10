class_name StatsView
extends VBoxContainer

# Settings: the top numbers of Stats, one list a kind. A button shows or hides it; a dropdown picks whose games: this week's, every
# week's, or the shipped sim meta (Tuning/meta.json). Minimal on purpose.

const SOURCES := ["My games this week", "All my games", "Sim meta (shipped)"]

var pick: OptionButton
var body: Label


func _ready() -> void:
	var toggle := Button.new()
	toggle.text = "Stats"
	toggle.focus_mode = FOCUS_NONE
	add_child(toggle)
	var panel := VBoxContainer.new()
	panel.visible = false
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
	toggle.pressed.connect(func():
		panel.visible = not panel.visible
		if panel.visible:
			show_top())


func source(i: int) -> Dictionary:
	match i:
		0: return Stats.mine(1)
		1: return Stats.mine(0)
	return Stats.shipped()


func show_top() -> void:
	body.text = lines(source(pick.selected))


# The text of the lists for a bucket: most used skills, and win rates for skills, classes and items (past min_games).
static func lines(b: Dictionary) -> String:
	var tune := StatsTuning.current()
	var out: Array[String] = ["%d games" % b.games]
	if b.rows.is_empty():
		return out[0] + ": nothing yet"
	out.append("Most used skills: " + ", ".join(Stats.top(b, "skill", Stats.USES, tune.top_n).map(func(r: Array): return "%s %d" % [r[0], r[1]])))
	out.append("Hardest hitting skills: " + ", ".join(Stats.top(b, "skill", Stats.DAMAGE, tune.top_n).map(func(r: Array): return "%s %d" % [r[0], r[1]])))
	for kind in ["role", "skill", "item"]:
		var top := Stats.top(b, kind, "rate", tune.top_n, tune.min_games)
		if not top.is_empty():
			out.append("Best %s win rates: %s" % [kind, ", ".join(top.map(func(r: Array): return "%s %.0f%%" % [r[0], 100.0 * r[1]]))])
	return "\n".join(out)
