class_name LookBuilder
extends UnitBuilder

# Soulforge's Look tab, a thin one over LookSeam (R62-R65: PR 8 owns figures and the Tavern's dresser, never a second appearance editor here): the unit's
# sprite and figure (its own fields), its body type by name (the doll's, when it has one of its own: an expanded option, any body for a species), the
# species' default body, whether facial hair is allowed (data only: the species' rule, the `beard` tag), and the sprite as it shows now. A dresser
# lands here as a mount (LookSeam.mounts). Picks are events in the unit's history, titled by their atom ("Body": "Stout").

const LAYOUT_LOOK := ["# Sprite", &"look", &"doll", "# Impression", &"vibe", &"aura"]

var _body: Form


func lead() -> UnitBuilder:
	var first: Variant = shell.pages[0] if shell and not shell.pages.is_empty() else null
	return first if first is UnitBuilder and first != self else self


func form_options() -> Dictionary:
	return {only = LAYOUT_LOOK, open = ["Sprite", "Impression"]}


func expanded() -> Array[StringName]:
	return []


# Body type: a pick of the doll's own, behind the key; a shared doll's or none shows only the name it has.
func extend_form(f: Form) -> void:
	var u: Unit = item
	var box := Form.section(f, "Body", true)
	_body = null
	if LookSeam.settable(u):
		_body = Form.new(u.doll, {only = [&"body"], nested = true, at = "doll/", shown = _shown,
				enums = {body = LookSeam.bodies()}, expanded = [&"body"], unlocked = Expanded.open(forge_id())})
		_body.log = history
		_body.snapshot()
		_body.edited.connect(func(prop: StringName) -> void:
			_changed(prop))
		box.add_child(_body)
	else:
		box.add_child(Form.label(String(LookSeam.body_of(u)).capitalize(), &"Muted"))
	box.add_child(Form.label("Facial hair: %s" % String(LookSeam.beard(u)), &"Muted"))
	for m: Callable in LookSeam.mounts:
		m.call(box, u, self)


func draw_preview(box: VBoxContainer) -> void:
	var u: Unit = item
	var pic := TextureRect.new()
	pic.name = &"Sprite"
	pic.texture = sprite_of(u)
	pic.custom_minimum_size = Vector2(64, 64)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_child(pic)
	box.add_child(Form.label(u.nick if u.nick != "" else "Unnamed", &"Title"))
	var race := LookSeam.race_of(u)
	box.add_child(Form.label("%s, %s body" % [race.name if race else "No species", LookSeam.body_of(u)], &"Muted"))
	box.add_child(Form.label("Facial hair: %s" % LookSeam.beard(u), &"Muted"))


# The sprite as it shows now: the doll's first frame when it has a figure, else its look, its class's look.
static func sprite_of(u: Unit) -> Texture2D:
	if u.doll:
		var frames := DollLook.frames(u)
		for a in frames.get_animation_names():
			if frames.get_frame_count(a) > 0:
				return frames.get_frame_texture(a, 0)
	return u.look if u.look else (u.role.look if u.role else null)
