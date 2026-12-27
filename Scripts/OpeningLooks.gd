class_name OpeningLooks
extends Node

# How a map's units look as its battle opens (docs/plans/starnest-scenario.md): data in the scene, by unit node name - an emote it is
# caught in (a folk emote, 76-faces.json: "sleep" loops on), the injuries its figure shows (folk_faces keys: dirt, blood, blood_mouth),
# and a prop it sits in (a LitProp's node name: its sprite moved to the prop's seat). A child of the Battle; looks only, no rule reads
# them, and the battle plays on from there (a blow, a heal or a wake changes them as usual).
#   looks = {"Villager": {"emote": "sleep", "sits_in": "Nest"}, "Random3": {"injury": {"dirt": 2, "blood": 2}}}

@export var looks: Dictionary = {}  # unit node name -> {emote: String, injury: {key: level}, sits_in: a LitProp's node name}

var battle: Battle


func _ready() -> void:
	battle = get_parent() as Battle
	if battle == null:
		return
	if battle.is_node_ready():
		apply.call_deferred()
	else:
		battle.ready.connect(apply.call_deferred, CONNECT_ONE_SHOT)  # (deferred: each unit's live tree is built by then)


func apply() -> void:
	var units := battle.get_node_or_null(^"Units")
	for nm: Variant in looks:
		var u := units.get_node_or_null(NodePath(String(nm))) as Unit if units else null
		if u == null or not u.is_alive():
			continue
		var L: Dictionary = looks[nm]
		if L.get("injury") is Dictionary:
			u.injury = (L["injury"] as Dictionary).duplicate()
			if u.folk_tree:
				u.folk_tree.injure(u.injury)
		var prop := battle.get_node_or_null(NodePath(String(L.get("sits_in", "")))) as LitProp if L.has("sits_in") else null
		if prop and u.sprite:
			u.sprite.global_position += prop.seat() - frame_top_left(u)
		if String(L.get("emote", "")) != "":
			u.wince(StringName(String(L["emote"])))


# The top-left of u's 32 px figure frame in world px (where a tree in the demo stands): its live tree's, else its sprite's cell.
static func frame_top_left(u: Unit) -> Vector2:
	if u.folk_tree and is_instance_valid(u.folk_tree):
		var t := u.folk_tree
		return t.global_position - Vector2(32, 0) if t.scale.x < 0.0 else t.global_position
	return u.global_position - Vector2(16, 16)
