class_name ForgeShell
extends Control

# One screen for a forge (docs/plans/forges.md 3, R13): a tab strip of Builders, one top bar and one bottom bar shared by them all. A forge is a
# scene of this script with its Builder scripts listed in `builders` (a tab each, made when first shown); the bars (Start from, Name, Save, Add to
# game; Back, Undo, Redo, status, Try it) belong to whichever tab is up, so Start from and Name follow it. LB and RB (or Ctrl+Tab) switch tabs through
# UiFeel's tab actions, which drive the tab strip: nothing here listens for them. Select with LB or RB is ForgeKeys' section step, which UiFeel leaves alone.
# Jump to a tool and back: a Cue field's button opens the Sound Lab over the forge (hosted, as the Crucible hosts it), an icon field's the Icon tab
# (Scripts/Builders/IconBuilder.gd, mounted if the forge doesn't list it); the work is saved first, and the tool's Back returns to the same tab and field.

const SOUND_LAB := "res://Scenes/SoundLab/sound_lab.tscn"
const ICON_BUILDER := "res://Scripts/Builders/IconBuilder.gd"
const BACK_H := 33.0  # the hosted tool's Back button: tall enough to tap

@export var forge: StringName = &""  # the forge's id (skillforge...): what its expanded options ask Expanded.open()
@export var builders: Array[Script] = []  # a Builder script a tab
@export var first_tab := 0  # the tab up when it opens (Worldforge's Map tab for ./gscenario)
@export_file("*.tscn") var back_scene := "res://Scenes/Forges/crucible.tscn"
@export_file("*.tscn") var play_scene := Scenario.ARENA_MAP

static var back_to := ""  # where the next forge opened goes Back to, if not its own back_scene: the place that opened it (Home, the Party screen); taken as it opens

var current: Builder  # the Builder tab that is up, or was last (a tool tab, the icon editor, is not a Builder: it asks `current` whose icon to draw)
var donor: Builder  # the builder whose bars every tab shares
var tabs: TabBar
var head: HBoxContainer  # the tab strip's row: on a phone held wide it also holds the tab's own top bar, so the chrome is two rows, not three
var pages: Array[Control] = []  # a tab's page (a Builder, or a tool like the IconBuilder), null until it is first shown
var lab: Control  # the hosted Sound Lab, while it is open
var column: VBoxContainer
var holder: Control  # where the pages sit
var _away := {}  # where a tool was left from: {tab, prop}
var _over: Control
var chrome: Chrome  # fits the tab strip and the two bars for a finger (touch only)
var share: MenuButton  # the Worldforge's Share menu (Bundle: Export, Import...), on the shared top bar


func _ready() -> void:
	if back_to != "":
		back_scene = back_to
		back_to = ""
	theme = Ui.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Ui.BACKDROP
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.name = &"Frame"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 4)
	add_child(margin)
	column = VBoxContainer.new()
	column.name = &"Column"
	column.add_theme_constant_override(&"separation", 3)
	margin.add_child(column)
	tabs = TabBar.new()
	tabs.name = &"Tabs"
	for script in builders:
		tabs.add_tab(tab_name(script))
		pages.append(null)
	tabs.visible = builders.size() > 1
	first_tab = clampi(first_tab, 0, maxi(builders.size() - 1, 0))
	tabs.current_tab = first_tab
	tabs.tab_changed.connect(_on_tab)
	head = HBoxContainer.new()
	head.name = &"Head"
	head.add_theme_constant_override(&"separation", 3)
	head.add_child(tabs)
	column.add_child(head)
	holder = Control.new()
	holder.name = &"Pages"
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(holder)
	Pad.watch(self, func() -> Control: return self)
	get_viewport().size_changed.connect(_arrange)  # (before the chrome's own: it counts rows after they are made)
	var controls := get_node_or_null(^"/root/Controls")
	if controls:
		controls.changed.connect(_arrange)
	chrome = Chrome.watch(self, _chrome_bars)
	if not builders.is_empty():
		_on_tab(first_tab)


# What the chrome fits: the tab strip, the two shared bars, and a tool tab's own top bar (the icon editor's: Undo, Redo, Save).
func _chrome_bars() -> Array:
	var bars: Array = [tabs]
	if donor:
		bars.append_array([donor.top, donor.bottom])
	for p in pages:
		if p and not p is Builder:
			bars.append(p.get(&"top"))
	return bars


# A tab's word: its script's own (a TAB_NAME const: EffectBuilder's "Status", TerrainBuilder's "Tile"), else its class without "Builder" ("SkillBuilder" -> "Skill").
static func tab_name(script: Script) -> String:
	var own: Variant = script.get_script_constant_map().get("TAB_NAME")
	if own is String:
		return own
	var n := String(script.get_global_name()).trim_suffix("Builder")
	return n if n != "" else script.resource_path.get_file().get_basename().capitalize().trim_suffix(" Builder")


# The tab up is `i`: its builder made if it is the first time, the others hidden, the bars showing it.
func _on_tab(i: int) -> void:
	if i < 0 or i >= builders.size():
		return
	if current:
		current.flush()
	if pages[i] == null:
		var b: Control = builders[i].new()
		if b is Builder:
			b.shell = self
			b.play_scene = play_scene
			b.back_scene = back_scene
			current = b
		else:  # a tool (the icon editor): the forge's own bars stand in for its Back
			b.set(&"embedded", true)
		pages[i] = b
		holder.add_child(b)
	var page := pages[i]
	for p in pages:
		if p:
			p.visible = p == page
	if page is Builder:
		current = page
		_bars(true)
		current.present()
	else:
		_bars(false)
		_open_tool(page)
	chrome.fit()


# A builder's bars are shown (Start from, Name, Save, Add to game; Undo, Redo, Try it); a tool tab has its own, so the shared top bar and the
# bottom bar's all but Back and the status line go while one is up.
func _bars(builder_up: bool) -> void:
	if donor == null:
		return
	donor.top.visible = builder_up
	for b: Control in [donor.undo_button, donor.redo_button, donor.try_button]:
		b.visible = builder_up
	donor.note.visible = builder_up
	_arrange()


# On a phone held wide (the mobile scheme, wider than tall) the tab up's top bar joins the tab strip's row: the strip fills a corner and the bar the
# rest, where a row of their own each would take the height the icon editor's canvas needs (w-forge-landscape-taps, ?975). Anywhere else, and for
# every other tab, a bar is back where it was made.
func _arrange(_arg: Variant = null) -> void:
	if head == null:
		return
	var controls := get_node_or_null(^"/root/Controls")
	var wide: bool = controls != null and controls.scheme == InputScheme.MOBILE and get_viewport_rect().size.x > get_viewport_rect().size.y
	var up: Control = pages[tabs.current_tab] if tabs.current_tab < pages.size() else null
	var tops: Array[Control] = []  # the bars that may stand in the head: the shared top, a tool tab's own
	if donor:
		tops.append(donor.top)
	for p in pages:
		if p and not p is Builder and p.get(&"top"):
			tops.append(p.get(&"top"))
	var want: Control = null
	if wide and up != null:
		want = (donor.top if donor else null) if up is Builder else up.get(&"top")
	for bar in tops:
		if bar == want and bar.get_parent() != head:
			bar.set_meta(&"head_home", [bar.get_parent(), bar.get_index()])
			bar.reparent(head, false)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif bar != want and bar.get_parent() == head:
			var home: Array = bar.get_meta(&"head_home")
			bar.reparent(home[0], false)
			home[0].move_child(bar, home[1])
			bar.size_flags_horizontal = Control.SIZE_FILL
	tabs.clip_tabs = not wide  # (a strip beside a bar keeps all its tabs; alone it fills the row)
	tabs.size_flags_horizontal = Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL


# The tool tab comes up on the icon of what the last Builder tab is making (its Builder.icon_owner()).
func _open_tool(page: Control) -> void:
	var owner: Dictionary = current.icon_owner() if current else {}
	if owner.is_empty():
		if page.has_method(&"clear"):
			page.call(&"clear")
	elif page.has_method(&"open"):
		page.call(&"open", owner.kind, owner.id, owner.tags, owner.mark)


# Switches to tab i (UiFeel's shoulder buttons set the strip itself; this is for the rest).
func select(i: int) -> void:
	if i == tabs.current_tab:
		_on_tab(i)
	else:
		tabs.current_tab = i


# A builder came up and wants bars: the first makes them (the shell places them), the rest share them.
func lend(b: Builder) -> void:
	if donor == null:
		donor = b
		b.make_bars()
		if forge == Bundle.FORGE:
			_share_menu(b.top)
		column.add_child(b.top)
		column.move_child(b.top, head.get_index() + 1)
		column.add_child(b.bottom)
		chrome.fit()
	else:
		b.share(donor)


# Share (wt4-share; wt14-uifix adds the folder form beside each entry): Export writes the tab's published thing and what it depends on as a bundle in Bundle.OUT; Import... reads one
# back into the player's content (Bundle.import_bundle: untrusted, scanned, all or nothing). The same calls as `god bundle`.
func _share_menu(bar: Control) -> void:
	share = MenuButton.new()
	share.name = &"Share"
	share.text = "Share"
	share.flat = false
	share.tooltip_text = "Export or import a world bundle"
	var pop := share.get_popup()
	pop.add_item("Export", 0)
	pop.add_item("Import…", 1)
	pop.add_item("Export folder", 2)  # the diffable form (Bundle.DIR_EXT), as `god bundle export --folder`
	pop.add_item("Import folder…", 3)
	pop.id_pressed.connect(func(id: int) -> void:
		if id == 0:
			export_current()
		elif id == 2:
			export_current(true)
		else:
			open_import(id == 3))
	bar.add_child(share)


# Exports the thing the tab up shows, as published. The bundle's path, or "" (the status line says why).
func export_current(folder := false) -> String:
	var r := Bundle.root_of(current) if current else {}
	if r.is_empty():
		_tell("Not published yet")
		return ""
	var out := Bundle.export_bundle(r.kind, r.id, Bundle.OUT, folder)
	_tell("Exported: %s" % ProjectSettings.globalize_path(out.path) if out.ok else "Not exported: %s" % out.why)
	return str(out.get("path", ""))


func open_import(folder := false) -> void:
	var d := FileDialog.new()
	d.file_mode = FileDialog.FILE_MODE_OPEN_DIR if folder else FileDialog.FILE_MODE_OPEN_FILE
	d.access = FileDialog.ACCESS_FILESYSTEM
	if not folder:
		d.filters = PackedStringArray(["*.%s" % Bundle.EXT])
	DirAccess.make_dir_recursive_absolute(Bundle.OUT)
	d.current_dir = ProjectSettings.globalize_path(Bundle.OUT)
	var chosen := func(p: String) -> void:
		import_from(p)
		d.queue_free()
	d.dir_selected.connect(chosen)
	d.file_selected.connect(chosen)
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered_ratio(0.8)


func import_from(path: String) -> Dictionary:
	var r := Bundle.import_bundle(path)
	if r.ok and current:
		current.present()  # Start from lists the new things
	_tell("Imported: %s" % str(r.root.id).trim_prefix(Content.PREFIX) if r.ok else "Not imported: %s" % r.why)
	return r


func _tell(t: String) -> void:
	if current:
		current.say(t)


# The builder of a tab, made if it hasn't been shown yet.
func page(i: int) -> Control:
	if pages[i] == null:
		var was := tabs.current_tab
		select(i)
		select(was)
	return pages[i]


func back() -> void:
	for b in pages:
		if b:
			b.flush()
	if lab:
		close_lab()
	elif not _away.is_empty() and _away.tab != tabs.current_tab:
		_return()
	elif back_scene and is_inside_tree():
		get_tree().change_scene_to_file(back_scene)


# --- A tool and back

# The tools a field can leave for here: the Sound Lab, and the Icon tab when it exists.
func tools() -> Array:
	var out := [&"sound"]
	if ResourceLoader.exists(ICON_BUILDER):
		out.append(&"icon")
	return out


# The tab of the Icon builder, mounted if the forge doesn't list it (-1 without one).
func icon_tab() -> int:
	if not ResourceLoader.exists(ICON_BUILDER):
		return -1
	for i in builders.size():
		if builders[i].resource_path == ICON_BUILDER:
			return i
	builders.append(load(ICON_BUILDER))
	tabs.add_tab(tab_name(builders[-1]))
	pages.append(null)
	tabs.visible = true
	return builders.size() - 1


# Leaves `from`'s field `prop` for a tool; the tool's Back returns to the same tab and field (everything is saved first).
func jump(from: Builder, tool: StringName, prop: StringName) -> void:
	if lab or tool not in tools():
		return
	_away = {tab = pages.find(from), prop = prop}
	for b in pages:
		if b:
			b.flush()
	match tool:
		&"sound":
			_host(load(SOUND_LAB).instantiate())
		&"icon":
			select(icon_tab())


# Hosts a tool over the forge, a Back button above it.
func _host(tool: Control) -> void:
	_over = ColorRect.new()
	_over.name = &"Hosted"
	_over.color = Ui.BACKDROP
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.add_child(box)
	var out := Button.new()
	out.name = &"Back"
	out.text = "Back"
	out.custom_minimum_size = Vector2(44, BACK_H)
	out.pressed.connect(close_lab)
	var row := HBoxContainer.new()
	row.add_child(out)
	box.add_child(row)
	lab = tool
	tool.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if tool.has_signal(&"closed"):
		tool.connect(&"closed", close_lab)
	box.add_child(tool)
	column.visible = false
	add_child(_over)


# The hosted tool closes; the tab and field it was left from come back.
func close_lab() -> void:
	if lab == null:
		return
	lab = null
	_over.queue_free()
	_over = null
	column.visible = true
	_return()


# Back to the tab and field a tool was left from, the focus on the field.
func _return() -> void:
	var at: Dictionary = _away
	_away = {}
	if at.is_empty():
		return
	select(at.tab)
	var b := pages[at.tab] as Builder
	var f: Control = b.form.fields.get(at.prop) if b and b.form else null
	var c := Pad.first_focus(f) if f else null
	if c:
		c.grab_focus.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if lab and Pad.back(e):
		get_viewport().set_input_as_handled()
		close_lab()
	elif lab == null and current and pages[tabs.current_tab] != current and Pad.back(e):  # (a tool tab: B goes back to where it was left from)
		get_viewport().set_input_as_handled()
		back()
