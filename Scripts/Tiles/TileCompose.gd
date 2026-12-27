class_name TileCompose
extends RefCounted

# Parts -> pixels (docs/plans/tileparts.md 2.1, 2.4), the runtime twin of Util/tileforge.py, held at 0 px parity.
# Seed skeleton: the public signatures sibling cards build on; bodies land in wt1-parts' next commits.

const TILE := 32  # px a tile


# A dual-grid display tile: its four corner looks (TL, TR, BL, BR; null: nothing), the macro window (x, y in 0..MACRO-1),
# a variant picked by cell hash (decals), a 4-bit "corner higher than the lowest" mask, and the animation frame.
static func compose(corners: Array, window := Vector2i.ZERO, variant := 0, heights := 0, frame := 0) -> Image:
	return Image.create_empty(TILE, TILE, false, Image.FORMAT_RGBA8)


# One look filling a whole tile (all four corners the same).
static func full(look: TileLook, window := Vector2i.ZERO, variant := 0, frame := 0) -> Image:
	return compose([look, look, look, look], window, variant, 0, frame)


# The 16 dual-grid masks of an edge profile, bits TL=1 TR=2 BL=4 BR=8: each TILE*TILE bytes, 1 inside.
static func masks(edge: TilePart) -> Array[PackedByteArray]:
	return []


# Its 1x icon, Terrain.look's picture: the full tile at window 0, variant 0, frame 0.
static func icon(look: TileLook) -> ImageTexture:
	return ImageTexture.create_from_image(full(look))
