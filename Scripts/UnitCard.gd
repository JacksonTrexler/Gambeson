class_name UnitCard
extends VBoxContainer

# The selected unit: portrait, name, what it is, chips for how it stands with the player, an icon
# per effect on it, and a bar per thing that can be made out about it. HUD decides what's known;
# this only lays it out; info_for() (below) is what a card is told.

var _fills := {}  # Color -> StyleBoxFlat, one per bar colour
var face: Label  # a persona's stand-in sprite (";)"), over the portrait in place of its look
var effects: HFlowContainer  # what's timed on it, an icon each: the chips' own row, after them (one row less in the narrow left panel)
const ICON_SIZE := 20  # an item's icon beside its banner (trim_mark), on the character sheet
const HUD_MUTED := Ui.MUTED  # HUD.MUTED (the card does not reach back into the HUD)
const GOLD := Ui.GOLD
const MUTED := Ui.MUTED
const FOE := Ui.FOE
const FRIEND := Ui.FRIEND
const AP_COLOR := Ui.MOVE
const MOVE_COLOR := Color("#b8c0cc")
const SLEEP := Color("#9db4ff")
const RESTLESS := "Restless Dead ??"  # undead and Disturbed (Unit.restless())
const SUSPICION := Color("#b07ae8")  # the suspicion eye (Lens.suspicion_icons())
const SUSPICION_ICON := preload("res://Icons/Effects/suspicion.png")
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


# ---- What a card says (info_for): the dictionary set_info() lays out, built from a unit as a viewer makes it out. The HUD asks it for the selected
# unit; Soulforge's preview asks it for the unit in hand with no battle at all (docs/plans/w98-unitcard.md). Nothing here reads HUD state: whose eyes,
# which battle and which Command are arguments, so any screen that holds a unit can show the one card.

static func info_for(u: Unit, viewer: Unit = null, battle: Battle = null, command: Command = null, views: Variant = null) -> Dictionary:
	if command == null and battle != null:
		command = command_of(battle, viewer)
	return Lens.new(viewer, battle, command, views, u).card(u)


# The Command of viewer's side in battle (its latest, if a battle made more), for a caller that holds no HUD.
static func command_of(battle: Battle, viewer: Unit) -> Command:
	for i in range(battle.commands.size() - 1, -1, -1):
		var c := battle.commands[i]
		if viewer != null and is_instance_valid(c.leader) and c.faction() == viewer.faction:
			return c
	return null


# Who of the side looks when no one is commanding: its leader if it can be, else whoever of the side still stands (null: no one).
static func observer(battle: Battle, command: Command) -> Unit:
	if command == null:
		return null
	if command.leader.is_alive():
		return command.leader
	var allies := battle.members(command.faction())
	return allies[0] if allies else null


# What `viewer` makes out about u (Battle.read()), with a ping's cell where it is sensed though it has moved on (Clairvoyance). The viewer's own card is read
# through the observer; with no one to look, a Read of nothing (net -4).
static func read_as(u: Unit, viewer: Unit, battle: Battle, command: Command) -> Read:
	var o := viewer
	if o == u:
		o = observer(battle, command)
	if o == null or o == u:
		var none := Read.new()
		none.net = -4
		return none if o == null else battle.read(o, u)
	var r := battle.read(o, u)
	var pings := battle.pinged(o.faction)
	if not r.located() and pings.has(u):
		r.cell = pings[u]  # sensed there, though it's since moved on (Clairvoyance): drawn where it was
		r.concealed = true
	return r


# Its portrait: the first frame it is drawn with, else its look (a unit not yet in a scene has no sprite: a builder's).
static func look_of(u: Unit) -> Texture2D:
	if u.sprite != null and u.sprite.sprite_frames != null:
		return u.sprite.sprite_frames.get_frame_texture(&"default", 0)
	return u.look if u.look else (u.role.look if u.role else null)


# The name its side sees: its own (a nick, or its name) where `r` is null (known), else as the viewer reads it ("Something" unread). battle: its stack's count.
static func name_of(u: Unit, battle: Battle, r: Read) -> String:
	if r == null:
		var own := u.nick if u.nick else String(u.name)
		return battle.stack_name(u, own, 3) if battle else own
	return battle.stack_name(u, r.name, r.net) if r.name else "Something"


# Asleep, as far as the viewer can tell: u's own sleep where `r` is null (its side's), else what the read shows (another side's sleep shows only to a close look).
static func sleeps(u: Unit, r: Read) -> bool:
	return u.asleep() if r == null else r.effects.any(func(e: Effect): return e.stat == "sleep")


static func shade(c: Color) -> Color:
	return c.lerp(Color.WHITE, 0.35)  # faction colours, lifted to read on dark panels


static func sentence(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


# What Recovery Endurance's rule has taken off its maxes for good (Unit.burnt): "Burnt -3 HP", one chip a pool.
static func burnt_chips(u: Unit, chips: Array) -> void:
	for pool in u.burnt:
		var what: String = pool.short() if pool is Reserve else ("HP" if pool == &"hp" else ("PW" if u.powered() else "EN"))
		chips.append(["Burnt -%d %s" % [u.burnt[pool], what], FOE])


# Its unease (Anxiety), where its side knows it: the weight it carries and what it costs it, as a chip (Resolve is its status icon, effect_icons()).
static func unease_chips(u: Unit, chips: Array) -> void:
	if u.unease > 0.0:
		chips.append(["Uneasy %s" % Skill.num(snappedf(u.unease, 0.1)), FOE if u.unease >= AnxietyTuning.current().cap * 0.5 else GOLD])


# A primed status (Unit.prime(): a Chant's next skill, a rank up) as a chip with its tags - "Primed ?? Warlock" - a glance for what the next skill
# will be, in place of a two-letter status icon (effect_icons() leaves it out). Its own side's only: a rival's focus is not read off it.
static func primed_chips(u: Unit, chips: Array) -> void:
	for e: Effect in u.timed:
		if e.stat == &"primed":
			chips.append(["%s %s" % [e.name, " ".join(e.tags.map(func(t: StringName) -> String: return String(t).capitalize()))] if not e.tags.is_empty() else e.name, GOLD])


# A keeper's Bond (Unit.bond_points(): its gear and skills tagged bond, F227) and its pet's loyalty rank against what their Bond lets it reach
# (Partners.cap()), as chips on the card of a kept pair where its side knows them.
static func bond_chips(u: Unit, chips: Array) -> void:
	var m := u.mate()
	if m == null:
		return
	if m.keeper == u:
		chips.append(["Bond %s" % Skill.num(u.bond_points()), GOLD])
	else:
		chips.append(["Loyalty %d/%d" % [u.loyalty, Partners.cap(m, u)], GOLD if u.devoted else MUTED])


# Its hearts, if it has any: how many lives it has left, and whether it's down. And whether it's Downed
# (down but not out): the rounds it has left, and for one that fights on (Enmity) the skill uses left
# to it and the melee attack it owes this round.
static func heart_chips(u: Unit, chips: Array) -> void:
	if u.reviving:
		chips.append(["Down", FOE])
	if u.dbno:
		chips.append(["Downed: %d round%s left" % [u.dbno.left, Prep.s(u.dbno.left)], FOE])
		if u.dbno.spare() >= 0:
			chips.append(["%d skill use%s left" % [u.dbno.spare(), Prep.s(u.dbno.spare())], FOE if u.dbno.spare() == 0 else GOLD])
		if u.dbno.rule.melee and not u.dbno.meleed and not u.dbno.fresh:
			chips.append(["Owes a melee attack", GOLD])
	if u.deferred > 0:  # Borrowed Time: death put off, the harms taken in the window waiting to be replayed
		chips.append(["Borrowed time: %d round%s left" % [u.deferred, Prep.s(u.deferred)], FOE if u.deferred == 1 else GOLD])
		if not u.harms.is_empty():
			chips.append(["%d harm%s to replay" % [u.harms.size(), Prep.s(u.harms.size())], FOE])
	if u.lives() > 0:
		chips.append(["%d heart%s left" % [u.lives_left(), Prep.s(u.lives_left())], FOE if u.lives_left() == 0 else GOLD])


# [colour, item name, icon] for each item u wears: the card's equipment, its icon (Item.icon()) with its
# trim as a banner beside it (a clear colour when it has none). The armor in the slots its skills give (Unit.plate_slots())
# follows, named for its slot ("Bulwark (Power Armor)"), worn whether the slot works now or not.
static func worn(u: Unit) -> Array:
	var out := []
	for it: Item in [u.weapon, u.armor, u.trinket]:
		if it:
			out.append([it.trim(), it.name, it.icon()])
	for slot in u.plate_slots():
		var it: Item = u.get(slot)
		if it:
			out.append([it.trim(), "%s (%s)" % [it.name, u.slot_label(slot)], it.icon()])
	return out


# A skill's status mark on a card: its art in Icons/Effects/<skill id>.png when it has any (Dread's eye), else its letters.
static func status_mark(skill: Skill) -> Variant:
	var p := "res://Icons/Effects/%s.png" % skill.resource_path.get_file().get_basename()
	return load(p) if ResourceLoader.exists(p) else skill.mark()


# A condition's two letters on its chip, with the ?? a name made up by an AI still wears ("Ja ??").
static func chip_mark(label: String) -> String:
	return label.left(2) + (" ??" if label.ends_with(" ??") else "")


# " · 2 turns left", " · until it moves", " · until it breaks free", " · 1 turn left, then fading".
static func time_left(a: Unit.Applied) -> String:
	if a.lasting:
		return " · until it breaks free" if a.skill and a.skill.holds() else " · for the rest of the battle"
	if a.until_move and a.turns == 0:
		return " · until it moves"
	return " · %d turn%s left%s" % [a.turns, Prep.s(a.turns), ", then fading" if a.fades and a.rank > 1 else ""]


# "11 · Gambeson", "2 · unarmored", with tagged Defense after: "+2 vs magical".
static func defense_line(u: Unit, shown: Variant = null) -> String:
	var text := "%d" % (u.defense() if shown == null else shown)  # (what it wears is the card's item icons, not repeated here)
	var tagged := u.tagged_defense()
	for t in tagged:
		text += ", %+d vs %s" % [tagged[t], t]
	return text


# The reading card() does: who looks (`viewer`), in which battle, for which Command (its side, its leader, its orders), through the one cache of reads
# (`views`, unit -> Read: the HUD's per-refresh cache, or null). With no battle the unit reads as itself, as its own side knows it.
class Lens extends RefCounted:
	var viewer: Unit
	var battle: Battle
	var command: Command
	var side: Faction  # whose side's eyes: its Command's, else the viewer's, else the unit shown's own
	var views: Variant

	func _init(from: Unit, b: Battle, c: Command, v: Variant = null, subject: Unit = null) -> void:
		viewer = from
		battle = b
		command = c
		views = v
		side = c.faction() if c != null else (from.faction if from != null else (subject.faction if subject != null else null))

	func known(u: Unit) -> bool:
		return u.faction == side

	func read(u: Unit) -> Read:
		if views != null and views.has(u):
			return views[u]
		var r := UnitCard.read_as(u, viewer, battle, command)
		if views != null:
			views[u] = r
		return r

	func name_of(u: Unit) -> String:
		return UnitCard.name_of(u, battle, null if known(u) else read(u))

	func sleeping(u: Unit) -> bool:
		return UnitCard.sleeps(u, null if known(u) else read(u))

	# Whether its Defense can be made out: its own side's, or one it can identify (armor shows).
	func defense_shows(u: Unit) -> bool:
		return known(u) or read(u).defense != null

	func free_ap(u: Unit) -> float:
		return battle.free_ap(u) if battle != null else 0.0

	# u's bonds the leader makes out (Bonds.seen()), as the card and the sheet word them.
	func ties(u: Unit) -> Array:
		var out := []
		if battle == null or command == null:
			return out
		var by: Dictionary = {}  # rung -> names: one line per rung ("Gets on with Fighter, Paladin and Rogue."), not one per pair
		for p: Array in battle.bonds.seen(command.leader, u):
			by[p[1]] = by.get(p[1], []) + [name_of(p[0])]
		for rung: int in by:
			var names: Array = by[rung]
			out.append(Bonds.line(rung, names[0] if names.size() == 1 else "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]))
		return out


	func card(u: Unit) -> Dictionary:
		var info := {look = UnitCard.look_of(u)}
		var own := battle == null or (command != null and u == command.leader)  # the leader (or a unit shown with no battle at all) is read as itself
		var chips := []
		if own:  # it knows itself; everyone else, the side sees as it reads them
			info.name = name_of(u)
			var kind := " ".join([u.race.name if u.race else "", u.role.name if u.role else ""]).strip_edges()
			info.sub = kind if kind else ", ".join(u.tags)
			if command != null:
				chips.append(["Leader", GOLD])
			chips.append(["Lv %d" % u.lv(), MUTED])  # a chip of its own, after who it is (the kind under the head is shorter for it)
			if u.asleep():
				chips.append(["Asleep", SLEEP])
			if u.restless():
				chips.append([RESTLESS, FOE])
			if u.bio:  # its own side knows its bio
				for p in u.bio.properties:
					chips.append([p.name, MUTED])
				if u.bio.behaviour:
					chips.append([String(u.bio.behaviour).capitalize(), MUTED])
				for t in u.bio.also:  # the further tempers beside it (a Starman's)
					if t != u.bio.behaviour:
						chips.append([String(t).capitalize(), MUTED])
			UnitCard.heart_chips(u, chips)
			UnitCard.burnt_chips(u, chips)
			UnitCard.unease_chips(u, chips)
			UnitCard.primed_chips(u, chips)
			UnitCard.bond_chips(u, chips)
			var unsure := Perception.hp_unsure(battle, u, u)
			var rows := [["HP", Perception.felt(u, u.hp), Perception.felt(u, u.max_hp), Hue.bar(Unit.HP_COLOR, Hue.states_of(u, &"hp"))]]  # as it makes itself out (Numbed, a suspected illusion); its colour by what raises or cuts its max (Hue)
			for r in u.held_reserves():  # what it runs on first, then a second it holds (Focus)
				rows.append([u.view(r).short(), u.store(r), u.pools()[r], u.view(r).color])
			if u.holds_energy(u.energy):
				rows.append(["PW" if u.powered() else "EN", u.energy, u.max_energy, Unit.POWER_COLOR if u.powered() else Unit.ENERGY_COLOR])
			for pool in ([&"energy"] + u.held_reserves()):  # what a seal holds out of use (Unit.locked)
				if u.locked(pool) > 0:
					rows.append(["LK", "locked %d" % u.locked(pool), null, FOE])
			if u.overcharge > 0:  # Overcharge: the buffer spent before them, while it lasts
				rows.append(["OC", "+%d" % u.overcharge, null, Unit.OVERCHARGE_COLOR])
			rows.append(["RE", "%d/%d" % [u.endurance, u.endurance_max()], null, FOE if u.endurance <= 0 else MUTED])  # Recovery Endurance
			rows.append(["AP", u.ap_left() - free_ap(u), u.full_ap(), AP_COLOR])  # its own: not an interrupt's free pool
			rows.append(["DF", UnitCard.defense_line(u), null, MOVE_COLOR])
			info.rows = rows
			info.hp_doubt = {pale = Perception.pale(battle, u, u), unsure = unsure}
			info.judged = Judgement.own(u).card()
			info.effects = effect_icons(u) + suspicion_icons(u, u.suspicion)
			info.trims = UnitCard.worn(u)
			info.chips = chips
			return info
		var r := read(u)
		info.name = battle.stack_name(u, r.name, r.net) if r.name else ("Looks like a %s" % r.looks if r.looks else "Unknown")
		info.face = r.face
		var doubt := r.mark() == Read.Mark.DOUBT  # a trick it suspects: as if unaffiliated
		info.shape = r.faction == null or doubt
		info.silhouette = r.silhouette()
		var parts: PackedStringArray = []
		if r.role:
			parts.append(r.role.name)
		elif r.looks and r.name:  # its class lost on the observer: how it looks (Bio)
			parts.append(r.looks)
		elif not r.tags.is_empty():
			parts.append(" ".join(r.tags.map(func(t): return String(t).capitalize())))
		if not parts:
			parts.append(UnitCard.sentence(r.hint) if r.hint else ("Kind unknown" if r.name else "Hard to make out"))
		info.sub = " ".join(parts)
		if r.faction == null:
			chips.append(["Unknown", MUTED])
		elif doubt:
			chips.append(["?", MUTED])
		elif r.stance in [&"aggressive", &"passive", &"traitor"]:
			chips.append([String(r.stance).capitalize(), FOE if r.attitude(viewer) == &"avoid" else MUTED])
		elif known(u) and r.faction == side:
			chips.append(["Party", GOLD] if command != null and u in command.party else ["Ally", UnitCard.shade(u.faction.primary)])
		elif r.faction == side:
			chips.append(["Friendly", FRIEND])
		else:
			chips.append(["Enemy", FOE])
		if r.level != null:
			chips.append(["Lv %d" % r.level, MUTED])  # after who it is
		if command != null and command.ours(u):
			UnitCard.burnt_chips(u, chips)
		if known(u):  # its own side's: how uneasy it is, what it is primed for
			UnitCard.unease_chips(u, chips)
			UnitCard.primed_chips(u, chips)
			UnitCard.bond_chips(u, chips)
		for word in r.traits:
			chips.append([word, MUTED])
		if r.restless or (known(u) and u.restless()):  # noticed turning, or its own side knows
			chips.append([RESTLESS, FOE])
		if sleeping(u):
			chips.append(["Asleep", SLEEP])
		elif command != null and known(u) and battle.turn == side and battle.phase == Battle.Phase.TURNS:
			var given: int = command.ordered.get(u, 0)
			if command.can_order(u):
				chips.append(["Takes orders" if given == 0 or u == command.leader else "Ordered %d/%d" % [given, command.order_cap(u)], FRIEND])
			elif given > 0:
				chips.append(["Ordered", MUTED])
			elif not command.under_caps(u):
				chips.append(["Command spent", MUTED])
			else:
				chips.append(["Out of range", MUTED])
		if r.vibe:
			chips.append([r.vibe, MUTED])
		for t in r.also:  # the tempers beside its lead, read as far as its temper is
			if t != r.temper:
				chips.append([String(t).capitalize(), MUTED])
		for p in r.properties:
			chips.append([p.name, MUTED])
		if r.hp != null:
			UnitCard.heart_chips(u, chips)
		var rows := []
		if r.hp != null:
			rows.append(["HP", r.hp, r.max_hp, Hue.bar(Unit.HP_COLOR, Hue.states_of(u, &"hp") if not r.effects.is_empty() else [])])  # what raises or cuts its max shows once its effects are made out
		elif r.healthy != null:
			rows.append(["HP", "Healthy" if r.healthy else "Bloodied", null, Unit.HP_COLOR if r.healthy else FOE])
		else:
			rows.append(["HP", "?", null, MUTED])
		if r.energy != null:
			rows.append(["PW" if u.powered() else "EN", r.energy, null, Unit.POWER_COLOR if u.powered() else Unit.ENERGY_COLOR])
		if command != null and known(u) and command.can_order(u):  # what it has left to follow orders with
			rows.append(["AP", u.ap_left() - free_ap(u), u.full_ap(), AP_COLOR])  # its own: not an interrupt's free pool
		if r.net >= 0:
			rows.append(["DF", UnitCard.defense_line(u, r.defense), null, MOVE_COLOR])
		info.rows = rows
		info.hp_doubt = {pale = r.pale, unsure = r.unsure}
		if not known(u):  # how much of it the viewer makes out, at a glance (Read.eyes()): an ally's own side needs no such signal
			info.eyes = [r.eyes(), r.eyes_doubted()]
		if r.judged:
			info.judged = r.judged.card()
		if not info.silhouette and not info.face and defense_shows(u):  # its gear can be made out
			info.trims = UnitCard.worn(u)
		if known(u):
			info.effects = effect_icons(u, r.effects) + suspicion_icons(u, r.suspects)
			if info.effects.is_empty() and r.affected == true:  # it can tell something's on it, not what
				info.effects = [["?", MUTED, "Something's affecting %s; your side can't make out what" % name_of(u), ""]]
		info.note = "" if r.insight.ends_with("appear otherwise.") else r.insight  # an honest unit goes without saying
		if r.temper:
			info.note = (info.note + "\n" if info.note else "") + "Seems %s." % r.temper
		for line: String in ties(u):  # a bond the leader makes out (an easy wis check: Bonds.seen())
			info.note = (info.note + "\n" if info.note else "") + line
		if r.intention or not r.strategy.is_empty():
			info.note = (info.note + "\n" if info.note else "") + "Intends to %s%s." % [r.intention.to_lower() if r.intention else "fight",
					"; goes for the %s" % " and ".join(r.strategy) if not r.strategy.is_empty() else ""]
		info.chips = chips
		return info


	# [mark, colour, tooltip, roll] for what's timed on u, an icon per skill that put it on (its mark:
	# Clever Disguise's "CD") or per condition (its first letters: "Po"), green if it helps. roll: the
	# roll it was put on with, where the player knows it (roll_known()), else "". only: just these
	# effects (what the side can make out), unless null.
	func effect_icons(u: Unit, only: Variant = null) -> Array:
		var out := []
		var at := {}
		for e: Effect in u.timed:
			if (only != null and e not in only) or e.stat == &"primed":  # a primed status is a chip on the card (_primed_chips)
				continue
			var a: Unit.Applied = u.timed[e]
			var key: Variant = a.skill if a.skill else e.label()
			var line := status_line(u, e, a)
			if key in at:
				out[at[key]][2] += "\n" + line
				continue
			at[key] = out.size()
			var known_roll := a.evaluated and a.roll != 0 and u.faction == side
			var corner := str(a.roll) if known_roll else (str(a.rank) if e.per_rank and a.rank > 1 else "")  # its roll, else the rank a stacking effect has built to (Cadence)
			out.append([UnitCard.status_mark(a.skill) if a.skill else UnitCard.chip_mark(e.label()), FRIEND if e.helps() > 0 else FOE,
					(a.skill.name + "\n" if a.skill else "") + line + ("\nRolled %d" % a.roll if known_roll else ""),
					corner])
		return out


	# One status on u, as the viewer makes it out (Perception.details(): the one gate): its numbers and time left, else its
	# label and what it does in words ("Poison: taking damage over time"), the gist's phrase for it (Gist.effect()).
	func status_line(u: Unit, e: Effect, a: Unit.Applied) -> String:
		if Perception.details(viewer if is_instance_valid(viewer) else null, u):
			return e.describe(a.rank) + UnitCard.time_left(a)
		return "%s: %s" % [e.label(), Glossary.plain(Gist.effect(e, a.rank))]


	# Suspicion (Battle.suspect()) as one utility status, a purple eye, whatever u has grown suspicious of:
	# its tooltip names each unit and tile as u knows it - the name it goes by to u, or how it looks; the
	# ground it seems to be - with the ranks of trickery and concealment u sees through there, and the
	# eye's corner counts them. [] when it suspects nothing (still standing).
	func suspicion_icons(u: Unit, of: Dictionary) -> Array:
		var lines: PackedStringArray = []
		for t: Variant in of:
			var ranks := "%d rank%s" % [of[t], Prep.s(of[t])]
			if t is Vector2i:
				var seen := battle.read(u, t)
				lines.append("%s at %d, %d: sees through %s of what hides there" % [seen.name if seen.name else "The ground", t.x, t.y, ranks])
			elif t.is_alive():
				lines.append("%s: sees through %s of its trickery and concealment" % [known_name(u, t), ranks])
		if lines.is_empty():
			return []
		return [[SUSPICION_ICON, SUSPICION, "Suspicious\n" + "\n".join(lines), str(lines.size()) if lines.size() > 1 else ""]]


	# What o calls t: the name it goes by to o, else how it looks ("a Beautiful Minstrel"), else "Something".
	func known_name(o: Unit, t: Unit) -> String:
		var r := battle.read(o, t)
		return r.name if r.name else ("A %s" % r.looks if r.looks else "Something")
