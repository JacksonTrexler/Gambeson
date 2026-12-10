class_name ArenaPiece
extends Resource

# What a modifier tag of an Arena places (ArenaTuning.pieces): a set piece (a Locale with rows, put down `count` times), and/or a scatter
# of one ground over `share` of the free tiles. A piece answers every tag in `tags`, and a tag may be answered by many pieces.
@export var tags: Array[StringName] = []
@export var locale: Locale  # the set piece: copied and placed clear of the sides and of other pieces; its tags are the place's
@export var count := Vector2i(1, 1)  # how many copies, least and most
@export var terrain: Terrain  # scattered ground
@export_range(0.0, 1.0, 0.01) var share := 0.0  # of the free tiles
