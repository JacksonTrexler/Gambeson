class_name UnitCard
extends VBoxContainer

# The selected unit: portrait, name, what it is, chips for how it stands with the player, an icon
# per effect on it, and a bar per thing that can be made out about it. HUD decides what's known;
# this only lays it out.

var _fills := {}  # Color -> StyleBoxFlat, one per bar colour
var face: Label  # a persona's stand-in sprite (";)"), over the portrait in place of its look
var effects: HFlowContainer  # what's timed on it, an icon each: the chips' own row, after them (one row less in the narrow left panel)
const ICON_SIZE := 20  # an item's icon beside its banner (trim_mark), on the character sheet
const HUD_MUTED := Ui.MUTED  # HUD.MUTED (the card does not reach back into the HUD)
const CARD_ICON := 10  # on the card: smaller than the sheet's, the banner beside it (three to a row of the left panel)
var trims: HFlowContainer  # an icon per item it wears with its trim banner (Item.trim()), a row of its own under the head, wrapping so none overlaps another or the name block
var note: Label  # an insightful read of how true its presentation is, under the rows
var name_marquee: MarqueeLabel  # the title as the card shows it: a long name scrolls rather than wrapping (title keeps the text, hidden)
var sub_marquee: MarqueeLabel  # ...and the line under the head (its kind: race and class), the same
var _shown: Variant = null  # the info last shown (set_info())

@onready var portrait: TextureRect = $Head/Portrait
@onready var title: Label = $Head/Names/Name
@onready var sub: Label = $Sub  # under the head, the card's whole width (beside the portrait it had 56 px less than "Human Adventurer" needs)
@onready var chips: HFlowContainer = $Chips
@onready var rows: VBoxContainer = $Rows


func _ready() -> void:
	name_marquee = _marquee_for(title)
	sub_marquee = _marquee_for(sub)
	face = Label.new()
	face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	face.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	face.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face.add_theme_font_size_override(&"font_size", Ui.SIZE_LARGE)
	portrait.add_child(face)
	trims = HFlowContainer.new()
	trims.add_theme_constant_override(&"h_separation", 3)
	trims.add_theme_constant_override(&"v_separation", 1)
	add_child(trims)
	move_child(trims, sub_marquee.get_index() + 1)
	effects = chips
	note = Label.new()
	note.theme_type_variation = &"Muted"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(note)


# A MarqueeLabel standing in for `label` (hidden, keeping the text): one line, scrolling when cut rather than wrapping.
func _marquee_for(label: Label) -> MarqueeLabel:
	var m := MarqueeLabel.new()
	m.font = label.get_theme_font(&"font")
	m.font_size = label.get_theme_font_size(&"font_size")
	m.color = label.get_theme_color(&"font_color")
	m.custom_minimum_size.y = m.font.get_height(m.font_size) + 1
	label.get_parent().add_child(m)
	label.get_parent().move_child(m, label.get_index())
	label.visible = false
	return m


# info: {name, sub, look: Texture2D, face: String, shape: bool, chips: [[text, Color]], effects:
# [[mark (text, or a Texture2D drawn in the colour), Color, tooltip, roll]], rows: [[label, value, max, Color]], note: String,
# trims: [[Color, tooltip, icon]] (the items it's seen wearing: an icon each, its trim a banner beside it), eyes: [lit pips, doubted] (a foe's card:
# eye_pips())}. face: text
# standing in for the look (a persona's claimed name). shape: its side can't be told (the card's
# "Unknown" chip says so). silhouette: only a black shape of it shows (Read.silhouette()).
# roll: the roll an effect was put on with, in its icon's top right ("" when unknown). A row whose
# max is null shows its value as text alone. note: a line of prose under the rows (an insightful
# read). No info: nothing selected. The same info again changes nothing, so a tooltip being hovered
# isn't pulled out from under the pointer and its delay (1 s, project settings) isn't restarted.
func set_info(info: Dictionary) -> void:
	if _shown is Dictionary and info == _shown:
		return
	_shown = info.duplicate(true)
	face.text = info.get("face", "")
	portrait.texture = null if face.text else info.get("look")
	portrait.modulate = Color(0.03, 0.03, 0.03) if info.get("silhouette", false) else Color.WHITE
	title.text = info.get("name", "")
	name_marquee.text = title.text
	sub.text = info.get("sub", "Nothing selected")
	sub_marquee.text = sub.text
	for c in chips.get_children() + rows.get_children() + trims.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	for chip in info.get("chips", []):
		var l := Label.new()
		l.theme_type_variation = &"Chip"
		l.text = chip[0]
		l.add_theme_color_override(&"font_color", chip[1])
		chips.add_child(l)
	for t in info.get("trims", []):
		trims.add_child(trim_mark(t[0], t[1], t[2] if t.size() > 2 else null, CARD_ICON))
	for e in info.get("effects", []):
		effects.add_child(_effect(e[0], e[1], e[2], e[3]))
	chips.visible = chips.get_child_count() > 0
	for r in info.get("rows", []):
		rows.add_child(_row(r[0], r[1], r[2], r[3], r[4] if r.size() > 4 else null, r[5] if r.size() > 5 else 0, r[6] if r.size() > 6 else null, info.get("hp_doubt") if r[0] == "HP" else null))
	if info.has("eyes"):
		rows.add_child(eye_pips(info.eyes[0], info.eyes[1]))
		rows.move_child(rows.get_child(-1), 0)
	if info.has("judged"):
		rows.add_child(_judged(info.judged))
	note.text = info.get("note", "")
	note.visible = note.text != ""


# The one glanceable read signal on a foe's card (Read.eyes()): EYES eye pips, `lit` of them bright, a "?" after them when doubted. The tip
# says it in a few words: no second box for what the pips already show.
static func eye_pips(lit: int, doubted: bool) -> Control:
	var h := HBoxContainer.new()
	h.name = "Eyes"
	h.add_theme_constant_override(&"separation", 1)
	h.tooltip_text = "Made out: %d of %d%s" % [lit, Read.EYES, " (doubted)" if doubted else ""]
	h.mouse_filter = MOUSE_FILTER_PASS
	var tex := StatIcons.icon(&"wisdom-eye", [], 8)
	for i in Read.EYES:
		var pip := TextureRect.new()
		pip.name = "Pip%d" % i
		pip.texture = tex
		pip.custom_minimum_size = Vector2(8, 8)
		pip.modulate = Color.WHITE if i < lit else Color(1, 1, 1, 0.2)
		pip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pip.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(pip)
	if doubted:
		var q := Label.new()
		q.name = "Doubt"
		q.theme_type_variation = &"Muted"
		q.text = "?"
		q.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(q)
	return h


# What the card shows of its stats (Judgement.card()): the hexagon, the triad's triangle, or the word or two a poor judge has (chips).
func _judged(card: Dictionary) -> Control:
	var tier: StringName = card.tier
	if tier in [Judgement.WORDS, Judgement.GENERAL]:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override(&"h_separation", 3)
		for w: String in card.words:
			var l := Label.new()
			l.theme_type_variation = &"Chip"
			l.text = w.capitalize()
			l.add_theme_color_override(&"font_color", HUD_MUTED)
			flow.add_child(l)
		return flow
	var hex := StatHexagon.new()
	if tier == Judgement.TRIAD:
		hex.set_triad(card.triad)
	else:
		hex.set_stats(card.stats, card.get("shifts", {}))
	return hex


# An item's trim as a little banner (Item.draw_banner()), its tooltip the item: the unit card, the
# character sheet. A clear colour: an empty space the same size, so rows line up.
# With an icon (Item.icon(), a 32x32 from Icons/Items/), the banner sits beside it, so what's worn reads at a glance.
static func trim_mark(c: Color, tip: String, icon: Texture2D = null, size := ICON_SIZE) -> Control:
	if icon:
		var h := HBoxContainer.new()
		h.add_theme_constant_override(&"separation", 1)
		h.tooltip_text = tip
		h.mouse_filter = MOUSE_FILTER_PASS
		var pic := TextureRect.new()
		pic.texture = icon
		pic.custom_minimum_size = Vector2(size, size)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(pic)
		var b := trim_mark(c, "")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		return h
	var m := Control.new()
	m.custom_minimum_size = Vector2(7, 10)
	m.tooltip_text = tip
	m.mouse_filter = MOUSE_FILTER_PASS
	if c.a > 0.0:
		m.draw.connect(func() -> void: Item.draw_banner(m, Vector2(0.5, 0.5), c, Ui.INK))
	return m


# A wrapping row of items, each an icon with its trim banner (trim_mark()): spoils, any list of loot. named: each as icon, name, then its
# trim banner if it has one (the victory screen: the icon says what kind at a glance, the name which, and a pad has no hover); the banner
# after the name so every chip reads icon-name alike and none leaves a gap where a banner is not.
static func item_row(items: Array, size := CARD_ICON, named := false) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"h_separation", 12 if named else 4)
	for it: Item in items:
		if not named:
			row.add_child(trim_mark(it.trim(), it.name, it.icon(), size))
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override(&"separation", 4)
		h.tooltip_text = it.name
		h.mouse_filter = MOUSE_FILTER_PASS
		if it.icon():
			var pic := TextureRect.new()
			pic.texture = it.icon()
			pic.custom_minimum_size = Vector2(size, size)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pic.mouse_filter = MOUSE_FILTER_IGNORE
			h.add_child(pic)
		var l := Label.new()
		l.text = it.name
		l.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(l)
		if it.trim().a > 0.0:
			var m := trim_mark(it.trim(), "")
			m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(m)
		row.add_child(h)
	return row


# An effect's icon: its mark in its colour, what it does as a tooltip, and the roll it was put on
# with (Self-evaluation) small in the top right.
func _effect(mark: Variant, color: Color, tip: String, roll: String) -> Control:
	var icon := PanelContainer.new()
	icon.add_theme_stylebox_override(&"panel", get_theme_stylebox(&"normal", &"Chip"))
	icon.tooltip_text = tip
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 1)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	icon.add_child(h)
	if mark is Texture2D:  # a status with art of its own (Suspicion's eye: Icons/Effects/)
		var pic := TextureRect.new()
		pic.texture = mark
		pic.modulate = color
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.mouse_filter = MOUSE_FILTER_IGNORE
		h.add_child(pic)
	else:
		var l := Label.new()
		l.text = mark
		l.add_theme_font_size_override(&"font_size", Ui.SIZE_SMALL)
		l.add_theme_color_override(&"font_color", color)
		h.add_child(l)
	if roll:
		var n := Label.new()
		n.text = roll
		n.add_theme_font_size_override(&"font_size", Ui.SIZE_SMALL)
		n.add_theme_color_override(&"font_color", SkillSlot.GOLD)
		n.size_flags_vertical = SIZE_SHRINK_BEGIN
		h.add_child(n)
	return icon


# drain: what a planned action would consume of it (HUD.drain()): a pulsing segment at the end of its
# bar (a Vector2 of (sure, most): a siphon aimed at this unit, HUD.taken_split(): the sure part, then the rest it might take; a row with no bar gets the numbers); "?": it can't be foreseen - the row goes muted and a ? flashes after the number. split: {segments, front} (a row's pools
# side by side, SegmentedBar.set_segments(); the AP row's) - its bar is a SegmentedBar, which draws the drain in its segments.
func _row(label: String, value: Variant, top: Variant, color: Color, drain: Variant = null, on_hit: Variant = 0, split: Variant = null, doubt: Variant = null) -> Control:  # doubt: {pale: HP of Illusion Damage shown as a pale segment, unsure: a ? after its value}
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 3)
	var k := Label.new()
	k.theme_type_variation = &"Muted"
	k.text = label
	k.custom_minimum_size.x = 13
	h.add_child(k)
	if top == null:
		var t := Label.new()
		t.theme_type_variation = &"Muted"
		t.text = str(value)
		t.add_theme_color_override(&"font_color", color)
		h.add_child(t)
		if drain is Vector2:  # a siphon aimed here, no bar to lay its band on: its numbers pulse after the value
			var loss := Label.new()
			loss.theme_type_variation = &"Muted"
			loss.text = "−%s" % (Skill.num(drain.y) if drain.x == drain.y else "%s-%s" % [Skill.num(drain.x), Skill.num(drain.y)])
			loss.name = &"Drain"
			h.add_child(loss)
			_pulse(loss, 0.25)
		return h
	var bar: Control
	if split is Dictionary:
		var seg := SegmentedBar.new()
		var t := HudTuning.current()
		seg.overlap = t.ap_overlap
		seg.soft = t.ap_soft
		seg.shared = t.ap_shared
		seg.border = t.ap_border
		seg.custom_minimum_size = Vector2(0, t.ap_height)
		seg.set_segments(split.segments, split.front)
		bar = seg
	else:
		var plain := ProgressBar.new()
		plain.show_percentage = false
		plain.max_value = maxf(top, 0.001)
		plain.value = value
		plain.custom_minimum_size = Vector2(0, 3)
		plain.size_flags_horizontal = SIZE_EXPAND_FILL
		plain.size_flags_vertical = SIZE_SHRINK_CENTER
		plain.mouse_filter = MOUSE_FILTER_IGNORE
		plain.add_theme_stylebox_override(&"fill", _fill(color))
		if doubt is Dictionary and doubt.get("pale", 0) > 0:
			plain.draw.connect(func() -> void:
				var from := plain.size.x * plain.value / plain.max_value
				plain.draw_rect(Rect2(from, 0.0, minf(plain.size.x * float(doubt.pale) / plain.max_value, plain.size.x - from), plain.size.y), IllusionTuning.current().pale_color))
		bar = plain
	h.add_child(bar)
	var n := Label.new()
	n.theme_type_variation = &"Muted"
	n.text = "%s/%s" % [Perception.marked(Skill.num(value), doubt is Dictionary and doubt.get("unsure", false)), Skill.num(top)]
	n.custom_minimum_size.x = 22
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(n)
	if drain is Vector2 and not split is Dictionary:  # a siphon aimed at this unit: the sure part, then the part it might take on top (Overlay.taken_bands())
		for span: Vector2 in [Vector2(0.0, drain.x), Vector2(drain.x, drain.y)]:
			if span.y > span.x:
				var seg := ColorRect.new()
				seg.color = Color(1, 1, 1, 0.9 if span.x == 0.0 else 0.45)
				seg.mouse_filter = MOUSE_FILTER_IGNORE
				seg.anchor_left = clampf((value - span.y) / maxf(top, 0.001), 0.0, 1.0)
				seg.anchor_right = clampf((value - span.x) / maxf(top, 0.001), 0.0, 1.0)
				seg.anchor_bottom = 1.0
				seg.name = &"Drain" if span.x == 0.0 else &"Maybe"
				bar.add_child(seg)
				_pulse(seg, 0.25)
	elif drain is float or drain is int:
		if not split is Dictionary:
			var seg := ColorRect.new()  # the part about to be spent
			seg.color = Color(1, 1, 1, 0.9)
			seg.mouse_filter = MOUSE_FILTER_IGNORE
			seg.anchor_left = clampf((value - drain) / maxf(top, 0.001), 0.0, 1.0)
			seg.anchor_right = clampf(value / maxf(top, 0.001), 0.0, 1.0)
			seg.anchor_bottom = 1.0
			seg.name = &"Drain"
			bar.add_child(seg)
			_pulse(seg, 0.25)
		if (on_hit is float or on_hit is int) and on_hit > 0:
			var hit := Label.new()  # a refund the roll decides: "on hit: -N"
			hit.theme_type_variation = &"Muted"
			hit.text = "on hit: −%s" % Skill.num(on_hit)
			hit.name = &"OnHit"
			h.add_child(hit)
	elif drain == "?":
		k.modulate = Color(1, 1, 1, 0.55)
		bar.modulate = Color(1, 1, 1, 0.55)
		n.modulate = Color(1, 1, 1, 0.55)
		var q := Label.new()
		q.theme_type_variation = &"Muted"
		q.text = "?"
		q.name = &"Unsure"
		h.add_child(q)
		_pulse(q, 0.1)
	return h


# Flashes a control between full and `low` opacity, for as long as it lives.
func _pulse(c: CanvasItem, low: float) -> void:
	var tw := c.create_tween().set_loops()
	tw.tween_property(c, "modulate:a", low, 0.45)
	tw.tween_property(c, "modulate:a", 1.0, 0.45)


func _fill(c: Color) -> StyleBoxFlat:
	if c not in _fills:
		var box := get_theme_stylebox(&"fill", &"ProgressBar").duplicate() as StyleBoxFlat
		box.bg_color = c
		_fills[c] = box
	return _fills[c]
