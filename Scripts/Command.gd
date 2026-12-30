class_name Command
extends RefCounted

# Command rank (rank(), rank_of()) is the one number this all goes by (the user, 2026-12-21: "same vein as luck"): the commanding
# mod, command_mod, passives' stand-ins, bond rungs, less a despised side's toll. Command range (reach_of(), reach_for()) and
# complexity (complexity(): how fine an order; below 0 only the basic commands, Command.BASIC) derive from it. Where the text
# below says "charisma mod" it means Command rank.
# The player's hold over their side. The leader is the unit they made; on its side's turn it gives
# orders to allies within reach() tiles of it: its charisma mod, at least 1. It can also gather a
# party of up to party_size() allies (the same mod, at least 1), who hear its orders from
# PARTY_REACH times as far. The command and party stats (effects) add to the reach and party size.
# A commanded ally uses only the first slots() of its hotbar - the leader's charisma mod - so at +0
# or below it can only be told to move. Each turn the leader gives orders to at most ally_cap()
# allies, and at most order_cap() orders to each (both its charisma mod, at least 1); its own
# actions are its own. Allies without an order this turn act on their own when it ends.
# Leadership learned or carried stands in for charisma: the strategy and tactics stats (Strategist,
# Tactician; a Strategy Guide, a Tactician's Playbook) add to the two caps on top of that floor of 1,
# and command_mod (Grand Design) to the charisma mod itself, here and nowhere else (rank_of()). For one
# ally, a leader's passives may offer a mod to count instead of its charisma (rank(): Telepathy, Word
# to the Wise, through Behaviour.command_mod()); the best wins for that ally's reach, orders and slots.
# What it commands by goes by who is commanded (stat_for()): a beast or a pet by wisdom, a summon by
# intelligence, anyone else by charisma. A kept unit (a Pet: Unit.keeper) takes orders only from its
# keeper; any other leader orders it through the keeper (via()), an order to each, by the keeper's mod.
# A bond (Scripts/Bonds.gd) between whoever gives the order and u adds its rungs (Bonds.mod(), either way) to that mod for u
# (rank()): seasoned partners rarely get in each other's way; a pair at odds works badly together.

const PARTY_REACH := 2.0
const DESPISE := 1  # Command rank lost for each side of the two that despises the other (despised())

# The basic commands (the user, 2026-12-21: "general command options ... inside of a commanded unit's hotbar as command skills"):
# what any leader can tell an ally it could order, however coarse its complexity - attack, hold, support, retreat, each a
# skill whose command behaviour offers one Strategy of the basic group (Strategies/attack.tres...). The HUD shows them past
# a commanded ally's hotbar (HUD.band()) and issues them at a tile (basic()); Marching Orders gives the same to many at once.
const BASIC: Array[Skill] = [preload("res://Skills/attack.tres"), preload("res://Skills/hold.tres"), preload("res://Skills/support.tres"), preload("res://Skills/retreat.tres")]

var battle: Battle
var leader: Unit
var party: Array[Unit] = []
var brought := 0  # how many came in its party (the Party a battle fields): its party is never smaller than that (party_size())
var ordered: Dictionary[Unit, int] = {}  # orders given this turn, by unit (the leader's own moves count here too, uncapped)
var linked: Unit  # the one ally Telepathy reaches this turn, once ordered through it (Behaviours/telepathy.gd)
var auto_units: Dictionary[Unit, bool] = {}  # units the player left to their own behaviour (the auto toggle, HUD.toggle_auto()): they act as AI.act() picks, as any unit not player-controlled
var auto_party := false  # the whole side on auto (the leader too: nothing is ordered)
var locked: Dictionary[Unit, bool] = {}  # barred from more commands this faction turn, and from acting on its own as it ends: a wasted intent order (HUD.issue_intent), or held (HUD.hold)
var carrying: Unit  # the ally carrying out an order this moment (HUD sets it around an order's walk or cast): its Certain Death check counts its trust (CertainDeath.dares())


func _init(b: Battle, l: Unit) -> void:
	battle = b
	leader = l
	b.commands.append(self)
	for u in b.members(l.faction) if l.faction else []:
		if u.follows == l and u != l:
			party.append(u)  # in its party from the start (the Party a battle fields: Battle._field_party())
	brought = party.size()


# Tiles between two cells: the straight-line distance, rounded (a diagonal step is 1 tile).
static func tiles(a: Vector2i, b: Vector2i) -> int:
	return roundi(Vector2(a).distance_to(Vector2(b)))


# `units` nearest `from` first, in tiles (a copy; "the n nearest" is nearest_first(...).slice(0, n)).
static func nearest_first(units: Array, from: Vector2i) -> Array[Unit]:
	var out: Array[Unit] = []
	out.assign(units)
	out.sort_custom(func(x: Unit, y: Unit): return tiles(x.cell, from) < tiles(y.cell, from))
	return out


func faction() -> Faction:
	return leader.faction


func reach() -> int:
	return reach_of(leader)


func party_reach() -> float:
	return party_reach_of(leader)


# Command rank (the user, 2026-12-21: "a calculated value same vein as luck: it's charisma mod + modifiers from skills and
# relationships"), l's own part: its mod in the stat it commands u by (stat_for(): charisma unless u is a beast, pet or summon),
# plus its command_mod stat (Grand Design: +1 a rank), less DESPISE for each side that despises the other (despised()).
# rank() adds the parts only a Command knows: passives' stand-ins and bond rungs. Everything that went by charisma goes by these.
static func rank_of(l: Unit, u: Unit = null) -> int:
	return l.mod(stat_for(u)) + roundi(l.stat(&"command_mod")) - DESPISE * despised(l, u)


# How many of the two despise the other (0-2): l's side despising u (Faction.despises names a tag u carries), and u's side l.
static func despised(l: Unit, u: Unit) -> int:
	if u == null or u == l:
		return 0
	return (1 if l.faction and l.faction.despises_unit(u) else 0) + (1 if u.faction and u.faction.despises_unit(l) else 0)


# The stat a leader commands u by (the user, 2026-11-29): wisdom for a beast (the beast tag) or a kept
# unit (Unit.keeper: a Pet), intelligence for a summon (the summon tag: a Skeleton), charisma for the rest
# and for no one in particular.
static func stat_for(u: Unit) -> StringName:
	if u == null:
		return &"charisma"
	if is_instance_valid(u.keeper) or u.has_tag(&"beast"):
		return &"wisdom"
	if u.has_tag(&"summon"):
		return &"intelligence"
	return &"charisma"


# Who passes the leader's orders to u: its keeper (a Pet's), when that isn't the leader; null if none.
func via(u: Unit) -> Unit:
	return u.keeper if u != null and is_instance_valid(u.keeper) and u.keeper != leader else null


# A skilled leader: one tagged leader, or whose command charisma (rank_of()) reads high on the ladder (Difficulty.stat_at("high"):
# 14, +2). What a follower's calm (AI._calm()) asks of its leader; the ranks above (slots, caps, reach) still go by rank_of().
static func skilled(l: Unit) -> bool:
	return l.has_tag(&"leader") or rank_of(l) >= floori((Difficulty.stat_at(&"high") - 10) / 2.0)


# Command rank for u (the one source of truth: slots, caps, Command range and complexity read it): rank_of() with the leader's
# mod, or the best any of its passives offer in its place for u (Behaviour.command_mod()), plus the bond with u (bond()); through
# a keeper, the keeper's. No u: the leader's own. Cached only as far as Unit.stat() reads are (wave 76 weighs a dirty-set cache).
func rank(u: Unit = null) -> int:
	if u == null or u == leader:
		return rank_of(leader)
	if via(u):
		return rank_of(via(u), u) + bond(via(u), u)  # its keeper gives the order
	return rank_of(leader, u) + maxi(stand_in(u) - leader.mod(stat_for(u)), 0) + bond(leader, u)


# Whole rungs of the bond between l and u (Bonds.mod()): + seasoned partners, - a pair at odds.
func bond(l: Unit, u: Unit) -> int:
	return battle.bonds.mod(l, u) if battle else 0


# The best mod the leader's passives offer in place of its charisma for ordering u; NO_MOD if none.
func stand_in(u: Unit) -> int:
	var best := Behaviour.NO_MOD
	for h in leader.hooks():
		best = maxi(best, h[0].command_mod(self, leader, h[1], u))
	return best


# Command range: how far a leader's orders carry (to u: by the stat it commands u by), derived from Command rank (rank_of())
# plus its command stat (what only adds range: a Quartz Ring, no limit), at least 1. reach_for() is the same with rank().
static func reach_of(l: Unit, u: Unit = null) -> int:
	return maxi(rank_of(l, u) + roundi(l.stat(&"command")), 1)


# ...and to its party: PARTY_REACH times as far (Synergy's reach too: Battle.synergized()).
static func party_reach_of(l: Unit, u: Unit = null) -> float:
	return reach_of(l, u) * PARTY_REACH


func party_size() -> int:
	return maxi(maxi(rank() + roundi(leader.stat(&"party")), 1), brought)


# How many allies the leader may give orders to in a turn: its cha mod, at least 1, and its strategy
# stat on top of that (Strategist, a Strategy Guide: a rank each) - never fewer than 1.
func ally_cap() -> int:
	return maxi(maxi(rank(), 1) + ally_bonus(), 1)


# How many orders it may give each of them in a turn: its cha mod, at least 1, and its tactics stat
# on top of that (Tactician, a Tactician's Playbook: a rank each) - never fewer than 1.
func order_cap(u: Unit = null) -> int:
	return maxi(maxi(rank(u), 1) + order_bonus(), 1)


# What its skills and items add to the two caps.
func ally_bonus() -> int:
	return roundi(leader.stat(&"strategy"))


func order_bonus() -> int:
	return roundi(leader.stat(&"tactics"))


# What a cap goes by, for the HUD's reasons: "charisma +1", "charisma +3 as it commands" (Grand
# Design), "charisma -1, +2 from skills and items"; for u, a stand-in mod that beats charisma (Telepathy):
# "+3 for this ally".
func basis(bonus := 0, u: Unit = null) -> String:
	var who := u if u != leader else null
	var by := via(who) if who else null
	by = by if by else leader
	var st := stat_for(who)
	var base := rank_of(by, who)
	var text := "%s %+d" % [st, base]
	if base != by.mod(st):
		text += " as it commands"
	if by != leader:
		text += " (%s's)" % by.name
	if rank(who) != base:
		text += ", %+d for this ally" % rank(who)
	if bonus != 0:
		text += ", %+d from skills and items" % bonus
	return text


# Allies (the leader aside) given an order this turn.
func commanded() -> int:
	return ordered.keys().filter(func(u: Unit): return u != leader).size()


# Whether the turn's caps leave u another order: it's the leader, or it has orders left and is one of
# the allies already commanded, or there's room for one more - or it's a Drone (the drone stat), which
# takes orders past both caps in a reduced capacity (Unit.overdriven).
func under_caps(u: Unit) -> bool:
	return within_caps(u) or u.stat(&"drone") > 0.0


# The caps alone, no permit. The order cap goes by the mod the leader commands u by (rank()).
func within_caps(u: Unit) -> bool:
	return u == leader or (ordered.get(u, 0) < order_cap(u) and (u in ordered or commanded() < ally_cap()))


# Tapped: it can't act or take orders. The unit's own sources (Unit.tapped(): out of AP, helpless with
# no permit left), or given as many orders as the caps allow this turn - until the leader's side's
# turn ends, when it may spend what AP it has left on its own (idle()) - or barred by a wasted intent
# order. Derived, never stored: it lifts the moment its cause does. Every check for orders reads this.
func tapped(u: Unit) -> bool:
	return u.tapped() or not under_caps(u) or u in locked


# Command complexity: how fine an order the leader can give u - its Command rank plus half its intelligence mod (toward 0:
# a sharp mind breaks orders down further). Below 0 it can't say where to move or what to use: only the basic commands
# (fine(), basic()); from 0, a move; each point above, a hotbar slot (slots()).
func complexity(u: Unit = null) -> int:
	return rank(u) + leader.mod(&"intelligence") / 2


# Whether the leader can give u fine-grained orders (a move, a skill): its complexity is 0 or more.
func fine(u: Unit) -> bool:
	return u == leader or complexity(u) >= 0


# How many hotbar slots, from the first, a commanded ally (u, when known) will use: its complexity, at least 0.
func slots(u: Unit = null) -> int:
	return maxi(complexity(u), 0)


# Whether u may be told to use hotbar slot i: the leader uses all of its own. Past the bar (the HUD's band: skills that take
# no slot, Unit.traits()) every one is open as its first slot is: to an ally that takes orders at all.
func slot_open(u: Unit, i: int) -> bool:
	return u == leader or i < slots(u) or (i >= u.hotbar.size() and slots(u) > 0)


# Whether u may be told to use (or switch) s: it must sit in a slot that's open to orders, or take none (slot_open()).
func may_use(u: Unit, s: Skill) -> bool:
	if u == leader or (s.tagged(&"core") and fine(u)):
		return true  # Core: no slot limit reaches it (any order the leader can give at all)
	if u.slot_cost(s) == 0 and slots(u) > 0:
		return true
	for i in mini(slots(u), u.hotbar.size()):
		if u.hotbar[i] == s:
			return true
	return false


# The leader and its party: the units that are the player's own.
func ours(u: Unit) -> bool:
	return u == leader or u in party


# Close enough to the leader to hear its orders (whoever's turn it is): an ally, or a traitor of
# another side posing as one in its party (Battle.posing()).
func in_range(u: Unit) -> bool:
	if via(u):
		return in_range(via(u)) and hears(via(u), u)  # the leader reaches its keeper, and the keeper it
	return hears(leader, u, reach_for(u))


# Whether l's orders carry to u: l itself, or an ally (or a traitor posing in its party) within its reach, the
# party's PARTY_REACH times as far, or within `reach` where a stand-in mod carries further (reach_for()). The one
# reading of "in command range", for what rewards it without a Command (Harmony).
static func hears(l: Unit, u: Unit, reach := 0) -> bool:
	if u == l:
		return true
	if not l.is_alive() or l.disturbed() or u.disturbed() or (u.faction != l.faction and u.follows != l):  # a Disturbed leader gives no orders, a Disturbed unit takes none
		return false
	var d := tiles(l.cell, u.cell)
	return d <= (party_reach_of(l, u) if u.follows == l else float(reach_of(l, u))) or d <= reach


# How far the leader's orders carry to u by the mod it commands u by (rank()): a stand-in mod
# (Telepathy, Word to the Wise) can reach further than its charisma. Its command stat adds on.
func reach_for(u: Unit) -> int:
	return maxi(rank(u) + roundi(leader.stat(&"command")), 1)


# Takes an order right now: alive and not tapped (tapped()), from a leader that isn't stopped (helpless: it gives no orders) or Disturbed, not one that acts on its own (uncontrolled, Disturbed), on the leader's side on its turn, in range,
# within the turn's caps (under_caps()), and each taking the other for a teammate (Battle.teammates()).
func can_order(u: Unit) -> bool:
	return could_order(u) and in_range(u)


# Would take an order right now were it in range: all can_order() asks but that. One this holds for
# out of range stays in colour on the map, its glow weaker (HUD.command_state()).
func could_order(u: Unit) -> bool:
	return u != null and u.is_alive() and not tapped(u) and not u.uncontrolled and not u.disturbed() and leader.is_alive() and not leader.stopped() and not leader.disturbed() \
			and battle.phase == Battle.Phase.TURNS and battle.turn == leader.faction and battle.teammates(leader, u) \
			and (via(u) == null or could_order(via(u)))  # a kept unit: only through a keeper that takes one too


# Allies join from within plain order range while there's room, if each takes the other for a
# teammate - a traitor of another side among them, pretending.
func can_join(u: Unit) -> bool:
	return u != leader and u.is_alive() and leader.is_alive() and not leader.stopped() and not leader.disturbed() and not u.uncontrolled and not u.disturbed() \
			and u not in party and party.size() < party_size() and tiles(leader.cell, u.cell) <= reach() \
			and battle.teammates(leader, u)


func join(u: Unit) -> bool:  # logged (Journal "cmd"): its body _join()
	var e := battle.journal.open(&"cmd", [leader, "join"] + [u])
	var r = _join(u)
	battle.journal.close(e, r)
	return r


func _join(u: Unit) -> bool:
	if not can_join(u):
		return false
	party.append(u)
	u.follows = leader
	return true


func leave(u: Unit) -> void:  # logged (Journal "cmd"): its body _leave()
	var e := battle.journal.open(&"cmd", [leader, "leave"] + [u])
	_leave(u)
	battle.journal.close(e)


func _leave(u: Unit) -> void:
	party.erase(u)
	if u.follows == leader:
		u.follows = null


func order(u: Unit) -> void:  # logged (Journal "cmd"): its body _order()
	var e := battle.journal.open(&"cmd", [leader, "order"] + [u])
	_order(u)
	battle.journal.close(e)


func _order(u: Unit) -> void:
	if not within_caps(u):
		u.overdriven = true  # a Drone past the caps: reduced capacity for the turn (Unit.reduced())
	ordered[u] = ordered.get(u, 0) + 1
	u.unheel()  # told what to do: no longer just following closely (Field Training)
	if via(u):
		ordered[via(u)] = ordered.get(via(u), 0) + 1  # the keeper passes it on: an order to it too
	if u != leader:
		for h in leader.hooks():  # Behaviour.ordered(): Telepathy binds to the ally it carried this order to
			h[0].ordered(self, leader, h[1], u)


# The basic commands u's bar shows for the leader: all four for an ally it could order (could_order(), in range or not), none for
# the leader itself or anyone else.
func basics(u: Unit) -> Array[Skill]:
	return BASIC.duplicate() if u != null and u != leader and u.is_alive() and battle.teammates(leader, u) and u.faction == leader.faction else ([] as Array[Skill])


# The Strategy a basic command skill gives (its command behaviour's one offer); null for any other skill.
static func basic_strategy(s: Skill) -> Strategy:
	if s == null or s not in BASIC:
		return null
	var o: Array = s.behaviour(&"command").options()
	return o[0] if o.size() == 1 else null


# How far u trusts whoever gives it orders here, beyond Command rank (the user, 2026-12-28: "commanded units have limits in general: you cant tell most
# units to take a leap of faith to death if they don't see the vision / have high trust. That's why companions can be nice: high trust"): a keeper
# and its pet (HunchTuning.companion), a party member (party), a devoted unit (devoted), and its temper's control modifier (loyal up, defiant down:
# Bio.modifier control x HunchTuning.temper). The bond's rungs are in rank() already. 0 for the leader itself.
func trust(u: Unit) -> int:
	if u == null or u == leader:
		return 0
	var tune := HunchTuning.current()
	var n := 0.0
	if u.mate() != null and (u.mate() == leader or u.mate() == via(u)):
		n += tune.companion
	if u in party:
		n += tune.party
	if u.devoted:
		n += tune.devoted
	if u.bio:
		n += Bio.modifier(u.bio, &"control", u) * tune.temper
	return roundi(n)


# u, told to use s on t, reads it as a bad idea (Hunch.doubts()): the leader must convince it - a check of Command rank and trust (d20 + rank(u) +
# trust(u)) against HunchTuning.dc + u's wis mod (+ sure when it reads its skills sharply). Lost, the order is wasted: u takes no more commands this
# turn (lock()), and shakes its head (Battle.unconvinced). True to go ahead: it didn't doubt it, or was convinced. Logged (Journal "cmd").
func convince(u: Unit, s: Skill, t: Unit) -> bool:
	var e := battle.journal.open(&"cmd", [leader, "convince"] + [u, s, t])
	var r := _convince(u, s, t)
	battle.journal.close(e, r)
	return r


func _convince(u: Unit, s: Skill, t: Unit) -> bool:
	if u == null or u == leader or not Hunch.doubts(battle, u, s, t):
		return true
	var tune := HunchTuning.current()
	var dc := tune.dc + u.mod(&"wisdom") + (tune.sure if Hunch.odds(u) >= tune.most - 0.1 else 0)
	var won := battle.check(leader, &"", null, dc, {bonus = rank(u) + trust(u)}).won
	battle.unconvinced.emit(u, leader, s, won)
	if not won:
		lock(u)
	return won


# Gives u basic command s at `cell` (attack toward it, hold it, support there, retreat to it): a standing order (Generalship.issue(),
# by the leader) that spends u's orders this turn, so it carries it out on its own as the turn ends (idle()) and keeps it after.
# Within the turn's caps, as any order. False if it can't take one now.
func basic(u: Unit, s: Skill, cell: Vector2i) -> bool:  # logged (Journal "cmd"): its body _basic()
	var e := battle.journal.open(&"cmd", [leader, "basic"] + [u, s, cell])
	var r = _basic(u, s, cell)
	battle.journal.close(e, r)
	return r


func _basic(u: Unit, s: Skill, cell: Vector2i) -> bool:
	var st := basic_strategy(s)
	if st == null or u == leader or not can_order(u):
		return false
	var opts := {cell = cell, weight = StrategyTuning.current().report_weight}
	if st.targeted():
		opts.target = cell
	if Generalship.issue(battle, st, [u], leader, opts) == 0:
		return false
	order(u)
	ordered[u] = maxi(ordered[u], order_cap(u))  # its orders spent: it acts on this one alone
	return true


# Whether u is left to its own behaviour: the party toggle, or u's own.
func autoed(u: Unit) -> bool:
	return auto_party or auto_units.has(u)


# A wasted intent order, or a hold: u takes no more commands this faction turn, nor acts on its own as it ends.
func lock(u: Unit) -> void:  # logged (Journal "cmd"): its body _lock()
	var e := battle.journal.open(&"cmd", [leader, "lock"] + [u])
	_lock(u)
	battle.journal.close(e)


func _lock(u: Unit) -> void:
	order(u)
	locked[u] = true


# Allies on the leader's side with no order this turn, those tapped by orders (given all the caps
# allow) with AP left, and traitors posing in its party: they act on their own as it ends. With the Settings `allies_together` on, naming the batch
# opens its window (Battle.together): a fall inside it keeps its tile till the turn ends, so no ally's kill opens a path for the next.
func idle() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in battle.members(leader.faction) + party.filter(func(x: Unit): return x.faction != leader.faction and x.is_alive()):
		if u != leader and ((autoed(u) and u not in locked) or u not in ordered or (u not in locked and not under_caps(u)) or u.disturbed()):  # Disturbed: on its own, ordered or not
			out.append(u)
	if not out.is_empty() and Battle.allies_together():
		battle.together_begin(out)  # they resolve together (Battle.together): the batch this names is the window, closed by the turn's end
	return out


# Who acts first among units acting alone: the cognizant, then the Disturbed (brainwashed, hostile: the Restless Dead ??),
# each in the order given.
static func cognizant_first(units: Array[Unit]) -> Array[Unit]:
	var out: Array[Unit] = []
	out.assign(units.filter(func(u: Unit): return not u.disturbed()) + units.filter(func(u: Unit): return u.disturbed()))
	return out


# The leader's side starts a turn: orders are fresh, and the fallen leave the party, as do those it
# no longer takes for teammates (a traitor seen through).
func new_turn() -> void:  # logged (Journal "cmd"): its body _new_turn()
	var e := battle.journal.open(&"cmd", [leader, "new_turn"] + [])
	_new_turn()
	battle.journal.close(e)


func _new_turn() -> void:
	ordered.clear()
	locked.clear()
	linked = null
	for u in party.filter(func(x: Unit): return not x.is_alive() or not battle.teammates(leader, x)):
		leave(u)
