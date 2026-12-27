class_name TileLook
extends Resource

# A Terrain's art as data (docs/plans/tileparts.md 2.1): parts bottom-up over exactly one ground, the edge profile it meets
# lower ground with, ramp overrides by slot, and who draws over whom at a transition. TileCompose turns it into pixels
# (Util/tileforge.py is the reference); Terrain.look stays its 1x icon (TileCompose.icon()).

@export var parts: Array[TilePart] = []  # bottom-up; exactly one of kind ground
@export var edge: TilePart  # its edge profile where it lies over lower ground (default: Assets/tiles/parts/edge_soft.tres)
@export var ramps: Dictionary[StringName, StringName] = {}  # slot -> ramp, over the parts' own ("ground": "plant.moss"); a tint is one entry
@export var priority := 0  # at a transition, higher draws over lower (liquids low, raised stone high)
@export var variation := 16  # macro windows used, 1-16: fewer repeats sooner (1: every cell the same)
@export var alpha := 1.0  # laid as a layer (GroundLayer's Over), how opaque it draws over the ground beneath (fog, glass: less); water goes by depth instead (LookTuning over_*)


const EDGE_DEFAULT := "res://Assets/tiles/parts/edge_soft.tres"


# Its edge profile: edge, else the soft default.
func edge_part() -> TilePart:
	return edge if edge else load(EDGE_DEFAULT)


func ground() -> TilePart:
	for p in parts:
		if p and p.kind == &"ground":
			return p
	return null


# Every tag its parts imply (Sheen: wet): merged into its Terrain's tags when saved (2.3).
func tags() -> Array[StringName]:
	var out: Array[StringName] = []
	for p in parts + [edge]:
		for t in (p.tags if p else []):
			if t not in out:
				out.append(t)
	return out


# What tells two looks apart in a transition and a cache: the parts' ids and the ramp overrides. Equal keys draw alike.
func key() -> String:
	var ids := PackedStringArray()
	for p in parts:
		ids.append(String(p.id) if p else "")
	var slots := PackedStringArray()
	for s in ramps:
		slots.append(String(s))
	slots.sort()  # as Strings: StringNames don't sort by letter
	var rs := PackedStringArray()
	for s in slots:
		rs.append("%s=%s" % [s, ramps[StringName(s)]])
	return "%s|%s|%s" % [",".join(ids), String(edge_part().id), ",".join(rs)]


func animated() -> bool:
	for p in parts:
		if p and p.animated():
			return true
	return false
