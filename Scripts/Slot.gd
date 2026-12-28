class_name Slot
extends Resource

# A skill as a particular unit has it: its rank, and whether a toggled passive is on.
static var version := 0  # counts every change to any entry's skill, rank, points or switch: a unit's held effects (Unit._fx_key()) are good only while it stands
@export var skill: Skill:
	set(v):
		if v != skill:
			skill = v
			version += 1
			Unit.changed()
@export var rank := 1:
	set(v):
		if v != rank:
			rank = v
			version += 1
			Unit.changed()
@export var points := -1:  # skill points put into it; -1: what its rank is worth on the even curve (Unit.points_in(), Unit.worth())
	set(v):
		if v != points:
			points = v
			version += 1
			Unit.changed()
@export var on := true:
	set(v):
		if v != on:
			on = v
			version += 1
			Unit.changed()
var from: Item  # the item lending it (Unit.granted()): it can't be ranked, and goes with the item; null: the unit's own
