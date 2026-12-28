class_name LookSeam
extends RefCounted

# What Soulforge's Look tab asks of the figure system, and nothing more (docs/plans/forges-requirements.md R62-R65): the body types by name, a unit's body,
# and whether it may have facial hair. PR 8 (modular-units) owns figures, rigs, body-type transforms and the Tavern's dresser; Race and Bio data (w97) own
# the species' default body and its facial-hair rule (w97: Race `body` and `beards`, Assets/parts/facial_hair.json), and these read them with the unit's `beard` tag
# and the Soulkey, and the figure kinds that have frames for a unit's art.
# A card that lands the dresser adds its panel to `mounts`: each Callable (box: Control, unit: Unit, builder: LookBuilder) puts one into the Look tab's
# body, so mounting it is one line (LookSeam.mounts.append(...)), not a rewrite of the tab.

const BODIES := "res://Assets/parts/bodies.json"
const SPECIES := "res://Assets/parts/species.json"
const FOLK_BODY := {&"lanky": &"tall"}  # bodies.json's word -> the folk rig's (R83); a Race's `body` keeps bodies.json's words
const FACIAL := "res://Assets/parts/facial_hair.json"
const DOLLS := "res://Dolls/"
const STYLES := {&"pose": "Pose sheet", &"prefab": "Prefab doll", &"uv": "UV doll"}  # animation styles: the figure kinds, as Util/anim.py, PrefabDoll and UvDoll make them
const SIZES := {2: &"small", 3: &"medium", 4: &"large"}  # a species' size, as the body it has by default when its Race names none

static var mounts: Array[Callable] = []


# The body types by name, as bodies.json lists them (small, medium, stout, lanky, large).
static func bodies() -> Array[StringName]:
	var out: Array[StringName] = []
	var f := FileAccess.open(BODIES, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	if d is Dictionary and d.get("bodies") is Dictionary:
		for k: String in d.bodies:
			out.append(StringName(k))
	return out


# The species a unit is: its own, else its class's.
static func race_of(u: Unit) -> Race:
	return u.race if u.race else (u.role.race if u.role else null)


# The body a species has by default: its Race's `body` when it names one, else by its size.
static func default_body(r: Race) -> StringName:
	return r.body if r and r.body != &"" else SIZES.get(r.size if r else 3, &"medium")


# The body a unit has: its doll's, else its species'.
static func body_of(u: Unit) -> StringName:
	if u.doll and "body" in u.doll:
		return u.doll.body
	return default_body(race_of(u))


# Whether the unit's own doll takes a body (a figure of its own, not a shared file).
static func settable(u: Unit) -> bool:
	return u.doll != null and "body" in u.doll and (u.doll.resource_path == "" or u.doll.resource_path.contains("::"))


# --- Facial hair (R49-R51, Assets/parts/facial_hair.json)

static func _facial() -> Dictionary:
	var f := FileAccess.open(FACIAL, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	return d if d is Dictionary else {}


# A species by name: its Race file's (dwarf), else its shown name lowercased.
static func species_id(r: Race) -> StringName:
	if r == null:
		return &"*"
	return StringName(r.resource_path.get_file().get_basename() if r.resource_path != "" else r.name.to_lower())


# A unit's presentation, a sprite tag: one it carries, else its figure's (a UV figure's tags), else the table's default (neutral).
static func presentation(u: Unit) -> StringName:
	var t := _facial()
	var all: Array = t.get("presentations", [])
	for p: String in all:
		if u.has_tag(StringName(p)):
			return StringName(p)
	if u.doll is UvDoll:
		var fig := UvFigure.json(UvFigure.res((u.doll as UvDoll).figure))
		for p: String in all:
			if p in fig.get("tags", []):
				return StringName(p)
	return StringName(t.get("default", "neutral"))


# What a species' rule is for a presentation: free or unlock (its Race's own `beards` over the table's row, `*` for a species with none).
static func rule(r: Race, pres: StringName) -> StringName:
	if r and r.beards != "":
		return StringName(r.beards)
	var rows: Dictionary = _facial().get("species", {})
	var row: Dictionary = rows.get(String(species_id(r)), rows.get("*", {}))
	return StringName(row.get(String(pres), "unlock"))


# Facial hair for a unit: free (its species' rule says so for its presentation, or it has the `beard` tag: a Fibrous Tonic), open (past the rule, behind the Soulkey), or locked.
static func beard(u: Unit) -> StringName:
	if u.has_tag(&"beard") or rule(race_of(u), presentation(u)) == &"free":
		return &"free"
	return &"open" if Expanded.open(&"soulforge") else &"locked"


static func beard_allowed(u: Unit) -> bool:
	return beard(u) != &"locked"


# Whether a tag is one the look's table gives (`beard short`, by the species' rule or the Soulkey), so the Unit tab's typed tags can't add or drop it.
static func owns_tag(t: StringName) -> bool:
	return t == &"beard"


# Whether it wears one: the `beard` tag (Properties/bearded.tres puts it on too).
static func bearded(u: Unit) -> bool:
	return u.has_tag(&"beard")


# --- Unlocks (soulforge-2 2.4): one gate for every gated verb

# Whether a unit may take `id` of `kind` (&"species": a Race file name; &"beard": any length): &"free" (the table says so, the unit carries the
# id as a tag, or it's its class's own species), &"open" (past that, behind the Soulkey or in a debug build) or &"locked".
static func unlock(u: Unit, kind: StringName, id: StringName) -> StringName:
	if kind == &"beard":
		return beard(u)
	if kind == &"species":
		var rows: Dictionary = _json(SPECIES).get("species", {})
		var native: StringName = species_id(u.role.race) if u.role and u.role.race else &""
		if str(rows.get(String(id), rows.get("*", "unlock"))) == "free" or u.has_tag(id) or id == native:
			return &"free"
	return &"open" if Expanded.open(&"soulforge") else &"locked"


static func _json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	return d if d is Dictionary else {}


# A body word as a doll takes it: a folk (UV) doll says tall where bodies.json says lanky (R83), and the other way round.
static func body_for(doll: Resource, b: StringName) -> StringName:
	if doll is UvDoll:
		var has := (doll as UvDoll).bodies()
		if String(b) in has:
			return b
		for k: StringName in FOLK_BODY:
			if b == k and String(FOLK_BODY[k]) in has:
				return FOLK_BODY[k]
			if b == FOLK_BODY[k] and String(k) in has:
				return k
		return b
	for k: StringName in FOLK_BODY:
		if b == FOLK_BODY[k]:
			return k
	return b


# --- Animation styles (R44): the figure kinds a unit's art has frames for

# The kind of figure a unit has: a UV doll, a doll of parts (prefab), or a pose sheet (its look and Util/anim.py's frames).
static func style_of(u: Unit) -> StringName:
	return &"uv" if u.doll is UvDoll else &"prefab" if u.doll else &"pose"


# The figure of kind `style` for a unit's art: what it has when that is its kind; else a stock doll of the same art (Dolls/<style>_<stem>.tres, the
# stem the file its scene came from is named after: prefab_duelist and uv_duelist are one art), or a pose sheet's own look; null when there is none
# or it lacks an animation for any of the states a unit plays (anims.json unit_states, resolved as DollLook.resolve does).
static func figure_for(u: Unit, style: StringName, stem := "") -> Variant:
	var fig: Variant = null
	if style == style_of(u):
		fig = u.doll if u.doll else (u.look if u.look else (u.role.look if u.role else null))
	elif style == &"pose":
		fig = u.look if u.look else (u.role.look if u.role else null)
	elif stem != "" and ResourceLoader.exists(DOLLS + "%s_%s.tres" % [style, stem]):
		fig = load(DOLLS + "%s_%s.tres" % [style, stem])
	return fig if fig != null and _frames(u, style, fig) != null else null


# The frames a figure plays, null when some state resolves to nothing.
static func _frames(u: Unit, style: StringName, fig: Variant) -> SpriteFrames:
	var f: SpriteFrames = null
	if fig is Paperdoll:
		f = (fig as Paperdoll).wearing(DollLook.worn(u)).frames()
	elif fig is Texture2D and (fig as Texture2D).resource_path != "":
		var made: String = (fig as Texture2D).resource_path.get_basename() + ".tres"
		f = load(made) as SpriteFrames if ResourceLoader.exists(made) else null
	if f == null:
		return null
	for s: Variant in PartData.unit_states():
		if DollLook.resolve(f, StringName(s)) == &"":
			return null
	return f


# The stem a scene file's art goes by: prefab_duelist.tscn and uv_duelist.tscn are "duelist".
static func stem_of(scene_path: String) -> String:
	var n := scene_path.get_file().get_basename()
	for k: StringName in STYLES:
		n = n.trim_prefix(String(k) + "_")
	return n
