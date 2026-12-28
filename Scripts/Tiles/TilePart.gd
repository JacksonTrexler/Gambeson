class_name TilePart
extends Resource

# One part of a tile's look (docs/plans/tileparts.md 2.1), the folk part's sibling: a TileLook stacks them bottom-up over
# exactly one ground. Shipped parts are Assets/tiles/parts/<id>.tres (Util/tile.py part); a player's live inline in their
# Terrain. Util/tileforge.py is the reference renderer and TileCompose the runtime, held at pixel parity, so a setting
# added here is drawn by both. Every number is a knob; colours come from ramps by slot (Assets/tiles/ramps.json).

const KINDS: Array[StringName] = [&"ground", &"edge", &"decal", &"prop", &"sheen", &"glow", &"liquid", &"cliff", &"drawn"]

@export var id := &""  # its file name (turf -> Assets/tiles/parts/turf.tres); never carries " ??"
@export var name := ""  # shown name ("Turf ??" until a person reviews an AI-made one)
@export var kind := &"ground"  # what it draws: ground, edge, decal, prop, sheen, glow, liquid, cliff, drawn (KINDS)
@export var tags: Array[StringName] = []  # tags it implies on its terrain (Sheen: wet, Glow: light): visuals and rules read the same words (2.3)
@export var slots: Dictionary[StringName, StringName] = {}  # material slot -> ramp ("ground": "plant.turf"); a TileLook's ramps override by slot
@export var noise_seed := 1  # its noise and scatter seed (a hash input: never Battle.rng)

@export_group("Ground")  # the tile's body: a periodic macro texture MACRO x MACRO tiles big, from ramp tones over noise octaves
@export var scale := 8  # noise lattice cells across the macro texture in the first octave (a power of two; more: finer grain)
@export var octaves := 2  # noise octaves, each twice as fine as the last
@export var gain := 0.5  # each octave's weight x the last's
@export var cuts: Array[float] = [0.28, 0.5, 0.75]  # noise levels where the next ramp tone starts (dark to light: len + 1 tones)

@export_group("Edge")  # the profile where this ground meets a lower one: it makes the 16 dual-grid masks (2.4)
@export var rough := 0.22  # how far edge noise pushes the boundary (0: straight marching-squares lines)
@export var lumps := 4  # edge noise lattice cells across a tile (a power of two; more: smaller lumps)
@export var min_island := 3  # despeckle: a patch smaller than this many px, inside a mask and off its border, flips
@export var halo := 0  # 0-256: a look with this edge glows in `colour` by this weight on its own px touching higher ground (a void's rim; 1 px, seamless)
@export var grid := false  # board-game tiles: it covers its own cells exactly, a clean square at the grid line, over any lower look (not just those it bleeds into)
@export var bleeds: Array[StringName] = []  # ground part ids it creeps into (grid edges only): over a lower look on one of these grounds its rough masks spill into that look's cells
@export var bleed := 0.0  # pushes its masks' boundary outward (added to the corner field before the noise): how far a grid edge's creep reaches into what it bleeds into

@export_group("Decal")  # small marks scattered by hash, kept off the cell's edges (pebbles, tufts, cracks)
@export var generator := &"dot"  # dot (a pebble with its shadow), tuft (a blade fan), crack (a short dark line), flake, blade, reed, leaf, thorn, star, bubble
@export var density := 3  # up to this many a tile (the hash picks 0..density)
@export var sprites: Array[Texture2D] = []  # hand-drawn marks used instead of the generator (not drawn by the reference yet)

@export_group("Prop")  # one centred object, visual only unless its tags carry a rule
@export var sprite: Texture2D  # its picture (not drawn by the reference yet: use pattern)
@export var pattern := &""  # a pattern in tiles.json "props" (rows of ramp tones 0-3, "." clear), in its first slot's ramp; centred on the world cell, never past its edges
@export var offset := Vector2i.ZERO  # px from the tile's centre

@export_group("Sheen")  # wet gloss: the ground's own tones pushed one lighter along diagonal streaks (also a liquid's streaks)
@export var strength := 0.5  # share of a streak's pixels lit (0..1)
@export var angle := 45  # streak direction in degrees, a multiple of 45 (no trig: platform-stable)
@export var period := 8  # px between streaks
@export var width := 2  # px a streak is wide

@export_group("Glow")  # emissive specks with a soft halo, pulsing over a few frames (baked; no lights)
@export var glow_level := 1  # 1-3: how many specks and how bright the halo
@export var colour := Color8(240, 230, 150)  # the speck and halo colour (an edge part: its halo's)
@export var pulse_frames := 3  # frames in a pulse (2-4)

@export_group("Liquid")  # animated water, lava or ooze: the ground's tones with streaks moving frame to frame (ocean.gif: 7 frames)
@export var frames := 7  # frames in its loop
@export var fps := 6.0  # frames a second when played as tile animation

@export_group("Cliff")  # the face at a height drop: a lit rim on the high side, a shadow below (south and east, 2.5)
@export var rim := 40  # added to each channel of the high side's edge px
@export var face := 1  # shadow px a height level
@export var shadow := 0.6  # the low side's px x this under the drop

@export_group("Drawn")  # a hand-drawn layer, the pixel canvas's strokes kept as a part, so hand art and parts mix
@export var pixels: Image  # TILE x TILE RGBA; transparent px show what's beneath


# The ramp this part draws slot from, a look's override first: "plant.turf", or "" when neither names one.
func ramp_for(slot: StringName, look_ramps: Dictionary = {}) -> StringName:
	return look_ramps.get(slot, slots.get(slot, &""))


func animated() -> bool:
	return kind == &"liquid" and frames > 1 or kind == &"glow" and pulse_frames > 1
