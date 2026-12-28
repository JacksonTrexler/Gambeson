class_name FogMask
extends RefCounted

# Cell-shaped sight edges on the dual grid (docs/plans/wt2b-art.md), through the ground's own edge masks (TileCompose.masks_v of edge_soft,
# the variant by GroundLayer.mask_variant): where cells of a set meet the rest, the higher value draws through the mask of the corners
# holding it, as a higher terrain laps over a lower one. The fog of war is a picture of a pixel a cell drawn through a shader that does
# this (material(), picture()); the frozen memory of explored ground and the sight clip of layers on the ground (GroundLayer's Over) are tile layers
# of white mask tiles (lay()), so all three meet the seen ground with the same soft edge, never a square. Display only: what a side sees
# (Battle.sight_cells) and Overlay.fog_at read the cells, never these pixels.

const EDGE := "res://Assets/tiles/parts/edge_soft.tres"  # the mask profile: the ground's default edge

const SHADER := """
shader_type canvas_item;
uniform sampler2D masks : filter_nearest;  // the 16 dual-grid masks side by side, a row per mask variant, white inside (FogMask.masks())
uniform float tile = 32.0;
uniform int variants = 1;  // rows in masks: a display cell picks one by its hash (variants share their border px: seamless)
uniform ivec2 origin = ivec2(0);  // the picture's first cell on the map, so a cell's variant doesn't depend on the picture
uniform int seed = 0;  // GroundLayer.mask_variant's hash seed
uniform int mode = 0;  // 0: the fog (tint, alpha the blended value); 1: white where the value is; 2: white where it isn't
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);

float cell(sampler2D cells, ivec2 c, ivec2 sz) {
	return texelFetch(cells, clamp(c, ivec2(0), sz - ivec2(1)), 0).a;
}

void fragment() {
	ivec2 sz = textureSize(TEXTURE, 0);
	vec2 px = UV * vec2(sz) * tile + vec2(tile * 0.5);  // on the dual grid: half a tile up and left of the cells
	ivec2 d = ivec2(floor(px / tile));
	int t = int(tile);
	ivec2 l = clamp(ivec2(floor(px - vec2(d) * tile)), ivec2(0), ivec2(t - 1));
	float a[4] = float[4](cell(TEXTURE, d + ivec2(-1, -1), sz), cell(TEXTURE, d + ivec2(0, -1), sz), cell(TEXTURE, d + ivec2(-1, 0), sz), cell(TEXTURE, d, sz));
	float v = min(min(a[0], a[1]), min(a[2], a[3]));
	ivec2 g = d + origin;  // the display cell on the map's dual grid: its variant is the ground's (GroundLayer.mask_variant, TileCompose.h3)
	uint h = 2166136261u;
	h = (h ^ uint(seed)) * 16777619u;
	h = (h ^ uint(g.x)) * 16777619u;
	h = (h ^ uint(g.y)) * 16777619u;
	h ^= h >> 15u;
	h *= 739982445u;
	h ^= h >> 12u;
	h *= 695872825u;
	h ^= h >> 15u;
	int row = int(h % uint(variants)) * t;
	for (int k = 0; k < 4; k++) {
		int bits = 0;
		for (int j = 0; j < 4; j++) {
			if (a[j] >= a[k]) {
				bits |= 1 << j;
			}
		}
		if (a[k] > v && texelFetch(masks, ivec2(bits * t + l.x, row + l.y), 0).r > 0.5) {
			v = a[k];
		}
	}
	if (mode == 0) {
		COLOR = vec4(tint.rgb, v);
	} else {
		COLOR = vec4(1.0, 1.0, 1.0, mode == 1 ? v : 1.0 - v);
	}
}
"""

static var _shader: Shader
static var _masks: ImageTexture
static var _clip_tex: ImageTexture


# The 16 masks of the ground's default edge side by side, a row per mask variant (TILE * 16 x TILE * variants), white inside.
static func masks() -> ImageTexture:
	if _masks == null:
		var T := TileCompose.TILE
		var edge: TilePart = load(EDGE)
		var V := TileCompose.mask_variants()
		var img := Image.create_empty(T * 16, T * V, false, Image.FORMAT_L8)
		for v in V:
			for bits in 16:
				var m: PackedByteArray = TileCompose.masks_v(edge, v)[bits]
				for i in T * T:
					if m[i]:
						img.set_pixel(bits * T + i % T, v * T + i / T, Color.WHITE)
		_masks = ImageTexture.create_from_image(img)
	return _masks


# A material drawing a cell picture (a pixel a cell, alpha its value) through the masks: mode 0 the fog (alpha = the cells' shade), 1 white
# where the value is, 2 where it isn't. Not for a clipping parent: clip_children shows a shaded parent (FogMask.lay serves clips).
static func material(mode: int) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter(&"masks", masks())
	m.set_shader_parameter(&"tile", float(TileCompose.TILE))
	m.set_shader_parameter(&"mode", mode)
	m.set_shader_parameter(&"variants", TileCompose.mask_variants())
	m.set_shader_parameter(&"seed", LookTuning.current().ground_seed + 0x51ED)
	return m


# A sprite for a cell picture (a pixel a cell, alpha its value, `tint` its colour) shown through the masks: the fog of war and the weather's darkness and
# haze are each one (Overlay), so every shade of ground meets the next with the ground's soft edge. Fill it with show_picture().
static func picture(n: StringName, tint := Color.BLACK) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = n
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2(TileCompose.TILE, TileCompose.TILE)
	var m := material(0)
	m.set_shader_parameter(&"tint", tint)
	s.material = m
	return s


# Shows `img` (one pixel a cell, from map cell `first`) on picture sprite `s`, its first cell at world `at`; the texture is updated in place when the size holds.
static func show_picture(s: Sprite2D, at: Vector2, first: Vector2i, img: Image) -> void:
	s.position = at
	(s.material as ShaderMaterial).set_shader_parameter(&"origin", first)
	if s.texture is ImageTexture and Vector2i(s.texture.get_size()) == img.get_size():
		(s.texture as ImageTexture).update(img)
	else:
		s.texture = ImageTexture.create_from_image(img)


# --- Clips: clip_children needs the parent's own plain drawing (a shader on it, or a TileMapLayer, whose tiles are child canvas items,
# shows through), so a clip is a Node2D on the dual grid (place it half a tile up and left of the map) drawing white mask tiles.
static func clip_atlas() -> ImageTexture:  # white through the masks at (bits, variant), their complements at (bits, variants + variant)
	if _clip_tex == null:
		var T := TileCompose.TILE
		var V := TileCompose.mask_variants()
		var edge: TilePart = load(EDGE)
		var W := 16 * T
		var px := PackedByteArray()
		px.resize(W * 2 * V * T * 4)
		px.fill(255)
		for v in V:
			for bits in 16:
				var m: PackedByteArray = TileCompose.masks_v(edge, v)[bits]
				for i in T * T:
					var x := bits * T + i % T
					px[((v * T + i / T) * W + x) * 4 + 3] = 255 * m[i]
					px[(((V + v) * T + i / T) * W + x) * 4 + 3] = 255 * (1 - m[i])
		_clip_tex = ImageTexture.create_from_image(Image.create_from_data(W, 2 * V * T, false, Image.FORMAT_RGBA8, px))
	return _clip_tex


class Clip extends Node2D:
	var tiles: Array = []  # [display cell, atlas coords] (FogMask.lay)

	func _init(n: StringName) -> void:
		name = n
		clip_children = CanvasItem.CLIP_CHILDREN_ONLY
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		var T := float(TileCompose.TILE)
		var tex := FogMask.clip_atlas()
		for t: Array in tiles:
			draw_texture_rect_region(tex, Rect2(Vector2(t[0]) * T, Vector2(T, T)), Rect2(Vector2(t[1]) * T, Vector2(T, T)))


# Lays clip `l` for `rect`'s cells: white where the cells in `cells` (or with `negate`, the cells not in it) lie, soft-edged by the masks;
# `invert` draws the complement of that shape instead (the cells in sight as the complement of those out of it, so the shape meets
# a clip of the out-of-sight cells exactly). Every display cell of the rect is laid again, then drawn once.
static func lay(l: Clip, rect: Rect2i, cells: Dictionary, negate := false, invert := false) -> void:
	var V := TileCompose.mask_variants()
	l.tiles.clear()
	for y in range(rect.position.y, rect.end.y + 1):
		for x in range(rect.position.x, rect.end.x + 1):
			var d := Vector2i(x, y)
			var bits := 0
			for k in 4:
				if cells.has(d + GroundLayer.CORNERS[k]) != negate:
					bits |= 1 << k
			if bits != (15 if invert else 0):
				l.tiles.append([d, Vector2i(bits, GroundLayer.mask_variant(d) + (V if invert else 0))])
	l.queue_redraw()
