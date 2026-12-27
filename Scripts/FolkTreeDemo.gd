class_name FolkTreeDemo
extends Node2D

# The live part tree at work (docs/folk/tree.md): a 6 x 2 grid of FolkTree units, walk, run and attack each at 8 and 24 frames a
# second side by side, so one animation's key poses play at both rates (in-betweens at whole-pixel steps at 24). The bottom row holds
# its heads turned and nudged at run time (FolkTree.hold, tilt_part). Dev tool: no game rule reads it.

const SCENE := "res://Scenes/folk_tree_demo.tscn"
const FIGS := "res://Assets/uv/folk/figures/%s.json"
const SCALE := 2  # in the game's 480 x 270 view (shown 2x or more by the window's integer stretch)
const PAIRS := [["walk", "a-wanderer-ai", "c-dwarf-ai"], ["run", "e-robe-ai", "d-species-ai"], ["attack", "b-wince-ai", "f-robe-short-ai"]]
const RATES := [8.0, 24.0]

@export var manual := false  # stepped by hand (advance), as the capture does
var trees: Array[FolkTree] = []


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#d8d0bf")
	bg.size = Vector2(640, 360)
	bg.z_index = -100
	add_child(bg)
	var title := Label.new()
	title.text = "FolkTree: live parts on joints, key poses + whole-pixel in-betweens"
	title.position = Vector2(8, 2)
	title.add_theme_font_size_override("font_size", 9)
	title.add_theme_color_override("font_color", Color("#2a2620"))
	add_child(title)
	for row in 2:
		for p in PAIRS.size():
			for r in RATES.size():
				var col := p * 2 + r
				var t := FolkTree.new()
				t.build(UvFigure.json(FIGS % PAIRS[p][1 + row]))
				if row == 1:
					t.hold({"turn": 1})  # held over every pose: the head turned a pixel toward the way it faces
					t.tilt_part("head", Vector2i(-1 if PAIRS[p][0] == "run" else 0, 0))  # and nudged back in the run
				t.position = Vector2(8 + col * 78, 22 + row * 122)
				t.scale = Vector2(SCALE, SCALE)
				add_child(t)
				t.play(String(PAIRS[p][0]), float(RATES[r]))
				t.playing = not manual
				t.set_process(not manual)
				trees.append(t)
				var lb := Label.new()
				lb.text = "%s %d fps\n%d frames%s" % [PAIRS[p][0], int(RATES[r]), t.frame_count(), " turn 1" if row == 1 else ""]
				lb.position = Vector2(8 + col * 78, 22 + row * 122 + 32 * SCALE)
				lb.add_theme_color_override("font_color", Color("#2a2620"))
				lb.add_theme_font_size_override("font_size", 8)
				add_child(lb)


func advance(dt: float) -> void:
	for t in trees:
		t.advance(dt)
