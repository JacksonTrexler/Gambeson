class_name Bonds
extends RefCounted

# Bonds between units (the user, 2026-11-29: "a fast / 20/80 bond system ... somewhat invisible / subtly indicated and developed
# through the game's progression"). One symmetric number per pair, -MAX..MAX, a rung every STEP (mod(): +-1 a rung). Battle holds
# one (Battle.bonds) and it listens to Battle's own signals, so no skill knows of it:
#   fighting   each side turn two allies who both used a skill there: FIGHT, NEAR_X within NEAR tiles, ADJ_X side by side
#   assist     a skill an ally used on another (a heal, a buff): ASSIST; a heal that lifts it from CLOSE_CALL of its HP or less: SAVE
#   harm       an ally's blow that hurts another: -ASSIST
#   takedown   a foe taken out: its last hitter with each ally that hit it too or stands within NEAR, TAKEDOWN x Difficulty.times()
#              of how the foe's BST compares to the hitter's ("much higher": x2.5)
#   save       brought back from down or dead (Battle.brought_back): SAVE
# Within the reach of a skilled leader (Command.skilled) of their side, gains go FOMENT times as fast; skilled leaders start bonded
# LEAD with those that follow them, and a unit sworn to a side (bearing its tag: Alabaster lancin, Icor nemes) SWORN with each unit
# of that side or bearing that tag (start()). What uses it: Command.cha_for() adds mod() with the leader (or keeper), Assault's step
# aside (AI._make_way) adds it to the check. Seen only as a line on the unit card, by a viewer that passes an easy wis check (seen()).
# A pair of roster units keeps its bond in Game.bonds between battles and in the save. dampen() is the hook for a temporary change
# (Grievance): it counts in of() for its rounds, then lapses, the bond itself untouched.
# A blow on a neutral (aloof) side's unit (Faction.aloof) costs the striker WRONG with it and a share of that with each of its side
# nearby (provoke(); Tuning/neutral.tres). A neutral turns on the striker's side once its bond with one of it is NeutralTuning.limit()
# rungs down, by its temper; so do the rest of its side once enough of them have, all but its individualists (turned(), Battle.grudge()).

const MAX := 100.0
const STEP := 25.0  # a rung: a normal fight moves a pair that fights side by side about half of one
const FIGHT := 1.0
const NEAR := 3  # tiles
const NEAR_X := 1.5
const ADJ_X := 2.0
const ASSIST := 2.0
const TAKEDOWN := 3.0
const SAVE := 8.0  # "huge": about what a takedown of a much stronger foe brings
const CLOSE_CALL := 0.25  # a heal on an ally at this share of its HP or less saves its life
const FOMENT := 1.5
const LEAD := 25.0  # one rung
const SWORN := 50.0  # two

# How the card puts a bond of -3..3 rungs (seen(): never 0).
const BOND_WORDS := ["Can't stand %s.", "At odds with %s.", "Doesn't get on with %s.", "", "Gets on with %s.", "Close to %s.", "Devoted to %s."]

# What a viewer reads of a pair whose bond just moved a rung away from 0 (Battle.bond_shifted -> HUD float): by the new rung, -3..3
# (the user: "hints through emotes"; loving/friendly up, mad/frustrated down). A rung back toward 0 shows nothing.
const EMOTES := ["mad", "mad", "frustrated", "", "friendly", "friendly", "loving"]

var battle: Battle
var _bond: Dictionary[String, float] = {}  # pair key (key()) -> bond
var _damp: Array = []  # [key, amount, until: battle.turns_begun] (dampen())
var _fought: Dictionary[Unit, bool] = {}  # used a skill this side turn
var _hit: Dictionary = {}  # foe -> {unit: true}: who has hurt it
var _taken: Dictionary[Unit, bool] = {}  # foes already counted as taken down
var _turned: Dictionary = {}  # turned() answers, since the last change to a bond: "unit id:faction id" -> bool
var _turned_at := -1  # battle.turns_begun they were asked at (a dampen() lapses with the turns)
var roster: Dictionary[Unit, int] = {}  # a fielded roster unit -> its Game.roster index (Battle._field_party())


func _init(b: Battle) -> void:
	battle = b
	b.used.connect(_on_used)
	b.neutralized.connect(_on_neutralized)
	b.turn_changed.connect(_on_turn)
	b.brought_back.connect(func(u: Unit, by: Unit): add(u, by, SAVE))


# No bonds at all, nothing counted yet (a test's fresh stage).
func clear() -> void:
	_bond.clear()
	_damp.clear()
	_fought.clear()
	_hit.clear()
	_taken.clear()
	_turned.clear()


static func key(a: Unit, c: Unit) -> String:
	var x := a.get_instance_id()
	var y := c.get_instance_id()
	return "%d:%d" % [mini(x, y), maxi(x, y)]


# The bond between a and c, with any dampen() still running; 0 for a unit and itself.
func of(a: Unit, c: Unit) -> float:
	if a == null or c == null or a == c:
		return 0.0
	return of_key(key(a, c))


# Whole rungs of it, toward 0: what coordinating adds (+) or costs (-).
func mod(a: Unit, c: Unit) -> int:
	return int(of(a, c) / STEP)


func set_bond(a: Unit, c: Unit, n: float) -> void:
	if a == null or c == null or a == c:
		return
	_bond[key(a, c)] = clampf(n, -MAX, MAX)
	_turned.clear()
	_keep(a, c)


# n more between a and c; a gain within a skilled leader's reach goes FOMENT times as fast. lead: a's side's leaders(), when the caller found them already.
func add(a: Unit, c: Unit, n: float, lead: Variant = null) -> void:
	if a == null or c == null or a == c or not is_instance_valid(a) or not is_instance_valid(c):
		return
	if n > 0.0 and fomented(a, c, lead):
		n *= FOMENT
	var k := key(a, c)
	var was := int(_bond.get(k, 0.0) / STEP)
	_bond[k] = clampf(_bond.get(k, 0.0) + n, -MAX, MAX)
	_turned.clear()
	_keep(a, c)
	var now := int(_bond[k] / STEP)
	if now != was:
		battle.bond_shifted.emit(a, c, was, now)


# A temporary change to a and c's bond for `rounds` rounds (Grievance: a negative amount). The bond itself is untouched.
func dampen(a: Unit, c: Unit, amount: float, rounds: int) -> void:
	var was := mod(a, c)
	_damp = _damp.filter(func(d: Array): return d[2] > battle.turns_begun)
	_damp.append([key(a, c), amount, battle.turns_begun + rounds * maxi(battle.order.size(), 1)])
	_turned.clear()
	var now := mod(a, c)
	if now != was:  # a rung lost to it shows as an emote like any other shift (the lapse is quiet)
		battle.bond_shifted.emit(a, c, was, now)


# A skilled leader of their side (one of them, or another) has both within its reach. lead: leaders(a.faction), if found already.
func fomented(a: Unit, c: Unit, lead: Variant = null) -> bool:
	if not a.faction or not Faction.friends(a.faction, c.faction):
		return false
	for l: Array in (lead if lead != null else leaders(a.faction)):
		if (l[0] == a or Command.tiles(l[0].cell, a.cell) <= l[1]) and (l[0] == c or Command.tiles(l[0].cell, c.cell) <= l[1]):
			return true
	return false


# Side f's skilled leaders standing, each with its reach: [[unit, reach]...] (fomented()).
func leaders(f: Faction) -> Array:
	var out := []
	for l: Unit in battle.members(f):
		if l.is_alive() and Command.skilled(l):
			out.append([l, Command.reach_of(l)])
	return out


# The bonds a battle starts with: skilled leaders with those that follow them (LEAD), a unit sworn to a side (its tag: the
# side's name, lower case) with each of that side or sworn to it (SWORN). Never lowers one already there (a kept bond).
func start(units: Array) -> void:
	var sides := {}
	for u: Unit in units:
		if u.faction:
			sides[StringName(u.faction.name.to_lower())] = u.faction
	for u: Unit in units:
		if is_instance_valid(u.follows) and u.follows != u and Command.skilled(u.follows):
			_at_least(u, u.follows, LEAD)
		for t: StringName in sides:
			if not u.has_tag(t):
				continue
			for o: Unit in units:
				if o != u and (o.faction == sides[t] or o.has_tag(t)):
					_at_least(u, o, SWORN)


func _at_least(a: Unit, c: Unit, n: float) -> void:
	if _bond.get(key(a, c), 0.0) < n:
		set_bond(a, c, n)


# --- Growth (Battle's signals)

func _on_used(caster: Unit, skill: Skill, at: Variant, dealt: int) -> void:
	if caster == null:
		return
	_fought[caster] = true
	if not at is Unit or at == caster or not is_instance_valid(at):
		return
	var t: Unit = at
	var allies := caster.faction and Faction.friends(caster.faction, t.faction)
	if allies and dealt > 0:
		add(caster, t, -ASSIST)  # friendly fire
	elif allies and skill.for_allies():
		var was := t.hp + dealt  # dealt is negative for a heal
		add(caster, t, SAVE if dealt < 0 and was <= t.max_hp * CLOSE_CALL else ASSIST)
	elif dealt > 0:
		(_hit.get_or_add(t, {}) as Dictionary)[caster] = true
		provoke(caster, t)


# A blow of a's on t, of a neutral side: a's bond with t, and with each of t's side near it who saw, drops.
func provoke(a: Unit, t: Unit) -> void:
	if t.faction == null or not t.faction.aloof or Faction.friends(a.faction, t.faction):
		return
	var tune := NeutralTuning.current()
	add(a, t, -tune.wrong)
	for o: Unit in battle.members(t.faction):
		if o != t and Command.tiles(o.cell, t.cell) <= tune.witness_range:
			add(a, o, -tune.wrong * tune.witness)


# Whether neutral unit n has turned on f's side (everything of it is its foe, and it theirs): it has lost its limit of rungs with a unit
# of f (its temper's: NeutralTuning.limit()), or - unless it goes its own way (solitary()) - enough of its side have (side_share).
func turned(n: Unit, f: Faction) -> bool:
	if _bond.is_empty() and _damp.is_empty():
		return false
	if _turned_at != battle.turns_begun:
		_turned.clear()
		_turned_at = battle.turns_begun
	var k := "%d:%d" % [n.get_instance_id(), f.get_instance_id()]
	if not _turned.has(k):
		var tune := NeutralTuning.current()
		_turned[k] = _lost(n, f) or (not tune.solitary(n) and _side_turned(n.faction, f))
	return _turned[k]


func _lost(n: Unit, f: Faction) -> bool:
	var limit := NeutralTuning.current().limit(n)
	return battle.members(f).any(func(a: Unit): return mod(n, a) <= -limit)


func _side_turned(side: Faction, f: Faction) -> bool:
	var of_side := battle.members(side)
	var share := 0
	for u: Unit in of_side:
		if _lost(u, f):
			share += 1
	return not of_side.is_empty() and float(share) / of_side.size() >= NeutralTuning.current().side_share


func _on_neutralized(u: Unit, by: Unit, how: StringName) -> void:
	if how not in [&"downed", &"down", &"killed"] or u in _taken or by == null or not is_instance_valid(by) or not by.faction or Faction.friends(by.faction, u.faction):
		return
	_taken[u] = true
	var n := TAKEDOWN * Difficulty.times(Difficulty.compared(u.bst(), by.bst()))
	var hit: Dictionary = _hit.get(u, {})
	for o: Unit in battle.members(by.faction):
		if o != by and o.is_alive() and (o in hit or Command.tiles(o.cell, by.cell) <= NEAR):
			add(by, o, n)


# A side turn ended: each pair of allies that both used a skill in it fought together.
func _on_turn(_was: Faction, now: Faction) -> void:
	var _pt := Time.get_ticks_usec()  #PERF
	_on_turn_p(_was, now)  #PERF
	preload("res://Tests/_perf.gd").add("tc.Bonds", _pt)  #PERF


func _on_turn_p(_was: Faction, _now: Faction) -> void:  #PERF
	var fighters: Array = _fought.keys().filter(func(u): return is_instance_valid(u) and u.is_alive() and u.faction)
	_fought.clear()
	var leads := {}  # faction -> its skilled leaders and their reach, found once for every pair (w68: per pair, 630 ms with 30 fighters)
	for i in fighters.size():
		for j in range(i + 1, fighters.size()):
			var a: Unit = fighters[i]
			var c: Unit = fighters[j]
			if not Faction.friends(a.faction, c.faction):
				continue
			var d := Command.tiles(a.cell, c.cell)
			if a.faction not in leads:
				leads[a.faction] = leaders(a.faction)
			add(a, c, FIGHT * (ADJ_X if d <= 1 else NEAR_X if d <= NEAR else 1.0), leads[a.faction])


# --- Seen, kept

# The bonds of u's a viewer makes out: each of a rung or more either way whose pair passes viewer's easy wis check - not rolled
# (the HUD asks every frame): the check's odds (Battle.odds) against a number fixed for that viewer and pair. [unit, rungs].
func seen(viewer: Unit, u: Unit) -> Array:
	var out := []
	if viewer == null or u == null:
		return out
	for k: String in _bond:
		var n := of_key(k)
		if absf(n) < STEP or not k.split(":").has(str(u.get_instance_id())):
			continue
		var ids := k.split(":")
		var o := instance_from_id(int(ids[0]) if ids[1] == str(u.get_instance_id()) else int(ids[1])) as Unit
		if o == null or not is_instance_valid(o) or o == u:
			continue
		var pair := [String(u.name), String(o.name)]  # as Strings: StringNames sort by where they live in memory
		pair.sort()
		if viewer == u or viewer == o or Battle.luck(pair + [viewer.name]) < Battle.odds(viewer, &"wisdom", null, Difficulty.dc(&"easy")):
			out.append([o, int(n / STEP)])
	return out


# The card's / sheet's words for a bond of `rungs` with a unit called `who` ("" for none).
static func line(rungs: int, who: String) -> String:
	return BOND_WORDS[clampi(rungs, -3, 3) + 3] % who if rungs != 0 else ""


# The emote for a bond going from rung `was` to `now`: "" when it moved toward 0.
static func emote(was: int, now: int) -> String:
	return EMOTES[clampi(now, -3, 3) + 3] if absi(now) > absi(was) else ""


func of_key(k: String) -> float:
	var n: float = _bond.get(k, 0.0)
	for d: Array in _damp:
		if d[0] == k and d[2] > battle.turns_begun:
			n += d[1]
	return clampf(n, -MAX, MAX)


# The roster's pairs: their kept bonds (Game.bonds, "i:j" by roster index) into this battle.
func load_roster() -> void:
	for a: Unit in roster:
		for c: Unit in roster:
			var k := _roster_key(a, c)
			if k != "" and Game.bonds.has(k):
				_bond[key(a, c)] = float(Game.bonds[k])


func _keep(a: Unit, c: Unit) -> void:
	var k := _roster_key(a, c)
	if k != "":
		Game.bonds[k] = _bond[key(a, c)]


func _roster_key(a: Unit, c: Unit) -> String:
	if a == c or a not in roster or c not in roster:
		return ""
	return "%d:%d" % [mini(roster[a], roster[c]), maxi(roster[a], roster[c])]


# The party screen's rows (Game.bonds, "i:j" by roster index): each pair of a rung or more either way, as "A: Close to B." (line()),
# strongest first. Between battles nobody hides a tie, so no wis check (seen() is the battle's).
static func roster_lines(kept: Dictionary, names: Array) -> Array:
	var rows := []
	for k: String in kept:
		var ij := k.split(":")
		var n := int(float(kept[k]) / STEP)
		if n != 0 and ij.size() == 2 and int(ij[0]) < names.size() and int(ij[1]) < names.size():
			rows.append([absi(n), "%s: %s" % [names[int(ij[0])], line(n, names[int(ij[1])])]])
	rows.sort_custom(func(x: Array, y: Array): return x[0] > y[0])
	return rows.map(func(r: Array): return r[1])
