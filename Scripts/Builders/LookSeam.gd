class_name LookSeam
extends RefCounted

# What Soulforge's Look tab asks of the figure system, and nothing more (docs/plans/forges-requirements.md R62-R65): the body types by name, a unit's body,
# and whether it may have facial hair. PR 8 (modular-units) owns figures, rigs, body-type transforms and the Tavern's dresser; Race and Bio data (w97) own
# the species' default body and its facial-hair rule. Until then these read what is there (Assets/parts/bodies.json, Race.size, Race `body` and
# `beards` when a Race has them, the unit's `beard` tag) and the tab is a thin one.
# A card that lands the dresser adds its panel to `mounts`: each Callable (box: Control, unit: Unit, builder: LookBuilder) puts one into the Look tab's
# body, so mounting it is one line (LookSeam.mounts.append(...)), not a rewrite of the tab.

const BODIES := "res://Assets/parts/bodies.json"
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


# The body a species has by default: its Race's `body` (w97) when it names one, else by its size.
static func default_body(r: Race) -> StringName:
	var named := StringName(str(r.get("body"))) if r and r.get("body") != null else &""
	return named if named != &"" and named != &"<null>" else SIZES.get(r.size if r else 3, &"medium")


# The body a unit has: its doll's, else its species'.
static func body_of(u: Unit) -> StringName:
	if u.doll and "body" in u.doll:
		return u.doll.body
	return default_body(race_of(u))


# Whether the unit's own doll takes a body (a figure of its own, not a shared file).
static func settable(u: Unit) -> bool:
	return u.doll != null and "body" in u.doll and (u.doll.resource_path == "" or u.doll.resource_path.contains("::"))


# Facial hair for a unit: free (its species' rule says so, or it has the `beard` tag: a Fibrous Tonic), open (past the rule, behind the Soulkey), or locked.
static func beard(u: Unit) -> StringName:
	var r := race_of(u)
	if u.has_tag(&"beard") or (r and str(r.get("beards")) == "free"):
		return &"free"
	return &"open" if Expanded.open(&"soulforge") else &"locked"


static func beard_allowed(u: Unit) -> bool:
	return beard(u) != &"locked"
