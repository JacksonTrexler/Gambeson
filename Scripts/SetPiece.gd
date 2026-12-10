class_name SetPiece
extends Resource

# What a tag places (SetPieces.pieces): a set piece (a Locale, with rows or a bare area, put down `count` times) and/or a scatter of one
# ground over `share` of the free tiles, or, with a Locale as well, over `share` of that place's own tiles (a Danger Zone: a place sown with
# traps). A piece answers every tag in `tags`, and a tag may be answered by many pieces.
@export var tags: Array[StringName] = []
@export var locale: Locale  # the set piece: copied and placed clear of the keep-clear points and of other pieces; its tags are the place's
@export var count := Vector2i(1, 1)  # how many copies, least and most
@export var terrain: Terrain  # scattered ground (tagged illusion: laid as an illusion over the ground, Battle.lay_mirage(): the Danger Zone piece's Illusory Spikes)
@export_range(0.0, 1.0, 0.01) var share := 0.0  # of the free tiles (of the place's tiles when `locale` is set)
