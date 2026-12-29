extends SceneTree

# UI check: screenshots of key screens at the sizes the game must hold up at, a text dump of what's on screen with each
# piece's region and rect, and cheap layout checks, so an agent can see and describe a UI problem without asking the user.
# Skill: .claude/skills/ui-check/SKILL.md. Regions: docs/ui/regions.md. Needs a display (no --headless: a headless run draws
# nothing); Util/ui_check.sh starts a virtual one on Linux. Run:
#   Util/ui_check.sh [sizes=quick|all|wide,portrait,...] [states=quick|all|entry,turn,...] [out=DIR] [strict] [focus]
# Writes to .ui-check/<stamp>/ (git- and Godot-ignored): <state>-<size>.png, <state>-<size>.layout.txt, sheet-<state>.png
# (every size of one state side by side), findings.txt and report.md. Prints "UI-CHECK ..." lines, the last naming report.md.
# strict: exit 1 on any error finding (for a nightly or a pre-merge gate).
# focus: each shot is taken with the screen's first control focused, as a pad or the keys land on it (the focus style on every screen).
# It never touches the player's save, settings or key binds (its own files, as Tests/run.gd).

# The sizes the layout must hold up at (the user, 2026-12-21, docs/agents/answers-2026-12-21.md). ppp is device pixels per
# point (1 on a plain desktop, 2 on a Retina Mac, 3 on a phone), used only to judge tap targets and text in real sizes.
const SIZES := {
	ultrawide = {px = Vector2i(3440, 1440), ppp = 1.0, touch = false},
	wide = {px = Vector2i(1920, 1080), ppp = 1.0, touch = false},
	mac = {px = Vector2i(1512, 982), ppp = 1.0, touch = false},
	mac_big = {px = Vector2i(2560, 1600), ppp = 2.0, touch = false},
	four_three = {px = Vector2i(1024, 768), ppp = 1.0, touch = false},
	square = {px = Vector2i(1080, 1080), ppp = 1.0, touch = false},
	landscape = {px = Vector2i(2532, 1170), ppp = 3.0, touch = true},
	portrait = {px = Vector2i(1170, 2532), ppp = 3.0, touch = true},
}
const POPUPS := ["picker", "picker_tags", "skillforge_picker"]  # states whose popup is opened afresh at each size
const QUICK_SIZES := ["wide", "portrait", "four_three"]
const STATES := ["entry", "settings", "party", "skill_builder", "icon_builder", "picker", "picker_tags", "unit_builder", "scenario_builder", "ui_builder", "forge_shell", "skillforge", "skillforge_status", "skillforge_icon", "skillforge_picker", "worldforge", "worldforge_pixels", "worldforge_piece", "worldforge_map", "soulforge", "soulforge_persona", "soulforge_look", "soulforge_stage", "soulforge_dress", "soulforge_roster", "allforge", "allforge_look", "allforge_icon", "allforge_icon_pick", "journeyforge", "journeyforge_scenario", "home", "tavern", "tavern_presets", "tavern_hair", "bioforge", "bioforge_paint", "bioforge_painted", "folk_sampler", "crucible", "prep", "prep_hidden", "turn", "turn_hidden", "adjust", "docked", "aim_tile", "aim_area", "log", "spellbook", "sheet", "sheet_tonic", "help", "sounds", "soulforge_starter"]  # sounds: the Sound Lab (last: it leaves the battle)
const QUICK_STATES := ["entry", "turn"]
const ARENA := "res://Arenas/duel.tres"  # a small battle: the HUD, not the load, is what's looked at
const PLAY := "res://Scenes/arena.tscn"  # the map Play.go lays

# Thresholds (guesses to tune: say so in the report when one is wrong for a screen).
const SLACK := 1.0  # design px a rect may stick out before it counts
const TAP_MIN_PT := 44.0  # Apple's minimum touch target (Android's is 48 dp); touch sizes only
const TEXT_MIN_PT := 8.0  # smallest text that reads on that device
const PROSE_WORDS := 8  # a label this long outside Help, the log or a tooltip reads as a sentence (the slop rule, 2026-12-21)
const MANY := 3  # more findings than this of one kind in one region at one size are summed into one line
const SETTLE_FRAMES := 12  # frames after a resize or a state change before the capture
const TURN_WAIT := 20.0  # s to wait for the player's turn (the allies' opening resolves first: queue w77-shot-driver)

# Node path fragment -> region name (docs/ui/regions.md). First match wins, so the specific comes before the general.
const REGIONS := [
	["Root/Left/Column/CardScroll", "card"], ["Root/Left/Column/Hotbar", "hotbar"], ["Root/Left/Column/Traits", "traits"],
	["Root/Left/Column/Orders", "orders"], ["Root/Left/Column/Dock", "dock"], ["Root/Left", "left-bar"],
	["Root/TurnPanel", "turn-panel"], ["Root/SystemBar", "system-bar"], ["Root/BottomBar", "bottom-bar"], ["Root/PartyPanel", "party-panel"],
	["Root/Band", "band"], ["Root/Banner", "banner"], ["Root/Initiative", "initiative"], ["Root/Objective", "objective"],
	["Root/TilePane", "tile-pane"], ["Root/Tip", "tip"], ["Root/Over", "end-screen"],
	["Root/Spellbook", "window:spellbook"], ["Root/Skills", "window:skills"], ["Root/Settings", "window:settings"],
	["Root/Help", "window:help"], ["Root/LogPanel", "window:log"],
]
const SCRIPT_REGIONS := {"CharacterSheet": "window:sheet", "PartyPanel": "party-panel", "SoundLab": "sound-lab"}  # panels the HUD makes in code, by class_name
const OVER_ON_PURPOSE := ["tip", "band", "banner", "initiative", "end-screen"]  # panels meant to sit over the HUD for a moment
const PROSE_OK := ["window:help", "window:log", "window:spellbook", "window:skills", "tip"]  # where descriptions are the content

var _out := ""
var _sizes: Array = []
var _states: Array = []
var _strict := false
var _focus := false
var _findings: Array[Dictionary] = []  # {sev, kind, size, state, region, path, what}
var _shots := {}  # state -> [[size, Image]]
var _hud: Node = null
var _aimed: Array[Skill] = []  # the leader's hotbar before an aim state set a slot
var _aim_at: Vector2i = HUD.NOWHERE  # the tile the mouse rests on in an aim state
var _stash: Array[Item] = []  # Game.stash before the sheet_tonic state added to it


func _initialize() -> void:
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")
	_out = ProjectSettings.globalize_path("res://.ui-check/" + stamp)
	_sizes = QUICK_SIZES
	_states = QUICK_STATES
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("sizes="):
			_sizes = _pick(a.substr(6), QUICK_SIZES, SIZES.keys())
		elif a.begins_with("states="):
			_states = _pick(a.substr(7), QUICK_STATES, STATES)
		elif a.begins_with("out="):
			_out = a.substr(4)
		elif a == "strict":
			_strict = true
		elif a == "focus":
			_focus = true
	_states = STATES.filter(func(s: String) -> bool: return s in _states)  # always in play order: one battle serves the rest
	var pid := OS.get_process_id()
	Prefs.SAVE = "user://settings_uicheck_%d.cfg" % pid
	Save.PATH = "user://save_uicheck_%d.json" % pid
	KeyBinds.SAVE = "user://keybinds_uicheck_%d.cfg" % pid
	Drafts.root = "user://forge_uicheck_%d" % pid  # (the icon editor's strokes, the builders' autosaves)
	Stats.persist = false
	DirAccess.make_dir_recursive_absolute(_out)
	FileAccess.open(ProjectSettings.globalize_path("res://.ui-check/.gdignore"), FileAccess.WRITE)  # Godot skips the folder
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	_run.call_deferred()


func _pick(arg: String, quick: Array, every: Array) -> Array:
	if arg == "quick":
		return quick
	if arg == "all":
		return every
	return Array(arg.split(",")).filter(func(s: String) -> bool:
		if s not in every:
			print("UI-CHECK unknown name %s (known: %s)" % [s, ", ".join(every)])
		return s in every)


func _run() -> void:
	for state: String in _states:
		if not await _enter(state):
			_findings.append({sev = "ERROR", kind = "state", size = "-", state = state, region = "-", path = "-", what = "couldn't reach this screen; later states may be wrong"})
			continue
		_shots[state] = []
		for size: String in _sizes:
			await _resize(size)
			if state in POPUPS:  # a popup sizes itself when it opens: open it again at this size, as a device that size would
				await _leave(state)
				await _enter(state)
			if _aim_at != HUD.NOWHERE:
				await _point()  # (the view moved with the size)
			if _focus:
				_grab_focus()
				await _frames(2)
			_capture(state, size)
		await _leave(state)
		_aim_at = HUD.NOWHERE
	_write_sheets()
	_write_report()
	var errors := _findings.filter(func(f: Dictionary) -> bool: return f.sev == "ERROR").size()
	print("UI-CHECK %d errors, %d warnings, %d notes in %d captures -> %s/report.md" % [errors,
			_findings.filter(func(f: Dictionary) -> bool: return f.sev == "WARN").size(),
			_findings.filter(func(f: Dictionary) -> bool: return f.sev == "NOTE").size(), _states.size() * _sizes.size(), _out])
	Drafts.wipe()
	quit(1 if _strict and errors > 0 else 0)


# --- States: each reaches one screen from the one before (entry, then a battle that serves the rest).

func _enter(state: String) -> bool:
	match state:
		"entry":
			change_scene_to_file("res://Scenes/entry.tscn")
			await _frames(5)
			return current_scene != null
		"settings":
			if current_scene == null or current_scene.scene_file_path != "res://Scenes/entry.tscn":
				await _enter("entry")
			current_scene.get_node("%Options").pressed.emit()
			await _frames(2)
			return true
		"party":  # the Party screen over the entry screen, a roster of three so each member's Outfit and "Soulforge ??" buttons show
			Game.roster.assign([{faction = "res://Factions/lancin.tres", role = "res://Roles/fighter.tres", name = "Brann", level = 1},
					{faction = "res://Factions/lancin.tres", role = "res://Roles/cleric.tres", name = "Dag", level = 2},
					{faction = "res://Factions/lancin.tres", role = "res://Roles/fighter.tres", name = "Ede", level = 1}])
			if current_scene == null or current_scene.scene_file_path != "res://Scenes/entry.tscn":
				await _enter("entry")
			current_scene.open_party()
			await _frames(4)
			return current_scene.has_node(^"PartyPanel")
		"skill_builder", "unit_builder", "scenario_builder", "ui_builder":
			change_scene_to_file("res://Scenes/Builders/%s.tscn" % state)
			await _frames(8)
			return current_scene != null
		"icon_builder":  # the pixel editor on a skill's icon, a few strokes in (its Picker closed, its draft kept out of the player's)
			change_scene_to_file("res://Scenes/Builders/icon_builder.tscn")
			await _frames(8)
			if current_scene == null:
				return false
			for p in root.get_children():
				if p is Picker:
					p.close()
			var icons: IconBuilder = current_scene
			icons.open(&"skill", "mindpalace")  # (a white placeholder: 32x32, the states tint it)
			icons.canvas.set_color(Color("#c9915a"))
			icons.canvas.paint_stroke(&"line", [Vector2i(3, 3), Vector2i(26, 12)])
			icons.canvas.paint_stroke(&"pencil", [Vector2i(5, 24), Vector2i(12, 24), Vector2i(12, 28)])
			icons.canvas.undo()
			await _frames(8)
			return true
		"tavern", "tavern_presets", "tavern_hair":
			change_scene_to_file("res://Scenes/tavern.tscn")
			await _frames(10)
			if current_scene == null:
				return false
			if state == "tavern_presets":
				current_scene.show_slot("presets")
			elif state == "tavern_hair":
				current_scene.show_slot("hair")
			await _frames(10)
			return true
		"bioforge", "bioforge_paint", "bioforge_painted":
			change_scene_to_file("res://Scenes/bioforge.tscn")
			await _frames(10)
			if current_scene == null:
				return false
			current_scene.get_node("Tabs").current_tab = 0 if state == "bioforge" else 1
			if state == "bioforge_painted":
				current_scene.paint_tone = 1
				for y in range(5, 12):
					for x in range(2, 12):
						current_scene.paint(Vector2i(x, y))
				await _frames(4)
				current_scene.get_node("Tabs").current_tab = 1
			await _frames(10)
			return true
		"folk_sampler":
			change_scene_to_file("res://Scenes/folk_sampler.tscn")
			await _frames(10)
			return current_scene != null
		"home":  # the wagon, the walker beside the anvil
			change_scene_to_file("res://Scenes/home.tscn")
			await _frames(6)
			if current_scene.has_method("features"):
				current_scene.place(Vector2i(3, -2))  # (beside the anvil, Home.CRUCIBLE)
			await _frames(30)  # (the camera glides to him)
			return current_scene != null
		"forge_shell":  # the test forge (Tests/forge_shell.tscn): the skill tab up, its cost gone bad (a mark, a count)
			change_scene_to_file("res://Tests/forge_shell.tscn")
			await _frames(8)
			if current_scene == null:
				return false
			current_scene.select(1)
			await _frames(4)
			current_scene.current.item.ap = 0.0
			current_scene.current.item.cost = 0
			current_scene.current._redraw()
			await _frames(4)
			return true
		"skillforge", "skillforge_status", "skillforge_icon", "skillforge_picker":  # Skillforge, a skill named Ember Ring with fire, a strong intensity, a ring zone: its tab, then the Status tab on a status, the Icon tab on the skill's icon, the tag Picker open over it (w-picker-ui-check: its finger-sized rows)
			Drafts.root = "user://forge_uicheck"
			Drafts.wipe()
			change_scene_to_file("res://Scenes/Forges/skillforge.tscn")
			await _frames(8)
			if current_scene == null:
				return false
			var sb: SkillBuilder = current_scene.current
			sb.name_box.text = "Ember Ring"
			sb.name_box.text_changed.emit("Ember Ring")
			sb.compose.toggle_damage(&"fire")
			sb.compose.set_intensity(&"strong")
			var zone := sb.compose.add_behaviour("res://Behaviours/zone.gd")
			sb.compose.set_pattern_kind(zone, &"ring")
			await _frames(8)
			if state == "skillforge_status":
				current_scene.select(1)
				await _frames(4)
				var fx: EffectBuilder = current_scene.current
				fx.name_box.text = "Scorched"
				fx.name_box.text_changed.emit("Scorched")
				fx.set_stat("poison")
				fx.item.amount = 0.05
				fx._changed(&"amount")
			elif state == "skillforge_icon":
				current_scene.jump(sb, &"icon", &"icon")
			elif state == "skillforge_picker":
				sb.form.fields[&"tags"].open_picker()
				await _frames(30)  # the rows dress a few a frame
			await _frames(6)
			return true
		"worldforge", "worldforge_pixels", "worldforge_piece":  # Worldforge: the Tile tab with a stroke and a name, or the Set piece tab with a Temple painted (drafts kept in a folder of their own)
			Drafts.root = "user://forge_uicheck"
			change_scene_to_file("res://Scenes/Forges/worldforge.tscn")
			await _frames(8)
			if current_scene == null:
				return false
			if state == "worldforge" or state == "worldforge_pixels":
				var tile: TerrainBuilder = current_scene.current
				tile.name_box.text = "Slate"
				tile.name_box.text_changed.emit("Slate")
				tile.say_words("green wet glowy pebbly")  # (a look of parts: the cards, the ramp chips and the views)
				if state == "worldforge_pixels":  # (the Draws chips: the canvas aimed at a drawn part, a stroke said as a px line)
					tile.say_words("part foam")
					await _frames(4)
					tile.set_target("foam")
					tile.canvas.paint_stroke(&"line", [Vector2i(3, 3), Vector2i(26, 12)])
					await _frames(8)
					tile.form_scroll.ensure_control_visible(tile.canvas)  # (the Look card: the Draws chips over the canvas)
					await _frames(4)
					return true
				tile.canvas.set_color(Color("#c9915a"))
				tile.canvas.paint_stroke(&"line", [Vector2i(3, 3), Vector2i(26, 12)])
				tile.canvas.paint_stroke(&"pencil", [Vector2i(5, 24), Vector2i(12, 24), Vector2i(12, 28)])
			else:
				current_scene.select(1)
				await _frames(4)
				var piece: SetPieceBuilder = current_scene.current
				piece.name_box.text = "Temple"
				piece.name_box.text_changed.emit("Temple")
				piece.item.tags.assign([&"temple"])
				piece._changed(&"tags")
				piece._resize(Vector2i(12, 9))
				piece.brush = load("res://Terrain/stone.tres")
				for row in [1, 7]:
					piece._press(Vector2i(1, row))
					for x in range(2, 11):
						piece._put(Vector2i(x, row))
					piece._release()
				piece.brush = load("res://Terrain/shrine.tres")
				piece._press(Vector2i(6, 4))
				piece._release()
				piece.say_words("paint stone 9,4-10,5")  # (the Words box: a stroke said)
				await _frames(4)
				piece.form_scroll.ensure_control_visible(piece.painter)  # (the painter, blended ground with a faint grid)
			await _frames(8)
			return true
		"worldforge_map":  # Worldforge's Map tab (the scene ./gscenario opens), a duel started from, a moat and a hill painted, a side moved, a flood
			Drafts.root = "user://forge_uicheck"
			change_scene_to_file("res://Scenes/Forges/worldforge_map.tscn")
			await _frames(8)
			if current_scene == null:
				return false
			var map: ScenarioBuilder = current_scene.current
			for i in map.start.item_count:
				if map.start.get_item_text(i) == "Duel":
					map._start_from(i)
			await _frames(4)
			map.item.flood_level = 2
			map._changed(&"flood_level")
			map.brush = load("res://Terrain/stone.tres")
			for y in [8, 15]:
				map._press(Vector2i(6, y))
				for x in range(7, 26):
					map._put(Vector2i(x, y))
				map._release()
			map._use_tool(&"height")
			map.level = 6
			for y in range(10, 14):
				map._press(Vector2i(14, y))
				for x in range(15, 19):
					map._put(Vector2i(x, y))
				map._release()
			map._use_tool(&"anchor")
			map.side = 1
			map._press(Vector2i(26, 11))  # (an anchor is dragged: press, drag, release)
			map._put(Vector2i(27, 12))
			map._release()
			map._use_tool(&"stamp")  # (a set piece stamped: WorldOps' stamp verb)
			map.stamp = WorldOps.piece_of("shrine")
			map._press(Vector2i(3, 17))
			map._use_tool(&"ground")
			map.stroke.shape = &"outline"  # (a gesture left under way: its ghost over the ground, before release)
			map.stroke.size = 2
			map._press(Vector2i(20, 2))
			map._put(Vector2i(29, 6))
			await _frames(8)
			map.form_scroll.ensure_control_visible(map.painter)
			await _frames(4)
			return true
		"soulforge_roster":  # roster mode (Home's Tavern door): party member Dag, a cleric, dressed by words on the Look tab
			Game.roster.assign([{faction = "res://Factions/lancin.tres", role = "res://Roles/fighter.tres", name = "Brann", level = 1},
					{faction = "res://Factions/lancin.tres", role = "res://Roles/cleric.tres", name = "Dag", level = 2}])
			UnitBuilder.open_roster(null, 1, "res://Scenes/home.tscn")
			change_scene_to_file(UnitBuilder.SOULFORGE)
			await _frames(8)
			if current_scene == null:
				return false
			current_scene.select(2)
			await _frames(6)
			var dag: LookBuilder = current_scene.current
			for line in ["figure folk", "garb robe cleric-white", "hair curly ember", "wear boots boots-tall-ai"]:
				var pw := Ops.parse(line)
				dag.say_verb(pw[0], pw[1])
			await _frames(12)
			return true
		"soulforge", "soulforge_persona", "soulforge_look", "soulforge_stage", "soulforge_dress":  # Soulforge, a unit begun from Wolf with a persona and a bad mark, the tab asked for up
			change_scene_to_file("res://Scenes/Forges/soulforge.tscn")
			await _frames(8)
			if current_scene == null:
				return false
			var unit: UnitBuilder = current_scene.current
			var from := "Prefab Duelist" if state in ["soulforge_look", "soulforge_stage", "soulforge_dress"] else "Wolf"  # (the Look tab: a figure with sibling styles to pick)
			for i in unit.start.item_count:
				if unit.start.get_item_text(i) == from:
					unit._start_from(i)
			unit.name_box.text_changed.emit("%s Twin" % from)
			current_scene.select(1)
			await _frames(4)
			current_scene.current.form.fields[&"behaviour"].write(&"timid")
			current_scene.current.form.fields[&"appearance"].write("")
			current_scene.select(2 if state in ["soulforge_look", "soulforge_stage", "soulforge_dress"] else 1 if state == "soulforge_persona" else 0)
			await _frames(6)
			if state == "soulforge_stage":  # a folk dwarf (the Tavern's dwarf warrior), the stage walking
				var look: UnitBuilder = current_scene.current
				for pick in [["Species", "Dwarf"], ["Figure", "Folk"]]:
					look.form.find_child(pick[0], true, false).find_child(pick[1], true, false).pressed.emit()
					current_scene.select(0)
					await _frames(3)
					current_scene.select(2)
					await _frames(4)
					look = current_scene.current
				(look as LookBuilder).say_verb(&"figure", ["folk", "dwarf-warrior"])  # (the Presets chip's words)
				await _frames(12)
				for c in look.preview.get_children():
					if c is UnitStage and not c.is_queued_for_deletion():
						c.pick(StringName(OS.get_environment("STAGE_ANIM")) if OS.has_environment("STAGE_ANIM") else &"walk")  # (STAGE_ANIM=attacking: the other shots)
				await _frames(10)
			if state == "soulforge_dress":  # a dressed folk dwarf cleric (words, as the dresser says them), the dresser on its robe, the stage walking
				var look: LookBuilder = current_scene.current
				for line in ["class cleric", "species dwarf", "figure folk", "style class", "garb robe cleric-white", "garb robe cleric-white sleeves long",
						"garb hat mitre-white-gold", "hair curly ember", "wear boots boots-tall-ai"]:
					var pw := Ops.parse(line)
					look.say_verb(pw[0], pw[1])
				await _frames(6)
				look = current_scene.current
				look.set_meta(&"dress_slot", "robe")
				look._make_form()
				await _frames(8)
				for c in look.preview.get_children():
					if c is UnitStage and not c.is_queued_for_deletion():
						c.pick(&"walk")
				await _frames(10)
				look = current_scene.current
				var dr: Control = look.form.find_child("Dresser", true, false)
				if dr:  # (its card's heading at the top)
					look.form_scroll.scroll_vertical += int(dr.get_parent().get_parent().global_position.y - look.form_scroll.global_position.y)
				await _frames(3)
			return true
		"soulforge_starter":  # Entry's New game: Soulforge on the Starter tab, a dwarf cleric of Nemes at level 4 in folk figure
			change_scene_to_file("res://Scenes/entry.tscn")
			await _frames(5)
			Starter.open(self)
			await _frames(8)
			var sb: StarterBuilder = current_scene.current
			for line in ["side nemes", "class cleric", "name Brin Ash", "level 4", "species dwarf", "figure folk", "style class", "temper brave"]:
				var pw := Ops.parse(line)
				sb.say_verb(pw[0], pw[1])
			await _frames(10)
			return true
		"allforge", "allforge_look", "allforge_icon":  # Allforge, an armor item named Bronze Mail (rare, an effect, an emblem) with a torso in bronze metal: its tab, the Appearance tab, the Icon tab
			Drafts.root = "user://forge_uicheck"
			Drafts.wipe()
			change_scene_to_file("res://Scenes/Forges/allforge.tscn")
			await _frames(8)
			if current_scene == null:
				return false
			var ib: ItemBuilder = current_scene.current
			ib.name_box.text = "Bronze Mail"
			ib.name_box.text_changed.emit("Bronze Mail")
			ib.set_rarity("rare")
			ib.add_effect(ItemBuilder._blank_effect())
			ib.set_emblem(&"rho_up")
			current_scene.select(1)
			await _frames(4)
			var ab: AppearanceBuilder = current_scene.current
			ab.set_part(&"torso", load("res://Assets/parts-sample/duelist-torso-medium-ai.tres"))
			ab.set_ramp("metal", "bronze")
			await _frames(6)
			if state == "allforge":
				current_scene.select(0)
			elif state == "allforge_icon":
				current_scene.jump(ab, &"icon", &"icon")
			await _frames(6)
			return true
		"allforge_icon_pick":  # Allforge with nothing named, on the Icon tab: the owner picker (kind chips, Pick), and a skill picked as the owner
			Drafts.root = "user://forge_uicheck"
			Drafts.wipe()
			change_scene_to_file("res://Scenes/Forges/allforge.tscn")
			await _frames(8)
			if current_scene == null:
				return false
			current_scene.select(current_scene.icon_tab())
			await _frames(6)
			return true
		"journeyforge", "journeyforge_scenario":  # Journeyforge, a journey named Two Roads (the Museum, then the duel arena, carrying pond): its tab, and the Scenario tab on a copy of the Museum
			Drafts.root = "user://forge_uicheck"
			Drafts.wipe()
			change_scene_to_file("res://Scenes/Forges/journeyforge.tscn")
			await _frames(8)
			if current_scene == null:
				return false
			var jb: JourneyBuilder = current_scene.current
			jb.name_box.text = "Two Roads"
			jb.name_box.text_changed.emit("Two Roads")
			jb.add_step(load("res://Scenarios/museum.tres"))
			jb.add_step(load("res://Arenas/duel.tres"))
			(jb.item as Journey).carry.append(&"pond")
			jb.form.note(&"carry")
			jb._make_form()  # (the tag row shows the carried tag)
			if state == "journeyforge_scenario":
				current_scene.select(1)
				await _frames(4)
				var st: ScenarioTab = current_scene.current
				for i in st.start.item_count:
					if st.start.get_item_text(i) == "Museum":
						st._start_from(i)
				st.name_box.text = "Night Museum"
				st.name_box.text_changed.emit("Night Museum")
			await _frames(6)
			return true
		"crucible":  # the hub of forges, with a draft or two to resume (kept in a folder of its own)
			Drafts.root = "user://forge_uicheck"
			var sketch := Skill.new()
			sketch.name = "Ember Hex"
			Drafts.save("skill", sketch, ForgeLog.new())
			change_scene_to_file("res://Scenes/Forges/crucible.tscn")
			await _frames(8)
			return current_scene != null
		"picker", "picker_tags":  # the skill builder with a Picker open (its effects list; its tag list with a word typed)
			change_scene_to_file("res://Scenes/Builders/skill_builder.tscn")
			await _frames(8)
			if current_scene == null:
				return false
			var field: Fields.Field = current_scene.form.fields[&"effects" if state == "picker" else &"tags"]
			var pick: Picker = field.open_picker()
			if state == "picker_tags":
				pick.filter.text = "ph"
				pick.filter.text_changed.emit("ph")
			await _frames(30)  # the rows dress a few a frame
			return true
		"prep":
			return await _battle()
		"prep_hidden", "turn_hidden":  # hide_ui(0): nothing of the UI left on screen (the hide_ui key, held for the shot)
			if _hud == null:
				var ok := await _enter("turn") if state == "turn_hidden" else await _battle()
				if not ok:
					return false
			_hud.hide_ui(0.0)
			await _frames(4)
			return true
		"turn":
			if _hud != null:
				_hud.show_ui()
			if _hud == null:
				var ok := await _battle()
				if not ok:
					return false
			_hud.begin_battle()
			var t0 := Time.get_ticks_msec()
			var calm := 0  # frames in a row with nothing in the way: the roll can open a frame after the turn reads as the player's
			while calm < 30 and (Time.get_ticks_msec() - t0) / 1000.0 < TURN_WAIT:
				await process_frame
				calm = calm + 1 if _settled() else 0
			return _hud.my_turn()
		"adjust":  # Adjust UI on: the gold frames, the lock lit, the bar's grip
			if _hud == null:
				var ok := await _enter("turn")
				if not ok:
					return false
			_hud.show_ui()
			_hud.layout.set_adjust(true)
			await _frames(2)
			return true
		"docked":  # the turn panel dropped on the dock and opened as a window from its icon
			if _hud == null:
				var ok := await _enter("turn")
				if not ok:
					return false
			_hud.layout.dock("turn")
			_hud.layout.toggle_window("turn")
			await _frames(2)
			return true
		"aim_tile", "aim_area":  # the leader's skill armed and aimed at a tile in reach: Hop (a tile, no footprint: the tile gets brackets), Fireball (its footprint)
			if _hud == null:
				var ok := await _enter("turn")
				if not ok:
					return false
			var me: Unit = _hud.command.leader
			var skill: Skill = load("res://Skills/%s.tres" % ("hop" if state == "aim_tile" else "fireball"))
			_aimed = me.hotbar.duplicate()
			me.hotbar[1] = skill
			_hud.select(me)
			_hud.slot = 1
			_hud.aim = true
			var at: Vector2i = HUD.NOWHERE
			for r in range(2, 6):  # the nearest tile the skill takes, so its mark is on the map
				for d in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
					if at == HUD.NOWHERE and _hud.battle.on_map(me.cell + d) and _hud.why_not(me, skill, me.cell + d) == "":
						at = me.cell + d
			_aim_at = at
			_hud.view_reset_asked.emit()  # (the camera gliding back from the last size would shift the tile under the pointer)
			await _frames(40)
			await _point()
			return at != HUD.NOWHERE and _hud.hover == at
		"sheet_tonic":  # the character sheet in battle, a Fibrous Tonic (instils: between battles only) in the stash beside a Libranium (Use or Read): no Use on the tonic
			if _hud == null:
				var ok := await _enter("turn")
				if not ok:
					return false
			_stash = Game.stash.duplicate()
			Game.stash.append(load("res://Items/fibrous_tonic.tres"))
			Game.stash.append(load("res://Items/libranium.tres"))
			_hud.toggle_sheet()
			await _frames(2)
			return true
		"sounds":  # the Sound Lab on its own scene, with a sound open; its draft kept out of the player's
			var lab: Node = load("res://Scenes/SoundLab/sound_lab.tscn").instantiate()
			lab.dirs = SoundLibrary.dirs()
			lab.dirs.draft = "user://ui_check_sound_lab/"
			change_scene_to_node(lab)
			_hud = null
			await _frames(5)
			lab.open({path = "res://Assets/Audio/lock_fill.wav", name = "lock_fill", kind = &"sound", from = "audio", record = {}})
			lab._edit({trim_start = 0.02, fade_out = 0.05, dead_zones = PackedVector2Array([Vector2(0.08, 0.1)])}, "")
			await _frames(2)
			return true
		"log", "spellbook", "sheet", "help":
			if _hud == null:
				var ok := await _enter("turn")
				if not ok:
					return false
			_hud.call("toggle_" + state)
			await _frames(2)
			return true
	return false


# The first control of what is up (a window of the HUD, the HUD's own bar, a screen) takes the focus, as a pad's first press would.
func _grab_focus() -> void:
	var up: Control = null
	if current_scene is Control:
		up = current_scene
	if _hud != null and is_instance_valid(_hud) and current_scene != null and current_scene.is_ancestor_of(_hud):
		up = _hud._pad_target() if _hud._pad_target() != null else _hud.get_node(^"Root")
	elif current_scene != null and "settings" in current_scene and current_scene.settings.visible:
		up = current_scene.settings
	root.gui_release_focus()
	Pad.focus_into(up)


func _leave(state: String) -> void:
	match state:
		"picker", "picker_tags", "skillforge_picker":
			for p in get_nodes_in_group(&"picker"):
				p.close()
		"adjust":
			_hud.layout.set_adjust(false)
		"docked":
			_hud.layout.undock("turn")
		"settings":
			current_scene.settings.visible = false
		"party":
			current_scene.get_node(^"PartyPanel").queue_free()
		"aim_tile", "aim_area":
			_hud.aim = false
			_hud.hover_cell(HUD.NOWHERE)
			_hud.command.leader.hotbar = _aimed
		"sheet_tonic":
			_hud.toggle_sheet()
			Game.stash = _stash
		"log", "spellbook", "sheet", "help":
			_hud.call("toggle_" + state)
	await _frames(2)


# The player's turn, with the initiative roll and the turn band gone (they would cover the HUD in every shot).
func _settled() -> bool:
	var root_ui: Node = _hud.get_node(^"Root")
	return _hud.my_turn() and not (root_ui.get_node(^"Initiative") as Control).visible and not (root_ui.get_node(^"Band") as Control).visible


func _battle() -> bool:
	if _hud != null and is_instance_valid(_hud):
		return true
	load("res://Scripts/Arena.gd").chosen = load(ARENA).copy()
	change_scene_to_file("res://Scenes/entry.tscn")
	await _frames(5)
	var entry := current_scene
	entry.role.pick(entry.roles[0])
	entry.next_scene = ""
	entry._play()
	load("res://Scripts/Play.gd").go(self, PLAY)
	var t0 := Time.get_ticks_msec()
	while _hud == null and Time.get_ticks_msec() - t0 < 10000:
		await process_frame
		_hud = get_first_node_in_group(&"hud")
	if _hud:
		_hud.turn_clock = false  # a long run would let the turn clock end the turn mid-check
	await _frames(3)
	return _hud != null


# --- Window size and input scheme.

func _resize(size: String) -> void:
	var want: Vector2i = SIZES[size].px
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:  # the project opens full screen (w77): leave it first
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		await _frames(SETTLE_FRAMES)
	root.size = want  # (the Window's own setter: under a virtual display with no window manager, window_set_size() alone is ignored)
	for i in 120:  # the OS resizes when it likes: wait for the root viewport, not the request
		if root.size == want:
			break
		await process_frame
	root.get_node(^"ScreenFit").ppp = SIZES[size].ppp  # (the device's points: what a builder's chrome sizes by)
	var controls := root.get_node_or_null(^"Controls")
	if controls:  # the scheme the size implies, faked as w78 did: a touch for mobile, a key for desktop
		if SIZES[size].touch:
			var touch := InputEventScreenTouch.new()
			touch.pressed = true
			controls._input(touch)
		else:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_SHIFT
			key.pressed = true
			controls._input(key)
	await _frames(SETTLE_FRAMES)
	await RenderingServer.frame_post_draw


# The mouse on _aim_at, as a player's: a hover set by hand is cleared when the pointer sits over a panel (HUD._process).
func _point() -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _hud.pads.screen_of(_aim_at) * Vector2(root.size) / root.get_visible_rect().size  # (window pixels)
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	await _frames(3)
	var from: Vector2 = _hud.pads.screen_of(_aim_at)
	for i in 60:  # the view still settling after a resize moves the tile: the pointer follows it
		await process_frame
		if _hud.pads.screen_of(_aim_at).distance_to(from) < 0.5:
			break
		from = _hud.pads.screen_of(_aim_at)
		motion.position = from * Vector2(root.size) / root.get_visible_rect().size
		Input.parse_input_event(motion)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


# --- One capture: the picture, the layout dump and the checks.

func _capture(state: String, size: String) -> void:
	var name := "%s-%s" % [state, size]
	var got := root.size  # what was drawn (window_get_size() can report the request before the OS grants it)
	var want: Vector2i = SIZES[size].px
	if got != want:
		_findings.append({sev = "ERROR", kind = "window", size = size, state = state, region = "-", path = "-",
				what = "the OS gave %dx%d, not %dx%d: this capture is not at size (on Linux, give Xvfb a larger screen)" % [got.x, got.y, want.x, want.y]})
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [_out, name])
	_shots[state].append([size, img])
	var view := root.get_visible_rect()
	var scale := float(got.x) / view.size.x  # device px per design px (ScreenFit's whole scale)
	var pt := scale / float(SIZES[size].ppp)  # points per design px
	var items: Array[Dictionary] = []
	_walk(root, 0, items)
	var lines := PackedStringArray(["# %s at %dx%d: design %dx%d, %.0fx, %.2f pt per design px" % [name, got.x, got.y, view.size.x, view.size.y, scale, pt]])
	for it in items:
		lines.append("%s%s [%s] %s %d,%d %dx%d%s" % ["  ".repeat(it.depth), it.node.name, it.node.get_class(), it.region,
				it.rect.position.x, it.rect.position.y, it.rect.size.x, it.rect.size.y, (" \"%s\"" % it.text.left(40)) if it.text != "" else ""])
	FileAccess.open("%s/%s.layout.txt" % [_out, name], FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	_check(items, view, pt, state, size)


func _walk(n: Node, depth: int, items: Array[Dictionary]) -> void:
	for c in n.get_children():
		if c is SubViewport:  # a picture drawn into a texture (a builder's preview): its controls aren't on this screen
			continue
		if (c is CanvasItem and not (c as CanvasItem).visible) or (c is CanvasLayer and not (c as CanvasLayer).visible):
			continue
		if c is Control:
			var ctl := c as Control
			var x := ctl.get_global_transform_with_canvas()
			var rect := Rect2(x.origin, ctl.size * x.get_scale())
			if rect.size.x >= 1.0 and rect.size.y >= 1.0 and ctl.modulate.a > 0.05:
				items.append({node = ctl, depth = depth, rect = rect, region = _region(ctl), text = _text(ctl),
						clip = _clip_rect(ctl), interactive = _interactive(ctl)})
		_walk(c, depth + (1 if c is Control else 0), items)


func _region(c: Control) -> String:
	var p := String(c.get_path())
	for r: Array in REGIONS:
		if r[0] in p:
			return r[1]
	var a: Node = c
	while a:
		var sc: Script = a.get_script()
		if sc and String(sc.get_global_name()) in SCRIPT_REGIONS:
			return SCRIPT_REGIONS[String(sc.get_global_name())]
		a = a.get_parent()
	if current_scene and current_scene.is_ancestor_of(c) and _hud == null:
		return "screen:" + current_scene.name.to_snake_case()
	if _hud and _hud.is_ancestor_of(c):
		return "hud"  # a HUD node no row names: add one to REGIONS and docs/ui/regions.md
	return "map" if _hud else "screen"


func _text(c: Control) -> String:
	if c is Label or c is Button or c is LineEdit:
		return c.text
	if c is RichTextLabel:
		return (c as RichTextLabel).get_parsed_text()
	return ""


func _interactive(c: Control) -> bool:
	return c.mouse_filter != Control.MOUSE_FILTER_IGNORE and (c is BaseButton or c is Range or c is LineEdit or c is TextEdit
			or c is ItemList or c is Tree or c is TabBar)


# Where this control can be seen at all: the screen cut by every ancestor that clips (a scroll pane, clip_contents).
func _clip_rect(c: Control) -> Rect2:
	var r := root.get_visible_rect()
	var p := c.get_parent()
	while p:
		if p is Control and ((p as Control).clip_contents or p is ScrollContainer):
			var x := (p as Control).get_global_transform_with_canvas()
			r = r.intersection(Rect2(x.origin, (p as Control).size * x.get_scale()))
		p = p.get_parent()
	return r


func _note(sev: String, kind: String, it: Dictionary, state: String, size: String, what: String) -> void:
	_findings.append({sev = sev, kind = kind, size = size, state = state, region = it.region, path = _short(it.node), what = what})


func _short(c: Node) -> String:
	return String(c.get_path()).replace("/root/", "")


# --- The checks. Each is a fact with numbers, never a judgement of taste (that is the agent's, with docs/direction/quality-bars.md).

func _check(items: Array[Dictionary], view: Rect2, pt: float, state: String, size: String) -> void:
	var touch: bool = SIZES[size].touch
	for it in items:
		var c: Control = it.node
		var r: Rect2 = it.rect
		var inside_scroll: bool = it.clip != view
		# offscreen: part of it lies past the screen's edge, and no scroll pane is meant to hide that part
		if it.region != "map" and not inside_scroll and not view.grow(SLACK).encloses(r) and not c.top_level:
			_note("ERROR", "offscreen", it, state, size, "rect %s sticks out of the %dx%d screen by %s" % [_r(r), view.size.x, view.size.y, _past(view, r)])
		# spill: it sticks out of its container (the container is too small for what it holds)
		var parent := c.get_parent() as Container
		if parent and not (parent is ScrollContainer) and not parent.clip_contents and not c.top_level:
			var x := parent.get_global_transform_with_canvas()
			var pr := Rect2(x.origin, parent.size * x.get_scale())
			if pr.size.x >= 1.0 and not pr.grow(SLACK).encloses(r):
				_note("ERROR", "spill", it, state, size, "rect %s spills out of %s (%s) by %s" % [_r(r), parent.name, _r(pr), _past(pr, r)])
		# text-cut: its text doesn't fit and nothing scrolls it (MarqueeLabel scrolls a cut name by design)
		if it.text != "" and not _marquee(c):
			var cut := _cut(c, r)
			if cut != "":
				_note("WARN", "text-cut", it, state, size, cut)
		# text-small: its font, in real points on this device
		if it.text != "":
			var fs := c.get_theme_font_size(&"font_size") if not (c is RichTextLabel) else c.get_theme_font_size(&"normal_font_size")
			if fs * pt < TEXT_MIN_PT:
				_note("WARN", "text-small", it, state, size, "font %d design px is %.1f pt here (under %.0f)" % [fs, fs * pt, TEXT_MIN_PT])
		# tap-small: a finger's target, on touch sizes
		if touch and it.interactive:
			var side := minf(r.size.x, r.size.y) * pt
			if side < TAP_MIN_PT:
				_note("WARN", "tap-small", it, state, size, "%.0fx%.0f pt to tap (under %.0f)" % [r.size.x * pt, r.size.y * pt, TAP_MIN_PT])
		# prose: a sentence standing in a menu or the HUD (slop rule)
		var words := _words(it.text)
		if (c is Label or c is RichTextLabel) and it.region not in PROSE_OK and words >= PROSE_WORDS:
			_note("NOTE", "prose", it, state, size, "%d words: \"%s\"" % [words, it.text.left(60)])
	# overlap: two things to read or press drawn over each other (not one inside the other)
	var readable := items.filter(func(it: Dictionary) -> bool: return it.interactive or it.text != "")
	# covered: a panel drawn later (on top) hides part of something to read or press. Windows, the tooltip and the turn band
	# cover the HUD on purpose.
	for pi in items.size():
		var p: Dictionary = items[pi]
		if not (p.node is PanelContainer or p.node is Panel) or p.region in OVER_ON_PURPOSE or p.region.begins_with("window:"):
			continue
		var pr: Rect2 = p.rect.intersection(p.clip)
		for ri in pi:
			var it: Dictionary = items[ri]
			if not (it.interactive or it.text != "") or it.node.is_ancestor_of(p.node) or p.node.is_ancestor_of(it.node) or _layer(it) != _layer(p):
				continue
			var hit: Rect2 = pr.intersection(it.rect.intersection(it.clip))
			if hit.size.x > SLACK and hit.size.y > SLACK:
				_note("WARN", "covered", it, state, size, "%s (%s) is drawn over it by %dx%d" % [_short(p.node), p.region, hit.size.x, hit.size.y])
	for i in readable.size():
		for j in range(i + 1, readable.size()):
			var a: Dictionary = readable[i]
			var b: Dictionary = readable[j]
			if a.node.is_ancestor_of(b.node) or b.node.is_ancestor_of(a.node) or _layer(a) != _layer(b):
				continue
			var hit: Rect2 = a.rect.intersection(a.clip).intersection(b.rect.intersection(b.clip))  # only what a scroll pane lets show
			if hit.size.x > SLACK and hit.size.y > SLACK:
				_note("WARN", "overlap", a, state, size, "overlaps %s (%s) by %dx%d" % [_short(b.node), b.region, hit.size.x, hit.size.y])


func _cut(c: Control, r: Rect2) -> String:
	if c is Label:
		var l := c as Label
		if l.get_line_count() > l.get_visible_line_count() and l.get_visible_line_count() > 0:
			return "shows %d of %d lines" % [l.get_visible_line_count(), l.get_line_count()]
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF and (l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING):
			var w := _width(l, l.text)
			if w > r.size.x + SLACK:
				return "text %d px wide in %d: cut" % [w, r.size.x]
	elif c is Button and (c as Button).autowrap_mode == TextServer.AUTOWRAP_OFF:  # (a wrapping label takes a second line)
		var b := c as Button
		var w := _width(b, b.text)
		var box := b.get_theme_stylebox(&"disabled" if b.disabled else &"normal")  # (a disabled button wears its own, with its own margins)
		var room := r.size.x - (box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT) if box else 0.0)
		if b.icon and b.vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER:  # (an icon above or below the text takes no width from it)
			room -= b.icon.get_width() + b.get_theme_constant(&"h_separation")
		if w > room + SLACK:
			return "label %d px wide in %d of room: %s" % [w, room, "cut" if b.clip_text else "spills"]
	return ""


# Words with a letter in them ("Lv 1 · 0 / 20 XP" is two).
func _words(t: String) -> int:
	var re := RegEx.create_from_string("[A-Za-z]{2,}")
	return re.search_all(t).size()


# The widest line of a text, in px, at a control's own font.
func _width(c: Control, t: String) -> float:
	var f := c.get_theme_font(&"font")
	var fs := c.get_theme_font_size(&"font_size")
	var w := 0.0
	for line in t.split("\n"):
		w = maxf(w, f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	return w


func _marquee(c: Control) -> bool:
	var s: Script = c.get_script()
	return s != null and s.get_global_name() == &"MarqueeLabel"


# What a control is drawn with: its canvas layer, and the window or popup it sits in (a window drawn over the bar is no overlap).
func _layer(it: Dictionary) -> String:
	var p: Node = it.node
	var top := ""
	while p:
		if p is CanvasLayer:
			break
		if p is Control and (p as Control).top_level and top == "":
			top = str(p.get_instance_id())
		p = p.get_parent()
	var win: String = it.region if it.region.begins_with("window:") or it.region == "end-screen" else ""
	return "%d|%s|%s" % [(p as CanvasLayer).layer if p else 0, win, top]


func _r(r: Rect2) -> String:
	return "%d,%d %dx%d" % [r.position.x, r.position.y, r.size.x, r.size.y]


func _past(outer: Rect2, r: Rect2) -> String:
	var sides := PackedStringArray()
	if r.position.x < outer.position.x - SLACK:
		sides.append("%d px left" % (outer.position.x - r.position.x))
	if r.end.x > outer.end.x + SLACK:
		sides.append("%d px right" % (r.end.x - outer.end.x))
	if r.position.y < outer.position.y - SLACK:
		sides.append("%d px above" % (outer.position.y - r.position.y))
	if r.end.y > outer.end.y + SLACK:
		sides.append("%d px below" % (r.end.y - outer.end.y))
	return ", ".join(sides)


# --- Output: a contact sheet per state, findings.txt, report.md.

func _write_sheets() -> void:
	const H := 360
	for state: String in _shots:
		var row: Array = _shots[state]
		var thumbs: Array[Image] = []
		var w := 0
		for s: Array in row:
			var img: Image = (s[1] as Image).duplicate()
			img.resize(maxi(1, img.get_width() * H / img.get_height()), H, Image.INTERPOLATE_BILINEAR)
			thumbs.append(img)
			w += img.get_width() + 8
		if thumbs.is_empty():
			continue
		var sheet := Image.create_empty(w, H, false, thumbs[0].get_format())
		sheet.fill(Color(0.2, 0.2, 0.2))
		var x := 0
		for t in thumbs:
			sheet.blit_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), Vector2i(x, 0))
			x += t.get_width() + 8
		sheet.save_png("%s/sheet-%s.png" % [_out, state])


func _write_report() -> void:
	var flat := PackedStringArray()
	for f in _findings:
		flat.append("%s %s %s/%s %s %s: %s" % [f.sev, f.kind, f.state, f.size, f.region, f.path, f.what])
	FileAccess.open(_out + "/findings.txt", FileAccess.WRITE).store_string("\n".join(flat) + "\n")
	# One line per (kind, node), naming every size it shows at, worst first: what an agent reads before any picture. A kind
	# that hits many controls of one region at one size (small taps at portrait) is one line with the count and the worst.
	var rank := {"ERROR": 0, "WARN": 1, "NOTE": 2}
	var by_region := {}
	for f in _findings:
		var rk := "%s|%s|%s|%s|%s" % [f.sev, f.kind, f.state, f.size, f.region]
		by_region[rk] = by_region.get(rk, 0) + 1
	var groups := {}
	for f in _findings:
		var rk := "%s|%s|%s|%s|%s" % [f.sev, f.kind, f.state, f.size, f.region]
		var many: bool = by_region[rk] > MANY
		var k := ("%s|%s|%s|*%s" % [f.sev, f.kind, f.region, f.size]) if many else ("%s|%s|%s|%s" % [f.sev, f.kind, f.region, f.path])
		if k not in groups:
			groups[k] = {f = f, sizes = [], states = [], n = 0, many = many}
		if f.size not in groups[k].sizes:
			groups[k].sizes.append(f.size)
		if f.state not in groups[k].states:
			groups[k].states.append(f.state)
		groups[k].n += 1
	var keys := groups.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ra: int = rank[a.get_slice("|", 0)]
		var rb: int = rank[b.get_slice("|", 0)]
		return ra < rb or (ra == rb and a < b))
	var commit := []
	OS.execute("git", ["-C", ProjectSettings.globalize_path("res://"), "rev-parse", "--short", "HEAD"], commit)
	var md := PackedStringArray(["# UI check %s" % _out.get_file(), "",
			"Commit %s. Sizes: %s. States: %s." % ["".join(commit).strip_edges(), ", ".join(_sizes), ", ".join(_states)], "",
			"Pictures: `<state>-<size>.png`; all sizes of a state side by side: `sheet-<state>.png`; what's on screen as text: `<state>-<size>.layout.txt`. Every finding, one a line: `findings.txt`.", ""])
	if keys.is_empty():
		md.append("No findings.")
	for k: String in keys:
		var g: Dictionary = groups[k]
		if g.many:
			md.append("- **%s %s** (%s, %s) at %s: %d hits, e.g. `%s`: %s" % [g.f.sev, g.f.kind, ", ".join(g.states), g.f.region, g.f.size, g.n, g.f.path, g.f.what])
		else:
			md.append("- **%s %s** (%s, %s) `%s` at %s: %s" % [g.f.sev, g.f.kind, ", ".join(g.states), g.f.region, g.f.path, ", ".join(g.sizes), g.f.what])
	FileAccess.open(_out + "/report.md", FileAccess.WRITE).store_string("\n".join(md) + "\n")
