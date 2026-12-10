class_name StackTuning
extends Resource

# How units ride one another on a tile (Battle.ride(), pop(); Tuning/stack.tres: edit it in the Inspector). The user, 2026-12-10 (F189): "Battlestacks
# spawn riding eachother, one tile may have 5+ enemies on it (usually 1-3)"; "FIFO: books on top of the stack recieve damage. At low health a book may
# 'Pop' themselves from the stack away from attackers and hop onto a stack with less books on it." Any unit with the tag `stacking` rides.
# All guesses until tuned in play (F224: parametize it).
@export var height := 6  # most units on one tile
@export_range(0.0, 1.0, 0.01) var pop_below := 0.4  # a top unit hurt below this share of its max HP may Pop
@export_range(0.0, 1.0, 0.01) var pop_chance := 0.6  # the chance each hurt it does
@export var pop_reach := 5  # tiles a Pop carries it (Command.tiles) to a smaller stack of friends
@export var pop_away := true  # prefers (among equal stacks) the one farthest from its foes

static var _current: StackTuning


static func current() -> StackTuning:
	if _current == null:
		_current = load("res://Tuning/stack.tres")
	return _current
