class_name FolkSampler
extends Control

# A sampler of folk figures made by the composed system, as the game plays them (the user, 2026-12-24: "want to see sprites /
# animation samples made using composed system"): random heads (each harvested unit head as its face and hair, a helmet now and
# then), random torsos (robe, plate, chain, gambeson), species and colours, each built into SpriteFrames at run time from poses
# and played as live part trees (FolkTree, docs/folk/runtime.md; baked SpriteFrames when gambeson/folk/live_tree is off). A seed picks them, so a sample can be shown again. Dev tool: no game rule reads it.

const SCENE := "res://Scenes/folk_sampler.tscn"
const PARTS := "res://Assets/uv/parts/folk/"
const P := "res://Assets/uv/pieces/folk/"
const SCALE := 2
const FPS := -1.0  # the live trees' draw rate: each animation's own (FolkRate), keys always drawn, in-betweens between
const TORSOS := {
	"robe": [["robe-long", "shirt-tunic"], ["robe-short", "shirt-tunic", "belt"]],
	"plate": [["cuirass", "pauldrons", "cuisses", "greaves", "gauntlets"], ["cuirass", "tassets", "leg-plate", "vambraces"]],
	"chain": [["mail-shirt", "belt"], ["sellsword-chain", "vambraces"], ["dwarf-mail", "belt"]],
	"gambeson": [["gambeson", "belt"], ["gambeson", "cuisses", "baldric"]],
}
const HELMS := ["res://Assets/uv/parts/humanoid/kettle-helm-ai.png", "res://Assets/uv/parts/humanoid/great-helm-ai.png"]
const WEAPON := "res://Assets/parts-sample/duelist-sword-nne-ai.png"
const DYES := ["shirt", "pants", "boots", "armor", "armor2", "armor3", "accessory"]

@export var seed_value := 1
@export var columns := 6
@export var rows := 3
var anims: Array[StringName] = [&"walk", &"run", &"attack"]  # one per row
@export var moves := false  # each cell plays one of the moves every style plays instead (docs/folk/moves.md: jump, guard, flip ...)
var units: Array = []  # [{fig, sprite, label}]


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("#5a8f3c")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	build()


# Every head harvested from the unit art, as [face, hair] (split by Util/folk.py split-head).
static func heads() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(PARTS):
		if f.ends_with("-face-ai.png") and FileAccess.file_exists(PARTS + f.replace("-face-ai.png", "-hair-ai.png")):
			out.append([PARTS + f, PARTS + f.replace("-face-ai.png", "-hair-ai.png")])
	out.sort()
	return out


# One random folk figure (a figure spec, as Assets/uv/folk/figures has) from rng: torso kind `kind`, or any.
static func figure(rng: RandomNumberGenerator, kind := "") -> Dictionary:
	var kinds: Array = TORSOS.keys()
	if kind == "":
		kind = kinds[rng.randi() % kinds.size()]
	var looks: Array = TORSOS[kind]
	var pieces: Array = looks[rng.randi() % looks.size()]
	var tex: Array = [P + "body-bare-ai.png", P + "pants-trousers-ai.png", P + ("boots-tall-ai.png" if rng.randf() < 0.5 else "boots-low-ai.png")]
	for p: String in pieces:
		tex.append(P + p + "-ai.png")
	var hs := heads()
	var h: Array = hs[rng.randi() % hs.size()]
	var species: Array = (UvFolk.R().get("species", {}) as Dictionary).keys()
	var styles := UvFolk.styles()
	var ramps := {}
	for m: String in DYES:
		var names := PartData.ramp_names(m)
		if not names.is_empty():
			ramps[m] = names[rng.randi() % names.size()]
	var fig := {"rig": "folk", "title": "sample ??", "style": styles[rng.randi() % styles.size()],
		"species": species[rng.randi() % species.size()] if not species.is_empty() else "human",
		"textures": tex, "head": h[0], "hair": h[1], "eyes": "open", "ramps": ramps, "weapon": WEAPON,
		"_torso": kind, "_head": String(h[0]).get_file().trim_suffix("-face-ai.png")}
	if kind == "plate":  # plate reads as metal
		ramps["armor"] = ["steel", "dark"][rng.randi() % 2]
	if kind == "robe":  # a robed caster's belt glows (the radiating tag)
		fig["material_tags"] = {"belt": ["radiating"]}
	var sp: Dictionary = (UvFolk.R().get("species", {}) as Dictionary).get(fig["species"], {})
	fig["body"] = String(sp.get("body", "medium"))
	if rng.randf() < 0.2:
		fig["helmet"] = HELMS[rng.randi() % HELMS.size()]
	return fig


func build() -> void:
	for u: Dictionary in units:
		(u["node"] as Node).queue_free()
	units.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var kinds: Array = TORSOS.keys()
	var cw := (32 + 2 * UvDoll.PAD) * SCALE
	var ch := 32 * SCALE + 12
	for r in rows:
		for c in columns:
			var fig := figure(rng, kinds[(r * columns + c) % kinds.size()])
			var node := Control.new()
			node.position = Vector2(4 + c * (cw - 18), 2 + r * ch)
			add_child(node)
			var a: StringName = anims[r % anims.size()]
			if moves and not FolkMoves.played_names().is_empty():
				a = StringName(String(FolkMoves.played_names()[(r * columns + c) % FolkMoves.played_names().size()]))
			var spr: Node2D
			if FolkRuntime.live():  # its live part tree on its own clock (in-betweens at whole-pixel steps), nothing baked
				var t := FolkTree.new()
				t.repeat = true
				node.add_child(t)
				t.build(fig)
				t.play(String(a), FPS)
				t.position = Vector2(UvDoll.PAD, 0) * SCALE
				spr = t
			else:  # the baked fallback (gambeson/folk/live_tree off)
				var s := AnimatedSprite2D.new()
				s.sprite_frames = UvFolk.frames(fig, &"blade", UvDoll.PAD)
				s.centered = false
				s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				s.play(a if s.sprite_frames.has_animation(a) else &"idle")
				s.sprite_frames.set_animation_loop(s.animation, true)
				node.add_child(s)
				spr = s
			spr.scale = Vector2(SCALE, SCALE)
			var l := Label.new()
			l.text = "%s %s" % [fig["species"], fig["_torso"]]
			l.theme_type_variation = &"Small"
			l.position = Vector2(16, 32 * SCALE - 4)
			l.add_theme_font_size_override(&"font_size", 6)
			node.add_child(l)
			units.append({"fig": fig, "node": node, "sprite": spr})
