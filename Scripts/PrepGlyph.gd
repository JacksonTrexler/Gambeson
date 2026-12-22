class_name PrepGlyph
extends Control

# A tiny drawn symbol for the preparation box (PhaseBox): the use it is (study, survey, evaluate, inquire, gossip) and what it is
# spent on (ally, foe, tile, unit). No words: a glyph and a count say it. `dim` greys it (none left).

const SIDE := 11

var glyph := &"":
	set(v):
		glyph = v
		queue_redraw()
var dim := false:
	set(v):
		dim = v
		queue_redraw()


func _init(g: StringName = &"", dimmed := false) -> void:
	glyph = g
	dim = dimmed
	custom_minimum_size = Vector2(SIDE, SIDE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var col := {&"ally": Ui.FRIEND, &"foe": Ui.FOE, &"tile": Ui.MOVE}.get(glyph, Ui.GOLD) as Color
	if glyph == &"unit" or glyph == &"gossip" or glyph == &"evaluate" or glyph == &"inquire" or glyph == &"survey":
		col = Ui.MUTED.lerp(Color.WHITE, 0.4)
	if dim:
		col.a = 0.4
	var c := (size / 2.0).round() + Vector2(0.5, 0.5)
	match glyph:
		&"study":  # the magnifier of the study cursor
			draw_texture_rect(load("res://Icons/UI/study.png"), Rect2(c - Vector2(5.5, 5.5), Vector2(11, 11)), false, Color(1, 1, 1, col.a if dim else 1.0))
		&"foe":
			draw_texture_rect(load("res://Icons/UI/skull.png"), Rect2(c - Vector2(4.5, 4.5), Vector2(9, 9)), false, col)
		&"ally", &"unit":  # head and shoulders
			draw_circle(c + Vector2(0, -2.0), 1.9, col)
			draw_arc(c + Vector2(0, 4.5), 3.8, PI, TAU, 10, col, 1.4)
		&"tile":  # a ground tile: a square cut by a cross
			draw_rect(Rect2(c - Vector2(3.5, 3.5), Vector2(7, 7)), col, false, 1.0)
			draw_line(c + Vector2(0, -3.5), c + Vector2(0, 3.5), col, 1.0)
			draw_line(c + Vector2(-3.5, 0), c + Vector2(3.5, 0), col, 1.0)
		&"survey":  # a sight over the ground: a ring and cross hairs
			draw_arc(c, 2.6, 0.0, TAU, 12, col, 1.0)
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + d * 2.6, c + d * 4.5, col, 1.0)
		&"evaluate":  # a measure: three bars rising
			for i in 3:
				var h := 2.0 + i * 2.0
				draw_rect(Rect2(c.x - 4.0 + i * 3.0, c.y + 4.0 - h, 2.0, h), col)
		&"inquire":  # a question mark
			draw_arc(c + Vector2(0, -1.6), 2.4, PI * 0.9, TAU + PI * 0.45, 10, col, 1.2)
			draw_line(c + Vector2(0.1, 1.0), c + Vector2(0.1, 2.0), col, 1.2)
			draw_circle(c + Vector2(0.1, 4.2), 0.8, col)
		&"gossip":  # a speech bubble
			draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 5.5)), col, false, 1.0)
			draw_line(c + Vector2(-2, 1.5), c + Vector2(-3, 4.0), col, 1.0)
			draw_line(c + Vector2(-3, 4.0), c + Vector2(0, 1.5), col, 1.0)
