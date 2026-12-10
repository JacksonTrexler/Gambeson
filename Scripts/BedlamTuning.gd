class_name BedlamTuning
extends Resource

# The numbers Bedlam runs on (Bedlam; Tuning/bedlam.tres: edit in the Inspector). The user, 2026-12-10: "looking for a sample of high level
# combat. create scenario Bedlam: Highest leaders lead parties of generals. Solo generals have quality equipment, leader generals may
# have 1-6 reports of varying power". Every number is a guess until tuned in play (F185: parametize everything).
@export_group("Field")
@export var size := Vector2i(48, 36)  # the map, tiles
@export_range(0.1, 0.5, 0.01) var spread := 0.34  # how far from the middle each side's party stands, as a share of the map (the sides sit round a ring)
@export var clear := 7  # tiles round a party's anchor kept free of cover
@export_range(0.0, 0.5, 0.01) var rough := 0.07  # the share of the rest that is rough ground (cover)
@export_range(0.0, 0.5, 0.01) var bramble := 0.02  # ...and bramble

@export_group("Parties")
@export var generals := Vector2i(2, 4)  # generals a side's highest leader leads, least and most
@export_range(0.0, 1.0, 0.01) var report_chance := 0.5  # how often a general is a leader general with reports (else solo, in quality gear)
@export_range(0.0, 1.0, 0.01) var leader_report_chance := 1.0  # the same for the highest leader
@export var reports := Vector2i(1, 6)  # a leader general's reports, least and most (the user: 1-6)
@export_range(0.1, 1.0, 0.05) var report_power := 0.5  # a report is at most this share of its general's strength (Army.profile strength), so power varies below it
@export_range(0.1, 1.0, 0.05) var report_level := 0.6  # a class report's level is its general's x this, spread by report_spread
@export_range(0.0, 0.5, 0.05) var report_spread := 0.25  # ...times 1 +- this
@export var gap := 3  # tiles between the generals of a party
@export var back := 2  # tiles behind a general its reports stand, a row each

@export_group("Class units")  # where a side has no unit of its own to draw (Lancin, Nemes): units of a class, readied as an NPC's skills are
@export var roles: Array[StringName] = [&"fighter", &"berserker", &"paladin", &"ranger", &"rogue", &"bard", &"mage", &"wizard", &"sorcerer", &"warlock", &"cleric", &"druid"]
@export var general_level := 14  # their level as generals
@export var level_spread := 2  # +- this
@export var support_roles: Array[StringName] = [&"cleric", &"druid", &"bard"]  # these lean helpful
@export var tempers: Array[StringName] = [&"brave", &"aggressive", &"stoic"]  # the rest draw one of these

@export_group("Gear")  # quality equipment (Item.rarity: common, uncommon, rare, epic, legendary, mythic)
@export var solo_rarity := &"rare"  # a solo general wears at least this, slot by slot, the best the pool has where it has none
@export var leader_rarity := &"uncommon"  # a leader general, and the highest leader
@export var unique_gear := true  # an item goes to one unit while another of as good a tier is left (the pool is thin: one epic weapon), then repeats
@export var gear_slots: Array[StringName] = [&"armor", &"weapon", &"trinket"]

static var _current: BedlamTuning


static func current() -> BedlamTuning:
	if _current == null:
		_current = load("res://Tuning/bedlam.tres")
	return _current
