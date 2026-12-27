class_name PersonaBuilder
extends UnitBuilder

# Soulforge's Persona tab: who the unit is past its stats - its Bio (Scripts/Bio.gd: temper, also, adjectives, properties, grudges, fancies, favours, text,
# and what it looks like at a glance), the form laid out as a person thinks of it, and the persona line as a foe reads it, live beside it. It edits the
# unit the Unit tab holds, in the same history: each pick is an event under the bio's path ("bio/behaviour"), titled by what it is ("Temper": "Brave").
# A unit with no bio has none until Persona is pressed (an event, so undo takes it away): ContentCheck wants a look, a side, a temper and an
# appearance of a unit that has one.

const LAYOUT_BIO := [
	"# Seems", &"appearance", &"adjectives", &"properties",
	"# Temper", &"behaviour", &"also", &"ranks",
	"# Feels", &"grudges", &"fancies", &"favours", &"text",
	"# Leans", &"prefers", &"spec", &"divinity", &"clout",
]
const OPS_BIO := {&"behaviour": &"temper", &"also": &"also", &"adjectives": &"adjective", &"properties": &"property", &"clout": &"clout", &"grudges": &"grudge",
		&"fancies": &"fancy", &"appearance": &"appearance"}  # rows a verb owns (SoulOps_unit): their edits are the verb's
const BIO_LABELS := {&"behaviour": "Temper", &"also": "Also", &"favours": "Favours", &"spec": "Spends", &"prefers": "Prefers", &"divinity": "Halo", &"clout": "Standing"}


func lead() -> UnitBuilder:
	var first: Variant = shell.pages[0] if shell and not shell.pages.is_empty() else null
	return first if first is UnitBuilder and first != self else self


func form_target() -> Object:
	return (item as Unit).bio if item else null


func form_options() -> Dictionary:
	return {only = LAYOUT_BIO, open = ["Seems", "Temper", "Feels"], labels = BIO_LABELS, at = "bio/", shown = _shown, ops = OPS_BIO, via = _via,
			enums = {behaviour = [""] + Bio.BEHAVIOURS, spec = [""] + Bio.SPECS}, vocab = vocabularies()}


# The words each tag list of a bio may hold (a Picker over them, nothing typed): `also` the tempers; `favours` the gods (a unit's god ids, tinted by their
# domain tag); `prefers` what Skill.fits() reads: a skill's tags, the postures, the kinds.
static func vocabularies() -> Dictionary:
	var tempers: Array[Catalogue.Entry] = []
	for w in Bio.BEHAVIOURS:
		tempers.append(Catalogue.word_entry(w))
	var gods: Array[Catalogue.Entry] = []
	for g in God.all():
		var e := Catalogue.Entry.new(String(g.id).capitalize(), "", func() -> StringName: return g.id)
		e.id = String(g.id)
		gods.append(e.set_tags([g.tag] if g.tag != &"" else []))
	var leans: Array[Catalogue.Entry] = []
	var seen: Array[StringName] = []
	for w: StringName in Unit.POSTURES + [&"active", &"passive", &"toggle"] + Catalogue.tags():
		if w not in seen:
			seen.append(w)
			leans.append(Catalogue.word_entry(w))
	return {also = tempers, favours = gods, prefers = leans}


func expanded() -> Array[StringName]:
	return []


func extend_form(f: Form) -> void:
	if f.target == null:
		f.add_child(Form.button("Persona", _give))


# The unit has a persona now: a blank bio, as one event.
func _give() -> void:
	history.seal()
	var bio := Bio.new()
	item.bio = bio
	history.record("bio", null, bio, "Persona", ["Added"])
	history.seal()
	_resync()
	_make_form()
	_redraw()
	_autosave_soon()


func draw_preview(box: VBoxContainer) -> void:
	var u: Unit = item
	var head := Form.label(u.nick if u.nick != "" else "Unnamed", &"Title")
	box.add_child(head)
	if u.bio == null:
		box.add_child(Form.label("No persona", &"Muted"))
		return
	_line(box, "As it is", Bio.line(u))
	_line(box, "A foe reads", Bio.line(u, foe_read(u)))
	if not u.shows_adjectives.is_empty() or u.alias_noun != "":  # a persona that fools
		var fooled := foe_read(u)
		fooled.deceived = true
		_line(box, "A fooled foe", Bio.line(u, fooled))


# What a foe that makes it out plainly (a name, a temper, what it is made of) reads of it.
static func foe_read(u: Unit) -> Read:
	var r := Read.new()
	r.name = u.nick if u.nick != "" else "Unit"
	r.temper = u.temper()
	r.properties.assign(u.bio.properties if u.bio else [])
	return r


func _line(box: VBoxContainer, what: String, markup: String) -> void:
	var row := RichTextLabel.new()
	row.bbcode_enabled = true
	row.fit_content = true
	row.scroll_active = false
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.name = what.replace(" ", "")
	row.add_theme_color_override(&"default_color", Ui.MUTED)
	row.text = "[color=#%s]%s[/color]  %s" % [Ui.GOLD.to_html(false), what, Glossary.rich(markup) if markup != "" else "-"]
	box.add_child(row)
