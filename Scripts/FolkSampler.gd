class_name FolkSampler
extends Control

# A sampler of folk figures made by the composed system, as the game plays them (the user, 2026-12-24: "want to see sprites /
# animation samples made using composed system"): random heads (each harvested unit head as its face and hair, a helmet now and
# then), random torsos (robe, plate, chain, gambeson), species and colours, each built into SpriteFrames at run time from poses
# (UvFolk.frames) and played by an AnimatedSprite2D. A seed picks them, so a sample can be shown again. Dev tool: no game rule reads it.

const SCENE := "res://Scenes/folk_sampler.tscn"
const PARTS := "res://Assets/uv/parts/folk/"
const P := "res://Assets/uv/pieces/folk/"
const SCALE := 2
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
			var spr := AnimatedSprite2D.new()
			spr.sprite_frames = UvFolk.frames(fig, &"blade", UvDoll.PAD)
			spr.scale = Vector2(SCALE, SCALE)
			spr.centered = false
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var a: StringName = anims[r % anims.size()]
			spr.play(a if spr.sprite_frames.has_animation(a) else &"idle")
			spr.sprite_frames.set_animation_loop(spr.animation, true)
			node.add_child(spr)
			var l := Label.new()
			l.text = "%s %s" % [fig["species"], fig["_torso"]]
			l.theme_type_variation = &"Small"
			l.position = Vector2(16, 32 * SCALE - 4)
			l.add_theme_font_size_override(&"font_size", 6)
			node.add_child(l)
			units.append({"fig": fig, "node": node, "sprite": spr})
