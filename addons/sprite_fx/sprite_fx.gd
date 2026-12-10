class_name SpriteFX
extends RefCounted

# Helpers: play an effect on a detached copy of a sprite, so the thing it was on can go at once.

# A Sprite2D showing what src (a Sprite2D or AnimatedSprite2D) shows now, at its place, added next to it under `parent`.
static func ghost_of(src: Node2D, parent: Node) -> Sprite2D:
	var g := Sprite2D.new()
	if src is AnimatedSprite2D:
		var a := src as AnimatedSprite2D
		g.texture = a.sprite_frames.get_frame_texture(a.animation, a.frame)
		g.centered = a.centered
		g.flip_h = a.flip_h
	elif src is Sprite2D:
		var s := src as Sprite2D
		g.texture = s.texture
		g.centered = s.centered
		g.flip_h = s.flip_h
		g.region_enabled = s.region_enabled
		g.region_rect = s.region_rect
	g.offset = src.get("offset") if "offset" in src else Vector2.ZERO
	g.modulate = src.modulate
	g.self_modulate = src.self_modulate
	g.z_index = src.z_index
	parent.add_child(g)
	g.global_position = src.global_position
	g.global_scale = src.global_scale
	g.global_rotation = src.global_rotation
	return g


# Plays fx on a ghost of src and frees the ghost when it ends. Returns the ghost.
static func play_on_ghost(fx: SpriteFXEffect, src: Node2D, parent: Node) -> Sprite2D:
	var g := ghost_of(src, parent)
	fx.play(g).finished.connect(g.queue_free)
	return g
