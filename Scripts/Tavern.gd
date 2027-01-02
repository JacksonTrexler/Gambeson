class_name Tavern
extends Control

# The Tavern (the user, 2026-12-23: "from home new area 'tavern' for player / dev unit creation; may select hair, head, optional helmet,
# torso/armor etc; use menu / ux and ui best practice, each part selectable from grid, include color options / hex colorwheel colourize
# setting"). Reached from a door in Home; its Back comes home. It dresses a roster member's look (a UvDoll: Unit.to_dict keeps it as
# `figure`, Unit.from_dict puts it back on the unit in every battle): a slot list (the rig's piece slots, then head, hair, helmet,
# weapon), a grid of what fits the slot, each shown on the figure itself, and the colours the figure shows, each a row of ramps and a
# colour wheel with a hex field for any colour. The figure plays live beside them. What it equips in battle comes over this look.
# In the editor (dev) it also builds monsters on other rigs (a canine: head, tail, coat) and saves a doll file a unit scene can take.

const SCENE := "res://Scenes/tavern.tscn"
const BASES := {"folk": "res://Assets/uv/folk/figures/t0-tavern-ai.json", "humanoid": "res://Assets/uv/figures/t0-tavern-ai.json",
		"canine": "res://Assets/uv/figures/w1-wolf-ai.json"}
const PRESETS := "res://Assets/uv/folk/presets/"  # whole looks to start from (folk figure specs), drawn after the unit art
const ANIMS := [["idle", "Idle"], ["walk", "Walk"], ["run", "Run"], ["attacking", "Attack"], ["cast", "Cast"], ["flourish", "Flourish"],
		["dodge", "Dodge"], ["hurt", "Hurt"], ["ready", "Ready"], ["jump_attack", "Leap"],
		# the moves every style plays (docs/folk/moves.md); guard and cover by what the hands hold
		["jump", "Jump"], ["guard", "Guard"], ["duck", "Duck"], ["duck_roll", "Roll"], ["duck_cover", "Cover"], ["sneak", "Sneak"],
		["sneak_attack", "Backstab"], ["backflip", "Flip"], ["pirouette", "Pirouette"], ["twirl", "Twirl"],
		# round 24 (docs/folk/moves.md): the polearm and thrown blows, the chant (knelt when the unit leans hard on its staff)
		["stab", "Stab"], ["pole_swing", "Pole swing"], ["throw", "Throw"], ["chant", "Chant"],
		# the guard impact (docs/folk/impact.md): one animation tuned by the Impact, Stagger and From pickers below
		["guard_hit", "Guard hit"],
		# a broken guard or a parried attack into a forced kneel, and the get-up (docs/folk/impact.md "Guard break and parried")
		["guard_break", "Guard break"], ["parried", "Parried"], ["knelt", "Kneel"], ["get_up", "Get up"]]
const HIT_IMPACT := ["None", "Little", "Medium", "Large"]
const HIT_STAGGER := ["No stagger", "Small", "Medium", "Large"]
const HIT_FROM := [["stand", "Standing"], ["move", "Moving"]]
const ZOOMS := [2, 4]  # the preview's magnification, from the least to the most (fitted to the screen: _fit)
const SIDE := 64  # the slot list's width
const RIGHT_MIN := 190  # the grid and colours need at least this much beside the figure
const THUMB := 32  # a grid cell's picture: the figure's cell
const FPS := 6.0
const HEAD_SLOTS := ["head", "hair", "helmet", "beard"]  # their cells show the head up close
const HEAD_CROP := Rect2i(8, 5, 16, 16)  # the head in the figure's cell (x from its left edge, past the padding)
const KEEP := ["head"]  # slots that always hold something (no None in their grid)
# Garb and generated hair (docs/folk/garb.md, docs/folk/hair.md; Jackson 2026-12-25: wizard hats and robes "with components/config",
# "give clerics, warlocks similar treatments"): a folk figure also has a beard slot (the generated beards, or one made for its face), hair
# made for its face, and two garb slots, hat (wizard hats, mitre, caps, circlets) and robe (the robe samples), each with its pattern and
# colours below the grid, so a wizard, cleric or warlock is built here from components. The doll keeps them (UvDoll.garb, hair_spec,
# beard_spec), so they survive the save.
const GARB_SLOTS := ["hat", "robe"]
const HAIR_STYLES := ["straight", "long", "wavy", "curly", "coily", "wild", "crop", "buzz", "bald"]  # FolkHair styles made for the figure's own face (hair_spec)
const BEARD_LENGTHS := ["stubble", "mustache", "short", "medium", "long", "flowing"]  # FolkHair beard lengths made for its face (beard_spec)
const HAIR_ROWS := [["length", ["short", "chin", "shoulder", "mid", "long", "waist"]], ["curl", ["loose", "medium", "tight"]],
	["frame", [0, 1, 2]], ["fringe", [0, 1, 2]], ["tail", [0, 4, 6, 8]]]  # made hair's parameters, a row of pickers under the grid (docs/folk/hair.md, round 23)
const FIGURE_PRESETS := ["g-wizard-gray-ai", "h-wizard-fire-ai", "j-cleric-sun-ai", "j-cleric-battle-ai", "k-warlock-violet-ai",
		"k-warlock-horned-ai"]  # whole garb figures to start from, after the presets
const FIGURES := "res://Assets/uv/folk/figures/%s.json"
const RUNTIME := "res://Assets/uv/folk/runtime/"  # looks only the live part tree draws (docs/folk/runtime.md: items in the other hand, wings at the heels)
const GARB_PICKS := {"hat": [["kind", "kinds"], ["pattern", "patterns"], ["flop_dir", "flop_dirs"]],
		"robe": [["pattern", "patterns"], ["sleeves", "sleeves"], ["length", "lengths"], ["hood", "hoods"], ["stole", "stoles"],
			["symbol", "symbols"], ["belt_style", "belt_styles"], ["hem", "hems"]]}  # a garment's choices: its key, the garb overlay's list
const GARB_COLOURS := {"hat": ["color", "trim", "pattern_color"], "robe": ["color", "trim", "pattern_color", "belt"],
		"circlet": ["color", "gem"]}

static var dev := OS.has_feature("editor")  # other rigs and doll files: a developer's tools
var travels := true  # off in a test: Back and Save stay here, nothing is written
var doll: UvDoll
var who := 0  # the roster entry being dressed; -1 a dev figure (no roster entry)
var rig := "humanoid"
var category := ""  # the slot whose grid shows
var anim := "idle"
var hit := [2, 0, "stand"]  # the guard impact's numbers (impact, stagger, from) the Guard hit button plays
var ward := false  # the preview guards with an open hand behind a magic barrier (the figure's guard "ward": docs/folk/impact.md)
var guarded_recovery := false  # the preview keeps its guard up while it recovers from a guard break (the figure's recover_hold "guarded")
var zoom := 2  # the preview's magnification now
var saved := {}  # the look as last saved (Reset goes back to it)
var _frames: Array[ImageTexture] = []
var live: FolkTree  # a folk look plays here on its live part tree (FolkRuntime.live()), its own clock: in-betweens, nothing baked
var _live_sig := ""
var _fx_steps: Array = []  # a live effect's steps still to play over the tree (wince)
const LIVE_FPS := -1.0  # the live preview's draw rate: each animation's own (FolkRate: the project's 10, the rig's per animation, auto), keys always drawn
var _at := 0

var preview: TextureRect
var unit_pick: OptionButton
var body_pick: OptionButton
var species_pick: OptionButton  # a folk figure's species and build (Scripts/FolkBuildUi.gd)
var ears_pick: OptionButton  # its ears' type and length (FolkBuildUi.ears_picker)
var face_kit: Array = []  # the face's pickers (FolkFaceUi.picker: [box, panel, sync])
var ear_len: SpinBox
var build_boxes := {}
var style_pick: OptionButton
var _wince: Array[ImageTexture] = []  # a live effect's frames, shown over the animation once
var cats: VBoxContainer
var grid: HFlowContainer
var left_col: VBoxContainer  # the figure and what moves it: scrolls under a short screen
var colours: VBoxContainer
var heading: Label
var status: Label
var _tick: Timer
var _redraw: Timer  # a colour drag redraws once it rests, not at every step


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	resized.connect(_fit)
	_fit()
	_fill_units()
	choose_unit(0 if not Game.roster.is_empty() else -1)


# ---- the screen

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Ui.BACKDROP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 6)
	add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	margin.add_child(rows)
	# the top bar: where we are, who is being dressed, the way out
	var top := HBoxContainer.new()
	rows.add_child(top)
	var title := Label.new()
	title.text = "Tavern"
	title.theme_type_variation = &"Title"
	top.add_child(title)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var dressing := Label.new()
	dressing.text = "Dressing"
	dressing.theme_type_variation = &"Muted"
	top.add_child(dressing)
	unit_pick = OptionButton.new()
	unit_pick.name = "Unit"
	unit_pick.fit_to_longest_item = false  # a long name clips rather than widens the bar
	unit_pick.clip_text = true
	unit_pick.custom_minimum_size = Vector2(60, 0)
	unit_pick.item_selected.connect(func(i: int) -> void: choose_unit(unit_pick.get_item_id(i)))
	top.add_child(unit_pick)
	var back := Button.new()
	back.name = "Back"
	back.text = "Back"
	back.pressed.connect(leave)
	top.add_child(back)
	# the middle: the figure, the slots, the grid and colours
	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 6)
	rows.add_child(main)
	var left_scroll := ScrollContainer.new()  # a short screen scrolls the figure's column; the top bar and the bottom bar stay
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.follow_focus = true  # a pad or Tab walking down brings each control into view
	main.add_child(left_scroll)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(left)
	left_col = left
	var stage := PanelContainer.new()
	left.add_child(stage)
	preview = TextureRect.new()
	preview.name = "Preview"
	preview.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(preview)
	live = FolkTree.new()
	live.name = "Live"
	live.repeat = true
	live.visible = false
	preview.add_child(live)
	preview.resized.connect(_place_live)
	var plays := HFlowContainer.new()
	left.add_child(plays)
	var group := ButtonGroup.new()
	for a: Array in ANIMS:
		var b := Button.new()
		b.text = a[1]
		b.toggle_mode = true
		b.button_group = group
		b.theme_type_variation = &"SmallButton"
		b.button_pressed = a[0] == anim
		b.pressed.connect(func() -> void:
			anim = a[0]
			_show())
		plays.add_child(b)
	var hits := HBoxContainer.new()  # the guard impact's numbers
	left.add_child(hits)
	for w: Array in [["Impact", HIT_IMPACT, 0], ["Stagger", HIT_STAGGER, 1], ["From", HIT_FROM.map(func(x: Array) -> String: return x[1]), 2]]:
		var ob := OptionButton.new()
		ob.tooltip_text = String(w[0])
		ob.theme_type_variation = &"SmallButton"
		for t: String in w[1]:
			ob.add_item(t)
		var slot := int(w[2])
		ob.select(hit[slot] if slot < 2 else 0)
		ob.item_selected.connect(func(i: int) -> void:
			hit[slot] = i if slot < 2 else String(HIT_FROM[i][0])
			if anim == "guard_hit":
				_show())
		hits.add_child(ob)
	var hits2 := HBoxContainer.new()  # (a row of its own: the Tavern fits a 480 px wide screen)
	left.add_child(hits2)
	var ward_b := CheckButton.new()
	ward_b.text = "Barrier"
	ward_b.tooltip_text = "Guard with an open hand behind a magic barrier"
	ward_b.theme_type_variation = &"SmallButton"
	ward_b.toggled.connect(func(on: bool) -> void:
		ward = on
		_live_sig = ""
		_show())
	hits2.add_child(ward_b)
	var rec_b := CheckButton.new()
	rec_b.text = "Guard up"
	rec_b.tooltip_text = "Keep the guard up while getting up from a guard break (off: the guard let go, a shield hanging at the side)"
	rec_b.theme_type_variation = &"SmallButton"
	rec_b.toggled.connect(func(on: bool) -> void:
		guarded_recovery = on
		_live_sig = ""
		_show())
	hits2.add_child(rec_b)
	var bodies := HBoxContainer.new()
	left.add_child(bodies)
	var bl := Label.new()
	bl.text = "Build"
	bl.theme_type_variation = &"Muted"
	bodies.add_child(bl)
	body_pick = OptionButton.new()
	body_pick.name = "Body"
	body_pick.item_selected.connect(func(i: int) -> void:
		doll.body = StringName(String(body_pick.get_item_metadata(i)))
		_changed())
	bodies.add_child(body_pick)
	var styles := HBoxContainer.new()
	styles.name = "StyleRow"
	left.add_child(styles)
	var sl := Label.new()
	sl.text = "Moves"
	sl.theme_type_variation = &"Muted"
	styles.add_child(sl)
	style_pick = OptionButton.new()
	style_pick.name = "Style"
	style_pick.item_selected.connect(func(i: int) -> void:
		doll.style = StringName(String(style_pick.get_item_metadata(i)))
		status.text = "Moves: %s" % style_pick.get_item_text(i)
		_changed())
	styles.add_child(style_pick)
	var kin := HBoxContainer.new()
	kin.name = "KinRow"
	left.add_child(kin)
	var kl := Label.new()
	kl.text = "Kin"
	kl.theme_type_variation = &"Muted"
	kin.add_child(kl)
	species_pick = FolkBuildUi.species_picker(func() -> UvDoll: return doll, func() -> void:
		_fill_pickers()
		_changed())
	kin.add_child(species_pick)
	var er := FolkBuildUi.ears_picker(func() -> UvDoll: return doll, _changed)  # the ears (docs/folk/facing.md)
	left.add_child(er[0])
	ears_pick = er[1]
	ear_len = er[2]
	face_kit = FolkFaceUi.picker(func() -> UvDoll: return doll, _changed)  # the face kit (docs/folk/face.md)
	left.add_child(face_kit[0])
	var build_row := GridContainer.new()  # a label and its box, a row each: narrow
	build_row.columns = 2
	build_row.name = "BuildRow"
	left.add_child(build_row)
	build_boxes = FolkBuildUi.build_boxes(build_row, func() -> UvDoll: return doll, _changed, 2)
	var winces := HFlowContainer.new()
	left.add_child(winces)
	for e: String in UvFolk.R().get("effects", {}):  # each live effect, by its own name (the ones Bioforge lists)
		var wb := Button.new()
		wb.text = e.replace("_", " ").capitalize()
		wb.theme_type_variation = &"SmallButton"
		wb.pressed.connect(wince.bind(e))
		winces.add_child(wb)
	var flip := CheckButton.new()
	flip.text = "Face left"
	flip.toggled.connect(func(on: bool) -> void: preview.flip_h = on)
	left.add_child(flip)
	var cat_scroll := ScrollContainer.new()
	cat_scroll.custom_minimum_size = Vector2(SIDE, 0)
	cat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cat_scroll.follow_focus = true
	main.add_child(cat_scroll)
	cats = VBoxContainer.new()
	cats.name = "Slots"
	cats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat_scroll.add_child(cats)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(right)
	heading = Label.new()
	heading.theme_type_variation = &"Muted"
	heading.clip_text = true
	right.add_child(heading)
	var grid_scroll := ScrollContainer.new()
	grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grid_scroll.follow_focus = true
	right.add_child(grid_scroll)
	grid = HFlowContainer.new()  # as many cells to a row as fit
	grid.name = "Grid"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_scroll.add_child(grid)
	right.add_child(HSeparator.new())
	var cl := Label.new()
	cl.text = "Colours"
	cl.theme_type_variation = &"Muted"
	right.add_child(cl)
	var col_scroll := ScrollContainer.new()
	col_scroll.custom_minimum_size = Vector2(0, 52)
	col_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL  # the grid and the colours share the height
	col_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_scroll.follow_focus = true
	right.add_child(col_scroll)
	colours = VBoxContainer.new()
	colours.name = "Colours"
	colours.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_scroll.add_child(colours)
	# the bottom bar: what happened, and what to do with the look
	var bottom := HBoxContainer.new()
	rows.add_child(bottom)
	status = Label.new()
	status.theme_type_variation = &"Muted"
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.clip_text = true
	bottom.add_child(status)
	for b: Array in [["Randomize", "Random", randomize_look], ["Reset", "Reset", reset_look]]:
		var btn := Button.new()
		btn.name = b[0]
		btn.text = b[1]
		btn.pressed.connect(b[2])
		bottom.add_child(btn)
	if dev:
		var doll_btn := Button.new()
		doll_btn.name = "SaveDoll"
		doll_btn.text = "Save doll file"
		doll_btn.tooltip_text = "Writes res://Dolls/tavern_*.tres: a unit scene takes it as its doll (Util/unit.py new --doll)"
		doll_btn.pressed.connect(save_doll)
		bottom.add_child(doll_btn)
	var save_btn := Button.new()
	save_btn.name = "Save"
	save_btn.text = "Save look"
	save_btn.theme_type_variation = &"Primary"
	save_btn.pressed.connect(save_look)
	bottom.add_child(save_btn)
	Pad.watch(self, func() -> Control: return self)  # a pad starts on the slot list (Pad.FIRST in _fill_slots)
	_tick = Timer.new()
	_tick.wait_time = 1.0 / FPS
	_tick.timeout.connect(_step)
	add_child(_tick)
	_redraw = Timer.new()
	_redraw.one_shot = true
	_redraw.wait_time = 0.12
	_redraw.timeout.connect(_show)
	add_child(_redraw)


# Who can be dressed: the roster, leader first; in the editor, new figures on each rig too.
func _fill_units() -> void:
	unit_pick.clear()
	for i in Game.roster.size():
		var d: Dictionary = Game.roster[i]
		var role: Variant = load(d.get("role", "")) if ResourceLoader.exists(String(d.get("role", ""))) else null
		unit_pick.add_item("%s%s" % [d.get("name", "?"), " (%s)" % role.name if role and "name" in role else ""], i)
	unit_pick.add_item("New look", -1)
	if dev:
		var k := 1
		for r: String in BASES.keys().slice(1):
			unit_pick.add_item("New %s figure" % r, -1 - k)
			k += 1


# The preview's magnification from the room there is: the widest whole number the width and a share of the height allow, so the
# screen holds from 480x270 up (the figure's column scrolls where it is still too tall).
func _fit() -> void:
	var room := (size.x - 12 - SIDE - 12 - RIGHT_MIN) / float(THUMB + 2 * UvDoll.PAD)
	var tall := size.y * 0.4 / THUMB
	var z := clampi(mini(floori(room), floori(tall)), ZOOMS[0], ZOOMS[1])
	var w := (THUMB + 2 * UvDoll.PAD) * z
	left_col.custom_minimum_size.x = w
	preview.custom_minimum_size = Vector2(w, THUMB * z)
	if z != zoom:
		zoom = z
		if doll:
			_show()


# ---- what is dressed

# Dress roster entry i (its kept look, else a fresh one), or with i < 0 a new dev figure on the i-th rig of BASES.
func choose_unit(i: int) -> void:
	who = maxi(i, -1)
	var entry: Dictionary = Game.roster[i] if i >= 0 and i < Game.roster.size() else {}
	rig = String(BASES.keys()[mini(maxi(-1 - i, 0), BASES.size() - 1)]) if i < 0 else "folk"
	var d: Variant = entry.get("figure")
	doll = UvDoll.from_dict(d) if d is Dictionary else null
	if not doll:
		doll = UvDoll.new()
		doll.figure = BASES[rig]
	rig = doll.rig_name()
	saved = doll.to_dict()
	if status:
		status.text = ""
	var at := unit_pick.get_item_index(i)
	if at >= 0 and unit_pick.selected != at:
		unit_pick.select(at)
	_fill_pickers()
	_fill_slots()
	_changed()


# The build and style lists for its rig (folk bodies carry a title: small (halfling) ...); styles only for folk.
func _fill_pickers() -> void:
	body_pick.clear()
	var titled: Dictionary = UvRig.rig(rig).get("bodies", {}) if rig == UvFolk.RIG else {}
	for b in doll.bodies():
		body_pick.add_item(String(titled.get(b, {}).get("title", b)).capitalize() if titled.has(b) else b)
		body_pick.set_item_metadata(body_pick.item_count - 1, b)
		if StringName(b) == doll.body:
			body_pick.select(body_pick.item_count - 1)
	style_pick.clear()
	var folk := rig == UvFolk.RIG
	style_pick.get_parent().visible = folk
	if species_pick:
		species_pick.get_parent().visible = folk
		build_boxes["arm_w"].get_parent().visible = folk
		if ears_pick:
			ears_pick.get_parent().visible = folk
		if not face_kit.is_empty():
			(face_kit[0] as Control).visible = folk
		if folk:
			FolkBuildUi.sync_species(species_pick, doll)
			FolkBuildUi.sync_boxes(build_boxes, doll)
			if ears_pick:
				FolkBuildUi.sync_ears(ears_pick, ear_len, doll)
			if not face_kit.is_empty():
				(face_kit[2] as Callable).call()
	if folk:
		var cur := UvFolk.style_of(doll.spec())
		for st in UvFolk.styles():
			var S: Dictionary = UvFolk.R()["styles"][st]
			style_pick.add_item(String(S.get("title", st)).capitalize())
			style_pick.set_item_metadata(style_pick.item_count - 1, st)
			style_pick.set_item_tooltip(style_pick.item_count - 1, String(S.get("_note", "")))
			if st == cur:
				style_pick.select(style_pick.item_count - 1)


# The preset looks: folk figure specs to start from.
static func presets() -> PackedStringArray:
	var out := PackedStringArray()
	if DirAccess.dir_exists_absolute(PRESETS):
		for f in DirAccess.get_files_at(PRESETS):
			if f.ends_with(".json"):
				out.append(PRESETS + f)
	for n: String in FIGURE_PRESETS:
		if FileAccess.file_exists(FIGURES % n):
			out.append(FIGURES % n)
	if FolkRuntime.live() and DirAccess.dir_exists_absolute(RUNTIME):
		for f in DirAccess.get_files_at(RUNTIME):
			if f.ends_with(".json"):
				out.append(RUNTIME + f)
	return out


# Start over from a preset: its textures, head, hair, weapon, colours, build and style; the pieces and colours picked here go.
func use_preset(path: String) -> void:
	var fig := UvFigure.json(path)
	doll.figure = path
	doll.pieces = []
	doll.colors = {}
	doll.dye = {}
	var nb: Array[StringName] = []
	doll.bare = nb
	doll.body = StringName(String(fig.get("body", "medium")))
	doll.style = StringName(String(fig.get("style", "")))
	doll.species = &""  # the preset's own
	doll.build = {}
	doll.garb = {}  # the preset's own garb, hair and beard
	doll.hair_spec = {}
	doll.beard_spec = {}
	doll.ears = {}
	doll.face = {}
	status.text = "Started from %s" % String(fig.get("title", path.get_file()))
	_fill_pickers()
	_changed()


# A container emptied now (its old children gone at once, so new ones keep their names).
static func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func _fill_slots() -> void:
	_clear(cats)
	var group := ButtonGroup.new()
	var first := ""
	if rig == UvFolk.RIG and not presets().is_empty():
		var pb := Button.new()
		pb.name = "presets"
		pb.text = "Presets"
		pb.toggle_mode = true
		pb.button_group = group
		pb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pb.pressed.connect(show_slot.bind("presets"))
		cats.add_child(pb)
		first = "presets"
	for s: Dictionary in slot_list():
		var b := Button.new()
		b.name = s["slot"]
		b.text = String(s["slot"]).capitalize()
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(show_slot.bind(s["slot"]))
		cats.add_child(b)
		if first == "":
			first = s["slot"]
	var want := category if category != "" and cats.has_node(category) else first
	if want != "":
		cats.get_node(want).set_meta(Pad.FIRST, true)
		(cats.get_node(want) as Button).button_pressed = true
		show_slot(want)
		(cats.get_node(want) as Button).grab_focus.call_deferred()


# The slots to pick from: the rig's (those with something to pick), and on a folk figure the beard after the hair, then hat and robe.
func slot_list() -> Array:
	var out := []
	var folk := rig == UvFolk.RIG
	for s: Dictionary in UvCatalog.slots(rig):
		if not UvCatalog.options(rig, s["slot"]).is_empty() or (folk and s["slot"] == "hair"):
			out.append(s)
		if folk and s["slot"] == "hair":
			out.append({"slot": "beard", "title": "a beard on the jaw", "piece": false})
	if folk:
		out.append({"slot": "hat", "title": "a garb hat or circlet", "piece": false, "garb": true})
		out.append({"slot": "robe", "title": "a garb robe", "piece": false, "garb": true})
	return out


# The part the look holds in a slot now: the piece in it, its anchored part, or null (bare, or the spec's own).
func holding(slot: String) -> SpritePart:
	for p: SpritePart in doll.pieces:
		if p and UvDoll.slot_of(p) == slot:
			return p
	return null


# Its grid: None (where a slot may be empty), then each part that fits, shown on the figure as it is now.
func show_slot(slot: String) -> void:
	category = slot
	for c: Node in cats.get_children():  # the list follows, whoever asked (Randomize, a preset, a test); without a signal the group
		if c is Button:                  # doesn't let go of the others, so each is set
			(c as Button).set_pressed_no_signal(String(c.name) == slot)
	if slot == "presets":
		heading.text = "Presets"
		_clear(grid)
		var pg := ButtonGroup.new()
		for path in presets():
			var fig := UvFigure.json(path)
			var t := UvDoll.new()
			t.figure = path
			var cell := _still(t).get_region(Rect2i(UvDoll.PAD, 0, THUMB, THUMB))
			var b := _cell(String(fig.get("title", path.get_file())), ImageTexture.create_from_image(cell), pg)
			b.button_pressed = doll.figure == path
			b.pressed.connect(use_preset.bind(path))
		return
	var info: Dictionary = {}
	for s: Dictionary in slot_list():
		if s["slot"] == slot:
			info = s
	if slot in GARB_SLOTS:
		_garb_grid(slot)
		return
	var title := String(info.get("title", ""))
	heading.text = slot.capitalize() if title.to_lower() == slot else "%s: %s" % [slot.capitalize(), title]  # the title only when it says more
	_clear(grid)
	var group := ButtonGroup.new()
	var is_piece: bool = info.get("piece", true)
	var now := holding(slot)
	var cur := String(doll.spec().get(slot, ""))  # an anchored slot's part as the figure shows it (its spec's own, or one picked)
	var none: Button = null
	if slot not in KEEP:  # a piece slot left empty shows what the figure wears under it; an anchored one shows nothing there
		none = _cell("None" if not is_piece else "Own", null, group)
		if is_piece:
			none.tooltip_text = "No piece here: what it wears underneath shows"
		none.button_pressed = now == null if is_piece else cur == ""
		none.pressed.connect(pick.bind(slot, null))
	if none and slot in ["hair", "beard"]:  # None: no part and nothing made for the face
		none.button_pressed = none.button_pressed and (doll.spec().get(slot + "_spec", {}) as Dictionary).is_empty()
	var hands := rig == UvFolk.RIG and slot in [FolkItems.MAIN, FolkItems.OFF]
	for p: SpritePart in (FolkItems.options(rig) if hands else UvCatalog.options(rig, slot)):  # a hand: any item (docs/folk/runtime.md)
		var b := _cell(p.shown() if p.title != "" else p.texture.resource_path.get_file().get_basename(), _thumb(slot, p), group)
		b.button_pressed = now == p if is_piece else p.texture.resource_path.trim_prefix("res://") == cur
		b.pressed.connect(pick.bind(slot, p))
		if hands and not FolkItems.fits(doll.spec(), slot, p.texture.resource_path.trim_prefix("res://")):
			b.disabled = true  # greyed out: both hands are on the weapon, or a two-handed item can't go in the off hand (docs/folk/weapons.md)
			b.tooltip_text = "Both hands are on the weapon" if slot == FolkItems.OFF and not FolkGrip.offhand_free(doll.spec()) else "It needs both hands"
	if rig == UvFolk.RIG and slot in ["hair", "beard"]:  # made on the spot for this face, in its hair colour (FolkHair)
		var mine: Dictionary = doll.spec().get(slot + "_spec", {}) if doll.spec().get(slot + "_spec") is Dictionary else {}
		for v: String in (HAIR_STYLES if slot == "hair" else BEARD_LENGTHS):
			var sp := _spec_for(slot, v)
			var b := _cell("%s (made for this face)" % v.capitalize(), _thumb_with(slot, func(t: UvDoll) -> void: _put_spec(t, slot, sp)), group)
			b.tooltip_text = "%s %s, made for this face" % [v.capitalize(), slot]
			b.button_pressed = now == null and cur == "" and String(mine.get("style" if slot == "hair" else "length", "")) == v
			b.pressed.connect(pick_spec.bind(slot, sp))


func _cell(label: String, icon: Texture2D, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.custom_minimum_size = Vector2(THUMB + 4, THUMB + 4)
	if icon:
		b.icon = icon
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = false
	else:
		b.text = label
		b.theme_type_variation = &"SmallButton"
	b.focus_entered.connect(func() -> void: status.text = label)
	b.mouse_entered.connect(func() -> void: status.text = label)
	grid.add_child(b)
	return b


# The figure as it stands, wearing p in slot: one still frame, its cell.
func _thumb(slot: String, p: SpritePart) -> Texture2D:
	return _thumb_with(slot, func(t: UvDoll) -> void: _put(t, slot, p))


# The figure as it stands with a change made to a copy of it (how): one still frame, its cell (the head close up for a head slot).
func _thumb_with(slot: String, how: Callable) -> Texture2D:
	var t := doll.copy()  # every field of the look, exactly (a copy through to_dict would drop what a save can't name)
	how.call(t)
	var img := _still(t)
	if slot in HEAD_SLOTS:  # what is chosen is the head: its crop, twice the size, not a whole figure shrunk
		var head := img.get_region(Rect2i(UvDoll.PAD + HEAD_CROP.position.x, HEAD_CROP.position.y, HEAD_CROP.size.x, HEAD_CROP.size.y))
		head.resize(THUMB, THUMB, Image.INTERPOLATE_NEAREST)
		return ImageTexture.create_from_image(head)
	var cell := img.get_region(Rect2i(UvDoll.PAD, 0, THUMB, THUMB))
	return ImageTexture.create_from_image(cell)


# A look standing still: a folk figure as its live tree draws it (FolkRuntime.still; items in either hand and all), else its baked frame.
static func _still(d: UvDoll) -> Image:
	var f := d.spec()
	return FolkRuntime.still(f, UvDoll.PAD) if UvFolk.is_folk(f) and FolkRuntime.live() else d.still()


# Put part p in a doll's slot (null: empty it): a piece replaces the one in its slot; an anchored part replaces its slot's and unbares it.
static func _put(d: UvDoll, slot: String, p: SpritePart) -> void:
	var keep: Array[SpritePart] = []
	for q: SpritePart in d.pieces:
		if q and UvDoll.slot_of(q) != slot:
			keep.append(q)
	if p and slot in [FolkItems.MAIN, FolkItems.OFF] and d.rig_name() == UvFolk.RIG:
		p = FolkItems.in_hand(p, slot)  # either hand takes any item (docs/folk/runtime.md)
	if p:
		keep.append(p)
	d.pieces = keep
	var b: Array[StringName] = []
	for x: StringName in d.bare:
		if x != StringName(slot):
			b.append(x)
	var piece_slot := (UvRig.rig(d.rig_name()).get("slots", {}) as Dictionary).has(slot)
	if not p and not piece_slot:
		b.append(StringName(slot))  # an anchored slot emptied: the spec's own part goes too
	d.bare = b
	if slot in ["hair", "beard"]:
		d.set(slot + "_spec", {})  # a part picked (or none): nothing made for the face over it
	if slot == "helmet" and p and d.rig_name() == UvFolk.RIG:  # a helmet put on: the garb's hat or circlet comes off
		var g := d.garb.duplicate(true)
		g["hat"] = {}
		g["circlet"] = {}
		d.garb = g


func pick(slot: String, p: SpritePart) -> void:
	_put(doll, slot, p)
	status.text = "%s: %s" % [slot.capitalize(), p.shown() if p else "none"]
	if rig == UvFolk.RIG:  # two hands on a weapon and an off-hand item don't go together (docs/folk/weapons.md)
		for s: String in FolkGrip.settled(doll.spec(), slot):
			if s in ["weapon", "offhand"]:
				_put(doll, s, null)
				status.text += " (off hand cleared: both hands on the weapon)" if s == "offhand" else " (weapon cleared: it needs both hands)"
	_changed()


# Hair or a beard made for the figure's own face (FolkHair), in its hair colour: the part in that slot goes.
func pick_spec(slot: String, sp: Dictionary) -> void:
	_put_spec(doll, slot, sp)
	status.text = "%s: %s, made for this face" % [slot.capitalize(), String(sp.get("style", sp.get("length", "")))]
	_changed()


static func _put_spec(d: UvDoll, slot: String, sp: Dictionary) -> void:
	_put(d, slot, null)
	var b: Array[StringName] = []
	for x: StringName in d.bare:
		if x != StringName(slot):
			b.append(x)
	d.bare = b
	d.set(slot + "_spec", sp.duplicate(true))  # (UvDoll.spec drops the spec's own hair or beard part for it)


# A spec for hair style or beard length v, in the hair's colour as the figure shows it (its dye, else its own hair ramp).
func _spec_for(slot: String, v: String) -> Dictionary:
	var f := doll.spec()
	var r: Variant = (f.get("ramps", {}) as Dictionary).get("hair", "")
	var out := {"style": v} if slot == "hair" else {"length": v}
	if v == "long" and slot == "hair":
		out = {"style": "long", "length": "long"}
	if r is String and r != "":
		out["ramp"] = r
	out["seed"] = 1
	return out


# ---- garb: hat and robe grids, their choices and colours

# A garment's config as the figure wears it now: the doll's own, else its spec's ({} for none). kind: hat, robe or circlet.
func garb_cfg(kind: String) -> Dictionary:
	if doll.garb.has(kind):
		return doll.garb[kind]
	var g: Variant = UvFigure.json(UvFigure.res(doll.figure)).get("garb", {})
	return (g as Dictionary).get(kind, {}) if g is Dictionary else {}


# Wear a garment (cfg {} takes it off). A hat takes the circlet off and the other way round, and either takes off a helmet piece.
func pick_garb(kind: String, cfg: Dictionary) -> void:
	_put_garb(doll, kind, cfg)
	status.text = "%s: %s" % [kind.capitalize(), String(cfg.get("id", "made here")) if not cfg.is_empty() else "none"]
	_changed()


static func _put_garb(d: UvDoll, kind: String, cfg: Dictionary) -> void:
	var g := d.garb.duplicate(true)
	g[kind] = cfg.duplicate(true)
	if kind in ["hat", "circlet"]:
		g["circlet" if kind == "hat" else "hat"] = {}
		if not cfg.is_empty():
			var keep: Array[SpritePart] = []
			for q: SpritePart in d.pieces:
				if q and String(q.info().get("slot", q.slot)) != "helmet":
					keep.append(q)
			d.pieces = keep
	d.garb = g


# One choice or colour of a worn garment changed (its key to value): the garment is made anew from its config.
func set_garb(kind: String, key: String, value: Variant) -> void:
	var cfg := garb_cfg(kind).duplicate(true)
	if cfg.is_empty():
		return
	cfg[key] = value
	_put_garb(doll, kind, cfg)
	status.text = "%s %s: %s" % [kind.capitalize(), key.replace("_", " "), str(value)]
	_changed()


# The hat grid (None, each hat sample, each circlet sample) or the robe grid (None, each robe sample), on the figure itself.
func _garb_grid(slot: String) -> void:
	heading.text = "Hat: hats, mitres, caps and circlets" if slot == "hat" else "Robe: wizard, cleric and warlock robes"
	_clear(grid)
	var group := ButtonGroup.new()
	var kinds := ["hat", "circlet"] if slot == "hat" else ["robe"]
	var worn := ""
	for k: String in kinds:
		if not garb_cfg(k).is_empty():
			worn = k
	var none := _cell("None", null, group)
	none.button_pressed = worn == ""
	none.pressed.connect(func() -> void:
		for k: String in kinds:
			_put_garb(doll, k, {})
		status.text = "%s: none" % slot.capitalize()
		_changed())
	for k: String in kinds:
		var samples: Dictionary = FolkGarb.samples(k + "s") if FolkGarb.samples(k + "s") is Dictionary else {}
		var names: Array = samples.keys()
		for n: String in names:
			var cfg: Dictionary = (samples[n] as Dictionary).duplicate(true)
			cfg["id"] = n
			var b := _cell("%s %s" % [n.replace("-", " ").capitalize(), k], _thumb_with(slot, func(t: UvDoll) -> void: _put_garb(t, k, cfg)), group)
			b.tooltip_text = "%s: %s" % [k.capitalize(), n.replace("-", " ")]
			b.button_pressed = worn == k and String(garb_cfg(k).get("id", "")) == n
			b.pressed.connect(pick_garb.bind(k, cfg))


# A worn garment's choices (pattern, kind, sleeves, length, hood ...) and colours (cloth, trim, pattern ...): rows over the colours.
func _fill_garb(slot: String) -> void:
	var kinds := ["hat", "circlet"] if slot == "hat" else ["robe"]
	for kind: String in kinds:
		var cfg := garb_cfg(kind)
		if cfg.is_empty():
			continue
		var base: Dictionary = FolkGarb.HAT if kind == "hat" else FolkGarb.ROBE if kind == "robe" else FolkGarb.CIRCLET
		var head := Label.new()
		head.text = "%s: %s" % [kind.capitalize(), String(cfg.get("id", "made here")).replace("-", " ")]
		head.theme_type_variation = &"Small"
		colours.add_child(head)
		var picks := HFlowContainer.new()
		picks.name = "Garb_" + kind
		colours.add_child(picks)
		for pk: Array in GARB_PICKS.get(kind, []):
			var choices: Variant = FolkGarb.samples(String(pk[1]))
			if not choices is Array:
				continue
			var ob := OptionButton.new()
			ob.name = String(pk[0])
			ob.theme_type_variation = &"SmallButton"
			ob.tooltip_text = String(pk[0]).replace("_", " ")
			var now := String(cfg.get(pk[0], base.get(pk[0], "")))
			for c: Variant in choices:
				ob.add_item("%s: %s" % [String(pk[0]).replace("_", " ").capitalize(), String(c)])
				ob.set_item_metadata(ob.item_count - 1, String(c))
				if String(c) == now:
					ob.select(ob.item_count - 1)
			ob.item_selected.connect(func(i: int) -> void: set_garb(kind, String(pk[0]), String(ob.get_item_metadata(i))))
			picks.add_child(ob)
		for ck: String in GARB_COLOURS.get(kind, []):
			var line := HBoxContainer.new()
			line.name = "%s_%s" % [kind, ck]
			colours.add_child(line)
			var l := Label.new()
			l.text = ck.replace("_color", "").replace("_", " ").capitalize()
			l.custom_minimum_size = Vector2(40, 0)
			l.theme_type_variation = &"Small"
			line.add_child(l)
			var wheel := ColorPickerButton.new()
			wheel.name = "Custom"
			wheel.custom_minimum_size = Vector2(18, 10)
			wheel.edit_alpha = false
			var v := String(cfg.get(ck, base.get(ck, "")))
			wheel.color = Color(v) if v.begins_with("#") and Color.html_is_valid(v) else Color.GRAY
			var picker := wheel.get_picker()
			for kv: Array in [["picker_shape", ColorPicker.SHAPE_HSV_WHEEL], ["presets_visible", false], ["can_add_swatches", false],
					["sampler_visible", false], ["color_modes_visible", false], ["sliders_visible", false], ["hex_visible", true], ["edit_alpha", false]]:
				picker.set(kv[0], kv[1])
			line.add_child(wheel)
			var hex := LineEdit.new()
			hex.name = "Hex"
			hex.max_length = 7
			hex.custom_minimum_size = Vector2(46, 0)
			hex.theme_type_variation = &"Small"
			hex.placeholder_text = "#"
			hex.text = v if v.begins_with("#") else ""
			hex.text_submitted.connect(func(t: String) -> void:
				var code := t.strip_edges().trim_prefix("#")
				if Color.html_is_valid(code) and code.length() == 6:
					set_garb(kind, ck, "#" + code.to_lower())
				else:
					status.text = "%s: a hex code is six digits 0-9 and a-f, like #3a7bd5" % ck.capitalize())
			wheel.popup_closed.connect(func() -> void: set_garb(kind, ck, "#" + wheel.color.to_html(false)))  # made anew once the wheel closes
			line.add_child(hex)


# ---- the staff builder (docs/folk/weapons.md "Staff builder"; FolkStaff): a row of choices under a hand's grid, shaft, head, foot, wood,
# metal, gem and what sits in the head (the spell's element, a fixed gem, nothing). Any choice builds the staff (from the one in that hand,
# else the default gnarled crescent) and puts it there: the same staff SoulOps' `staff` words make (staff_spec, _put_staff).
const STAFF_ROWS := ["shaft", "head", "foot", "wood", "metal", "gem", "core"]


# The spec of the staff a hand holds ({} when it holds no staff built from parts).
func staff_spec(slot: String) -> Dictionary:
	var p := holding(slot)
	if p == null and slot == FolkItems.MAIN:
		return FolkStaff.spec_of(doll.spec().get("weapon", ""))
	return FolkStaff.spec_of(UvDoll.part_path(p)) if p else {}


static func _put_staff(d: UvDoll, slot: String, spec: Dictionary) -> SpritePart:
	var p := UvDoll.part_at(FolkStaff.path_of(spec))
	_put(d, slot, p)
	return p


func set_staff(slot: String, key: String, value: String) -> void:
	var s := staff_spec(slot)
	if s.is_empty():
		s = FolkStaff.norm({})
	s[key] = value
	var p := _put_staff(doll, slot, s)
	status.text = "%s: %s" % [slot.capitalize(), p.shown() if p else "staff"]
	for o: String in FolkGrip.settled(doll.spec(), slot):
		if o in ["weapon", "offhand"] and o != slot:
			_put(doll, o, null)
	_changed()


# Made hair's parameters (Jackson, 2027-01-01: "hair with longer / more components based on parameters"): length, curl tightness
# (curly and coily), locks framing the face, the fringe. Only for hair made for this face; each pick remakes it.
func _fill_hair() -> void:
	var hs: Dictionary = doll.spec().get("hair_spec", {}) if doll.spec().get("hair_spec") is Dictionary else {}
	if hs.is_empty() or String(hs.get("style", "")) in ["bald", "buzz"]:
		return
	var s := FolkHair.defaults(hs)
	var head := Label.new()
	head.text = "Hair: %s" % String(hs.get("style", "straight"))
	head.theme_type_variation = &"Small"
	colours.add_child(head)
	var picks := HFlowContainer.new()
	picks.name = "HairParams"
	colours.add_child(picks)
	var curly := String(hs.get("style", "")) in ["curly", "coily"]
	for row: Array in HAIR_ROWS:
		var key := String(row[0])
		if key == "curl" and not curly:
			continue
		var ob := OptionButton.new()
		ob.name = "Hair_" + key
		ob.theme_type_variation = &"SmallButton"
		ob.tooltip_text = "hair " + key
		var now := str(s.get(key, ""))
		if key == "curl":
			now = str(hs.get("curl", {4: "loose", 3: "medium", 2: "tight"}.get(int(s.get("seg_len", 3)), "medium")))
		elif key in ["frame", "fringe", "tail"]:
			now = str(int(s.get(key, 0)))
		for c: Variant in row[1]:
			ob.add_item("%s: %s" % [key.capitalize(), str(c)])
			ob.set_item_metadata(ob.item_count - 1, c)
			if str(c) == now:
				ob.select(ob.item_count - 1)
		ob.item_selected.connect(func(i: int) -> void: set_hair(key, ob.get_item_metadata(i)))
		picks.add_child(ob)


# How much the unit leans on its staff, cane or spear (Jackson, 2027-01-02: "parameters for how reliant a unit is on them"): 0 to 3,
# kept in the doll's params (FolkHold.support_of reads params.support first).
func _fill_support() -> void:
	var ob := OptionButton.new()
	ob.name = "Support"
	ob.theme_type_variation = &"SmallButton"
	ob.tooltip_text = "how much weight the unit puts on its staff, cane or spear"
	var now := FolkHold.support_of(doll.spec())
	for i in 4:
		ob.add_item("Leans on it: %s" % ["no", "a little", "heavily", "fully (frail)"][i])
		ob.set_item_metadata(i, i)
	ob.select(now)
	ob.item_selected.connect(func(i: int) -> void:
		var p := doll.params.duplicate()
		p["support"] = i
		doll.params = p
		status.text = "Leans on it: %d" % i
		_changed())
	colours.add_child(ob)


func set_hair(key: String, value: Variant) -> void:
	var hs: Dictionary = (doll.spec().get("hair_spec", {}) as Dictionary).duplicate(true)
	if hs.is_empty():
		return
	hs[key] = value
	if key == "curl":
		hs.erase("seg_len")
	_put_spec(doll, "hair", hs)
	status.text = "Hair %s: %s" % [key, str(value)]
	_changed()


func _fill_staff(slot: String) -> void:
	var cur := staff_spec(slot)
	var head := Label.new()
	head.text = "Staff: %s" % (FolkStaff.title(cur).trim_suffix(" ??") if not cur.is_empty() else "pick a part to build one")
	head.theme_type_variation = &"Small"
	colours.add_child(head)
	var picks := HFlowContainer.new()
	picks.name = "Staff_" + slot
	colours.add_child(picks)
	var shown := cur if not cur.is_empty() else FolkStaff.norm({})
	for key: String in STAFF_ROWS:
		var ob := OptionButton.new()
		ob.name = key
		ob.theme_type_variation = &"SmallButton"
		ob.tooltip_text = "staff " + key
		for c: Variant in FolkStaff.choices(key):
			ob.add_item("%s: %s" % [key.capitalize(), String(c)])
			ob.set_item_metadata(ob.item_count - 1, String(c))
			if not cur.is_empty() and String(c) == String(shown[key]):
				ob.select(ob.item_count - 1)
		if cur.is_empty():
			ob.select(-1)
		ob.item_selected.connect(func(i: int) -> void: set_staff(slot, key, String(ob.get_item_metadata(i))))
		picks.add_child(ob)


# ---- colours

# A row per material the figure shows: its ramps as swatches, the colour wheel (any colour, hex) and a way back to the figure's own.
func _fill_colours() -> void:
	_clear(colours)
	if category in GARB_SLOTS and rig == UvFolk.RIG:
		_fill_garb(category)
	if category in [FolkItems.MAIN, FolkItems.OFF] and rig == UvFolk.RIG:
		_fill_staff(category)
	if category == "hair" and rig == UvFolk.RIG:
		_fill_hair()
	if category == FolkItems.MAIN and rig == UvFolk.RIG and FolkHold.staff_hand(doll.spec()) != "":
		_fill_support()
	for m in UvCatalog.materials(doll.spec()):
		var line := HBoxContainer.new()
		line.name = m
		colours.add_child(line)
		var l := Label.new()
		l.text = m.capitalize()
		l.custom_minimum_size = Vector2(40, 0)
		l.theme_type_variation = &"Small"
		line.add_child(l)
		var row := HFlowContainer.new()  # swatches, the wheel and the hex field wrap rather than widen the screen
		row.name = "Picks"
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(row)
		for rn in PartData.ramp_names(m):
			var tones := PartData.ramp(m, rn)
			var sw := Button.new()
			sw.name = rn
			sw.custom_minimum_size = Vector2(10, 10)
			var st := StyleBoxFlat.new()
			st.bg_color = tones[tones.size() >> 1] if not tones.is_empty() else Color.GRAY
			st.border_color = Ui.GOLD if String(doll.dye.get(m, "")) == rn else Color(0, 0, 0, 0.6)
			st.set_border_width_all(1)
			for k in ["normal", "hover", "pressed", "focus"]:
				sw.add_theme_stylebox_override(k, st)
			sw.pressed.connect(func() -> void: set_ramp(m, rn))
			sw.focus_entered.connect(func() -> void: status.text = "%s: %s" % [m.capitalize(), rn])  # a pad has no hover: the status line names it
			sw.mouse_entered.connect(func() -> void: status.text = "%s: %s" % [m.capitalize(), rn])
			row.add_child(sw)
		var wheel := ColorPickerButton.new()
		wheel.name = "Custom"
		wheel.custom_minimum_size = Vector2(18, 10)
		wheel.edit_alpha = false
		wheel.color = doll.colors.get(m, _shown(m))
		var picker := wheel.get_picker()
		for kv: Array in [["picker_shape", ColorPicker.SHAPE_HSV_WHEEL], ["presets_visible", false], ["can_add_swatches", false],
				["sampler_visible", false], ["color_modes_visible", false], ["sliders_visible", false], ["hex_visible", true], ["edit_alpha", false]]:
			picker.set(kv[0], kv[1])
		wheel.focus_entered.connect(func() -> void: status.text = "%s: any colour" % m.capitalize())
		row.add_child(wheel)
		var hex := LineEdit.new()  # the colour as #rrggbb, typed or pasted (Enter); the wheel and the field follow each other
		hex.name = "Hex"
		hex.max_length = 7
		hex.custom_minimum_size = Vector2(46, 0)
		hex.theme_type_variation = &"Small"
		hex.placeholder_text = "#"
		if doll.colors.has(m) or doll.dye.has(m):
			hex.text = "#" + wheel.color.to_html(false)  # the colour picked, as a code (the figure's own: nothing to show)
		hex.text_submitted.connect(func(t: String) -> void:
			var code := t.strip_edges().trim_prefix("#")
			if Color.html_is_valid(code) and code.length() == 6:
				wheel.color = Color.html(code)
				set_colour(m, wheel.color)
			else:
				status.text = "%s: a hex code is six digits 0-9 and a-f, like #3a7bd5" % m.capitalize())
		wheel.color_changed.connect(func(c: Color) -> void:
			hex.text = "#" + c.to_html(false)
			set_colour(m, c))
		row.add_child(hex)
		var own := Button.new()
		own.name = "Own"
		own.text = "Own"
		own.theme_type_variation = &"SmallButton"
		own.pressed.connect(func() -> void: set_ramp(m, ""))
		row.add_child(own)


# A material's middle tone as the figure shows it now (the wheel opens on it).
func _shown(m: String) -> Color:
	var r: Variant = doll.spec().get("ramps", {}).get(m)
	if r is String and r != "":
		var t := PartData.ramp(m, r)
		if not t.is_empty():
			return t[t.size() >> 1]
	return Color.GRAY


# A named ramp for a material ("" back to its own colours).
func set_ramp(m: String, ramp: String) -> void:
	doll.colors.erase(m)
	if ramp == "":
		doll.dye.erase(m)
	else:
		doll.dye[m] = ramp
	status.text = "%s: %s" % [m.capitalize(), ramp if ramp else "its own"]
	_changed()


# Any colour for a material: a dye (PartOps.dye_ramp), redrawn once the wheel rests.
func set_colour(m: String, c: Color) -> void:
	doll.dye.erase(m)
	doll.colors[m] = c
	status.text = "%s: #%s" % [m.capitalize(), c.to_html(false)]
	_redraw.start()


# ---- drawing

func _changed() -> void:
	_show()
	if grid and category != "":
		show_slot(category)
	_fill_colours()


# A live effect played over the animation once (the preview of a wince): its steps on the frame showing.
func wince(effect: String) -> void:
	_wince.clear()
	if live_shown():  # on the live tree: the steps laid over what it plays, one a tick (FolkTree.set_fx)
		_fx_steps = (UvFolk.effect(effect).get("steps", []) as Array).duplicate(true)
		status.text = "%s, over the %s" % [effect.replace("_", " ").capitalize(), anim] if not _fx_steps.is_empty() else "Live effects play on folk figures"
		if not _fx_steps.is_empty():
			_tick.start()
		return
	var n := DollLook.resolve(doll.frames(), StringName(anim))
	for step: Dictionary in UvFolk.effect(effect).get("steps", []):
		var tex := doll.live_texture(n, _at, step)
		if not tex:
			status.text = "Live effects play on folk figures"
			return
		var big := tex.get_image()
		big.resize(big.get_width() * zoom, big.get_height() * zoom, Image.INTERPOLATE_NEAREST)
		_wince.append(ImageTexture.create_from_image(big))
	status.text = "%s, over the %s" % [effect.replace("_", " ").capitalize(), anim]
	if not _wince.is_empty():
		preview.texture = _wince.pop_front()
		_tick.start()


# Whether the look plays on the live tree (a folk figure, the live setting on).
func live_shown() -> bool:
	return live != null and live.visible


func _place_live() -> void:
	if live:
		live.scale = Vector2(zoom, zoom)
		var cell := float(THUMB)
		live.position = ((preview.size - Vector2(cell, cell) * zoom) / 2.0).floor()


# The chosen animation, playing: a folk look on its live part tree, any other baked frame by frame.
func _show() -> void:
	_frames.clear()
	var spec := doll.spec() if doll else {}
	if live and UvFolk.is_folk(spec) and FolkRuntime.live():
		if ward:
			spec["guard"] = "ward"
		if guarded_recovery:
			spec["recover_hold"] = "guarded"
		var sig := doll.signature() + ("|ward" if ward else "") + ("|guarded" if guarded_recovery else "")
		if sig != _live_sig:
			_live_sig = sig
			live.build(spec)
		var played := anim
		if anim == "guard_hit":
			played = FolkImpact.name_of(int(hit[0]), int(hit[1]), String(hit[2]))
		elif anim == "guard_break" and String(hit[2]) == "move":
			played = "guard_break@move"  # (the From picker serves the guard break too)
		live.play(played, LIVE_FPS)
		live.visible = true
		_place_live()
		preview.texture = null
		_tick.stop()
		return
	if live:
		live.visible = false
		live.playing = false
		live.set_process(false)
	for img in doll.images_of(anim):
		var big := img.duplicate() as Image
		big.resize(img.get_width() * zoom, img.get_height() * zoom, Image.INTERPOLATE_NEAREST)
		_frames.append(ImageTexture.create_from_image(big))
	_at = 0
	preview.texture = _frames[0] if not _frames.is_empty() else null
	if is_inside_tree() and _frames.size() > 1:
		_tick.start()
	else:
		_tick.stop()


func _step() -> void:
	if live_shown():
		live.set_fx(_fx_steps.pop_front() if not _fx_steps.is_empty() else {})
		if live.fx.is_empty():
			_tick.stop()
		return
	if not _wince.is_empty():
		preview.texture = _wince.pop_front()
		return
	if _frames.is_empty():
		return
	_at = (_at + 1) % _frames.size()
	preview.texture = _frames[_at]


# ---- the look's fate

func randomize_look() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for s: Dictionary in UvCatalog.slots(rig):
		var opts := UvCatalog.options(rig, s["slot"])
		if opts.is_empty():
			continue
		var none := 0 if String(s["slot"]) in KEEP else 1
		var k := rng.randi_range(0, opts.size() - 1 + none)
		_put(doll, s["slot"], opts[k] if k < opts.size() else null)
	doll.colors.clear()
	for m in UvCatalog.materials(doll.spec()):
		var names := PartData.ramp_names(m)
		if not names.is_empty() and rng.randf() < 0.7:
			doll.dye[m] = names[rng.randi_range(0, names.size() - 1)]
	status.text = "A new look"
	_changed()


func reset_look() -> void:
	var d := UvDoll.from_dict(saved)
	if d:
		doll = d
	status.text = "Back to the saved look"
	_changed()


# Into its roster entry (Unit.from_dict dresses it so in every battle), and the save.
func save_look() -> void:
	saved = doll.to_dict()
	if who >= 0 and who < Game.roster.size():
		Game.roster[who]["figure"] = saved.duplicate(true)  # its own copy: the look here and the roster's never share a dictionary
		if travels:
			Save.save()
		status.text = "Saved: %s wears it from the next battle" % Game.roster[who].get("name", "")
	else:
		status.text = "A dev figure has no roster entry: Save doll file keeps it"


# A doll file (res://Dolls/tavern_<n>.tres), only in the editor: a unit scene takes it (python3 Util/unit.py new <id> --doll ...).
func save_doll() -> String:
	var n := 1
	while ResourceLoader.exists("res://Dolls/tavern_%d.tres" % n):
		n += 1
	var path := "res://Dolls/tavern_%d.tres" % n
	var d := UvDoll.from_dict(doll.to_dict())
	var err := ResourceSaver.save(d, path) if travels else OK
	status.text = "Wrote %s" % path if err == OK else "Couldn't write %s (%s)" % [path, error_string(err)]
	return path


func leave() -> void:
	if travels:
		Home.come_back_from(Home.TAVERN)
		get_tree().change_scene_to_file(Home.SCENE)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"cancel") or e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
