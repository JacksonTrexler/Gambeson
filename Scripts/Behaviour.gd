class_name Behaviour
extends Resource

# One verb a skill performs, what it does (apply) and what it says (describe) side by side, so the two
# can't drift (seam 3, docs/plan-composability.md). A skill lists them (Skill.behaviours); Battle.cast()
# runs them in order once the skill has landed - past its attack roll, its effects on - beside the
# Skill.gd flags, which stay for the skills that use them. New behaviour goes here: a script in
# Behaviours/ extending this, never a new flag (Util/skill.py new --behaviour <name> stubs one).


# A landing skill, as its behaviours see it. `bag` is scratch they share, in order: one can leave
# something for the next.
class Cast:
	var battle: Battle
	var caster: Unit
	var target: Unit
	var locked := false  # no reaction may swap its target any more (Gallantry; Interject snapped)
	var meant: Unit  # the unit it was aimed at, before any reaction swapped its target (Interject's "a hit not aimed at it")
	var skill: Skill
	var rank := 1
	var foe := true
	var bag := {}
	var picked: Array[Unit] = []  # the units its caster chose by hand, when a behaviour asks for picks() (empty: it chooses itself)
	var chose := ""  # the one of its behaviours' choices() its caster chose (Battle.cast_at(); "": the behaviour chooses, as for the AI)
	var held := true  # a tile cast kept up by its caster's channel (a Rift held open; false: Alt-click, unchanneled - Battle.cast_at())
	var refused := false  # a behaviour's cast_at() took the cast over but couldn't do it (Metea's strike out of the channel's reach, or unpaid): the cast fails
	var siphoned := 0  # what its siphon damage took off the target's resources (Unit.siphon()), by the time dealt() runs
	var mods: Modifiers  # its caster's modifiers on it (Unit.mods()): read scaled values through them
	var tags: Array[StringName] = []  # its hit's tags (Battle.hit_tags()): modifier tags among them (Unit.skill_tags()), ambush when it ambushes (Battle.ambushes())

	# Its skill's tags as its caster uses it (Unit.skill_tags(): modifiers, tweaks); the skill's own with no caster (a description).
	func stags() -> Array[StringName]:
		return caster.skill_tags(skill) if caster else skill.tags

	# Its rank for what rank adds to what it does (rank_impact) or to its reach (rank_range), through
	# its caster's modifiers: a whole number, at least 1 (Kick's push).
	func impact_rank() -> int:
		return mods.irank(rank, &"rank_impact") if mods else rank

	# A cast of no one at rank r: its base, for describe().
	static func at(r: int) -> Cast:
		var c := Cast.new()
		c.rank = r
		return c

	# Stat x's mod as channel `ch` reads it, in markup: "cha mod", or "1.75 x cha mod" under a modifier
	# (a describe_as() line's; Skill._mod()).
	func mod_text(x: StringName, ch := &"stat_impact") -> String:
		return Skill._mod(x, ch, mods if mods else Modifiers.NONE)

	func range_rank() -> int:
		return mods.irank(rank, &"rank_range") if mods else rank

	# + on its caster's side of a check it makes: Density's or Diluted's shift (Modifiers.check).
	func check_shift() -> int:
		return mods.check if mods else 0

	# A stat mod m its caster adds to what it does (stat_impact) or to its reach (stat_range), through
	# its modifiers.
	func stat_mod(m: int, channel := &"stat_impact") -> int:
		return mods.stat(m, channel) if mods else m
	var hit := false  # it landed: past its attack roll, if it makes one
	var strength := 1.0  # what its skill's `decays` leaves of it, set as it was cast (Battle.decay()): every effect it puts on has it (put())

	# Puts e on the target for its turns (+ 1 on its side's turn, which doesn't count), marked as this
	# cast's, as a skill's own effects are (a per-rank one at its rank impact, as Battle puts them).
	func put(e: Effect, turns: int) -> Unit.Applied:
		var a := target.afflict(e, turns + (1 if target.faction == battle.turn else 0), impact_rank() if e.per_rank else rank)
		a.total = turns
		a.scale = strength
		Unit.altered()
		a.skill = skill
		a.by = caster
		a.since = battle.turns_begun
		battle.drive(target, e, a)  # shove, fear, entrance
		return a


func apply(_c: Cast) -> void:
	pass


# What it fills in: its script's methods minus this base's - the hooks it overrides (apply, act, describe...) and
# its own helpers (L8, docs/plans/forges.md). ContentCheck's "does something" rule reads it, so a player file
# needs no source text. A method a script declares is listed once per script up its chain, so a name listed
# more often than in this base's list is its own.
func hooks() -> PackedStringArray:
	return hooks_of(get_script())


static var _base_methods := {}  # this base's method names -> how often its list has each
static var _hooks := {}  # script -> hooks_of() it, kept: a script's methods don't change in a run


# Whether its script overrides hook `method` (hooks()): a caller may skip building what only an override would read (Battle.rebate()).
func overrides(method: StringName) -> bool:
	var s: Script = get_script()
	if s not in _hooks:
		_hooks[s] = hooks_of(s)
	return String(method) in _hooks[s]


static func hooks_of(s: Script) -> PackedStringArray:
	var base := _base_methods
	if base.is_empty():
		for m in load("res://Scripts/Behaviour.gd").get_script_method_list():
			base[m.name] = base.get(m.name, 0) + 1
	var n := {}
	for m in s.get_script_method_list() if s else []:
		n[m.name] = n.get(m.name, 0) + 1
	var out := PackedStringArray()
	for k: String in n:
		if n[k] > base.get(k, 0):
			out.append(k)
	return out


# The moments of a landing (Battle.plan_landing()) it has a part in besides apply(): each becomes a CastPlan.Act step there, and
# act() runs as the plan applies (docs/plans/w82-cast-b.md: the one-skill rules Stage B lifts out of Battle). In plan order:
# &"opens" before the skill's effects (Judgement's shackles), &"effects" after them (Meditate), &"landed" after the behaviours'
# apply() (Pray, Coordinate), &"struck" after its damage, when it deals some (Smite's god), &"settled" last, after its `used` (Jugular's recast). p: the plan so far. Pure.
func moments(_p: CastPlan) -> Array[StringName]:
	return []


# Its part of a landing at `moment` (moments()), as the plan applies: p.battle, p.caster, p.target, p.ri...
func act(_p: CastPlan, _moment: StringName) -> void:
	pass


# A caster's passive's moments in a landing of any of its skills (Battle._moments(): after the skill's own behaviours'): as
# moments(), at `rank` (its slot's), plus &"mended" (after its heal, on an ally: Lovely Caster), &"blown" (after a melee blow:
# Starblade), &"followed" (after its behaviours' dealt(): Irradiate) and &"closing" (just before it settles: Breathtaking). Pure.
func passive_moments(_p: CastPlan, _rank: int) -> Array[StringName]:
	return []


# Its part, as a caster's passive at `rank`, of a landing at `moment` (passive_moments()).
func passive_act(_p: CastPlan, _moment: StringName, _rank: int) -> void:
	pass


# The holder's skill landed on t, an ally (or itself): Lovely Caster's heal. Battle.aided() (a plan's &"mended", the Eros heal).
func aided(_b: Battle, _holder: Unit, _rank: int, _skill: Skill, _t: Unit) -> void:
	pass


# A melee blow of the holder's landed on t for `gross` (before mitigation): Starblade's Power back. Battle.blown() (a plan's
# &"blown", a Strike chain, a pooled blow).
func blown(_b: Battle, _holder: Unit, _rank: int, _t: Unit, _gross: int) -> void:
	pass


# The holder's curse landed on t, a foe: Breathtaking's Asphyxia. Battle.cursed() (a plan's &"closing", Humble).
func cursed(_b: Battle, _holder: Unit, _rank: int, _t: Unit) -> void:
	pass


# Whether its skill hits a foe one roll at a time (Strike: Behaviours/chain.gd): chain_hits() in place of the one attack roll, its
# behaviours landing with the first hit. Skill.chains().
func chains() -> bool:
	return false


# Its hits on c's target at rank impact ri (req: the contingency's payoff), in place of the attack roll (chains(): Battle._cast()
# runs it, then lands its behaviours on a hit or misses them): how many landed.
func chain_hits(_c: Cast, _ri: int, _req: Array) -> int:
	return 0


# Whether its own contest on a foe stands in for the attack roll and the skill's landing (Level Down, Death): Battle._cast() runs
# takes() in its place, Battle.hit_chance() forecasts odds(), and the skill contests() (no attack roll).
func stands_in() -> bool:
	return false


# Its contest on c's target at rank impact ri (req: the contingency's payoff), in place of the attack roll: how much it took (levels,
# a life); 0 is a miss. c.bag[&"dealt"]: what `used` reports, where not the target's HP lost.
func takes(_c: Cast, _ri: int, _req: Array) -> int:
	return 0


# The chance (0-1) its contest by u with s takes t at rank impact ri (stands_in()); b may be null.
func odds(_u: Unit, _s: Skill, _t: Unit, _ri: int, _b: Battle) -> float:
	return 1.0


# Whether it takes all the foe has when it lands (Death): the AI weighs it at the foe's HP.
func slays() -> bool:
	return false


# Whether its foresee() may tell something (a forced move, a worth): the AI's forecasts and line-ups (Battle._foresee(),
# AI._line_up()) skip a skill none of whose behaviours do. One that only acts at plan moments with no foresee() says false.
func foresees() -> bool:
	return true


# Whether every hit its skill's attack lands is a critical (a glance stays one): Jugular (Battle._cast(), the AI's damage).
func crits() -> bool:
	return false


# Its say on the AI's reckoning of a use of its own skill (AI._forecast()), at rank impact ri: Jugular's recasts (loops, grace).
func forecast(_f: Forecast, _ri: int) -> void:
	pass


# Whether a self_only skill it serves reaches a unit in range for u (null: for some holder): Pray, to Drael (Skill.on_self()).
func reaches_others(_u: Unit) -> bool:
	return false


# Whether a hostile skill it serves may be used on u's allies too (Eros's Smite mends: God.smite.mends): Battle._cast().
func aids(_u: Unit) -> bool:
	return false


# Whether its skill is used only in mist form, and is then the only kind of skill its caster can use (Coalescing: Skill.mist_only()).
func mist_form() -> bool:
	return false


# Its own contest on c's foe before the skill's check and attack roll (Coalescing's engulf): Battle._cast() runs it, o as the skill's
# own contest takes it ({bonus, edge, tags, cut}). null: none. Won, or nearly (blurry), won() follows; lost, lost() and the cast
# misses. A Contest with no rolls: it can't be tried (a drag with nowhere left to go): spent, nothing lands or misses.
func vies(_c: Cast, _o: Dictionary) -> Check.Contest:
	return null


# Its contest (vies()) won: what it does then (the engulf, the drag).
func won(_c: Cast) -> void:
	pass


# Its contest (vies()) lost, before its caster loses cover and the cast misses (a drag: its foe loses cover too).
func lost(_c: Cast) -> void:
	pass


# What it reads of the cast before it's paid for (Battle._cast()), put in its Cast's bag: a drag's spot, while its caster's walk is
# unspent. Pure.
func unpaid(_b: Battle, _caster: Unit, _skill: Skill, _target: Unit) -> Dictionary:
	return {}


# The ground tag it drags a foe to (Drown: water; Skill.drags()), or none.
func drags() -> StringName:
	return &""


# Whether it switches off the foe's skills (Brainfog: Skill.disables()): the AI weighs it as a disable that may wait (AI._held()).
func disables() -> bool:
	return false


# What the foe t adds to its save against caster's skill at rank impact ri (Battle.skill_opts() their_bonus: Brainfog, the ranks of the
# skills it would lose).
func save_bonus(_caster: Unit, _t: Unit, _ri: int) -> int:
	return 0


# Its foe failed the skill's save or check (or it makes none), past any contest of its own, before its attack roll and the hit's
# reactions (Battle._cast(); req: the contingency's payoff): Brainfog's disabling.
func prevails(_c: Cast, _req: Array) -> void:
	pass


# Whether its skill is a deception drawing investigation (Hide: Skill.investigated()): lookers read the roll on its effects.
func investigated() -> bool:
	return false


# Tags its skill's blows take for caster, besides the skill's own (Battle.hit_tags(): Smite, its god's).
func blow_tags(_caster: Unit) -> Array[StringName]:
	return []


# An energy drain's share past the target's Energy that goes on to its HP, at rank impact ri (Skill.carry_of(): Smite).
func carries(_ri: int) -> float:
	return 0.0


# How many targets its caster may pick by hand, beyond the one it is aimed at (0: none). Where it is
# more than 0 the HUD lets a click on a visible foe toggle it into Cast.picked (up to this many) while the
# skill is selected, and Battle.cast() carries them; the behaviour reads them in apply() and, with none
# picked, chooses for itself (Warcry: the nearest), as the AI always does. Pure.
func picks(_c: Cast) -> int:
	return 0


# How many of its picks() are allies, the rest foes (Assault: rank + 1 allies, rank foes). The HUD takes a
# click on an ally it can see while fewer are picked, on a foe while fewer of the rest; Cast.picked keeps
# the order they were picked in. 0: foes only. Pure.
func allies(_c: Cast) -> int:
	return 0


# The options its caster chooses one of as it casts (Thesis of Theseus: a path), by label: the HUD asks before it
# aims (HUD._choose()) and Battle.cast_at() carries the pick into Cast.chose; with none chosen (the AI, a quick
# cast) the behaviour chooses for itself. Empty: nothing to choose. Pure.
func choices(_c: Cast) -> Array[String]:
	return []


# The strategies its caster may give as it casts (Command: Order's picks), for the HUD's picker: more than one and the HUD asks which
# before it aims (HUD._pick_strategies()); Battle.cast() carries the ids, joined by ",", into Cast.chose; with none chosen (the AI, a quick cast)
# the behaviour chooses for itself. Empty or one: nothing to choose. Pure.
func strategies(_c: Cast) -> Array[Strategy]:
	return []


# How many of its strategies() its caster may choose (Order: up to rank different ones). Pure.
func chooses(_c: Cast) -> int:
	return 1


# The targets it takes when nothing is picked (a skill with picks()): the HUD draws them faintly before the
# first pick, so a quick cast is no surprise. Warcry: the nearest foes. Pure; apply() should choose the same.
func defaults(_c: Cast) -> Array[Unit]:
	return []


# What apply() does is the whole of the cast `c` (Battle.cast()): it lands at once, past any reactions,
# with no roll, contest, effects or damage of the skill's own (Beastshape, Emergency Exit, an aura, Igna
# on an ally). Pure: asked once the skill is paid for and aimed.
func whole(_c: Cast) -> bool:
	return false


# Whether the skill takes its user's last step back (Mindpalace) in place of a cast: Battle.cast() hands it to Battle.mind.rewind().
func rewinds() -> bool:
	return false


# The unique effect it gives its skill in the cost calculator's terms (SkillTerms impact), where the
# skill names none: &"tame" for doing a thing of its own, &"impactful" for a big one (Beastshape),
# &"" for one that only carries out what its numbers say (Send Off's teleport). Pure.
func impact() -> StringName:
	return &"tame"


# A skill cast on a tile rather than a unit (Battle.cast_at(): Flamewall, Solar, Observe), paid for and
# aimed at `cell`: what it does there. c has no target. A behaviour that has this says so in tile_target().
func apply_at(_c: Cast, _cell: Vector2i) -> void:
	pass


# Asked first when its tile skill is cast (Battle._cast_at()), before reach, price and fits_at(): true if it takes the cast over -
# what it did is the cast, nothing is paid, apply_at() doesn't run (Rift used again while channeled: the channel stops; Metea's
# strike). c has no target; c.refused set: it took the cast but couldn't do it, and the cast fails. False (the default): the cast
# goes on as usual.
func cast_at(_c: Cast, _cell: Vector2i) -> bool:
	return false


# The tiles apply_at() would cover were its skill cast on `cell` (a Battle.cast_of() with no target), for
# the HUD's preview: who stands in them glows, and the overlay shades them. Empty: no area of its own.
# Pure.
func footprint(_c: Cast, _cell: Vector2i) -> Array[Vector2i]:
	return []


# What a tile skill it's on leaves on the ground of its footprint(), for the AI's zone path (AI._lay(): Flamewall, Fogbank, Well Up,
# Darkstone): {turns: how many of its side's turns it lasts, worth: what it is to a unit standing in it a turn, in HP - a harm to a
# foe of a hostile skill's caster, a help to an ally of a kindly one's (concealment)}. Empty: it leaves nothing there. Pure.
func leaves(_c: Cast) -> Dictionary:
	return {}


# The skill it's on failed (Battle._miss()): its attack roll missed, its save or contest was lost (a drag,
# a grapple, a level down), its Strike hit nothing, its level or its life wasn't taken. The counterpart
# of apply(), which runs only when it lands: a refund, a rider on a miss. Not run on a cast that is
# stopped or refused before it's tried, nor for a foe's dodge of a tile skill's area (area_blow() hands
# those to missed() too, on a Cast of the victim's own).
func missed(_c: Cast) -> void:
	pass


# Whether a tile skill it's on may be aimed at `cell` by caster (Battle._cast_at(), before it's paid for): a Jump
# lands only where its jumper can stand (Battle.footing()). Pure.
func fits_at(_b: Battle, _caster: Unit, _cell: Vector2i, _fall := false) -> bool:
	return true


# Tags its data implies on the skill it's on (Skill.implied(): the user, 2026-12-21, "if tags can be implied, imply them / some
# tags may not need to be displayed to a user but should be used mechanically"): hidden, never set by hand, read by every rule
# that asks Skill.tagged(). command.gd: &"commands" (it picks units by rank and orders them).
func implies() -> Array[StringName]:
	return []


# How a skill it's on is aimed, if apply_at() makes it a tile skill (Skill.on_tile(), Skill.target()):
# &"tile", or &"area" for one that covers ground around the tile (a cone, a zone); empty: not on a tile.
func tile_target() -> StringName:
	return &""


# Once the skill is paid for and aimed, before any roll (Battle.cast()): what comes first (Sutemi's
# lunge, Poach's discount). The cast's target may still be missed.
func aim(_c: Cast) -> void:
	pass


# Advantage (+1) or disadvantage (-1) it adds to the cast's attack roll, summed with the skill's own
# and clamped (Gank: disadvantage unless it ambushes). Asked by the HUD's hit chance too: no side effects.
func edge(_c: Cast) -> int:
	return 0


# Defense the target adds against this attack (Spike: its unspent AP). No side effects: the HUD asks too.
func guard(_c: Cast) -> int:
	return 0


# Damage added to each of the cast's hits that lands (Spike: + rank).
func bonus(_c: Cast) -> int:
	return 0


# Dice it adds to each hit's damage, rolled as the hit lands before the tier's own (Bludgeon: 1d4); Vector2i.ZERO: none.
# Data, not a roll, so the forecast reads them too (CastPlan.Blow.extra, Battle.blow_of()). bonus() stays pure for the same reason.
func bonus_dice(_c: Cast) -> Vector2i:
	return Vector2i.ZERO


# The cast's own target was neutralized (Battle.neutralized: downed, Downed, killed...) as it resolved,
# how saying which (Poach: regain).
func felled(_c: Cast, _how: StringName) -> void:
	pass


# Whether the skill can be used on target at all (Battle.cast() asks before it's paid for; Resuscitate:
# only a Downed unit). Every behaviour on it must allow it.
func fits(_b: Battle, _caster: Unit, _target: Unit) -> bool:
	return true


# The preparation use (Prep.USES id) its skill grants its holder at its rank, as a passive's `prep_use` effect does (Tea Talk: &"gossip"); &"" none.
# An active can't put effects on its holder, so it says so here, and Prep.rank() adds its rank.
func grants_use() -> StringName:
	return &""


# The reason shown when fits() says no.
func unfit() -> String:
	return "Not for that one"


# What using the skill as `c` (caster, target, skill, rank set; not run) would give the target back, as
# expected amounts by pool: &"hp", &"energy", or a Reserve. Only what the AI reads, to see what a skill
# is for (AI._restores(): it casts a restorer on whoever is short of what it restores) - so a new
# healing behaviour declares it here and the AI picks it up. Empty: it restores nothing.
func restores(_c: Cast) -> Dictionary:
	return {}


# What the cast saves its caster of its AP and cost, as shares (0-1): x is sure, known before the roll
# (Poach's bloodied foe): Battle.rebate() takes it off the price, so the forecast and the payment both
# show it. y comes back only on a hit (Slam Jam): paid in full, then Unit.refund()ed from apply(); the
# forecast shows it as "on hit". Pure; the one hook a behaviour declares a conditional discount with.
func rebate(_c: Cast) -> Vector2:
	return Vector2.ZERO


# What the AI counts each of its choices() (by label; none: the cast has none to pick) worth in the situation `now` (Situation.read()), in HP,
# net of anything already out that does the job (a Request at its limit): the best of them is the cast's worth, in place of its bodies at
# AI.BODY each (AI._summon()), and the AI casts it with that choice. Pure.
func worth(_c: Cast, _now: Dictionary) -> Dictionary[String, float]:
	return {}


# How many bodies its cast `c` adds to its caster's side (a summon: Skeleton's two a rank), for the AI to price. Pure.
func bodies(_c: Cast) -> int:
	return 0


# How many bodies' worth the tether (Tether.lost()) takes from its cast `c`'s summon, for the AI to price (AI._summon()): its new bodies' share of
# the Dazed it would deepen, and the Dazed it adds to the ones already in hand. Pure.
func tethered(_c: Cast) -> float:
	return 0.0


# The orders its cast `c` would give, for the AI to weigh (AI._command()): one {strategy: Strategy, units: Array[Unit], weight: float} for each
# strategy it might choose (cast it with `chose` that strategy's id). Pure; none for a skill that gives no orders.
func orders(_c: Cast) -> Array[Dictionary]:
	return []


# The share of its AP price the cast saves, expected, given p the chance it lands: what the AI weighs.
func refunds(c: Cast, p: float) -> float:
	var r := rebate(c)
	return r.x + r.y * p


# The tiles of movement the cast gives its caster this turn, as it would be paid for now (Move; a
# payment that counts as Stamina gives more). What the AI weighs a skill by when its foe is a few tiles
# out of reach on foot (AI._stretch()). Pure.
func strides(_c: Cast) -> int:
	return 0


# Defense the cast costs its own caster, through its next turn (Sutemi's Off Balance: a point a tile
# lunged) - what the AI prices against the blow. Pure.
func unguarded(_c: Cast) -> int:
	return 0


# The chance (0-1) its cast `c` breaks its target's concentration (Battle.interrupt(): a channel, a primed Chant, a cast at its start) as it lands,
# for the AI to weigh a Reflex answer (Reflex.foils()). Pure.
func breaks(_c: Cast) -> float:
	return 0.0


# How much of a blow the AI plans (r: the moment as it would come, r.skill this passive, r.cast the blow) its
# holder's reaction would likely take from it (0-1): turning it to itself, or into something its caster
# didn't count on. The same eligibility react() has, no rolls spent (Reaction.odds()); a reaction that
# does nothing the caster would mind leaves the default. AI._foiled() asks it for the foes' reactions it can
# make out, and takes the blow's value down by what's likely to be lost. Pure.
func foils(_r: Reaction, _holder: Unit, _rank: int) -> float:
	return 0.0


# What a hit would do beyond its damage, foreseen as the cast is planned and as Battle.foresee() reads it
# for the HUD's forecast and the AI: {lo, hi: more HP it takes off the target, notes: Array[String]: one
# line for each rider it puts on it}. Optionally for the AI alone: `riders` (how many of its notes it can
# count on, expected: a rider that lands one time in two is 0.5, a note that only reports is 0; default,
# one for each note), `afflicts` (a cc it puts on the target - a status bearing the cc tag - as the share of the
# target's next turn it takes, 0-1, as likely as it lands: Stun's helpless is all of it, Jam's lost reactions a
# part; the AI prices it by what that turn is worth, AI._afflicting(), not as a rider), `worth` (what the AI counts the cast worth beyond all
# that, in HP, as likely as it lands, negative when it costs the caster's side: Grievance's bonds soured, Paranoia's lost ambushes; added to the
# score's value, so a skill with no damage and no effect still has one) and `spill` (HP it takes off others net, the caster's foes' less its friends': Kick's
# trap blast and slam). Pure (no rolls spent). Empty: nothing more.
func foresee(_c: Cast) -> Dictionary:
	return {}


# How much more its holder wants to go after t (read as r) for what this behaviour does to it, in the AI's target score (AI._hunted(); HUNT is 10): the
# Jammer's draw to a channeler or a caster. Pure.
func pulls(_holder: Unit, _t: Unit, _r: Read) -> float:
	return 0.0


# How a skill with this behaviour carries its caster across void, for the AI (AI._spans()): &"point" a tile laid over the gap (Startile),
# &"bridge" a span to the powered tile beyond it (Starbridge), &"" neither. Pure.
func spans() -> StringName:
	return &""


# The skill the holder would use at once on r's subject if it ended its walk beside it (r.trigger &"beside": Opportunist),
# or null. The AI prices the blow into a walk it plans (AI._struck()). Pure.
func strikes(_r: Reaction, _holder: Unit, _rank: int) -> Skill:
	return null


# What the holder's reaction (r: the moment, as foils() has it) would cost the blow's author in HP, expected
# and on top of what foils() takes off the blow (Final Act's free action, taken against whoever finished it).
# The AI takes it off the blow's worth (AI._reprisal()), never below what FOILED leaves. Pure.
func reprisal(_r: Reaction, _holder: Unit, _rank: int) -> float:
	return 0.0


# Whether the cast brings a Downed target back up (Resuscitate): the AI prefers it to a plain heal on one
# (AI._heal()), where the two would else tie by list order. Pure.
func revives(_c: Cast) -> bool:
	return false


# After its damage lands (Battle.cast(), the same Cast apply() had): `n`, the HP the target lost to it
# (Jam drains as much of its Focus); what a siphon took is c.siphoned (Energy Transfer).
func dealt(_c: Cast, _n: int) -> void:
	pass


# The terms it adds to its skill's (SkillTerms: what scales how, a check, damage, its impact), so the
# cost calculator prices it and modifiers find it eligible: t.add(&"rank_impact", "push"), t.check = true.
func terms(_t: SkillTerms) -> void:
	pass


# The modifiers on its holder's use of the skill it's on (Unit.mods()), for a hook given only the holder
# and a rank (a passive's): its rank and stat reads go through them (holder_rank(), Peel's reach).
func mods_on(holder: Unit) -> Modifiers:
	if holder == null or not holder.emblems():
		return Modifiers.NONE
	for x in holder.slots:
		if self in x.skill.behaviours:
			return holder.mods(x.skill)
	return Modifiers.NONE


# A hook's rank as channel c reads it through its holder's modifiers (mods_on()): whole, at least 1.
func holder_rank(holder: Unit, rank: int, c := &"rank_impact") -> int:
	return mods_on(holder).irank(rank, c)


# An equipment skill's armor (Unit.armor_defense()): the Defense it sets for `holder`, at `rank`, from `item`, the
# armor lending it. NO_ARMOR: it sets none (the usual), so the unit goes by what its other equipment sets, or unarmored
# (dex mod + con mod). Armor.
const NO_ARMOR := -999999


func armor(_holder: Unit, _rank: int, _item: Item) -> int:
	return NO_ARMOR


# The part of that Defense which is its holder's dexterity (Armor: the dex mod it adds): the part that only holds while it can move
# (Unit.armor_dex(), Battle.dex_dodge()).
func armor_dex(_holder: Unit, _rank: int, _item: Item) -> int:
	return 0


# An armor slot its passive gives its holder beyond the first (Unit.plate_skills(), Unit.plating): one armor more
# worn in it, its Defense added to what the armor proper sets and its AP drag and weight to what that costs. The
# rest of the slot's rules are these hooks, each defaulting to a plain slot. Power Armor, Scrap Plating.
func armor_slot() -> bool:
	return false


# Whether that slot works now, at `rank` (Unit.plates()): off, the armor in it stays worn and counts for nothing. `spent`: Power
# that blocks to come would have taken from the holder first, none in play (the AI asks how long a plate works: AI._plated()).
func slot_works(_holder: Unit, _rank: int, _spent := 0) -> bool:
	return true


# The Defense the armor worn in that slot confers, given the `defense` its equipment skills set for it.
func slot_defense(_holder: Unit, _rank: int, defense: int) -> int:
	return defense


# An attack of `power` damage that the armor in that slot blocked: it would have hit without it (Battle.roll_attack()).
func slot_blocked(_b: Battle, _holder: Unit, _rank: int, _power: int) -> void:
	pass


# The points of its holder's Power (Energy, or the reserve it runs on) that same block takes off it: what slot_blocked() takes,
# said before the roll so a foe can price it (AI.score()). 0: a plain slot.
func slot_toll(_holder: Unit, _rank: int, _power: int) -> int:
	return 0


# How many hotbar slots its skill takes, where it says (SlotCost: a number of its own, over what the skill's rarity tag
# gives); 0: it has no say. Skill.slots_taken() asks every behaviour, Unit.slot_cost() the unit.
func slots_taken() -> int:
	return 0


# It is its skill's own effect of an enchanted item: lent by one, the skill isn't ranked up by the enchantment
# (Item.skill_rank(), Skill.enchants()), it does its enchanted thing instead (Armor: +1 Defense).
func owns_enchant() -> bool:
	return false


# Used again while its caster channels it: the channel stops there, free, and nothing else happens
# (Battle.cast(); Clairvoyance).
func recast_stops() -> bool:
	return false


# Its skill's channel held through its holder's side's turn end (Battle.end_turn(); Clairvoyance:
# the pings move, then the channel's rank rises).
func held(_b: Battle, _holder: Unit) -> void:
	pass


# Its skill's grip still holds u as u's side's turn ends (Battle._grip(), a: the hold, by its holder beside it): grip.gd's
# drowning while submerged.
func gripping(_b: Battle, _u: Unit, _by: Unit, _a: Unit.Applied) -> void:
	pass


# Its skill's channel stopped, however it stopped (Battle.end_channel(): recast, interrupted, the skill lost, another channel
# begun): Rift's count starts (Battle.close_rift()).
func unchanneled(_b: Battle, _holder: Unit) -> void:
	pass


# It senses foes out of sight, and acts on what it sensed rather than holding still for its channel:
# the AI casts it with nothing else to go on (AI._scry(); Clairvoyance).
func senses() -> bool:
	return false


# It lays tile marks (Battle.lay_mark()) that would do something now - foes in sight to lay them toward, and
# none of its own still up: the AI casts it before it advances (AI._rally(); Warcry).
func marks(_b: Battle, _u: Unit) -> bool:
	return false


# A passive's: the AP a summoned unit `who` keeps on arriving, beyond what the summon gives (Behaviours/summon_per_rank.gd
# asks every passive its summoner has); `rank` is the holder's rank in it. Pure (Wake and Rake: its rank, for a `summon` unit).
func summon_ap(_holder: Unit, _rank: int, _who: Unit) -> int:
	return 0


# What apply() does at this rank, in Glossary markup: one or more lines of the skill's description. A behaviour says
# it here or in describe_as() (which reads its caster's modifiers) - each stands in for the other, so a behaviour that
# only has describe_as() needs no describe() of its own; one that has neither says nothing.
func describe(rank: int) -> String:
	if _saying:
		return ""
	_saying = true
	var said := describe_as(Cast.at(rank))
	_saying = false
	return said


# The same as its holder has it (Skill.markup() given a unit): c has the caster (or null), the skill, its
# rank and the caster's modifiers (c.mods) - no battle, no target. A behaviour that reads its numbers
# through c.impact_rank() / range_rank() / stat_mod() overrides this to say them the same way, so a
# modifier shows wherever it acts; by default, describe() at the rank.
func describe_as(c: Cast) -> String:
	return "" if _saying else describe(c.rank)


# What it adds to its skill's gist (Gist.parts()): a verb or target where it sets them (a summon: "Summons", "companion"),
# keys that choose a verb, and phrases without numbers - words come from WordsTuning (Gist.degree(), Gist.effect()). Pure.
# One that adds nothing leaves its skill's gist to the skill's other data (weak, if there is none: skill.py check).
func gist_parts(_c: Cast, _p: Gist.Parts) -> void:
	pass


var _saying := false  # describe() and describe_as() standing in for one another: the one that has no text of its own ends the loop


# A behaviour whose numbers scale (it declares rank or stat terms) writes its text once, in describe_as(),
# and needs no describe() (the base says describe_as() at the base cast). A sweep
# (sweep_test) holds each to it: a rho-up modifier must change what it says.



# Hooks: what a switched-on passive's behaviours do outside a cast (Unit.hooks()), each given the
# holder and the passive's rank. Each does nothing unless a behaviour says otherwise.

# Whether word that `teller` has grown suspicious of the holder reaches `listener`, an ally of the
# teller's (Battle.spread(); Bandwagon: a cha check).
func lets_word(_b: Battle, _holder: Unit, _rank: int, _teller: Unit, _listener: Unit) -> bool:
	return true


# What a step from `from` to `to` costs the holder, walking, where it costs `cost` so far (Battle.walk(),
# which the HUD's reach and preview use too). `bag` is shared by one walk's steps (Peel counts its tiles).
func step_cost(_b: Battle, _holder: Unit, _rank: int, _from: Vector2i, _to: Vector2i, cost: float, _bag: Dictionary) -> float:
	return cost


# The holder may Evade an area it stands in (Battle.evasion_for(): moving out of it to escape its blow, with a dex check): this
# passive says how, by changing `ev` - its reach in tiles (Evasive Technique), rungs easier (ease), a Limbo's stay, a Blade Dance's
# efficiency. A unit no passive gives a reach can't Evade.
func evading(_b: Battle, _holder: Unit, _rank: int, _ev: Evasion) -> void:
	pass


# The holder is about to take damage d from a hit (Unit.taking_hit, Battle._on_taking_hit()): how much it still takes
# (Molothrus passes some on).
func hurt(b: Battle, holder: Unit, rank: int, d: int) -> int:
	return spared(b, holder, rank, d)


# The pure half of hurt(): how much of a hit of d the holder still takes, reading nothing it changes. Resolution (hurt()) and the
# forecast (CastPlan.Blow.landed(), through Battle.blow_of()) both read it, so they agree (Long Night). A passive that moves
# other state when hit (Molothrus) overrides hurt() alone and is not forecast.
func spared(_b: Battle, _holder: Unit, _rank: int, d: int) -> int:
	return d


# The pure half of striking(): the damage the holder's each attack that lands on t adds (Intricacy). Resolution (striking(),
# below) and the forecast (Blow.landed()) both read it. Added after the roll's crit or glance, before t's mitigation.
func adds(_b: Battle, _holder: Unit, _rank: int, _t: Unit) -> int:
	return 0


# `holder` (or an illusion it raised) is about to hurt `victim` with `blow` (Unit.taking_hit, Battle._on_taking_hit()): what share
# 0..1 of it is Illusion Damage (Unit.hold_illusory()), the rest real. 0, the usual; it may set blow.rounds (Mentalist: rank).
func illusory(_b: Battle, _holder: Unit, _rank: int, _victim: Unit, _blow: Dictionary) -> float:
	return 0.0


# The holder's blow, carrying `tags` (Battle.hit_tags()), rolls its damage dice this many times and keeps the highest
# (Battle.damage_dice(), damage_range()'s forecast): 1, the usual; a passive that says more takes the most of them
# (Backstab: rank, on an ambush from the rear).
func rolls(_holder: Unit, _rank: int, _tags: Array[StringName]) -> int:
	return 1


# `u`, who put a status on `held` with this skill (e: its Effect, a: its Applied, a.by == u), was hit by blow.by
# (Unit.taking_hit, Battle._on_taking_hit()): the skill may end the status or change it (Snatch: a hit from its
# victim, or a friend of it close by, ends the disarm). Called for each such status on any unit; blow.damage
# is what u is about to take.
func answered(_b: Battle, _held: Unit, _e: Effect, _a: Unit.Applied, _u: Unit, _blow: Dictionary) -> void:
	pass


# u was taken out of the fight (Battle.neutralize(): how is &"downed", &"down" or &"killed"; by, who last hit it, may
# be null), anywhere on the field; the holder is another unit, standing (Deathlust: one dying near it
# eases its exhaustion).
func neutralized(_b: Battle, _holder: Unit, _rank: int, _u: Unit, _by: Unit, _how: StringName) -> void:
	pass


# u's skills d.skills are about to be switched off for d.turns (Unit.disable(), Battle._on_disabling()): d.by
# disables it (null: nobody), d.curse marks a curse's. The holder is d.by (asked first) or u itself: change
# d.turns (Coyote Scepter: + rank), or put something on u - a postponing status holds the disabling off
# (the postpone stat: Coyote Charm).
func disabling(_b: Battle, _holder: Unit, _rank: int, _u: Unit, _d: Dictionary) -> void:
	pass


# The holder is about to die an instant death, with HP left (Unit.slay(): Death, Luun's Smite): set d.defer to put
# it on borrowed time for that many rounds instead (Unit.defer(); an enchanted Coyote Charm).
func slain(_b: Battle, _holder: Unit, _rank: int, _d: Dictionary) -> void:
	pass


# A use of w.skill the holder paid for is over, with its whole cast (Battle._settle_wear()): w.gain is what it added to
# the holder's exhaustion, w.uses what it keeps - lower it (0: none) to ease it; w.felled holds whom it took out
# of the fight, and how (w.killed()). Deathlust: a skill that killed gains no exhaustion.
func wearing(_b: Battle, _holder: Unit, _rank: int, _w: Exhaustion.Wear) -> void:
	pass


# A skill use the holder makes (Battle.use_of()): its outermost cast() or cast_at() and everything inside it -
# every attack roll, an automatic repeat an effect sets off (Strike!'s restrike, Jugular's recast) - until it
# returns; a use chosen afresh (re-aimed by hand, or picked in an interrupt: Chaser) is another. Its rolls carry
# its `id` (Check.Roll.use); opening_rolls counts within it. The payload its passives read and change: at stage
# &"hit", once for each attack that lands (each Strike hit, any attacking skill's blow), before its damage:
# `dealt` is that hit's (0 deals none), `roll` its roll (crit, glance), `landed` the hits on `target` before it
# this use, `skill` the skill hitting, `bonus`, `defense` and `edge` what it rolled with (before a Strike row's
# penalty: Battle.attack_check() takes them). At stage &"end", as the use closes, once for each unit it landed
# on (`struck`): `landed` the hits on it, `dealt` 0 - what it's set to lands on `target` as one more blow, with
# `tags`; `missed` set, it missed. Heavy Strike: every hit's damage held back, then landed as one blow on a last roll.
class Volley:
	var battle: Battle
	var caster: Unit
	var id := 0  # the use's token: its rolls carry it (Check.Roll.use)
	var target: Unit
	var skill: Skill
	var tags: Array[StringName] = []
	var stage := &"hit"
	var dealt := 0
	var landed := 0
	var struck := {}  # Unit -> attacks of this use that landed on it
	var roll: Check.Roll
	var bonus := 0
	var defense := 0
	var edge := 0
	var missed := false
	var first := false  # the first of its side to use a skill this turn (Battle.first_to_act(): First Chair)
	var impact := 0  # impact its passives add to every effect of the use, damage and healing (opening(): Harmony's First Chair)
	var bag := {}  # scratch its passives share across the use (Heavy Strike's pools, Chaser's once)
	var chain := {}  # shared by the use and the uses it sets off (Chaser's chases): its friction (Battle.loops()), Chaser's count
	var strike: StrikeRider  # a chain skill's shape as it hits (chain.gd chain_hits()): set as each chain begins


# How a chain skill (Strike: chain.gd chain_hits()) hits, from its caster's passives (riding(): Brutal Strike, Strike Out, Striking
# Features, Record Striker, Decisive Strike, Strike!, Elemental Mastery). Numbers sum over the passives that add them, read
# rounded. The use carries it (Volley.strike); the AI's forecast reads the same (AI: a single attack's one roll).
class StrikeRider:
	var single := false  # one attack only
	var steady := 0.0  # its first this hits: no row penalty, and a miss among them doesn't end it
	var featured := 0.0  # its first this hits add cha mod, up to this
	var recording := 0.0  # its first this hits try to curse the target's leftmost skill (chain.gd record())
	var decisive := false  # after a critical the rest land; damage by the higher of dex and str mod
	var brutal := 0.0  # its first hit adds its weapon's rank + this
	var elemental := false  # it carries its caster's element; its first hit adds its highest mental mod
	var restrike := 0.0  # landing 12 hits in one use, it strikes again at once with this - 1 hits more

	static func of(u: Unit) -> StrikeRider:
		var sr := StrikeRider.new()
		for h in u.hooks():
			h[0].riding(u, h[1], sr)
		return sr


# A skill use as the AI plans it (AI._use_ratio()), before it rolls: the rolls it makes on `target` and what they are
# expected to deal, friction counted (the odds of a roll ahead in the use: Battle.friction_ahead()). A chain (Strike)
# stops at its first miss. `worth` is the damage the use is expected to deal, -1 until counted; a passive that changes
# how a use lands (forecasting()) sets it.
class Forecast:
	var battle: Battle
	var caster: Unit
	var skill: Skill
	var target: Unit
	var tags: Array[StringName] = []  # the attack's (Battle.hit_tags())
	var guess := -1  # the Defense it takes the target to have (Battle.hit_chance()'s)
	var rolls := 1  # attack rolls the use makes, at most
	var per := 0.0  # the damage of each that lands, average
	var worth := -1.0
	var flat := false  # odds() as the first roll's all through: no friction
	var loops := 0  # follow-ups a critical may set off, at most: each the use again, free, in a chain that loops (Chaser's chases: rank; Jugular's recasts, Behaviours/critical.gd: Battle.RECAST_LIMIT)
	var grace := 0  # rolls of such a chain that run free before its friction begins (Battle.loops())
	var rolled := -1  # a follow-up the AI is weighing, not begun: the rolls its chain has made since the critical set it off (-1: the use itself)

	# [hit, critical, glance] odds of the use's roll `i` (0 first), `plus` more to hit.
	func odds(i: int, plus := 0) -> Array[float]:
		return Battle.attack_odds(caster, skill, target, battle, guess, 0 if flat else i, plus, maxi(rolled + i + 1 - grace, 0) if rolled >= 0 and not flat else -1)

	# The chance that one of its rolls crits (a use that loops chases on one): each roll that lands and crits, the ones before it
	# landing without; the chain of them stops at its first miss.
	func crits() -> float:
		var sum := 0.0
		var live := 1.0
		for i in rolls:
			var o := odds(i)
			sum += live * o[1]
			live *= maxf(o[0] - o[1], 0.0)
		return sum

	# The chance that exactly k of its rolls land, k = 0 up: each lands with its own odds, and it ends at the first miss.
	func spread() -> Array[float]:
		var out: Array[float] = []
		var live := 1.0
		for i in rolls:
			var p := odds(i)[0]
			out.append(live * (1.0 - p))
			live *= p
		out.append(live)
		return out

	# What landing rolls alone deal on average: per for each.
	func landings() -> float:
		var sum := 0.0
		var k := 0
		for p in spread():
			sum += p * k * per
			k += 1
		return sum


# The holder's skill use (v: a Volley), as each attack lands and once it's done: change what lands (Heavy Strike).
func striking(b: Battle, holder: Unit, rank: int, v: Volley) -> void:
	if v.stage == &"hit" and v.dealt > 0 and v.target != null:
		v.dealt += adds(b, holder, rank, v.target)


# What the holder's chain skill (Strike) hits like (sr: a StrikeRider, chain.gd chain_hits() and the AI's forecast): add to it. Pure.
func riding(_holder: Unit, _rank: int, _sr: StrikeRider) -> void:
	pass


# The holder's skill use, as the AI weighs it (f: a Forecast): a passive that changes how the blows of a use land
# (Heavy Strike pools them behind one last roll) tells what the use is then expected to deal in f.worth, one that sets off
# more uses when a roll crits (Chaser) says how many and how soon friction begins in f.loops and f.grace. Pure.
func forecasting(_b: Battle, _holder: Unit, _rank: int, _f: Forecast) -> void:
	pass


# Whether the holder acts ahead of the units it moves with in a side's turn (AI.in_groups()), its action setting theirs off (Pack Hunt: the pack
# follows its blow). Pure.
func leads(_holder: Unit, _rank: int) -> bool:
	return false


# t, any unit but the holder, is about to be healed n (Unit.being_healed): how much of it t still gets
# (Molothrus siphons some).
func healing(_b: Battle, _holder: Unit, _rank: int, _t: Unit, n: int) -> int:
	return n


# t, any unit (the holder too, past its own Con AP), is about to lose `left` AP to a penalty (Unit.dock_ap(), Battle._on_docking()): how much
# of it t still loses (Load Bearing takes some into its holder's Con AP, for allies near).
func docking(_b: Battle, _holder: Unit, _rank: int, _t: Unit, left: float) -> float:
	return left


# The Affinity a learned passive's holder has for s, a skill on tree t of a choice it picked, where
# the choice alone gives it `a` (Unit.guest_affinity(); Illusionist: none of the guest penalty for
# the first rank of its school's spells). Read off its slot, whether or not it's switched on.
func affinity(_holder: Unit, _rank: int, _s: Skill, _t: SkillTab, a: int) -> int:
	return a


# What the holder, leading c, may count instead of its charisma mod when it orders u (Command.rank();
# Telepathy: its rank, for one ally a turn; Word to the Wise: its wis mod). The best answer of all its
# passives, or its charisma, wins. NO_MOD: nothing to offer.
const NO_MOD := -99


func command_mod(_c: Command, _holder: Unit, _rank: int, _u: Unit) -> int:
	return NO_MOD


# The holder, leading c, has just given u an order (Command.order(); Telepathy binds to it for the turn).
func ordered(_c: Command, _holder: Unit, _rank: int, _u: Unit) -> void:
	pass


# A teammate of the holder (itself too) opens a use of a skill (v: the Volley: v.caster, v.skill, v.first), before
# it rolls: a passive may add impact to the use (v.impact: Harmony's First Chair). Only the outermost use of a unit.
func opening(_b: Battle, _holder: Unit, _rank: int, _v: Volley) -> void:
	pass


# u, a teammate of the holder (itself too), has just passed a check it rolled: a contest or save it won, an attack
# that landed (Battle.check(), roll_attack()). Harmony builds a bonus on it.
func passed(_b: Battle, _holder: Unit, _rank: int, _u: Unit) -> void:
	pass


# A moment others may react to (Battle.react()): who it happens to, who brought it about, and the cast
# under way, if any. Reactions read and change it, in order (Battle.reactors()), each at most once:
# swap the cast's target (retarget()), lock it, add Defense against a roll already made, hold a falling
# unit up, or give the holder an interrupt (Battle.grant_interrupt()).
class Reaction:
	var battle: Battle
	var trigger: StringName  # &"attacked" (a hostile skill aimed at subject, before its roll), &"hit" (it landed on subject, before damage), &"crit" (by rolled a critical hit on subject: Chaser), &"fallen" (subject reached 0 HP), &"snap" (Snapping Turtle: subject, its holder, uses an offensive skill on by), &"struck" (by's hostile blow has hurt subject, who is up: Pack Hunt), &"cast" (subject, who is also by, has begun a cast, paid for and not yet landed: cast is it, its skill and target; Battle._cast_moment(): a reaction that interrupts its caster stops it)
	var subject: Unit
	var by: Unit  # who brought it about: the attacker (null: nobody, a flame)
	var cast: Cast  # the cast under way (its target is what retarget() swaps), or null
	var skill: Skill  # the passive being asked now (Battle.react() sets it before each)
	var locked := false  # its cast's target can't be swapped again (Gallantry): kept on the cast, for the moments after
	var guard := 0  # Defense its new target adds against the roll already made (Interject at rank 5+)
	var stay := false  # a falling subject holds at 0 HP until its interrupt is done (Final Act)
	var done: Array = []  # [holder, skill] that reacted, in order
	var rolled: Array = []  # [total, against] of the check the reaction just made, for the log (empty: none)

	# Makes `to` the cast's target in place of its own, unless the target is locked or it has no cast.
	func retarget(to: Unit) -> bool:
		if locked or cast == null or to == null or to == cast.target or not to.is_alive():
			return false
		cast.target = to
		return true

	# A reaction's check: holder's mod in stat + bonus (a defensive check, with the passive's tags: effects tagged
	# reaction count on it) against `against`'s (an offensive one), holder winning ties. Kept for the log.
	func contest(holder: Unit, stat: StringName, against: Unit, bonus := 0) -> bool:
		var vs := battle.check(holder, stat, against, stat, {role = &"defensive", tags = holder.skill_tags(skill), their_tags = [], bonus = bonus})
		rolled = [vs.mine.total, vs.theirs.total]
		return vs.won

	# The chance (0-1) contest() passes, without rolling: what a reaction's foils() weighs.
	func odds(holder: Unit, stat: StringName, against: Unit, bonus := 0) -> float:
		return Battle.odds(holder, stat, against, stat, {role = &"defensive", tags = holder.skill_tags(skill), their_tags = [], bonus = bonus})

	# Whether holder already reacted to this moment with some passive.
	func reacted(holder: Unit) -> bool:
		return done.any(func(d: Array): return d[0] == holder)


# The holder's passive meets a moment it may react to (Battle.react(); r.trigger says which, r.skill is
# this passive): what it does, if anything, true when it reacted. Asked only while the holder reacts()
# (not Jammed or stopped), and once per moment. A skill whose behaviour reacts carries the reaction tag.
func react(_r: Reaction, _holder: Unit, _rank: int) -> bool:
	return false
