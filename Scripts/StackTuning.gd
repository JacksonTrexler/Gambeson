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

# Summoned units arrive with Portitis (Effects/portitis.tres; F242: "con check to overcome Portitis"): helpless until a Con save, rolled as each of its turns begins (Battle._overcome()).
# Guesses (w48-stacks): a standard difficulty, rank 0 (a flat DC).
@export var portitis_difficulty := &"standard"  # the Difficulty rung of that save
@export var portitis_rank := 0  # its rank (0: the rung's flat DC)

# F243 naming: a stack's adjective prefix, by how many ride it (index = count - 1, "Twice" and up; the last word serves any more), and the noun by how well its viewer makes it out
# (Battle.stack_name(): none/rank 0 "Stack", a hint "Battlestack", known "Tome", known well "Book" - a rung is the discovery level, 0 to 3).
@export var count_words: Array[String] = ["Single", "Twice", "Thrice", "Four-fold", "Five-fold", "Six-fold"]
@export var nouns: Array[String] = ["Stack", "Battlestack", "Tome", "Book"]  # by identification level 0..3

static var _current: StackTuning


static func current() -> StackTuning:
	if _current == null:
		_current = load("res://Tuning/stack.tres")
	return _current
