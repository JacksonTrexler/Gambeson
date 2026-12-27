class_name LookTuning
extends Resource

# How the map overlay shades ground (Overlay; Tuning/look.tres): edit it in the Inspector, or live in the Remote scene tree.
# Looks only, none of it touches the rules. Values are as first drawn.
@export var shade_safe := 0.16  # reach shading strength over safe ground
@export var shade_unsure := 0.26  # over unsure ground
@export var shade_bad := 0.45  # over bad ground
@export var fog_unseen := 0.75  # the fog of war's shade over ground the player's side has never seen
@export var fog_explored := 0.0  # and over ground it saw once, out of its sight now
@export var memory_saturation := 0.2  # remembered ground's colour kept (1 full, 0 grey)
@export var dark_shade := 0.3  # darkness darkens ground in sight: black at this alpha per level, capped at dark_max
@export var dark_max := 0.75
@export var haze_shade := 0.18  # fog lays translucent white on ground in sight: this alpha per rank, capped at haze_max
@export var haze_max := 0.6

@export_group("Height")  # ground height (Battle.heights, an Arena's) as shading
@export var height_flat := 3  # the height drawn as is; above it brightens, below it darkens
@export var height_step := 0.07  # alpha of the white (above) or black (below) wash, per level from height_flat
@export var cliff_shade := 0.45  # alpha of the dark line on a tile's edge that drops to a lower neighbour (times the drop, at most cliff_max)
@export var cliff_max := 0.8
@export var overlay_heights := false  # Overlay draws every tile's height wash and cliff lines each frame, as before the Ground layer; off: ground with art has them baked by the composer (a rim and shadow, top-down: tileparts D3), and Overlay draws only tiles without art

@export_group("Ground")  # the dual-grid Ground layer under units (Scripts/Tiles/GroundLayer.gd; docs/plans/wt1-dualgrid.md)
@export var ground_layer := true  # draw terrains with art (Terrain.art) through the Ground layer: blended edges, variation; off: the map's own tiles only
@export var ground_variants := 2  # decal picks a display cell draws from by its hash (more: less repeat, more tiles to compose)
@export var ground_seed := 0  # mixed into the variation hash (never Battle.rng)
@export var ground_glow_fps := 4.0  # frames a second of a glow's pulse (a liquid plays at its part's own fps)
@export var ground_slice_ms := 3.0  # ms of each frame the Ground layer spends composing cells laid out of band (GroundLayer.queue(): the Meadows' chunks) or warming the composer at idle (GroundLayer.prewarm()); the rest waits for the next frame
@export var over_alpha := 0.6  # a layer with art (Flood) drawn on the Over layer: its alpha at depth 1 (docs/plans/wt2-dress.md)
@export var over_step := 0.1  # ...more per depth past 1 (a Flood's rank: deeper reads bluer)
@export var over_max := 0.85  # ...at most

static var _current: LookTuning


static func current() -> LookTuning:
	if _current == null:
		_current = load("res://Tuning/look.tres")
	return _current
