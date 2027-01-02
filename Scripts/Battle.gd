class_name Battle
extends Node2D

signal phase_changed(was: Phase, now: Phase)
signal turn_changed(was: Faction, now: Faction)
signal initiative_rolled(rolls: Dictionary[Faction, Array])
signal traveled(u: Unit, from: Vector2i, path: Array[Vector2i])
signal used(caster: Unit, skill: Skill, at: Variant, dealt: int)  # at: the target Unit, or a cell
signal painted(c: Vector2i)  # paint() changed c's ground, or its layers changed (_restack()): the Ground layer recomposes around it
signal cast_applied(caster: Unit, skill: Skill, done: bool)  # the outermost cast() / cast_at() is over, all of it applied, before any interrupt it granted opens: what it shows plays from here (HUD._show())
signal scried(by: Unit, reach: int)  # by reached out to sense foes within reach tiles (ping(): Clairvoyance): squads off screen there explode (Meadows)
signal met(by: Faction, u: Unit)  # side `by` made out foe u for the first time this battle (sighted(); Knowledge learns what it is)
signal sprung(c: Vector2i, by: Unit)
signal marked(c: Vector2i, u: Unit, mark: Mark)  # u triggered a mark on c (_trigger()): its effects went on
signal toll_paid(u: Unit, hp: int)  # u lost hp walking (a per_tile effect, travel())
signal attacked(caster: Unit, target: Unit, d20: int, total: int, defense: int)  # an attack roll (cast())
signal attack_rolled(caster: Unit, target: Unit, roll: Check.Roll)  # the same roll's whole outcome, right after: hit, crit or glance (roll_attack())
signal layer_broke(c: Vector2i, what: Terrain, by: Unit)  # a brittle layer broke (expose(), _teeter())
signal layer_lifted(c: Vector2i, what: Terrain, why: StringName)  # a layer burned (fire) or blew (wind) away
signal teetered(u: Unit, total: int, dc: int, kept: bool)  # glass gave way under u; kept: it caught itself
signal evasion_moved(u: Unit, from: Vector2i, to: Vector2i)  # u moved out of an area to Evade it (evade_moving())
signal evaded(u: Unit, total: int, dc: int, share: float)  # u tried to dodge: share is how much still landed (evade())
signal meditated(u: Unit, room: int)  # a Meditation done: u may shift each stat up to room (respec())
signal respecced(u: Unit, changes: Dictionary)
signal bound(by: Unit, u: Unit, it: Item)  # a binding item (Shackles) put on u in place of its trinket (Behaviours/bind.gd)
signal freed(u: Unit, how: StringName, total: int, dc: int, done: bool)  # u worked at its shackles: unlock, pick or pry (unshackle())
signal mended(c: Vector2i, into: Terrain)  # a cracked startile finished repairing
signal ported(u: Unit, from: Vector2i, to: Vector2i)  # a unit stepped on a powered portal (Starway) and came out at its pair
signal contested(caster: Unit, target: Unit, total: int, against: int)  # a contest in place of one (Drown): won when total >= against
signal investigated(by: Unit, of: Unit, skill: Skill, total: int, against: int, close: bool)  # investigate(): seen through when total >= against
signal stalled(u: Unit, rank: int)  # u stalls the fight: Ramut's Ire builds on it, to this rank (_check_stall())
signal struggled(u: Unit, by: Unit, total: int, against: int)  # u, held, tries to move away from by's grip (_break_free()): free when total > against
signal fell_through(u: Unit)  # u was put on void with nothing to bear it (a push, a draw, a teleport, an unrestricted landing): it falls, as at 0 HP (_fall_through())
signal driven(u: Unit, by: Unit, tags: Array[StringName], went: int, hit: bool)  # u was forced to move (displace()): went tiles, its tags (shove, fear, entrance) riding on it; hit: it was stopped short by a unit or the edge and took the blow
signal gripped(u: Unit, by: Unit, dealt: int)  # u, still held as its turn ends, takes by's grip (_grip())
signal inspected(by: Unit, at: Vector2i, total: int, against: int)  # inspect(): by grows suspicious of the tile when total >= against
signal prayed(u: Unit, god: StringName, rank: int)  # pray(): u prays to its god (Pray)
signal untangled(by: Unit, of: Unit, total: int, against: int)  # inspect(): by, under Haluca, sees of's tags straight when total >= against
signal refused(u: Unit, leader: Unit)  # a traitor in leader's party won't do as it's told, or acted on its own side's turn (_refuse())
signal gossiped(by: Unit, of: Unit, won: bool, told: int)  # gossip(): by asked of for word; won, of told it what it recalls (told: how much was new)
signal build_swapped(unit: Unit)  # swap_build(): the unit took up another of its lettered builds (the HUD refreshes its card and bar)
signal doubted(by: Unit, of: Unit, total: int, against: int)  # doubt(): by grows suspicious of `of` when total >= against
signal told(by: Unit, to: Unit, of: Variant, heard: bool)  # spread(): by told an ally it suspects `of` (a unit or a tile); heard: the word got through
signal discovered(by: Unit, of: Variant)  # suspect(): by's first stack of suspicion of a unit or tile: something odd about it ("?")
signal unmasked(by: Unit, of: Variant, was: Read)  # suspect(): by now sees through what fooled or hid it; was: by's read before ("!")
signal left(u: Unit, how: StringName)  # u is gone from the map without a fall, as it stands: &"faded" (an illusion's spell ran out: _fade()) or &"released" (a summoner let it go: release()) - the HUD plays its death effect on a copy
signal vanished(by: Unit, of: Unit, was: Read)  # of slipped from by's sight before its very eyes (_vanish()); was: by's read before ("!?")
signal bumped(u: Unit, into: Unit)  # u's walk was stopped short by `into`, a unit it couldn't place: a recon level on it (travel(), note())
signal evaluated(u: Unit, skill: Skill, d20: int, total: int)  # an ally's Self-evaluation saw a roll u made using skill (evaluators())
signal downed(u: Unit)  # u took mortal damage with a heart left: it gets up as the turn ends (_on_downed())
signal dbno_changed(u: Unit, how: StringName)  # u is Downed (&"down": down but not out, Scripts/Downed.gd), was &"saved", or died of it (why: Downed.succumb())
signal held_fire(u: Unit, ally: Unit)  # u was about to attack an ally it couldn't tell for one, and caught itself (_holds_fire())
signal borrowed(u: Unit, how: StringName)  # a deferred death (the defer stat: Borrowed Time): &"begin", &"replay", &"survived", &"executed" (_borrowed())
signal revived(u: Unit, summoned: Unit)  # u got up, a heart spent; summoned: what came with it (a Regeneration Probe), or null
signal dropped(u: Unit, item: Item)  # u fell, leaving an item (its loot)
signal pulsed(u: Unit, healed: Dictionary)  # a Regeneration Pulse: unit -> HP it got back
signal channeled(u: Unit, skill: Skill, at: Vector2i)  # u began channeling a skill on a tile (Metea)
signal interrupted(u: Unit, ended: Array[StringName])  # what needed u's constant attention was broken off (interrupt(): Jam)
signal exploded(u: Unit, skill: Skill, at: Vector2i, hit: Dictionary)  # a channeled skill struck: unit -> damage taken
signal shattered(u: Unit, at: Vector2i)  # u broke a starpane, bludgeoning it
signal sapped(u: Unit, drained: Dictionary)  # Starsap: unit -> Energy (or HP) u drained from it
signal reverted(was: Unit, now: Unit)  # a Starman fell back into a Starmote
signal reformed(was: Unit, now: Unit)  # a Starmote reformed into a Starman
signal burned(u: Unit, hp: int, why: String)  # u took fire from a flame, a burning slot or a burning item
signal perfect(u: Unit)  # 36 Strike hits in a row: u healed PERFECT_HEAL
signal chanted(u: Unit, rank: int)  # u waited its turn out and chanted (Chant)
signal balked(u: Unit)  # u failed its wis check to act toward a death it believes in (CertainDeath.dares()): nothing happened, nothing was paid
signal unconvinced(u: Unit, leader: Unit, s: Skill, convinced: bool)  # u read an order to use s as a bad idea (Hunch.doubts()) and leader tried to convince it (Command.convince()); convinced false: it was not, and the order was wasted
signal leveled(caster: Unit, target: Unit, levels: int)  # Level Down took levels off target (0: none)
signal shaped(u: Unit, form: StringName, element: StringName)  # u took a beast's form (Beastshape), or its own back (form "")
signal disciplined(u: Unit, burned: int)  # u burned AP into an attack (Discipline)
signal neutralized(u: Unit, by: Unit, how: StringName)  # taken out of the fight (neutralize()): &"downed", &"down" (Downed), &"killed"; by: who last hit it
signal gained_xp(u: Unit, n: int, levels: int, from: Unit, saved: bool)  # u earned n XP from `from` falling, or being brought back (saved), and levels (Unit.gain_xp())
signal reacted(u: Unit, skill: Skill, r: Behaviour.Reaction)  # u's passive reacted to a moment (react()): r.trigger, r.subject, r.by
signal passive_fired(u: Unit, skill: Skill, amount: int, stat: StringName, rounded: int)  # a passive (or what a skill put on: regen) acted on u: amount of stat (&"hp", or &"exhaustion" for a passive that eased its holder's count; null skill: the stat itself acted, &"luck"), rounded -1 down, 1 up, 0 exact (passive()); the HUD signs it
signal interrupt_began(u: Unit)  # u acts out of turn (grant_interrupt(): Final Act); the turn under way waits
signal interrupt_ended(u: Unit)  # ...and the interrupted turn resumes
signal wary_passed(u: Unit, alerted: Array[Unit])  # u passed a Wary check (_wary_check()): it and alerted (u among them) are Wary
signal bond_shifted(a: Unit, b: Unit, was: int, now: int)  # a pair's bond moved a rung (Bonds.add): the HUD floats an emote for a viewer who makes it out
signal strained(caster: Unit, skill: Skill, units: Array[Unit])  # a subtle skill soured these units' ties (Grievance): the HUD narrates it as a mood unless its side notices
signal brought_back(u: Unit, by: Unit)  # rescued(): by brought u back from down or dead - saved its life (Bonds)
signal anxious(u: Unit, unease: float)  # u failed a composure check (Anxiety.note()): its unease grew; the HUD shows it as an emote for a viewer who perceives it
signal objective_changed  # something a map objective counts moved (the Meadows' kills, its portal's clock): the HUD redraws its objective panel
signal popped(u: Unit, from: Vector2i, to: Vector2i)  # pop(): u left the top of a stack on `from` for a smaller one on `to` (ride())

enum Phase { INITIATIVE, TURNS, OVER, PREP }  # PREP: before the initiative roll, the player looks the field over (prepare()), then begin()s

# Terrain loaded when the class first runs, not preloaded: a Terrain's effects reach back to Battle
# (Effect's text), so a compile-time preload here can catch Terrain.gd mid-compile.
static var PLAIN: Terrain:
	get: return load("res://Terrain/grass.tres")  # tiles with no terrain set
static var UNIT: PackedScene:
	get: return load("res://Scenes/unit.tscn")
const MEDIUM := 3  # size assumed for a target not yet chosen
const PASS_SHARE := 0.1  # of the size penalty for moving through a unit, taken off per point of dex mod
const DISCIPLINE_HIT := 2  # to hit, a point of Discipline (discipline_points())
const DISCIPLINE_DAMAGE := 0.1  # more damage, a point of Discipline per point of the attack's stat mod (at least 1)
const REACTION := &"reaction"  # the tag a skill whose behaviour reacts carries (react() asks only those: Util/skill.py check)
const PERFECT_HITS := 36  # Strike hits in a row (Strike!'s three) for a Perfect...
const PERFECT_HEAL := 300  # ...healing this much at once, true (Behaviours/chain.gd)
const SLAM := 2  # blunt HP for each tile of a push stopped short by a unit or the map's edge (displace())
const SELF_DRIVEN: Array[StringName] = [&"fear", &"entrance"]  # forced-move tags that are the unit moving itself (displace()): it faces where it goes and pays the walk in movement AP
const DRIVES := {&"shove": 1, &"fear": 1, &"entrance": -1}  # the Effect stats that move their holder: away (1) or toward (-1) whoever put them on (drive())
const PULSE_REACH := 3  # tiles a Regeneration Pulse reaches (_pulse())
const WORD := 4  # tiles (+ its cha mod) within which a unit tells its allies what it's grown suspicious of (spread())
const XP_NEAR := 3.0  # tiles from a unit falling or brought back within which others get a share of its XP (_share())
const RECAST_LIMIT := 20  # recasts on a natural 20 in a row (Jugular: "without limit for now"; again()), a guard on a rigged rng
var _recasts := 0
var _resolving: Array[Behaviour.Cast] = []  # casts under way, innermost last: told when their target is neutralized (felled())
var _aimed: Dictionary[Unit, Dictionary] = {}  # caster -> {target: times it used a skill on it} this battle (aimed())
var _firsts: Dictionary[Unit, Dictionary] = {}  # unit -> {what: true} it has shown this battle (first_time())
var _reacted: Dictionary[Unit, Dictionary] = {}  # holder -> {passive: times it reacted this battle} (times_reacted())
var interrupter: Unit  # acting out of turn (grant_interrupt()): while set, only it acts (_acting())
var directed := Callable()  # (unit) -> bool: a person picks that unit's interrupt (the HUD sets it for the player's side); unset, every unit's is the AI's
var _interrupts: Array = []  # [unit, actions, only, chain, aim, close, cause] waiting their turn to interrupt, first first
var interrupt_cause := {}  # {by, skill, aimed} of the open interrupt: the passive (and holder) whose reaction granted it, aimed: no one picks (grant_interrupt()'s aim). {}: none did. The HUD reads it to show a cause's follow-up blows as one beat (w51)
var _cause := {}  # the passive being asked (react_with()): what grant_interrupt() files an interrupt under
var _interrupt_left := 0  # actions the interrupter has left
var _interrupt_chain := {}  # the use chain the interrupter's uses join (Behaviour.Volley.chain: a Chaser's chase), or empty
var _interrupt_ap: AP  # the free AP its skill uses are paid from, taken back as it ends
var _picked: Array[Unit] = []  # the units the outermost cast()'s caster picked by hand
var _charge := {}  # target (Unit or cell) -> impact: the outermost cast()'s or cast_at()'s half-baked charge (HUD.fill: CastFill.impact()); empty: whole
var _charge_by: Unit  # ...and whose cast it is (a reaction's cast inside it lands whole)
var _chosen := ""  # what the outermost cast_at()'s caster chose of its behaviours' choices() ("": they choose)
var _wears: Array[Exhaustion.Wear] = []  # uses paid for in the cast under way, settled as the outermost is done (_settle_wear(): Behaviour.wearing())
var _aims: Array[Unit] = []  # whom each cast() under way is aimed at, innermost last
var _casting := 0  # cast() / cast_at() calls under way: an interrupt opens once the outermost is done


# A cast is under way (cast(), cast_at(), and what they set off): it hasn't applied all of itself yet (cast_applied).
func casting() -> bool:
	return _casting > 0
var _flair := {}  # Unit -> {crit, chance}: its attack rolls' outcomes this cast (roll_attack()), passed with its action as the cast is done (Unit.animate: a flourish)
var _uses: Dictionary = {}  # Unit -> Behaviour.Volley: the skill use each caster has under way (use_of())
var _use_count := 0  # uses opened this battle: the next one's id
var _reacting := 0  # react() calls under way: an interrupt granted in one opens after it
var _reactor: Unit  # a unit answering a moment with a skill, out of turn (react_cast()): _acting() lets it
var _broken: Dictionary[Unit, int] = {}  # how many times each unit has been interrupted (interrupt()): a cast whose caster's count moved meanwhile fizzles (_cast_moment())
var _reacted_turn := {}  # [unit, skill] -> [turns_begun, times] it reacted in that turn (reacted_this_turn())
var _settling: Unit  # falling after its interrupt (_settle())
const INTERRUPT_AP := 99.0  # a free action: AP enough for any skill, for skill uses only
const STAR_SLOW := 2.0  # Power back on the star lattice, x its usual resting rate: linked to a source with any Power in it...
const STAR_FAST := 5.0  # ...up to a full one (an empty source gives nothing)
const STAR_ENERGY := 0.3  # regular Energy gets this share of what the boost adds (+10 for Power: +3)
const STAR_CAPACITY := 20  # Power a starpower source holds full
static var STARPANE: Terrain:
	get: return load("res://Terrain/starpane.tres")
static var STARTILE: Terrain:
	get: return load("res://Terrain/startile.tres")
static var BRAINFOG: Terrain:
	get: return load("res://Terrain/brainfog.tres")  # laid by Battle.fog(), a copy per rank (ranked())
static var FLOOD: Terrain:
	get: return load("res://Terrain/flood.tres")  # laid by Battle.flood(), a copy per depth (ranked(): its depth 1 x rank)
static var STONE: Terrain:
	get: return load("res://Terrain/stone.tres")  # an Emergency Exit's pocket
const POCKETS := Vector2i(1000, 0)  # where pockets lie: on the map, out of reach but through their doors
const RIFT_FORMATION := "res://Formations/undine_and_sirens.tres"  # what comes out of a Rift's domain
var pockets: Array[Pocket] = []
var demons: Faction = load("res://Factions/demons.tres")
const SIGNAL_FULL := 5  # a source's full signal in tiles (a generator's rank; a startile holding charge, unranked, radiates up to it); a cracked startile mends this much progress, at a rate of the signal on it a round
static var SICKNESS: Effect:
	get: return load("res://Effects/resurrection_sickness.tres")
static var REFORMING: Effect:
	get: return load("res://Effects/reforming.tres")
static var ASPHYXIA: Effect:
	get: return load("res://Effects/asphyxia.tres")

@export var spawns: Dictionary[Faction, Vector2i] = {}  # where a player's starter joins each side
@export var rewards: Array[Item] = []  # what the player's side gets for winning (the victory screen; Game.stash)

var where := ""  # the key of where this is, for what the player's side finds out (Knowledge.place_now())
var player: Unit  # the starter made on the entry screen; null when there's none
var spoils: Array = []  # [item, the side of whoever dropped it], as units fall (_on_died())
var fallen: Array[Unit] = []  # down with a heart spent, getting up as the turn ends (_on_downed())
@export var companions: Array[Role] = []  # starters of these classes join the fight beside the player, as their own side, but the player's class's (the Astral Envoy)
@export var companion_side: Faction  # theirs: allied with the player's (Faction.sides_with_player)
@export var companion_cells: Array[Vector2i] = []  # where they stand, in order
@export var starpanes: Array[Vector2i] = []  # tiles the star lattice crosses: starpanes, joined side-on to their neighbours (the Astral Envoy)
@export var starpower: Dictionary[Vector2i, float] = {}  # starpower sources on the lattice -> how full each starts (0 to 1)
var panes: Dictionary[Vector2i, bool] = {}  # starpanes still whole: a bludgeoning skill used on one with no target breaks it (attempt())
var charge: Dictionary[Vector2i, int] = {}  # Power in each starpower source, up to STAR_CAPACITY (Starsap fills them)
var portals: Dictionary[Vector2i, Vector2i] = {}  # portal tiles (tag portal: a Starway) -> the one each is paired with, both ways (pair_portals())
var _signal := {}  # the signal field (_field()): cell -> [signal left, nearest reaching source's distance, live sources feeding it]
var _signal_key: Array = []  # what it was worked out from: [_layer_ver, panes, charge] hashed
var _layer_ver := 0  # bumped whenever a layer is laid, lost or changes (_register(), _unregister())

@export var prep := false  # the battle opens in Phase.PREP (as one started from the entry screen does: Game.starter.prep)
var studied: Dictionary[Faction, Dictionary] = {}  # what each side read better in preparation (prepare(), an intel use): unit or tile -> recon levels more it reads it at
var noticed: Dictionary[Unit, Dictionary] = {}  # recon a unit has gained on its own (note()): unit -> {unit or tile -> recon levels more it reads it at}
var prepped: Dictionary[Faction, Dictionary] = {}  # what each side's units spent their preparation uses on (prepare(), Prep.USES): "use id:unit name" (_spent_key()) -> the targets
var phase := Phase.INITIATIVE:
	set(v):
		if Snapshot.restoring:  # restored as it was (Snapshot.restore()): stored, nothing follows
			phase = v
			return
		if v == phase:
			return
		var was := phase
		phase = v
		phase_changed.emit(was, v)  # before _enter, so a chained change arrives in order
		_enter(v)

var ending_turn := false  # inside end_turn(): a side falling now doesn't pass the turn, end_turn() does

# Whose turn it is. Its units get fresh AP and movement as it starts.
var turn: Faction:
	set(v):
		if Snapshot.restoring:  # restored as it was (Snapshot.restore()): stored, nothing follows
			turn = v
			return
		if v == turn:
			return
		var was := turn
		turn = v
		turns_begun += 1
		for u in members(v):
			if u.auto_spent > 0 and not u.enforced():
				u.refund_auto()  # back in the player's hands: what was spent for it comes back (Unit.auto_spent)
			u.refresh()
			u.rise()  # forced to its knees (a broken guard, a parried attack): up again as its side's turn begins
			if u.channel:
				u.channel.turns += 1
		_to_look.clear()
		for u in members(v):
			if lazy_looks:
				_to_look.append(u)  # it looks over the turn change's frames (look_ahead()), else as it acts (looks_done()); the player's side before the player can act (HUD._on_turn())
			else:
				_look_harder(u)
			_starkind(u, false)
		turn_changed.emit(was, v)
		for u in members(v):  # after the signal: poison can end a side, and with it this turn
			_mend(u)

var lazy_looks := false  # a watched battle (HUD): a side takes its opening looks (_look_harder) as the turn change shows (w68: the player's 23 at once were 165 ms)
var _to_look: Array[Unit] = []  # of the side whose turn began, those yet to take them (look_ahead())

var order: Array[Faction] = []  # turn order, highest initiative first
var rolls: Dictionary[Faction, Array] = {}  # this battle's initiative d20s, per faction
var unit_rolls: Dictionary[Unit, int] = {}  # the same d20s, by who rolled them

# Which unit stands on which cell. TileSet custom data is per tile type, so it can't hold this.
var units: Dictionary[Vector2i, Unit] = {}
var restless := {}  # the Restless Dead ?? -> the allies that have noticed it (Scripts/Undead.gd)
const UNDEAD := preload("res://Scripts/Undead.gd")
var away: Array[Departure] = []  # units that Depart: off the field for a time, then back (Departure; Scout)
var inside: Dictionary[Unit, Unit] = {}  # a unit sharing another's tile (a mist: Coalescing, engulf(); a rider of a stack: ride()) -> the one in units[], which keeps the tile; a rider takes it as that one leaves, in the order they joined (stack_at())

var rng := RandomNumberGenerator.new()
var journal := Journal.new(self)  # the action log: every move and action, the seed it began from, and the snapshots undo_last() goes back to (Scripts/Journal.gd)
var undo_for := Callable()  # (unit) -> bool: whose moves and actions keep a snapshot to take back (undo_last()); _ready() sets mind.keeps (a unit with an undo left); unset: nobody's (a snapshot is ~2 ms)
var mind := Mindpalace.new(self)  # Mindpalace: undo uses, the clock share back, a rung harder wis checks (Scripts/Mindpalace.gd); outside every snapshot
var commands: Array[Command] = []  # every Command made for this battle (Command._init): a step taken back (Snapshot) brings back its orders and locks too
var prediction := Prediction.new()  # who has guessed what this turn (Prediction: the HUD's forecasts and the AI's judged odds spend from it)
var zones: Array[Zone] = []  # areas laid by skills (Darkstone's darkness)
var revealed: Dictionary[Vector2i, bool] = {}  # sprung traps: no longer concealed
var _seers: Array[Unit] = []  # units that began a Clairvoyance channel, while they hold it (pinged())
var _blind_to_pings := false  # while ping() asks what its side sees without them
static var IRE: Skill:
	get: return load("res://Skills/ramuts_ire.tres")

# Ramut's Ire waits out this many stalled turns in a row, times the units still standing on the smallest
# side (stealth missions, quieter battles: more; < 0: never; _check_stall()).
@export var ire_grace := 1.0
var stalled_turns: Dictionary[Faction, int] = {}  # each side's turns in a row ended with none of its units making out a foe
var hastened: Dictionary[Faction, int] = {}  # turns taken off each side's wait for the Ire (Pray, to Ramut)
var acted: Dictionary[Unit, int] = {}  # unit -> the turns_begun of the last turn it used a skill in (first_to_act())
var turns_begun := 0  # sides' turns started so far this battle: when an effect was put on (Unit.Applied.since)
var anxiety := Anxiety.new(self)  # what didn't work unsettles (Scripts/Anxiety.gd)
var death := CertainDeath.new(self)  # Certain Death: who believes what kills it, and the wis check to act toward it (Scripts/CertainDeath.gd)
var resolved := Resolve.new(self)  # its mirror: stacks of Resolve (Scripts/Resolve.gd)
var bonds := Bonds.new(self)  # each pair's bond (Scripts/Bonds.gd): grows from this battle's signals; Command and Assault read it
var partners := Partners.new(self)  # a Ranger's partner may go its own way each turn (Scripts/Partners.gd)
var ranks := Ranks.new()  # each side's units by HP, physical and magical Defense, lowest first (Scripts/Ranks.gd: AI._herd_plan())
var stalling: Array[Unit] = []  # units stalling the fight as the last turn ended: Ramut's Ire builds on them (_check_stall())
var snares: Dictionary[Vector2i, Snare] = {}  # traps units have laid (lay()), over the ground
var debris: Dictionary[Vector2i, Debris] = {}  # evidence hiding units leave behind (_scatter())
var flames: Dictionary[Vector2i, Flame] = {}  # tiles on fire (Flamewall)
var layers: Dictionary[Vector2i, Array] = {}  # cell -> the layers laid over its ground, top first (lay_layer())
var _tiles := {}  # tile -> a planner's read of it, for the stretch _tiles_epoch (_tile_read())
var _tiles_epoch := -1
var _tiles_by: Unit
var _tiles_at: Vector2i
var _seen := {}  # unit -> [where it stood, whether u made it out there]: a planner's reading of who it can place, for the stretch _seen_epoch of u at _seen_at (_located())
var _seen_epoch := -1
var _seen_by: Unit
var _seen_at: Vector2i
var _concealed_tiles: Array = []  # [source, atlas coords, alternative] of the map's concealed tiles, after a first entry marking them looked for (_maybe_hidden())
var _views: Dictionary[Vector2i, Terrain] = {}  # terrain() of a stacked cell, until its stack changes
var _lit: Dictionary[Vector2i, int] = {}  # cells whose ground or layers carry the light tag -> the light they shed (Terrain.level, at least 1): _relight()
var light_zone: Zone  # their glare (Perception's light kind), radiated from _lit (radiate()); in zones while it covers a cell
@export var stacked: Array[TileStack] = []  # layers the scene lays at the start, bottom-up (leaves, glass...)
var marks: Dictionary[Vector2i, Array] = {}  # cell -> the Marks laid on it, oldest first (lay_mark()): one-use tile effects, disturbed earth
var objectives: Array[Callable] = []  # what a map asks of the player's side besides the last foe standing: each takes the side's Faction and returns its status text ("" for none; lines split on \n). The HUD's objective panel lists them (Meadows adds its kill tally)
var reserves: Dictionary[Faction, int] = {}  # per lasting side: heads still off screen, each of which rolls initiative with the standing (Incursion's squads), so the side's figure shows its strength
@export var lasting: Array[Faction] = []  # sides that stay in the fight with nobody standing (the Meadows' demons, who keep coming): the battle doesn't end for want of them
@export var sight := true  # units perceive only within their wisdom total in tiles, and make out appearances within half that, the range shared across their side (in_range(); Perception.unit()). Off: no limit
var screens := false  # some ground here is brush (set by paint() and the Meadows as it makes some): in_range() walks the line between eyes and target only then (screened())
var sighted_when: Dictionary[Faction, Dictionary] = {}  # side -> {foe: {since: turns_begun then, moves: its movement as read, 0 unread}}: how stale a sighting is, and how far the foe could have got since (AI.clues())
var attacks: Dictionary[Faction, Array] = {}  # side -> [{tiles: where an attacker it couldn't place could have struck from, since}] (_note_attack())
var swept: Dictionary[Faction, Dictionary] = {}  # side -> {tile: turns_begun when one of its units last searched it} (search())
var sightings: Dictionary[Faction, Dictionary] = {}  # side -> {foe: where it last made it out}: where its units go looking when none is in sight (AI._hunt())
var _marked_at: Dictionary = {}  # unit -> the cell its sight last joined explored from (known_ground())
var explored: Dictionary[Faction, Dictionary] = {}  # side -> {tile: true}: ground its sight has reached this battle (sight_cells(); the fog of war remembers it, Overlay)
@export var conditions: Array[StringName] = []  # the area's conditions: &"fog" is fog_rank 1 (older maps)
@export_range(0, 5) var fog_rank := 0  # area-wide fog: sight is divided by 1 + rank for all (0 none); fog zones add theirs over the tiles they cover (fog_at())
@export_range(0.0, 3.0, 0.05) var gloom := 1.0  # how dark this map looks: multiplies the fog of war's unseen shade and darkness zones' shade (Overlay.FOG_UNSEEN, DARK_SHADE, DARK_MAX; 1 as designed, 0 none, more gloomier); looks only
@export_range(0.0, 3.0, 0.05) var haze := 1.0  # how hazy this map looks: multiplies the white wash of fog (Overlay.HAZE_SHADE, HAZE_MAX); looks only, sight is fog_rank's
@export_range(0.5, 1.5, 0.5) var difficulty := 1.0  # the area's difficulty (Difficulty.area()): 0.5 gentle, 1 standard, 1.5 harsh - spawn caps, portals (the Meadows)
var winner: Faction  # a side that won outright (escape()), whoever's still standing
@export var area_tags: Array[StringName] = []  # what the whole battlefield is (indoors, city, forest, desert...): debris where its tiles say nothing

# What a hiding unit leaves on the ground, by the tags of the tile (then the area): the first that
# matches. Tiles matching none get none.
const DEBRIS_KINDS := [
	[[&"stone", &"indoors", &"city"], "Rubble"],
	[[&"tree", &"outdoors"], "Leaves"],
	[[&"grass", &"shrubbery", &"forest"], "Disturbed foliage, twigs"],
	[[&"mud", &"snow", &"sand", &"mountains", &"desert", &"taiga"], "Depressions"],
]
const HIT_TURNS := 6  # turns an attack from an unseen foe stays a clue to where it is (attacks_on())
const SWEEP_TURNS := 4  # turns a tile its side searched counts as looked over: no guessing there (AI.clues())
const CLEAN_HIDE := 15  # a hiding roll this high or more is a good job: little debris, further off
const FAIR_HIDE := 10  # ...this high, a middling one; below it, a poor one
# By how well it hid (good, middling, poor): [fewest, most] debris left, and [nearest, furthest] tiles off.
const LITTER := [[[1, 2], [2, 4]], [[2, 3], [1, 3]], [[3, 4], [1, 2]]]
const HAZARD_TILES := 2.0  # steering: movement a point of foreseen HP loss weighs as (a 3.5 damage trap, a 1d6, is a 7 tile detour; tuned by the sims, docs/plans/path-foresight.md); AP loss weighs 1 a point
const SUSPECT_TILES := 3.0  # movement a tile it suspects hides something (Read.hint: "disturbed earth?") weighs, at least; the AI used to count one as 10
const SUSPECT_STACKS := 3  # the most stacks of suspicion of a tile (Unit.suspects()) that add to its SUSPECT_TILES (dread()): a guess
const HELP_PULL := 0.75  # movement a tile with a known helpful mark (Charge!) takes off a step onto it, in route() and the AI's approach: less than a tile, so it only tips a choice
const STEER_MARGIN := 2  # tiles either side of its straight run that a steered route may wander (route())
const EARTHWORK_COST := 1.5  # disturbed earth (earthwork()): what entering it costs its side's enemies, times the usual


# Evidence a unit left hiding: whoever can make out the tile sees it (but not who left it).
class Debris:
	var kind: String
	var by: Unit
	var faction: Faction
	var since: int
	var far := 4  # how far off it could have been left: past this + its hider's dex mod, the trail's gone cold

	func _init(k: String, u: Unit, t: int) -> void:
		kind = k
		by = u
		faction = u.faction
		since = t


# A mark laid on a tile (lay_mark()): effects put on whoever triggers it, a trigger and a lifetime, so
# later skills lay their own without a kind of their own (Warcry's Charge! and Routed!, disturbed earth
# from Pray). `on`: &"enter" as a unit walks onto the tile (travel(), place()) or &"end" as its turn ends
# there. `who` says whom it triggers on, from its side's view: &"allies", &"foes" or &"any". A trigger puts
# each of `effects` on the unit (at `rank`, for the effect's own turns or `effect_turns`) and uses it up,
# when `uses` runs out (0: it keeps going till its turns do). It lasts `turns` of its side's turns.
# Entering costs those it triggers on `cost` more movement and `wade` times as much (stride()), and
# hazard() counts what a known one would do to a walker. Who knows it's there: its side and those told
# (`known`), everyone when its `concealment` is 0 (fire, Warcry's squares: plainly visible), else
# whoever reads the tile well enough (Perception.tile(), like a trap).
class Mark:
	var kind: StringName  # what it is (&"charge", &"routed", &"earthwork"): its name's key and look
	var name := ""
	var by: Unit
	var faction: Faction
	var effects: Array[Effect] = []
	var rank := 1
	var who := &"any"
	var on := &"enter"
	var turns := 3
	var uses := 1
	var effect_turns := 1  # how many turn-ends its effects last on whoever triggers it: 1 is until its turn ends
	var cost := 0.0
	var wade := 1.0
	var concealment := 0
	var known: Dictionary[Unit, bool] = {}
	var tint := Color.WHITE  # how it's drawn (Overlay): its colour and whether it swells (1), shrinks (-1) or stays (0)
	var swell := 0

	func _init(k: StringName, u: Unit, f: Faction = null) -> void:
		kind = k
		name = String(k).capitalize()
		by = u
		faction = f if f else (u.faction if u else null)

	# Whether it triggers on u: by `who`, as its side sees u.
	func hits(u: Unit) -> bool:
		match who:
			&"allies":
				return Faction.friends(u.faction, faction)
			&"foes":
				return not Faction.friends(u.faction, faction)
		return true

	# Whether o is simply told of it: its side, or someone it was passed word to. Everyone, if nothing hides it.
	func told(o: Unit) -> bool:
		return concealment <= 0 or Faction.friends(o.faction, faction) or o in known

	# Whether it would do u good to step onto it: it triggers on u, harms it nowhere, and puts something helpful on it.
	func helps(u: Unit) -> bool:
		return on == &"enter" and hits(u) and not harms(u) and effects.any(func(e: Effect): return e.helps() > 0)

	# Whether it would hurt u to step onto it: it triggers on u, and costs it movement or puts a harmful effect on it.
	func harms(u: Unit) -> bool:
		return on == &"enter" and hits(u) and (cost > 0.0 or wade > 1.0 or effects.any(func(e: Effect): return e.helps() < 0))


# A tile on fire (Flamewall): whoever enters it, or ends its turn on it, takes 1d8 + its setter's wis
# mod in fire. Burns out after its setter's side's turns.
class Flame:
	var by: Unit
	var faction: Faction
	var turns: int
	var bonus: int

	func _init(u: Unit, t: int) -> void:
		by = u
		faction = u.faction
		turns = t
		bonus = u.mod(&"wisdom")


# A trap a unit laid on a tile. Who knows of it sees it plainly; with Hazard Expert (`word`), its
# setter's allies who weren't told still get a vibe that traps were set there.
class Snare:
	var terrain: Terrain  # the ground with the trap in it, standing in for the map's (Battle.terrain())
	var by: Unit
	var faction: Faction
	var known: Dictionary[Unit, bool] = {}
	var word := false

	func _init(t: Terrain, u: Unit) -> void:
		terrain = t
		by = u
		faction = u.faction


# Concealment laid over tiles: levels by cell, lasting some of the caster faction's turns.
class Zone:
	var kind: StringName
	var levels: Dictionary[Vector2i, int]
	var turns: int
	var faction: Faction
	var allied := false  # conceals only its side's units in it, and not the ground (Pray, to Luun)

	func _init(k: StringName, l: Dictionary[Vector2i, int], t: int, f: Faction, a := false) -> void:
		kind = k
		levels = l
		turns = t
		faction = f
		allied = a

# A layer laid over a tile's ground (tile stacks): what it is, whether the ground beneath acts too, and
# how far a repair has come (a cracked startile).
class Pocket:
	var kind: StringName  # &"domain" (a Rift's) or &"refuge" (an Emergency Exit's)
	var by: Unit
	var skill: Skill
	var origin: Vector2i  # its door on the field
	var door: Vector2i  # its door inside
	var centre: Vector2i
	var cells: Array[Vector2i] = []
	var turns := -1  # its maker's side's turns left before it ends; -1: while its Rift is channeled, the count waiting until it stops
	var open := true  # the field door stands open
	var marks: Array = []  # PortalMarks: [the field door's, the escape portal's]


class Layer:
	var terrain: Terrain
	var passes: bool
	var rank := 0  # a Flood's depth
	var turns := 0  # its setter's side's turns left before it drains away (a Flood); 0: it lasts
	var faction: Faction  # whose turns count it down
	var repairing := 0  # rounds of mending done
	var repair_goal := 0  # progress it takes (a cracked startile: SIGNAL_FULL; Stardust: rounds, its distance from the nearest source); 0: not begun
	var lapse := 0  # rounds it lasts unpowered (a startile its skill laid: rank); 0: it lasts (_repair_tiles())
	var dark := 0  # rounds it has gone unpowered in a row
	var brittle := false  # breaks to blunt damage even where its terrain doesn't (a generator its skill laid)
	var power := 0  # a signal source's rank where its skill sets one (a generator it laid: the skill's rank); 0: its terrain's power_rank
	var by: Unit  # an illusion's caster (Mirage; its faction is `faction`, its rank the trickery it carries, its turns how long it holds)
	var seen: Dictionary[Unit, int] = {}  # per viewer, an illusion: 1 unmasked, 2 immune (Mirage.level()); none: fooled

	func _init(t: Terrain, through: bool) -> void:
		terrain = t
		passes = through

@onready var map: TileMapLayer = $Map


func _ready() -> void:
	if not undo_for.is_valid():
		undo_for = mind.keeps  # (a replay sets its own before it readies)
	journal.begin()  # what this battle began from, before the starter is used up (a replay rebuilds it)
	used.connect(func(caster: Unit, skill: Skill, at: Variant, _dealt: int): Downed.acted(caster, skill, at))  # a Downed unit's uses count (Enmity)
	used.connect(_tip_off)
	traveled.connect(_mirror)
	for c in starpower:
		charge[c] = roundi(clampf(starpower[c], 0.0, 1.0) * STAR_CAPACITY)
		lay_layer(c, STARTILE, true)  # an overlay: the ground beneath still counts
	for c in starpanes:
		lay_layer(c, STARPANE, true)
	for st in stacked:
		for c in st.cells:
			lay_layer(c, st.terrain, st.passes())
	if lay_locales:
		for l in locales:
			l.lay(self)
	if Game.starter:
		prep = prep or Game.starter.get("prep", false)
		player = starter(Game.starter)
		$Units.add_child(player, true)
		_join_companions(Game.starter.role)
		Game.starter = {}  # used up
	for u: Unit in $Units.get_children():
		if u.with_player and player:
			u.faction = player.faction
			u._show_faction()
		if not move(u, u.cell):
			push_error("%s has no free cell at %s" % [u.name, u.cell])
			u.free()
			continue
		_listen(u)
	if player:
		_field_party()
	bonds.start(units.values())
	for u: Unit in units.values():
		for t: Unit in units.values():
			if u.faction and t.faction and not Faction.friends(u.faction, t.faction) and Perception.cover(self, t) == 0:
				sighted(u.faction, t, t.cell)  # each side knows where the others drew up in the open
	for u: Unit in units.values():
		_line_up(u)
	if player:
		where = Knowledge.place_now(self)
		Knowledge.watch(self, where)  # what the player's side finds out of this place (Scripts/Knowledge.gd)
	Stats.watch(self)  # statistics (Scripts/Stats.gd): listens from here on, writes a week's bucket when the battle ends
	_light_scene()
	if GroundLayer.wanted():
		ground = GroundLayer.over(map, heights, layers)
		painted.connect(ground.repaint)
	if prep:
		phase = Phase.PREP  # held there till begin()
	else:
		_enter(phase)


# A unit drawn up before the fight faces the nearest foe by faction (it has no facing yet), so the first
# blows have a front, flanks and a rear to land on; one with no foe in the field faces none.
func _line_up(u: Unit) -> void:
	if u.facing != Vector2.ZERO or not u.faction:
		return
	var near: Unit = null
	for t: Unit in units.values():
		if t.faction and not Faction.friends(u.faction, t.faction) and (near == null or Command.tiles(u.cell, t.cell) < Command.tiles(u.cell, near.cell)):
			near = t
	if near:
		u.face(near.cell)


# Preparation over: the initiative roll, and the first turn.
# Takes the last move or action back (Journal.undo()): the battle as it began, rng and all, so a retry rolls the same dice. Only
# while the actions since are one unit's (u's, if given) and nobody else did anything in them (F289); false if it can't.
func undo_last(u: Unit = null) -> bool:
	return journal.undo(u)


func begin() -> void:  # an action: logged (journal), its body _act_begin()
	var e := journal.open(&"begin", [])
	_act_begin()
	journal.close(e)


func _act_begin() -> void:
	if phase == Phase.PREP:
		phase = Phase.INITIATIVE


# In preparation, unit u takes up another of its lettered builds (Builds.gd: the skills, ranks, trees, picks and bar of the letter k, A 0, B 1, ...).
# An action: logged (journal), its body _act_swap_build(). False (nothing changes) after the roll, for a letter it hasn't made or whose points its level
# can't pay, or the one it is in.
func swap_build(u: Unit, k: int) -> bool:
	var e := journal.open(&"swap_build", [u, k])
	var r := _act_swap_build(u, k)
	journal.close(e, r)
	return r


func _act_swap_build(u: Unit, k: int) -> bool:
	if phase != Phase.PREP or not is_instance_valid(u) or u.builds.is_empty() or k == u.build:
		return false
	var d := u.to_dict()
	var all := Builds.letters(d)
	if k < 0 or k >= all.size() or all[k].is_empty() or not Builds.affords(all[k], u.level):
		return false
	u.take_build(all, k)
	if Game.fielded.get(0) == u:
		Game.equipped = u.get_equipped()  # the leader's bar is Game.equipped, which wins over its entry
	build_swapped.emit(u)
	return true


# Uses of kind `id` (Prep.USES) o may still make in preparation: its count (Prep.total()) less those spent.
func uses_left(o: Unit, id: StringName) -> int:
	return maxi(Prep.total(o, id) - prepped.get(o.faction, {}).get(_spent_key(o, id), []).size(), 0)


# Where o's uses of kind `id` are kept in `prepped`: its own, so two Surveyors each have their count (a side's shared pool was w54's).
func _spent_key(o: Unit, id: StringName) -> StringName:
	return StringName("%s:%s" % [id, o.name])


# Studies o may still make in preparation: allies up to its cha mod, foes and tiles up to its wis mod
# (none below 0). ally: which kind.
func studies_left(o: Unit, ally: bool) -> int:
	return uses_left(o, &"study_ally" if ally else &"study")


# What kind of target k is to o (Prep.USES' `of`): a tile, an ally (a unit that seems to be o's side's
# friend), or a foe.
func prep_kind(o: Unit, k: Variant) -> StringName:
	if k is Vector2i:
		return &"tile"
	return &"ally" if _studies_ally(o, k) else &"foe"


# Whether studying k is an ally's kind of study: a unit that seems to be o's side's friend.
func _studies_ally(o: Unit, k: Variant) -> bool:
	if not (k is Unit) or not is_instance_valid(k):
		return false
	var f: Faction = read(o, k).faction
	return f != null and Faction.friends(f, o.faction)


# The use a click on k in preparation spends, or &"" for none: the first of Prep.USES that fits k's kind,
# has one left, wasn't spent on k, and still gives it something - intel k hasn't had, or suspicion for a
# use that gives only that.
func prep_use(o: Unit, k: Variant) -> StringName:
	if not (phase == Phase.PREP or (phase == Phase.TURNS and o.faction == turn and o.rest_eligible())) or (k is Unit and (k == o or not is_instance_valid(k))) or (k is Vector2i and not on_map(k)):
		return &""
	var kind := prep_kind(o, k)
	var mine: Dictionary = prepped.get(o.faction, {})
	var had: bool = k in studied.get(o.faction, {})
	for id: StringName in Prep.USES:
		var use: Dictionary = Prep.USES[id]
		if phase == Phase.TURNS and not (Prep.granted(id) and not use.get("tell", false)):
			continue  # in battle, only the uses a skill grants (Tea Talk's Gossip is its skill's own, tea_talk())
		if kind in use.of and uses_left(o, id) > 0 and k not in mine.get(_spent_key(o, id), []) and (not had or not use.intel) \
				and (not use.get("tell", false) or (k is Unit and gossip_rung(o, k) != &"impossible" and gossip_reach(o) >= Command.tiles(o.cell, k.cell))):
			return id
	return &""


# In preparation, o (the player) spends a use on k, an ally, a foe or a tile (prep_use()): the first fit
# of Prep.USES. Intel: its side reads k a recon level better for the battle (_read()). Suspicion: o looks
# harder at k - a tile, inspecting it (inspect()); a unit that fools it, doubting it (doubt()) - at advantage
# where the use has it. Study is both for a foe or tile, intel alone for an ally. Returns the use spent, or &""
# when none fits (none left, the same one twice, or past the preparation).
func prepare(o: Unit, k: Variant) -> StringName:  # an action: logged (journal), its body _act_prepare()
	var e := journal.open(&"prepare", [o, k])
	var r := _act_prepare(o, k)
	journal.close(e, r)
	return r


func _act_prepare(o: Unit, k: Variant) -> StringName:
	var id := prep_use(o, k)
	if id == &"":
		return id
	var use: Dictionary = Prep.USES[id]
	prepped.get_or_add(o.faction, {}).get_or_add(_spent_key(o, id), []).append(k)
	if use.intel:
		studied.get_or_add(o.faction, {})[k] = 1
	if use.suspicion:
		if k is Vector2i:
			inspect(o, k, null, 0, use.edge)
		elif read(o, k).deceived:
			doubt(o, k, use.edge)
	if use.get("tell", false):
		gossip(o, k)
	if phase == Phase.TURNS:
		o.resting = true  # a use taken in battle commits it to resting (a `rest` skill's, Unit.resting)
	return id


const GOSSIP_RUNGS := {&"ally": &"standard", &"ignore": &"difficult", &"": &"difficult", &"avoid": &"unfair"}  # Read.attitude() -> the Difficulty rung of a Gossip (a side it can't tell: a stranger, difficult); a foe: impossible


# How o's Gossip with t is rated, by how t takes it (Read.attitude(), as o reads it): a friend &"standard" ("medium"), a neutral that
# leaves it be (or whose side it can't tell: a stranger) &"difficult", one aggravated but not outright hostile (aggressive: &"avoid") &"unfair" ("very hard"), a foe
# &"impossible": no roll, no word. The user: "neutral units ... difficult; aggrivated but not outright hostile ... very hard; hostile ... impossible".
func gossip_rung(o: Unit, t: Unit) -> StringName:
	return GOSSIP_RUNGS.get(read(o, t).attitude(o), &"impossible")


# How many tiles from where it stands o's Gossip carries: its Gossip rank + its cha mod (Tea Talk's reach, its radius).
func gossip_reach(o: Unit) -> int:
	return Prep.rank(o, &"gossip") + o.mod(&"charisma")


# o gossips with t: a charisma check, + its Gossip rank (the Tea Talk it has, and what else adds to a `gossip` check), against gossip_rung()'s
# DC, at `edge` (-1 in battle: leftovers are used at disadvantage). Won, t tells o what it recalls (Memories.tell()). Returns whether it did.
# Spends nothing: the caller counts the use (prepare(), Tea Talk's cast).
func gossip(o: Unit, t: Unit, edge := 0) -> bool:  # an action: logged (journal), its body _act_gossip()
	var e := journal.open(&"gossip", [o, t, edge])
	var r := _act_gossip(o, t, edge)
	journal.close(e, r)
	return r


func _act_gossip(o: Unit, t: Unit, edge := 0) -> bool:
	var rung := gossip_rung(o, t)
	if rung == &"impossible" or not t.is_alive():
		return false
	var vs := check(o, &"charisma", null, Difficulty.dc(rung), {bonus = Prep.rank(o, &"gossip"), edge = edge, tags = [&"gossip"]})
	var told := Memories.tell(t, o, self) if vs.won else 0
	gossiped.emit(o, t, vs.won, told)
	return vs.won


# Hears what a unit on the field goes through: its falling, and the hits and heals its passives and
# others' have a say in (Unit.hooks(), Behaviour's hooks: Molothrus).
func _listen(u: Unit) -> void:
	u.died.connect(_on_died)
	u.downed.connect(_on_downed)
	u.dbno_changed.connect(_on_dbno)
	u.deferring.connect(_on_deferring)
	u.falling.connect(_on_falling)
	u.taking_hit.connect(_on_taking_hit)
	u.taking_hit.connect(anxiety.on_hit)  # after _on_taking_hit: the blow is what is left once passives have had their say
	if u.has_tag(&"stacking"):
		u.hp_changed.connect(_on_stack_hp.bind(u))
	u.paid.connect(_on_paid)
	u.lost_skills.connect(_on_lost_skills)
	u.being_healed.connect(_on_being_healed)
	u.healed_short.connect(_on_healed_short)
	u.docking.connect(_on_docking)
	u.recovered.connect(_on_recovered)
	u.disabling.connect(_on_disabling)
	u.forgetting.connect(_on_forgetting)
	u.slaying.connect(_on_slaying)
	u.endurance = u.endurance_max()  # Recovery Endurance, fresh each battle (RecoveryEndurance)
	u.wrongs.clear()  # grudges are this fight's (AI._grudge())
	resolved.begin(u)  # and its Resolve
	u.harmed = 0  # and so is a flippant unit's patience (Unit.temper())
	u.turns_lived = 0  # and an opportunist's age (Bio.boldness())
	issue(u)


# What u's faction gives it as it joins the field, once (meta `issued`): a temperament drawn from its pool (Faction.temperaments) - the word
# an adjective on a Bio of its own (a scene's is shared), its temper the unit's if it has none, else one beside it - and the faction's
# standing issue (Faction.wears) in each slot it has nothing in. The draw is luck() of its name and cell, so a seeded fight is the same each run.
func issue(u: Unit) -> void:
	var f := u.faction
	if f == null or u.has_meta(&"issued"):
		return
	u.set_meta(&"issued", true)
	if not f.temperaments.is_empty():
		var words: Array = f.temperaments.keys()
		var word: String = words[mini(int(luck([u.name, u.cell, f.name]) * words.size()), words.size() - 1)]
		var t: StringName = f.temperaments[word]
		u.bio = u.bio.duplicate(true) if u.bio else Bio.new()
		u.bio.adjectives.append(word)
		if u.bio.behaviour == &"":
			u.bio.behaviour = t
		elif t != u.bio.behaviour and t not in u.bio.also:
			u.bio.also.append(t)
	for it: Item in f.wears:
		if it and it.slot in ["armor", "weapon", "trinket"] and u.get(it.slot) == null:
			u.equip(it)


func _on_taking_hit(u: Unit, blow: Dictionary) -> void:
	if _charge_by != null and blow.by == _charge_by:
		blow.damage = baked(blow.damage, impact_for(blow.by, u))  # a half-baked cast's blow (cast()'s charge), however its skill deals it
	_note_attack(u, blow)
	if blow.by != null and blow.by != u and (hollow(blow.by, u) or hollow(u, blow.by)):
		blow.damage = 0  # an illusion has no substance for one who sees through it: it can't hurt it, nor it the illusion
	_make_illusory(u, blow)
	if blow.by != null and blow.by != u:  # a status u put on someone (Applied.by) with a skill hears of it (Behaviour.answered(): Snatch)
		for x: Unit in units.values():
			for e in x.timed.keys():
				var a: Unit.Applied = x.timed[e]
				if a.by == u and a.skill:
					for h in a.skill.behaviours:
						h.answered(self, x, e, a, u, blow)
	for x in u.on_passives:  # (Unit.hooks(), with the skill each comes from: one that spares it some signs it)
		for h in x.skill.behaviours:
			var was: int = blow.damage
			blow.damage = h.hurt(self, u, x.rank, was)
			if blow.damage < was:
				passive(u, x.skill, was - blow.damage, &"hp")


# u's skills are about to be disabled (Unit.disabling, d): the passives of whoever disables it, then its own,
# have their say (Behaviour.disabling(): Coyote Scepter, Coyote Charm).
# u lost its memories (Unit.forgetting, now true) or got them back. The memories tag's holders: what u itself noticed (noticed[u]), and
# the ground, sightings and foes' trails its side pools (MEMORIES) once no living member of the side remembers (a side keeps what any
# one of them holds). What is let go is set aside in `forgotten`, and merged back under what was learned meanwhile. A store joins
# MEMORIES (or this) to be let go.
const MEMORIES: Array[StringName] = [&"explored", &"sightings", &"sighted_when"]  # the side's stores (Faction -> Dictionary); noticed is each unit's own
var lay_locales := true  # lay each Locale's ground (Locale.rows) on _ready: the tests' museum stays its small arena (Tests/run.gd turns it off)
var tile_ranks: Dictionary[Vector2i, int] = {}  # per-tile rank overrides over the terrain's own (Terrain.gravity_rank): a set piece or scenario lays a tile stronger or weaker than the base (Locale.rank; Incursion clouds: VoidTuning.cloud_rank)
var projections: Array[Unit] = []  # the images a Projection spell has raised (ProjectionSpell.of(): asked by every read, so not a walk of the units)
@export var hazard_nature: Terrain  # what a Hazard spell's images are shown as here (the biome's, tileset's or battle's own default); none: a Pitfall (IllusionTuning.hazard_fallback)
var heights: Dictionary[Vector2i, int] = {}  # ground height by tile where a generator made one (Arena): shown by the Overlay, no rule reads it yet
var ground: GroundLayer  # the dual-grid display of ground with art, over the map (Scripts/Tiles/GroundLayer.gd): made at _ready where drawn
@export var locales: Array[Locale] = []  # the set pieces of this map units may remember as places (Locale; Memories.take())
var forgotten: Dictionary[Unit, Dictionary] = {}  # unit -> {store: what it let go of} (the side's goes with the last of its members to forget)


func _on_forgetting(u: Unit, now: bool) -> void:
	if not now:
		var kept: Dictionary = forgotten.get(u, {})
		forgotten.erase(u)
		if &"noticed" in kept:
			kept[&"noticed"].merge(noticed.get(u, {}), true)
			noticed[u] = kept[&"noticed"]
		if &"recalls" in kept:
			Memories.give_back(u, kept[&"recalls"])
		for store in MEMORIES:
			if store in kept:
				var held: Dictionary = get(store)
				kept[store].merge(held.get(u.faction, {}), true)
				held[u.faction] = kept[store]
		return
	var lost := {}
	if not u.recalls.is_empty():
		lost[&"recalls"] = Memories.set_aside(u)
	if u in noticed:
		lost[&"noticed"] = noticed[u]
		noticed.erase(u)
	if members(u.faction).all(func(o: Unit): return o == u or o.forgotten()):
		for store in MEMORIES:
			var held: Dictionary = get(store)
			if u.faction in held:
				lost[store] = held[u.faction]
				held[u.faction] = {}
	forgotten[u] = lost


# What laying status e on t would take from t's side, for the AI, beyond the harm-turns a debuff reads as: HP a turn it lasts, gained by by's
# side (Behaviour.foresee() `worth`: save_status.gd). -1.0: no reckoning of its own (the caller reads harm-turns). A status whose loss the fight
# can count joins here: forgotten (forget_worth()).
func status_worth(by: Unit, t: Unit, e: Effect) -> float:
	match e.stat:
		"forgotten":
			return forget_worth(by, t)
	return -1.0


# What t forgetting now (_on_forgetting()) would take from its side's view of by's, for the AI, in HP a turn (?906): each unit of by's side t makes
# out only by what it noticed on its own (noticed[t]), AiTuning.forget_seen; and, the rest of t's side forgetting already (F132: a side keeps what
# any living member holds), each one of them its side keeps a sighting of and none of it makes out now, forget_sighting. Else nothing: in a fight
# whose foes all see one another it takes nothing, and is worth nothing.
func forget_worth(by: Unit, t: Unit) -> float:
	if t.forgotten() or Faction.friends(t.faction, by.faction):
		return 0.0
	var tune := AiTuning.current()
	var worth := 0.0
	var ours := func(h: Variant) -> bool: return h is Unit and is_instance_valid(h) and h.is_alive() and Faction.friends(h.faction, by.faction)
	var side := members(t.faction)
	var last := side.all(func(o: Unit): return o == t or o.forgotten())
	var mine: Dictionary = noticed.get(t, {})
	var seen: Array = mine.keys().filter(func(h: Variant): return ours.call(h) and read(t, h).located())
	if seen.is_empty() and not last:
		return 0.0
	noticed.erase(t)  # (read as it would be: what it noticed let go, put back below)
	worth += tune.forget_seen * seen.filter(func(h: Unit): return not read(t, h).located()).size()
	if last:
		for h: Variant in sightings.get(t.faction, {}):
			if ours.call(h) and not side.any(func(o: Unit): return read(o, h).located()):
				worth += tune.forget_sighting
	if not mine.is_empty():
		noticed[t] = mine
	return worth


# The Locale that covers c, if the map has one there.
func locale_at(c: Vector2i) -> Locale:
	for l in locales:
		if l.covers(c):
			return l
	return null


func _on_disabling(u: Unit, d: Dictionary) -> void:
	var by: Unit = d.by
	for o: Unit in ([by, u] if by and by != u else [u]):
		for h in o.hooks():
			h[0].disabling(self, o, h[1], u, d)


# u is about to die an instant death with HP left (Unit.slaying, d): its passives may put it on borrowed
# time instead (Behaviour.slain(): an enchanted Coyote Charm).
func _on_slaying(u: Unit, d: Dictionary) -> void:
	for h in u.hooks():
		h[0].slain(self, u, h[1], d)


# Every recovery but regen (Unit.recovered): Recovery Endurance's rule.
func _on_recovered(u: Unit, pool: Variant, n: int) -> void:
	RecoveryEndurance.recovered(self, u, pool, n)


func _on_being_healed(u: Unit, got: Dictionary) -> void:
	var c := resolving()
	if _charge_by != null and c != null and c.caster == _charge_by:
		got.hp = baked(got.hp, impact_for(_charge_by, u))  # a half-baked cast's heal (cast()'s charge)
	for o: Unit in units.values():
		if o != u and o.is_alive():
			for x in o.on_passives:  # (Unit.hooks(), with the skill each comes from: one that takes a cut signs it on its holder)
				for h in x.skill.behaviours:
					var was: int = got.hp
					got.hp = h.healing(self, o, x.rank, u, was)
					if got.hp < was:
						passive(o, x.skill, was - got.hp, &"hp")


# A blow on u from a Mentalist or an illusion it raised (Behaviour.illusory()): the share the passives name of it is Illusion Damage, the most
# of them (blow.illusory, blow.rounds: Unit.hit() holds it).
func _make_illusory(u: Unit, blow: Dictionary) -> void:
	var by: Unit = blow.by
	if by == null or by == u or blow.damage <= 0:
		return
	if &"illusory" in blow.tags:  # a skill tagged so (Lunaire): its rank is how long it lasts, and a blurry one gives its victim a save
		var v := use_of(by)
		var rank := by.rank(v.skill) if v and v.skill else 1
		if v and v.skill:
			blow.rounds = maxi(rank, 1)
		if &"blurry" in blow.tags:
			var t := IllusionTuning.current()
			var bar := Difficulty.dc(t.blur_difficulty, rank)
			var vs := check(u, &"wisdom", null, bar, {role = &"defensive", kind = Check.Kind.SAVE, tags = blow.tags})
			var share := maxf(Check.blurred(blow.tags, vs), t.blur_floor) if vs.won else maxf(Check.blurred(blow.tags, vs), 0.0)
			blow.damage = maxi(roundi(blow.damage * share), 1 if blow.damage > 0 else 0)
			blow.aware = vs.won  # it takes the true measure of it
	var owners: Array[Unit] = [by]
	if by.raised_by != null and is_instance_valid(by.raised_by):
		owners.append(by.raised_by)
	for o in owners:
		for x in o.on_passives:
			for h in x.skill.behaviours:
				var share := h.illusory(self, o, x.rank, u, blow)
				if share > blow.illusory:
					blow.illusory = share


# A heal on u came up short because of its Illusion Damage (Unit.healed_short): the healer, who thinks it should have healed more, grows
# suspicious of the source and takes a free look at it (doubt()); a "?" is on u's HP for it until it is sure (Perception.hp_unsure()).
func _on_healed_short(u: Unit, _wasted: int) -> void:
	var healer := u.healed_by
	var src := u.illusory_by
	if healer == null or not is_instance_valid(healer) or not healer.is_alive() or src == null or not is_instance_valid(src) or not src.is_alive():
		return
	suspect(healer, src, 1)
	doubt(healer, src)


# A resting unit that knows its Illusion Damage is only that gets some back: its wis mod of it, or 1 every IllusionTuning.rest_every rests when that is 0 or
# below (the usual rest rules for HP, but by wis). Returns how much.
func recover_illusory(u: Unit) -> int:
	if u.illusory <= 0 or not Perception.illusory_known(self, u, u):
		return 0
	var n := u.mod(&"wisdom")
	if n <= 0:
		u.illusory_rests += 1
		if u.illusory_rests < IllusionTuning.current().rest_every:
			return 0
		u.illusory_rests = 0
		n = 1
	return u.mend_illusory(n)


# A penalty is about to take AP off u (Unit.docking): its allies' passives may take some into their Con AP (Behaviour.docking(): Load Bearing).
func _on_docking(u: Unit, d: Dictionary) -> void:
	for o: Unit in units.values():
		if o != u and o.is_alive():
			for x in o.on_passives:
				for h in x.skill.behaviours:
					if d.left > 0.0:
						var was: float = d.left
						d.left = h.docking(self, o, x.rank, u, was)
						if d.left < was:
							passive(o, x.skill, roundi(was - d.left), &"ap")


func unit_at(c: Vector2i) -> Unit:
	return units.get(c)


# The one place a unit's cell changes, so `units` and positions never drift apart.
func move(u: Unit, c: Vector2i) -> bool:
	var other := unit_at(c)
	if other and other != u:
		return false
	if inside.has(u):
		inside.erase(u)  # out of the tile it shared
	elif unit_at(u.cell) == u:
		units.erase(u.cell)
		_vacated(u.cell)
	u.cell = c
	Unit.changed()
	units[c] = u
	u.position = map.map_to_local(c)
	if u.steadied != null and u.steadied != c:
		u.steadied = null  # it moved off the ground it caught itself over
	u.footing = terrain(c)
	u.ground = u.footing.tags
	return true


# The player's starter unit from the entry screen: {faction, role, name}, wearing what it had on
# (Game.outfit), with the hearts it's been given (Game.hearts).
func starter(s: Dictionary) -> Unit:
	var u := from_role(s.faction, s.role, s.name)
	u.player_unit = true  # the player's own, roster entry or not (Unit.npc())
	if not Game.roster.is_empty():
		var h := u.hearts
		u.from_dict(Game.roster[0])  # the leader's roster entry: what it learned, its ranks, trees and picks
		u.hearts = h  # its hearts are its class's and Game.hearts (below), as before
	u.level = clampi(Game.level, 1, Unit.MAX_LEVEL)  # its levels and XP from earlier battles
	u.xp = Game.xp
	u.skill_points = maxi(u.level - 1 - u.purchases.reduce(func(n: int, p: Array): return n + p[1], 0), 0)  # a point a level, less what it spent
	for slot in Game.outfit:  # what it had on last battle
		u.set(slot, Game.outfit[slot])
	refill(u)
	u.hearts += Game.hearts
	u.lapses_in(Game.lapses)
	if not Game.equipped.is_empty():  # what it had equipped, once its bar is set up
		u.ready.connect(func(): u.set_equipped(Game.equipped), CONNECT_ONE_SHOT)
	assert(s.faction in spawns, "no spawn for %s" % s.faction.name)
	u.cell = spawns[s.faction]
	return u


# The rest of the Party (Game.party_now()) beside the player's starter: each roster entry as a unit of its class on the
# player's side (Unit.from_dict()), on the free tiles nearest it, in its party (Command picks up who follows the
# leader). Each one fielded, and the starter, is read back into the roster as the save is written or the battle
# leaves the tree (Game.keep()).
func _field_party() -> void:
	Game.fielded = {0: player}
	if not tree_exiting.is_connected(Game.keep):
		tree_exiting.connect(Game.keep)
	for i in Game.party_now():
		var d: Dictionary = Game.roster[i]
		if i == 0 or not ResourceLoader.exists(d.get("role", "")):
			continue
		var spot: Variant = free_near(player.cell)
		if spot == null:
			break
		var u := from_role(player.faction, load(d.role), str(d.get("name", "")))
		u.from_dict(d)
		refill(u)
		u.follows = player
		$Units.add_child(u, true)
		move(u, spot)
		_listen(u)
		Game.fielded[i] = u
	for i in Game.fielded:
		bonds.roster[Game.fielded[i]] = i
	bonds.load_roster()  # what the party's pairs built in earlier battles (Game.bonds)


# A level 1 unit of a class: its stats and reserves, on side f. `base`: the unit to make it of, if not a fresh one (the unit
# builder's, instanced to be saved as a scene of its own: UnitBuilder).
static func from_role(f: Faction, role: Role, nick: String, base: Unit = null) -> Unit:
	var u: Unit = base if base else UNIT.instantiate()
	u.name = nick.validate_node_name()
	u.nick = nick
	u.faction = f
	u.role = role
	u.max_hp = Unit.CLASS_HP  # its levels bring the rest (Unit.level_hp())
	for k in role.stats:
		assert(k in Unit.CORE, "role stat %s isn't a unit stat" % k)
		u.set(k, role.stats[k])
	u.reserves.merge(role.reserves)
	return u


# The other starters join (companions): one of each class but the player's, in its starting items, on
# companion_side - allied with the player's side for this battle.
func _join_companions(mine: Role) -> void:
	if not companion_side or companions.is_empty():
		return
	if companion_side.sides_with_player:
		companion_side.allies.assign([player.faction])
	var i := 0
	for role in companions:
		if role == mine or i >= companion_cells.size():
			continue
		var u := from_role(companion_side, role, role.name)
		for slot in role.outfit():
			u.set(slot, role.outfit()[slot])
		u.cell = companion_cells[i]
		$Units.add_child(u, true)
		i += 1


# --- Initiative and tie-breaks

# Each living unit rolls a d20 and its faction sums them (+ Wary-style bonus); highest goes first.
func roll_initiative() -> Array[Faction]:
	rolls.clear()
	unit_rolls.clear()
	for u in units.values():
		if u.faction and u.is_alive():
			if u.faction not in rolls:
				rolls[u.faction] = []
			unit_rolls[u] = roundi(d20() * (1.0 + u.stat(&"opening_ap")))  # a Dagger's edge counts here too
			rolls[u.faction].append(unit_rolls[u])
	for f in lasting:
		if f not in rolls:
			rolls[f] = []  # in the order with nobody standing yet (the Meadows' demons)
	for f in reserves:
		for i in reserves[f]:
			rolls[f].append(roundi(d20()))  # an army off screen rolls a d20 a head
	var o: Array[Faction] = []
	o.assign(contest(rolls.keys(), [total]))
	print("Initiative: ", ", ".join(o.map(func(f): return "%s %d" % [f.name, total(f)])))
	initiative_rolled.emit(rolls)
	return o


func d20() -> float:  # one initiative die
	return resolve(Check.check(0, 0)).d20


func total(f: Faction) -> int:
	return rolls[f].reduce(func(sum, d): return sum + d, 0) + initiative_bonus(f)


# Faction-wide and non-stacking: the best bonus any living member brings.
func initiative_bonus(f: Faction) -> int:
	var best := 0
	for u in members(f):
		best = maxi(best, roundi(u.stat(&"initiative")))
	return best


# Orders sides best-first. Each key is tried in turn, then the side's best luck, then its total
# dexterity; a coin decides only sides still tied after all of that.
# A side is a Unit, a Faction, an Array of Units (e.g. "Company A"), or anything the keys rank.
# Resolves a Check against this battle's rng: rolls a d20 (the better or worse of two with edge),
# adds the bonus, and decides the outcome (Check.outcome()) - met the target or forced sure, a hit; an
# attack's face in crit range, a critical on a hit and a glance (a hit for half) on a miss.
# The one place a d20 roll is defined (docs/plan-composability.md, seam 1).
func resolve(c: Check) -> Check.Roll:
	if c.is_fixed:  # no die
		var f := Check.Roll.new()
		f.total = c.bonus if is_equal_approx(c.share, 1.0) else floori(c.bonus * c.share)
		return f
	var d := rng.randi_range(1, 20)
	var other := 0  # the d20 that doesn't count, with advantage or disadvantage
	if c.advantage != 0:
		var d2 := rng.randi_range(1, 20)
		other = mini(d, d2) if c.advantage > 0 else maxi(d, d2)
		d = maxi(d, d2) if c.advantage > 0 else mini(d, d2)
	var r := Check.Roll.new()
	r.check = c
	r.d20 = d
	r.other = other
	r.total = d + c.bonus if is_equal_approx(c.share, 1.0) else floori((d + c.bonus) * c.share)
	r.target = c.target
	r.judge(Check.outcome(c, d, maxi(d, r.other), c.target))
	return r


# A Contest (Glossary): `a` rolls, then `b`, each d20 + its bonus. `a` - usually the one acting - wins
# a tie, unless a_wins_ties is false (breaking free of a grip, getting clear of a wall of fire: the
# one holding the line wins ties).
func beats(a: Check, b: Check, a_wins_ties := true) -> Check.Contest:
	var c := Check.Contest.new()
	c.mine = resolve(a)
	c.theirs = resolve(b)
	c.won = c.mine.total > c.theirs.total or (a_wins_ties and c.mine.total == c.theirs.total)
	return c


# The one check helper every check between two units goes through (docs/plans/checks.md): `a` - the
# one acting - rolls d20 + its check mod in `stat` against b's d20 + its check mod in `against`, and
# wins ties unless o.ties is false. Returns both totals and the winner (Check.Contest). odds() is the
# same check's chance, unrolled: the HUD's forecast and the AI read that. Options (o):
#   role          a's kind, &"offensive" (default) or &"defensive"; b rolls the other
#   bonus         + on a's side (rank, a contingency, zeal); their_bonus: on b's
#   edge          a's advantage (+1) or disadvantage (-1); their_edge: b's
#   tags          the check's tags (an execute, taps, the skill's own), on both sides unless their_tags
#   penalty       off a's side per tile, `tiles` of them (a range penalty)
#   cut           the share of b's total that counts (an execute: Battle.executed())
#   kind          the Check.Kind both sides roll as (Contest; a Save)
#   ties          false: b wins ties (a grip's holder, a wall of fire)
#   hybrid        &"mean" or &"weakest": how a hybrid stat word (Hybrid: vibe, wis_dex) combines its mods, else its own mode
# A stat &"" is that side's bonus alone (a last stand); an Array of stats, the better of them (Hitch).
# `against` a number (b may be null): a total rolled earlier, which doesn't roll again - a look at the roll
# a hider made (investigate()), a fall against a last stand (_borrowed()), Level Down's bar. Its
# their_bonus still adds; ties as above.
func check(a: Unit, stat: Variant, b: Unit, against: Variant, o := {}) -> Check.Contest:
	var s := sides(a, stat, b, against, o)
	var c := beats(s[0], s[1], o.get("ties", true))
	if c.won:
		_passed(a)
	return c


# u passed a check it rolled (check(), roll_attack()): its side's passives hear of it (Behaviour.passed(): Harmony).
func _passed(u: Unit) -> void:
	if Unit.planning() or u == null or not u.faction:
		return
	for o in members(u.faction):
		for h in o.hooks():
			h[0].passed(self, o, h[1], u)


# A number in [0, 1) fixed by `key` (unit names, a skill's name, a field: never an instance id, which moves with every earlier
# allocation, so a seeded fight would play out differently run to run): the die a check that must not be rolled (the HUD asks every
# frame) is weighed against. Rolls proper go through Battle.rng (docs/plans/w26-rng.md).
static func luck(key: Array) -> float:
	return float(hash(key.map(func(k: Variant) -> String: return str(k))) % 1000) / 1000.0


# The chance (0-1) `a` wins check(a, stat, b, against, o), without rolling.
static func odds(a: Unit, stat: Variant, b: Unit, against: Variant, o := {}) -> float:
	var s := sides(a, stat, b, against, o)
	return Check.odds(s[0], s[1], o.get("ties", true))


# The two Check sides check() rolls and odds() weighs.
static func sides(a: Unit, stat: Variant, b: Unit, against: Variant, o := {}) -> Array[Check]:
	var kind: StringName = o.get("role", &"offensive")
	var other := &"defensive" if kind == &"offensive" else &"offensive"
	var tags: Array[StringName] = []
	tags.assign(o.get("tags", []))
	var theirs_tags: Array[StringName] = []
	theirs_tags.assign(o.get("their_tags", tags))
	var k: Check.Kind = o.get("kind", Check.Kind.CONTEST)
	var mine := _side_mod(a, stat, kind, tags, o.get("hybrid", false)) + int(o.get("bonus", 0)) - int(o.get("penalty", 0)) * int(o.get("tiles", 0))
	var mine_side := Check.side(mine, k).edge(int(o.get("edge", 0)))
	var cut := float(o.get("cut", 1.0))
	if against is int:
		return [mine_side, Check.fixed(against + int(o.get("their_bonus", 0))).cut(cut)]
	var theirs := _side_mod(b, against, other, theirs_tags) + int(o.get("their_bonus", 0))
	return [mine_side, Check.side(theirs, k).edge(int(o.get("their_edge", 0))).cut(cut)]


# u's check mod in stat as kind; the better of an Array of stats; none for &"". A stat word for a
# group (Hybrid: fitness, str_con) counts its stats combined, weakest link by default (a hybrid of &"mean" or &"weakest" says how).
static func _side_mod(u: Unit, stat: Variant, kind: StringName, tags: Array[StringName], hybrid: Variant = false) -> int:
	if stat is StringName and Hybrid.is_hybrid(stat):
		return Hybrid.bonus(u, stat, kind, tags, hybrid if hybrid is StringName else &"")
	if stat is Array:
		var best := -999
		for s: StringName in stat:
			best = maxi(best, u.check_mod(s, kind, tags))
		return best if not stat.is_empty() else 0
	return u.check_mod(stat, kind, tags) if stat != &"" else 0


# Rolls skill's declared check (Skill.check, a SkillCheck) as caster uses it on t: check() with
# skill_opts(); `o` adds to them (tiles: how far a drag goes).
func skill_check(caster: Unit, skill: Skill, t: Unit, o := {}) -> Check.Contest:
	var k := skill.check
	return check(caster, k.mine(skill), t, k.theirs(skill), skill_opts(caster, skill, t, self, o))


# The chance caster wins skill's declared check on t (the HUD's forecast, the AI: hit_chance()).
static func skill_odds(caster: Unit, skill: Skill, t: Unit, b: Battle = null, o := {}) -> float:
	var k := skill.check
	return odds(caster, k.mine(skill), t, k.theirs(skill), skill_opts(caster, skill, t, b, o))


# The helper's options for skill's check as cast() reads them: + its rank impact (ranked), zeal beside
# its target (passion()), its contingency's + hit and edge (requirement(), given the battle), its edge,
# its range penalty over the tiles past the first between them (or o.tiles, a drag's), its tags with the
# caster's skill tags on both sides, an execute's cut, and what its behaviours add to the foe's save (save_bonus(): Brainfog's slots at stake).
static func skill_opts(caster: Unit, skill: Skill, t: Unit, b: Battle = null, o := {}) -> Dictionary:
	var k := skill.check
	var r := caster.rank(skill)
	var ri := caster.mods(skill).irank(r, &"rank_impact")
	var req: Array = b.requirement(caster, skill, t, r) if b else [0, 0, 0, 0, 0.0]
	var tags: Array[StringName] = caster.skill_tags(skill).duplicate()  # (not the skill's own array)
	for x in k.tags:
		if x not in tags:
			tags.append(x)
	var out := {
		bonus = (ri if k.ranked else 0) + passion(caster, t) + int(req[0]),
		edge = clampi(k.edge + int(req[2]), -1, 1),
		tags = tags,
		cut = executed(t, tags, ri),
		penalty = k.penalty(ri, 1),
		tiles = maxi(Command.tiles(caster.cell, t.cell) - 1, 0),
		kind = Check.Kind.SAVE if k.save else Check.Kind.CONTEST,
		their_bonus = skill.behaviours.reduce(func(sum: int, bh: Behaviour): return sum + (bh.save_bonus(caster, t, ri) if bh else 0), 0),
	}
	out.merge(o, true)
	return out


func contest(sides: Array, keys: Array[Callable] = []) -> Array:
	var chain: Array = keys.duplicate()
	chain.append_array([best_luck, dexterity])
	var groups := [sides.duplicate()]
	for key: Callable in chain:
		var split := []
		for g: Array in groups:
			if g.size() < 2:
				split.append(g)
				continue
			var by := {}
			for side in g:
				by.get_or_add(snappedf(float(key.call(side)), 0.0001), []).append(side)  # 10 == 10.0
			var values := by.keys()
			values.sort()
			values.reverse()
			for v in values:
				split.append(by[v])
		groups = split
	var out := []
	for g: Array in groups:
		out.append_array(_flip(g))
	return out


func best_luck(side: Variant) -> int:
	var best := -999
	for u in members(side):
		best = maxi(best, u.luck)
	return best


func dexterity(side: Variant) -> int:
	var sum := 0
	for u in members(side):
		sum += roundi(u.stat(&"dexterity"))
	return sum


# The living foes of u that it makes out (read(): located): the pool a "nearest foes it sees" skill picks from.
func foes_seen(u: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for o: Unit in units.values():
		if o.is_alive() and not Faction.friends(o.faction, u.faction) and read(u, o).located():
			out.append(o)
	return out


# Living units on a side.
func members(side: Variant) -> Array[Unit]:
	var pool: Array = []
	if side is Unit:
		pool = [side]
	elif side is Faction:
		pool = (units.values() + inside.keys()).filter(func(u): return u.faction == side)
	elif side is Array:
		pool = side
	var out: Array[Unit] = []
	out.assign(pool.filter(func(u): return u is Unit and u.is_alive()))
	return out


# The units within r tiles of `cell`, in units.values() order (dead ones too: put is_alive() in `where`, an optional Callable(Unit)
# -> bool). Distance is Command.tiles' rounded tiles, or with `exact` the straight line (<= r), the two rules the loops it replaced
# used. "Who is near here" goes through this, not a fresh loop (members() keeps its own pool: it adds riders inside a vehicle).
# `r` may be a Callable(Unit) -> float instead: a reach of each unit's own (an evaluator's, a lure's), and INF for one the rule takes
# whatever its distance (an or-clause: `x == by or near`); `where` is then asked first, so the dearer reach is read only for those it keeps.
# `riders`: those sharing a unit's tile (inside: a stack's riders) count too, each after the one it rides: an area covers the whole stack (F230).
func units_in(cell: Vector2i, r: Variant, where: Callable = Callable(), exact := false, riders := false) -> Array[Unit]:
	var out: Array[Unit] = []
	var each: bool = r is Callable
	for o: Unit in with_riders(units.values()) if riders else units.values():
		if each and not where.is_null() and not where.call(o):
			continue
		var reach: float = r.call(o) if each else r
		var near: bool = Vector2(o.cell).distance_to(Vector2(cell)) <= reach + 0.0001 if exact else Command.tiles(o.cell, cell) <= reach
		if near and (each or where.is_null() or where.call(o)):
			out.append(o)
	return out


# `pool` with the units sharing a tile with one of it (inside: a stack's riders, in the order they joined) after it, so an area skill's blow reaches
# the whole stack, not only the top one that takes a single blow (F230).
func with_riders(pool: Array) -> Array[Unit]:
	var out: Array[Unit] = []
	for o: Unit in pool:
		out.append(o)
		for m: Unit in inside.keys():
			if m.cell == o.cell and m != o and m not in pool:
				out.append(m)
	return out


# Whether a side could do anything this turn: a member that is not stopped or asleep and has AP left or a channel to hold. The HUD
# skips the band of a side that cannot and auto-ends the player's turn on the same rule.
func can_act(side: Variant) -> bool:
	if _at_peace(side):
		return false
	return members(side).any(func(u: Unit) -> bool: return not (u.stopped() or u.asleep()) and (u.ap_left() > 0.001 or u.channel != null))


# Whether an aloof side (Faction.aloof: the Olent camp) leaves everyone be: it has turned on no one, so its turn does nothing (Read.attitude():
# ignore) and is not shown. The w60 sweep: an aloof camp took a band every round of the astral_envoy fight and never acted.
func _at_peace(side: Variant) -> bool:
	var mine := members(side)
	if mine.is_empty() or not mine.all(func(u: Unit): return u.faction != null and u.faction.aloof):
		return false
	for u: Unit in mine:
		for t: Unit in units.values():
			if t.is_alive() and grudge(u, t):
				return false
	return true


# Coin flips for a still-tied group (a shuffle when more than two).
func _flip(g: Array) -> Array:
	g = g.duplicate()
	for i in range(g.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = g[i]
		g[i] = g[j]
		g[j] = t
	return g


# --- Skills

# Uses an active skill on a target in reach, paying its AP and cost. Used on a foe, an attack
# (Skill.attacks()) rolls first: d20 + the caster's attack mod against the target's Defense for the
# skill's tags (attack_check()). A natural 20 (a face in crit range) doubles the damage of a hit and turns a
# miss into a glance, a hit for half (as_rolled()); a miss does nothing but give the
# target away (it was aimed at). Damage comes from the skill's tier for the caster's rank - at least
# 1 before the target's mitigation - once per rank for multi-hit skills (Strike III). A dual skill
# (the starter spells) puts its effects only on allies, and deals its damage only to foes. Effects
# put on the side whose turn it is get a turn more, since this one isn't among those counted. Skills
# that are investigated (Hide) are, by the enemies that could see the target as it was used: the
# target rolls once, d20 + its mod in the skill's stat + rank - its dissonance, and its effects keep
# that roll for whoever investigates them. A roll an ally's Self-evaluation is in reach of is seen
# (evaluated). A foe a hostile skill hurts, while it's fooled by the caster, looks harder at it
# (doubt()). A skill with a save (Haluca) has the foe save in place of the attack roll: passing, it
# grows suspicious of the caster; failing a curse's (Brainfog), it loses slots of its skills for a
# while (Unit.disable_order()). An automatic skill (Sing) is used on the caster and lands on the nearest units in range
# (auto_targets()), paid once. A traitor told to turn a hostile skill on its real allies refuses, or
# with a positive cha mod misses on purpose - and either way its leader looks harder at it.
# `charge`: a half-baked cast's [target, impact] pairs (HUD.fill, CastFill.impacts()): each target's payoff lands x its impact (_apply());
# empty (the AI, a full fill): whole.
func cast(caster: Unit, skill: Skill, target: Unit, spreading := false, picked: Array[Unit] = [], chose := "", charge: Array = []) -> bool:  # an action: logged (journal), its body _act_cast()
	if Mindpalace.rewinds_by(skill) and caster.is_alive() and skill in caster.actives:
		return mind.rewind(caster)  # not a step itself: it takes the last one back (Behaviour.rewinds())
	var e := journal.open(&"cast", [caster, skill, target, spreading, picked, chose] + ([charge] if not charge.is_empty() else []))
	var r: bool = Pace.whole(_act_cast.bind(caster, skill, target, spreading, picked, chose, charge))  # whole, at once (cast_paced(): over frames)
	journal.close(e, r)
	return r


# cast() over as many frames as it needs (Pace: a coroutine, await it): a frame let by between its steps once a slice is spent - its
# gates and payment, the `cast` moment, the `attacked` reactions, its rolls, the plan - and the landing (_apply()) whole in one. The
# player's orders (HUD._run(), which takes no other order meanwhile); the AI and the tests cast whole. w87-cast-b-rest: a cast's
# work before it lands measured 5.0 ms mean, 7.8 max on the M3 (about 20 and 31 ms on the target), over a frame.
func cast_paced(caster: Unit, skill: Skill, target: Unit, picked: Array[Unit] = [], chose := "", charge: Array = []) -> bool:
	if Mindpalace.rewinds_by(skill) and caster.is_alive() and skill in caster.actives:
		return mind.rewind(caster)
	var e := journal.open(&"cast", [caster, skill, target, false, picked, chose] + ([charge] if not charge.is_empty() else []))  # (a replay plays it whole: the same cast)
	var r: bool = await Pace.paced(self, _act_cast.bind(caster, skill, target, false, picked, chose, charge))
	journal.close(e, r)
	return r


func _act_cast(caster: Unit, skill: Skill, target: Unit, spreading := false, picked: Array[Unit] = [], chose := "", charge: Array = []) -> bool:
	if not rest_allows(caster, skill):
		return false
	var depth := _resolving.size()
	if _casting == 0:
		_picked = picked
		_chosen = chose
		_set_charge(caster, charge)
	_casting += 1
	_aims.append(target)
	var opened := _begin_use(caster, skill)
	var done: bool = await _cast(caster, skill, target, spreading)
	if opened:
		_end_use(opened)
		if done:
			acted[caster] = turns_begun
	_aims.pop_back()
	_casting -= 1
	if _casting == 0:
		_picked = []
		_chosen = ""
		_set_charge(null, [])
	_resolving.resize(depth)
	_done_casting(caster, done, skill)
	if done:
		_commit_rest(caster, skill)
	return done


# Whether caster may use skill as far as resting goes: a `rest` skill only while it is rest-eligible (Unit.rest_tapped()), and anything
# but one only while it isn't committed to resting this turn (Unit.resting, set by _commit_rest()). Every skill passes with no rest about it.
func rest_allows(caster: Unit, skill: Skill) -> bool:
	return not caster.rest_tapped(skill) and not caster.rest_blocks(skill)


# A `rest` skill used: the unit is committed to resting for the turn (it may not walk or use another skill that isn't one).
func _commit_rest(caster: Unit, skill: Skill) -> void:
	if &"rest" in caster.skill_tags(skill):
		caster.resting = true


# The outermost cast() or cast_at() is over: one of an interrupter's actions spent, if it was its; an
# interrupt granted meanwhile opens.
func _done_casting(caster: Unit, done: bool, skill: Skill = null) -> void:
	if _casting > 0:
		return
	_settle_wear()
	UNDEAD.settle(self, caster if done else null)
	var blow: Dictionary = _flair.get(caster, {})
	_flair.erase(caster)
	if done:
		blow["skill"] = skill
		caster.animate(DollLook.action(caster, skill), blow)  # the action its tags pick (anims.json actions: an attack strikes, a berserker's buff roars), flourished on a crit, an unlikely hit or a big rare skill
		_spent_interrupt(caster)
	cast_applied.emit(caster, skill, done)
	_open_interrupt()


func _cast(caster: Unit, skill: Skill, target: Unit, spreading := false) -> bool:
	if not _acting(caster) or skill not in caster.actives or skill.on_tile() or not target.is_alive():
		return false
	if (skill.on_self(caster) or (skill.auto and not spreading)) and target != caster:
		return false
	if skill.auto and not spreading:
		var to := auto_targets(caster, skill)
		if to.is_empty() or not caster.pay_for(skill, price_cut(caster, skill, to)):
			return false
		if not _cast_moment(caster, skill, target):
			used.emit(caster, skill, target, 0)
			return true  # interrupted as it began: spent, and nothing lands
		for t in to:
			cast(caster, skill, t, true)
		return true
	if skill.hostile and target != caster and &"illusion" in target.tags and not hollow(caster, target):
		return false  # it takes the illusion for an ally (it fools it): it won't raise a hand against it
	if posing(caster) and target.faction == caster.faction and target != caster and skill.hostile:
		if caster.mod(&"charisma") <= 0 or not in_reach(caster, skill, target):
			_refuse(caster)
			return false
		if not caster.pay_for(skill):
			return false
		attacked.emit(caster, target, 1, 1 + caster.attack_mod(skill), target.defense(caster.skill_tags(skill)))  # a miss, on purpose
		used.emit(caster, skill, target, 0)
		doubt(caster.follows, caster, -1)  # a whiff: hardly suspicious
		return true
	var foe := not Faction.friends(target.faction, caster.faction)
	if foe and not skill.for_foes() and read(caster, target).attitude(caster) == &"ally":
		foe = false  # support for a foe it takes for an ally (a Friendly stance)
	if not foe and target != caster and skill.for_foes() and not skill.for_allies() and read(caster, target).attitude(caster) != &"ally":
		if not in_reach(caster, skill, target):
			return false
		if _holds_fire(caster, skill, target):
			return true
		foe = true  # friendly fire: it took its ally for something else, and it lands as on a foe
	if not (skill.for_foes() if foe else (skill.for_allies() or skill.behaviours.any(func(x: Behaviour): return x.aids(caster)))) or not in_reach(caster, skill, target):  # (Eros's Smite heals allies)
		return false
	if not skill.behaviours.all(func(x: Behaviour): return x.fits(self, caster, target)):
		return false  # not a target it can be used on (Resuscitate: only the Downed)
	if skill.opening and not caster.idle():
		return false  # only as its turn opens (Flamedance)
	if (caster.stat(&"mist") > 0.0) != skill.mist_only():
		return false  # a mist only Coalesces (Vaporize)
	if not caster.shaped_allows(skill):
		return false  # a beast's mind (Beastshape)
	if caster.channel and caster.channel.skill == skill and skill.behaviours.any(func(x: Behaviour): return x.recast_stops()):
		end_channel(caster)  # used again: it stops channeling, free (Clairvoyance)
		return true
	var strength := decay(caster, skill, target) * impact_for(caster, target)  # set before paying: mana spent is no decay; x a half-baked charge's impact (its effects' scale, what its behaviours read)
	var unpaid := {}  # what its behaviours read before it's paid for (Behaviour.unpaid(): a drag's spot, while the walk is unspent)
	for bh in skill.behaviours:
		unpaid.merge(bh.unpaid(self, caster, skill, target))
	if not spreading and not caster.pay_for(skill, rebate(caster, skill, target, foe).x):
		return false
	if not spreading:
		_lucky_use(caster, skill, target)
	caster.face(target.cell)  # aiming it turns the caster to face its target (a miss too)
	await Pace.breathe()  # (cast_paced(): a frame may go between its steps; whole, never)
	if not spreading and not _cast_moment(caster, skill, target):
		used.emit(caster, skill, target, 0)
		return true  # interrupted as it began (a foe's Reflex jammed it): paid for, and nothing lands
	await Pace.breathe()
	var r := caster.rank(skill)
	var m := caster.mods(skill)  # its modifiers: per-rank and per-stat values go through them (Modifiers)
	var ri := m.irank(r, &"rank_impact")  # its rank for what rank adds to what it does
	var acts: Behaviour.Cast = cast_of(caster, skill, target, r, foe) if not skill.behaviours.is_empty() else null
	if acts:
		acts.strength = strength
		acts.bag.merge(unpaid)
		_resolving.append(acts)
		for bh in skill.behaviours:
			bh.aim(acts)  # before any roll (Sutemi's lunge)
	if target != caster:
		_aimed.get_or_add(caster, {})[target] = aimed(caster, target) + 1
	caster.spend_primed(skill)  # a primed boost (a Chant's) goes into this one
	_burn(caster, skill)
	if not spreading:
		_discipline(caster, skill, foe)
	if foe and skill.hostile and target != caster:  # attacked: reactions before any roll (Gallantry)
		if not acts:
			acts = cast_of(caster, skill, target, r, foe)  # the moment's cast, whose target a reaction swaps
			acts.strength = strength
			_resolving.append(acts)
		if swapped(acts, react(&"attacked", target, caster, acts)):
			target = acts.target
	await Pace.breathe()
	var before := target.hp
	# Every path below that lands runs the behaviours' apply() (_land()); one that fails (a save or
	# contest lost, a roll missed) runs their missed() instead (_miss()); a channel stopped by using
	# it again (recast_stops(), above) lands nothing and misses nothing. docs/plans/route.md, param-tail.md.
	if acts and skill.behaviours.any(func(x: Behaviour): return x.whole(acts)):
		_land(acts)  # its behaviours are the whole of it (Beastshape, Emergency Exit, an aura, Igna on an ally): no roll, effects or damage of its own
		used.emit(caster, skill, target, before - target.hp)
		return true
	var zeal := passion(caster, target)  # Impassioned Fighter: + to the skill's primary mod, beside its target
	var tags := acts.tags if acts else hit_tags(caster, skill, target if foe else null, self)
	var stags := caster.skill_tags(skill)  # its own tags and its modifiers' (checks, executes)
	var req := requirement(caster, skill, target, r)  # its contingency's payoff, met: [hit, damage, edge, turns, strength]
	var cut := executed(target, stags, ri)  # an execute's share of the foe's defensive check
	var saved_against := 0  # a save it failed (Haluca): what seeing through its effects must beat
	for bh in (skill.behaviours if foe else []):  # its own contest first (Drown's drag, Coalescing's engulf: Behaviour.vies(); Brainfog reads its stake)
		var vs: Check.Contest = bh.vies(acts, {bonus = zeal + int(req[0]), edge = int(req[2]), tags = stags, cut = cut})
		if not vs:
			continue
		if not vs.mine:  # it can't be tried (a drag with nowhere left to go, its foe swapped): spent, and nothing lands
			used.emit(caster, skill, target, 0)
			return true
		contested.emit(caster, target, vs.mine.total, vs.theirs.total)
		if not vs.won and near_miss(acts, skill, vs.mine.total - vs.theirs.total, vs.theirs.total):
			r = Check.NEAR_RANK  # a near miss of a blurry drag or engulf still lands, at very low rank (?442)
			ri = Check.NEAR_RANK
		elif not vs.won:
			bh.lost(acts)  # (a drag: its foe loses cover too)
			_lose_cover(caster)
			_miss(acts)
			_caught(caster, skill, target)
			used.emit(caster, skill, target, 0)
			return true
		bh.won(acts)
	var glares := foe and Glare.carries(caster, skill)  # a glare: its own dodge, save and impact in place of the check and the attack roll (Glare.gd)
	if glares:
		var g := Glare.resolve(self, caster, skill, target, ri, stags)
		if g.share <= 0.0:
			_lose_cover(caster)
			_miss(acts)
			_caught(caster, skill, target)
			used.emit(caster, skill, target, 0)
			return true
		strength *= g.share  # how much built up: its effects' scale, and what its behaviours read
		if acts:
			acts.strength = strength
			acts.bag[Glare.TAG] = g
	if foe and skill.check and not glares and not skill.drags() and not skill.check.suspicion:
		var vs := skill_check(caster, skill, target)
		var mine := vs.mine.total
		contested.emit(caster, target, mine, vs.theirs.total)
		if not vs.won and near_miss(acts, skill, mine - vs.theirs.total, vs.theirs.total):
			r = Check.NEAR_RANK  # a near miss of a blurry skill lands as if cast at very low rank (F122)
			ri = Check.NEAR_RANK
		elif not vs.won:  # the caster wins ties
			_lose_cover(caster)
			_miss(acts)
			_caught(caster, skill, target, read(target, caster).located())  # saving, it felt something try: caught without a roll
			used.emit(caster, skill, target, 0)
			return true
		saved_against = mine
	var stand: Array = skill.behaviours.filter(func(x: Behaviour): return x.stands_in()) if foe else []
	if not stand.is_empty():  # its own contest in place of the roll, its effects and damage (Level Down, Death: Behaviour.takes())
		var took := 0
		for bh: Behaviour in stand:
			took += bh.takes(acts, ri, req)
		if took > 0:
			_land(acts)
		else:
			_miss(acts)
			_caught(caster, skill, target)
		used.emit(caster, skill, target, acts.bag.get(&"dealt", before - target.hp))
		return true
	for bh in (skill.behaviours if foe else []):
		bh.prevails(acts, req)  # its save failed (Brainfog's disabling)
	var chain: Array = skill.behaviours.filter(func(x: Behaviour): return x.chains()) if foe else []
	if not chain.is_empty():  # Strike: a hit at a time (Behaviour.chain_hits(): Behaviours/chain.gd); its behaviours land with its first hit
		var landed: int = chain[0].chain_hits(acts, ri, req)
		if acts.target != target:  # a reaction took the blows in its place (Interject)
			target = acts.target
			before = acts.bag.get(&"hp_before", target.hp)
			tags = acts.tags
		if landed > 0:
			_land(acts)
			for bh in skill.behaviours:
				bh.dealt(acts, before - target.hp)
		else:
			_miss(acts)
			_caught(caster, skill, target)
		if target.hp < before:
			expose(target.cell, tags, caster)  # blows land on what it stands on too
		_lose_cover(target)
		_lose_cover(caster)
		if not target.is_alive():  # (downing one that lingers Downed is no kill; its death is)
			caster.gain(&"kill", 1)
		caster.striding = false
		_tidy_debris()
		used.emit(caster, skill, target, before - target.hp)
		if target.hp < before:
			_hurt_by(target, caster)
			_struck(caster, skill, target)
		return true
	var overage := 0  # what a roll beat Defense by (Irradiate)
	var natural := false  # a natural 20 (Jugular recasts on one)
	var rolled: Check.Roll = null
	var rolled_with := [0, 0, 0]  # the roll's bonus, defense and edge (a use's striking() hooks: Heavy Strike's last roll)
	if foe and skill.attacks() and not glares:
		var bonus := caster.attack_mod(skill) + skill.roll_per_rank * ri + skill.roll_bonus + int(req[0]) + zeal + caster.check_bonus(caster.attack_stat(skill), &"offensive") \
				+ discipline_hit(caster) + caster.focus_bonus(skill)  # Focus: the last of it spent on this shot
		rolled_with = [bonus, target.defense(tags) + guard_of(acts), edge_of(skill, acts) + int(req[2])]
		var hit := roll_attack(caster, target, attack_check(caster, skill, bonus, rolled_with[1], rolled_with[2], tags))
		overage = maxi(hit.margin(), 0)
		natural = hit.crit  # (in crit range and a hit: Jugular's recast)
		if hit.hit and not hit.glance and skill.behaviours.any(func(x: Behaviour): return x.crits()):  # Jugular: a hit is a critical (a glance stays one)
			hit.crit = true
		evaluate(caster, skill, hit.d20, hit.total)
		rolled = hit
		if not hit.hit and near_miss(acts, skill, hit.margin(), hit.target):
			hit.hit = true  # a near miss of a blurry skill still lands, as if cast at very low rank (F122)
			r = Check.NEAR_RANK
			ri = Check.NEAR_RANK
		if not hit.hit:
			_lose_cover(target)
			_miss(acts)
			_caught(caster, skill, target)
			used.emit(caster, skill, target, 0)
			return true
	if foe and skill.hostile and target != caster:  # hit: reactions before its damage (Interject)
		var rh := react(&"hit", target, caster, acts)
		if swapped(acts, rh):
			target = acts.target
			before = target.hp
			tags = acts.tags
			if rolled and not rolled.against(target.defense(tags) + guard_of(acts) + rh.guard).hit:
				attacked.emit(caster, target, rolled.d20, rolled.total, rolled.target)
				attack_rolled.emit(caster, target, rolled)
				_lose_cover(target)
				_miss(acts)
				_caught(caster, skill, target)
				used.emit(caster, skill, target, 0)  # the roll that hit its first target misses its new one
				return true
	if acts:
		acts.hit = true
	await Pace.breathe()
	var plan := plan_landing(caster, skill, target, foe, r, ri, tags, zeal, req, strength, acts)  # what lands, as data: nothing has happened yet (CastPlan)
	plan.before = before
	plan.saved_against = saved_against
	plan.rolled = rolled
	plan.rolled_with = rolled_with
	plan.overage = overage
	plan.natural = natural
	_apply(plan)
	return true


# What a cast that has landed (past its rolls, saves and contests: cast()) does, as a CastPlan, in the order it happens: its
# legacy steps (StringNames: one-skill rules _apply() runs as before, Stage B's to lift), its effects (Afflict), its heal (Mend)
# and its damage (Blow). Pure: no roll is drawn and nothing is written; the reads it needs that the landing changes (who saw the
# target, what the caster knew of itself) are taken here, first. docs/plans/w80-cast-a.md.
func plan_landing(caster: Unit, skill: Skill, target: Unit, foe: bool, r: int, ri: int, tags: Array[StringName], zeal := 0, req: Array = [0, 0, 0, 0, 0.0], strength := 1.0, acts: Behaviour.Cast = null) -> CastPlan:
	var p := CastPlan.new()
	p.battle = self
	p.caster = caster
	p.skill = skill
	p.target = target
	p.foe = foe
	p.r = r
	p.ri = ri
	p.m = caster.mods(skill)
	p.tags = tags
	p.stags = caster.skill_tags(skill)
	p.zeal = zeal
	p.req = req
	p.strength = strength
	p.acts = acts
	p.before = target.hp
	var hiding := skill.effects.any(func(e: Effect): return e.stat == "concealment")
	_moments(p, &"opens")  # (Judgement's shackles)
	if hiding:
		p.bag[&"sights"] = _sightings(target)
	if not (skill.dual and foe):
		for e in skill.effects + (skill.grants.effects if skill.grants else ([] as Array[Effect])):
			var a := afflict_of(caster, skill, target, e, r, ri, p.m, req, strength)
			if a:
				p.steps.append(a)
	_moments(p, &"effects")  # (Meditate; Hide's guise and the eyes' looks)
	if hiding:
		p.steps.append(&"vanish")  # those that made it out lose it
	p.steps.append(&"land")  # its behaviours' apply()
	_moments(p, &"landed")  # (Pray, Coordinate)
	if not foe and skill.heals():
		p.steps.append(mend_of(caster, skill, ri, zeal, int(req[1]), impact_of(caster)))
	if not foe:
		_moments(p, &"mended")  # (Lovely Caster)
	var bl := blow_of(caster, skill, target, self, ri, foe, tags, zeal, int(req[1]), impact_of(caster), acts) if foe or not skill.dual else null
	if bl:
		if Glare.TAG in p.stags:
			bl.mult *= strength  # a glare builds up by its share: the damage tiers scale like the effects (?817)
		p.steps.append(bl)
		_moments(p, &"blown")  # (Starblade)
		_moments(p, &"struck")  # (Smite's god)
		p.steps.append(&"dealt")  # its behaviours' dealt() (Jam)
		_moments(p, &"followed")  # (Irradiate)
	_moments(p, &"closing")  # (Breathtaking)
	p.steps.append(&"settle")  # expose, cover, the kill, `used`, the hurt's reactions
	_moments(p, &"settled")  # (Jugular's recast)
	return p


# The outermost cast's half-baked charge (cast()'s `charge` pairs) as _charge, for caster's casts only.
func _set_charge(caster: Unit, charge: Array) -> void:
	_charge.clear()
	_charge_by = caster if not charge.is_empty() else null
	for pair in charge:
		_charge[pair[0]] = float(pair[1])


# (Read where every cast's payoff passes: its effects' strength in _cast(), its blows in _on_taking_hit(), its heals in _on_being_healed().)
# What caster's cast lands on target at, as a share of a whole one: its half-baked charge's impact (CastFill.impact()), the lowest of
# the cast's for a target it wasn't aimed at (a swap, an area's catch); 1 for any other cast (the AI's, a reaction's inside it, a full fill).
func impact_for(caster: Unit, target: Variant) -> float:
	if _charge.is_empty() or caster != _charge_by:
		return 1.0
	if _charge.has(target):
		return _charge[target]
	return _charge.values().min()


# n (damage, healing) x a half-baked impact k: at least 1 where it was more than 0 (as Modifiers.pay()).
static func baked(n: int, k: float) -> int:
	return n if k >= 1.0 or n <= 0 else maxi(roundi(n * k), 1)


# The CastPlan.Act steps at `moment` of p's landing: its skill's behaviours' (Behaviour.moments()), in their order on the skill,
# then its caster's passives' (passive_moments(), Unit.hooks()).
func _moments(p: CastPlan, moment: StringName) -> void:
	for bh in p.skill.behaviours:
		if moment in bh.moments(p):
			var a := CastPlan.Act.new()
			a.by = bh
			a.moment = moment
			p.steps.append(a)
	if p.held == null:
		p.held = p.caster.hooks()
	for h in p.held:
		if moment in h[0].passive_moments(p, h[1]):
			var a := CastPlan.Act.new()
			a.by = h[0]
			a.moment = moment
			a.rank = h[1]
			p.steps.append(a)


# The caster's passives on its skill landing on an ally t (Behaviour.aided(): Lovely Caster).
func aided(caster: Unit, skill: Skill, t: Unit) -> void:
	for h in caster.hooks():
		h[0].aided(self, caster, h[1], skill, t)


# The caster's passives on its melee blow landing on t for gross (Behaviour.blown(): Starblade).
func blown(caster: Unit, t: Unit, gross: int) -> void:
	for h in caster.hooks():
		h[0].blown(self, caster, h[1], t, gross)


# The caster's passives on its curse landing on t (Behaviour.cursed(): Breathtaking).
func cursed(caster: Unit, t: Unit) -> void:
	for h in caster.hooks():
		h[0].cursed(self, caster, h[1], t)


# The Afflict an effect e of skill puts on target as cast() lands it at rank r (rank impact ri): its turns, rank and scale.
# null: a tier it hasn't the rank for (Send Off's ward). Pure.
func afflict_of(caster: Unit, skill: Skill, target: Unit, e: Effect, r: int, ri: int, m: Modifiers, req: Array, strength: float) -> CastPlan.Afflict:
	if e.min_rank > (ri if e.per_rank else r):
		return null
	var a := CastPlan.Afflict.new()
	a.effect = e
	a.turns = e.turns if e.turns else skill.lasts(r, caster)
	Unit.altered()
	a.turns += int(req[3]) if a.turns > 0 else 0  # a contingency's + turns (Requirement.turns)
	a.extra = 1 if a.turns and target.faction == turn else 0
	a.rank = ri if e.per_rank else r
	a.scale = strength * (m.statf(maxf(caster.mod(e.by_mod), 0.0), &"stat_impact") if e.by_mod else 1.0) * (1.0 + float(req[4])) * caster.exhaustion.potency(skill)  # Rejuvinate's distance, Interdict's str mod, a contingency's strength, overuse (Exhaustion.potency())
	Unit.altered()
	return a


# The heal skill by caster lands at rank impact ri (CastPlan.Mend): what _apply() mends and the AI's reckoning of a heal (AI._restores())
# reads. zeal: Impassioned Fighter's + on its own stat; more: a contingency's + (requirement()); impact: its use's (impact_of(), impact_ahead()). Pure.
static func mend_of(caster: Unit, skill: Skill, ri: int, zeal := 0, more := 0, impact := 0) -> CastPlan.Mend:
	var h := CastPlan.Mend.new()
	var raw := skill.heal_raw(caster) if skill.heal_mods else 0.0  # luck's rounding of it, for the number's face (the rest is whole)
	h.hp = skill.healing(caster) + (zeal if skill.stat() in skill.heal_mods else 0) + more + impact if skill.heal_mods or skill.heal_bonus else 0
	var keeps := caster.exhaustion.potency(skill)  # overuse: a worn heal mends less (Exhaustion.potency()), never under 1 where it mended
	if keeps < 1.0 and h.hp > 0:
		h.hp = maxi(roundi(h.hp * keeps), 1)
	h.power = skill.clears(ri)
	h.per_wound = skill.per_wound * ri
	h.rounded = Luck.rounded(raw, caster.rounded(raw)) if raw != 0.0 else 0
	h.tags = caster.skill_tags(skill)
	h.restores = skill.restores * ri
	return h


# One hit of skill by caster on target at rank impact ri (CastPlan.Blow): what _apply() deals and damage_range() forecasts, one
# reckoning of both. tags: the blow's (hit_tags()); zeal: Impassioned Fighter's (passion()); more: a contingency's + damage
# (requirement()); impact: its use's (impact_of() as it lands, impact_ahead() for a forecast); acts: its behaviours' Cast (their
# bonus() and bonus_dice(): Spike, Bludgeon). b and target may be null (a forecast with no target: no betrayal). null: it deals none. Pure.
static func blow_of(caster: Unit, skill: Skill, target: Unit, b: Battle, ri: int, foe: bool, tags: Array[StringName], zeal := 0, more := 0, impact := 0, acts: Behaviour.Cast = null) -> CastPlan.Blow:
	var t := skill.tier(ri)
	if not t:
		return null
	assert(t.stat == &"" or t.stat in Unit.CORE, "%s scales on unknown stat %s" % [skill.name, t.stat])
	var stags := caster.skill_tags(skill)
	var bl := CastPlan.Blow.new()
	bl.power = t.power
	bl.dice = Vector2i(t.dice.x * (ri if skill.dice_per_rank else (Difficulty.scaled(skill.dice_scale, ri) if skill.dice_scale else 1)), t.dice.y)  # a die count a rank (dice_per_rank) or on a scale (dice_scale), as Gist and Pricing say
	bl.kept = damage_rolls(caster, tags)
	bl.hits = ri if skill.hits_per_rank else 1
	if t.stat:
		bl.bonus = caster.mods(skill).stat(caster.mod(caster.wielded(t.stat, stags), stags), &"stat_impact") + caster.weapon_bonus(t.stat) + (zeal if t.stat == skill.stat() else 0)
	bl.bonus += impact + more
	if acts:
		for bh in skill.behaviours:
			bl.bonus += bh.bonus(acts)  # Spike: + rank
			var d := bh.bonus_dice(acts)  # Bludgeon: 1d4
			if d.x > 0:
				bl.extra.append(d)
	var betrayal := caster.stat(&"betrayal", tags)  # more damage to a target that trusts it: it never saw it coming (Rake)
	if betrayal > 0.0 and not (foe and b and target and b._trusts(target, caster)):
		betrayal = 0.0
	bl.mult = (1.0 + caster.stat(&"damage", tags) + betrayal + discipline_damage(caster, skill)) * caster.exhaustion.potency(skill)  # overuse: a worn skill does less (Exhaustion.potency())
	bl.route = &"siphon" if &"siphon" in tags else (&"energy" if &"energy" in tags else (&"direct" if t.direct else &"hit"))
	bl.carry = skill.carry_of(ri)
	if b and target and target != caster:  # what passives add to a landing attack and cut from a hit (Behaviour.adds(), spared()): as resolution runs them
		bl.world = b
		bl.target = target
		if skill.attacks():
			for h in caster.hooks():
				bl.adds += h[0].adds(b, caster, h[1], target)
		if bl.route == &"hit":  # (direct damage, siphons and drains don't pass through hit())
			bl.spare = target.hooks()
	return bl


# Runs a CastPlan (plan_landing()) in order. A Mend or Blow is planned again as it applies (an effect or behaviour landed
# before it may have changed its caster), each hit of a Blow too (a hit's listeners act before the next).
func _apply(p: CastPlan) -> void:
	var caster := p.caster
	var skill := p.skill
	var target := p.target
	var acts := p.acts
	var was_cause: Unit = target.cause
	target.cause = caster  # its reactions to what lands start on the caster's release (Unit.react_to)
	for step: Variant in p.steps:
		if step is CastPlan.Afflict:
			var e: Effect = step.effect
			var a := target.afflict(e, step.turns + step.extra, step.rank)
			a.total = step.turns
			Unit.altered()
			a.fades = skill.fades
			a.until_move = skill.until_move
			a.lasting = skill.holds()  # held until it breaks free
			a.skill = skill
			a.by = caster
			a.since = turns_begun
			a.roll = p.saved_against
			a.scale = step.scale
			Unit.altered()
			p.put.append(a)
			drive(target, e, a)  # shove, fear, entrance
		elif step is CastPlan.Mend:
			var h := mend_of(caster, skill, p.ri, p.zeal, int(p.req[1]), impact_of(caster))
			target.healed_by = caster
			mend(target, h.hp, h.power, h.per_wound, h.rounded, h.tags)
			target.regain(h.restores)
		elif step is CastPlan.Blow:
			_apply_blow(p)
		elif step is CastPlan.Act:
			if step.rank > 0:
				step.by.passive_act(p, step.moment, step.rank)
			else:
				step.by.act(p, step.moment)
		else:
			_apply_legacy(p, step)
	if is_instance_valid(target):
		target.cause = was_cause


# A Blow step: hit by hit, each planned as it lands (blow_of()), its dice rolled as before (behaviours' bonus dice, then the tier's).
func _apply_blow(p: CastPlan) -> void:
	var caster := p.caster
	var target := p.target
	for i in (p.ri if p.skill.hits_per_rank else 1):
		if not target.is_alive():
			break
		var bl := blow_of(caster, p.skill, target, self, p.ri, p.foe, p.tags, p.zeal, int(p.req[1]), impact_of(caster), p.acts)
		var extra := 0
		for d in bl.extra:
			extra += roll(d)
		var power := as_rolled(bl.dealt(extra + damage_dice(caster, bl.dice, p.tags)), p.rolled)
		if p.rolled:  # an attack that landed: the use's passives may change what lands (Heavy Strike holds it back)
			power = strike_hit(caster, p.skill, target, p.rolled, power, p.tags, p.rolled_with[0], p.rolled_with[1], p.rolled_with[2])
			if power <= 0:
				continue
		p.gross += power
		match bl.route:
			&"siphon":
				var got := target.siphon(power, p.tags, caster)  # off its resources, never its HP
				if p.acts:
					p.acts.siphoned += got
			&"energy":
				target.drain(power, p.tags, caster, bl.carry)
			&"direct":
				target.damage(power)
			_:
				target.hit(power, p.tags, caster)


# A legacy step of a CastPlan: a one-skill rule as cast() ran it (docs/plans/w80-cast-a.md lists them for Stage B).
func _apply_legacy(p: CastPlan, step: StringName) -> void:
	var caster := p.caster
	var skill := p.skill
	var target := p.target
	var foe := p.foe
	match step:
		&"vanish":
			if not p.bag[&"sights"].is_empty():
				_vanish(target, p.bag[&"sights"])
		&"land":
			_land(p.acts)
		&"dealt":
			if p.acts:
				for bh in skill.behaviours:
					bh.dealt(p.acts, p.before - target.hp)  # Jam: as much off its Focus
		&"settle":
			if foe:
				if target.hp < p.before:
					expose(target.cell, p.tags, caster)  # blows land on what it stands on too
				_lose_cover(target)
				_lose_cover(caster)
				if not target.is_alive():
					caster.gain(&"kill", 1)  # Sweet Nothings
			caster.striding = false
			_tidy_debris()
			used.emit(caster, skill, target, p.before - target.hp)
			if foe and skill.hostile and target.hp < p.before:
				_hurt_by(target, caster)
				_struck(caster, skill, target)


# The skill a Cast is for has landed: past its attack roll, save or contest, or on a path with none.
# Its behaviours do what they do (Behaviour.apply()). Every landing path in cast() comes through here;
# cast_at() too, giving `at`, the tile it's cast on: then they do what they do there (apply_at()).
func _land(c: Behaviour.Cast, at: Variant = null) -> void:
	if not c:
		return
	c.hit = true
	for bh in c.skill.behaviours:
		if at is Vector2i:
			bh.apply_at(c, at)  # cast on a tile (cast_at())
		else:
			bh.apply(c)


# The skill a Cast is for failed: a roll missed, a save or contest lost, a Strike with no hit, a level
# or a life not taken. The counterpart of _land(): its behaviours' missed() run (a refund, a rider on a
# miss), and c.hit stays false. Called before `used`, on every path of cast() that lost.
# Whether a roll of a blurry skill that came up short (`margin` under 0 against `dc`) is only a near miss (Check.aim()): it then lands as if its
# caster had Check.NEAR_RANK, and its cast is marked `near`. A clear miss, or a skill that isn't blurry, is a miss. The one place blurry
# skills' rolls (a skill check, an attack) read it; Fireball's own aim reads Check.aim() the same way.
func near_miss(c: Behaviour.Cast, skill: Skill, margin: int, dc: int) -> bool:
	var stags := c.caster.skill_tags(skill) if c and c.caster else skill.tags
	if &"blurry" not in stags or Check.aim(margin, dc, stags) != Check.Aim.NEAR:
		return false
	if c:
		c.rank = Check.NEAR_RANK
		c.bag[&"near"] = true
	return true


func _miss(c: Behaviour.Cast) -> void:
	if not c:
		return
	c.hit = false
	for bh in c.skill.behaviours:
		bh.missed(c)


# A hostile skill caster tried on t failed (cast()'s paths that _miss(), an area blow dodged): t, not of
# the caster's side, makes one medium wis check (Perception.CATCH) to catch the try. Passing,
# it holds it against the caster as a blow landed (Unit.wrongs: a vindictive one's grudge) and grows a
# stack more suspicious of it (suspect()): a caster posing as a friend or a neutral shows what it meant.
# felt: it caught it already, no roll (a save passed against a caster it makes out).
func _caught(caster: Unit, skill: Skill, t: Unit, felt := false) -> void:
	if t == caster or not t.is_alive() or Faction.friends(t.faction, caster.faction) or not (skill.hostile or felt):
		return
	if felt or check(t, &"wisdom", null, Difficulty.dc(Perception.CATCH)).won:
		if skill.hostile:
			caster.wrongs[t.faction] = caster.wrongs.get(t.faction, 0) + 1
			Unit.altered()
		suspect(t, caster)


# Whether reaction r swapped its cast's target: the cast's tags are taken afresh for the new one
# (an ambush is against whom it lands on).
func swapped(c: Behaviour.Cast, r: Behaviour.Reaction) -> bool:
	if c.target == r.subject:
		return false
	c.tags = hit_tags(c.caster, c.skill, c.target if c.foe else null, self)  # (as it stood: the blow's side is read before it turns)
	return true


# An area skill's blow on u (a cone, a blast: cast_at()) through the moments cast() has: on a foe of a hostile
# skill's caster, `attacked` before it tries (Gallantry), then `hit` once it lands (Interject), as for one unit,
# with a cast of its own under way meanwhile (resolving(): Interject's cut). `tries(victim)` is the share of the
# blow that gets through (Wildfire's dodge; 1 with none; 0 it missed and no `hit` happens); then
# `strike(victim, share)` does the damage, always, 0 when it missed. A reaction may swap the victim
# (retarget()): the one that steps in takes it, as in cast(). Allies, the caster and the unaimed get no
# moment: only a foe is an attack's target. docs/plans/gaps-react-marks.md.
func area_blow(c: Behaviour.Cast, u: Unit, strike: Callable, tries := Callable(), danger: Array[Vector2i] = []) -> void:
	var caster := c.caster
	if not c.skill.hostile or u == caster or Faction.friends(u.faction, caster.faction):
		strike.call(u, float(tries.call(u)) if tries.is_valid() else 1.0)
		return
	var rc := cast_of(caster, c.skill, u, c.rank, true)
	var depth := _resolving.size()
	_resolving.append(rc)
	if swapped(rc, react(&"attacked", u, caster, rc)):
		u = rc.target
	var share := _area_share(c, u, tries, danger)
	if share > 0.0:
		if swapped(rc, react(&"hit", u, caster, rc)):
			u = rc.target
		rc.hit = true
	else:
		_miss(rc)  # it dodged: the skill's behaviours hear of it
		_caught(caster, c.skill, u)
	strike.call(u, share)
	_resolving.resize(depth)


# How much of an area's blow lands on foe u: its Evade first, when `danger` (the tiles the blow covers) is given and u has a
# passive that lets it move out of the way (evasion_for()): a dex check in place of the area's own `tries`. Else tries(), or all of it.
func _area_share(c: Behaviour.Cast, u: Unit, tries: Callable, danger: Array[Vector2i]) -> float:
	if not danger.is_empty():
		var s := evade_moving(evasion_for(u, danger), area_difficulty(c.skill, u), c.impact_rank(), c.check_shift())
		if s >= 0.0:
			return s
	return float(tries.call(u)) if tries.is_valid() else 1.0


# The rung an area skill's check on u is set at: impossible for its bane, else the skill's own, else EVADE_DIFFICULTY (an area with no
# check of its own that a unit may still Evade).
func area_difficulty(skill: Skill, u: Unit) -> StringName:
	if skill.bane != &"" and u.has_tag(skill.bane):
		return &"impossible"
	return skill.difficulty if skill.difficulty != &"" else EVADE_DIFFICULTY


# The one Cast a skill's behaviours share as it's used (Skill.behaviours: Kick), from its payment on:
# aim(), edge(), guard(), apply(), bonus(), dealt(), felled(). Built by the HUD too, to ask edge() and guard().
func cast_of(caster: Unit, skill: Skill, target: Unit, r: int, foe: bool) -> Behaviour.Cast:
	var c := Behaviour.Cast.new()
	c.battle = self
	c.caster = caster
	c.target = target
	c.meant = target
	c.skill = skill
	c.rank = r + (maxi(roundi(target.stat(&"boon", skill.query())), 0) if target and not foe and target.lends(&"boon") else 0)  # a boon on a friend it's used on (Dark Form: dark support)
	c.foe = foe
	c.mods = caster.mods(skill)  # read scaled values through them (impact_rank(), stat_mod())
	c.tags = hit_tags(caster, skill, target if foe else null, self)
	c.picked = _picked  # what the outermost cast's caster picked by hand (Behaviour.picks())
	c.chose = _chosen  # and what it chose (Behaviour.choices())
	return c


# How many targets caster may pick by hand for skill (its behaviours' picks()).
func picks_of(caster: Unit, skill: Skill) -> int:
	var c := cast_of(caster, skill, caster, caster.rank(skill), false)
	var n := 0
	for bh in skill.behaviours:
		n += bh.picks(c)
	return n


# How many of those picks are allies (its behaviours' allies(): Assault), for the HUD.
func allies_of(caster: Unit, skill: Skill) -> int:
	var c := cast_of(caster, skill, caster, caster.rank(skill), false)
	var n := 0
	for bh in skill.behaviours:
		n += bh.allies(c)
	return n


# What its caster may choose of as it casts the skill (its behaviours' choices(): Thesis of Theseus's paths), for the HUD.
func choices_of(caster: Unit, skill: Skill) -> Array[String]:
	var c := cast_of(caster, skill, null, caster.rank(skill), false)
	var out: Array[String] = []
	for bh in skill.behaviours:
		out.append_array(bh.choices(c))
	return out


# The strategies caster may choose among as it casts the skill (its behaviours' strategies(): Order), and how many of them, for the HUD's picker.
func strategies_of(caster: Unit, skill: Skill) -> Array[Strategy]:
	var c := cast_of(caster, skill, caster, caster.rank(skill), false)
	var out: Array[Strategy] = []
	for bh in skill.behaviours:
		for s in bh.strategies(c):
			if s not in out:
				out.append(s)
	return out


func chooses_of(caster: Unit, skill: Skill) -> int:
	var c := cast_of(caster, skill, caster, caster.rank(skill), false)
	var n := 0
	for bh in skill.behaviours:
		n += bh.chooses(c) if not bh.strategies(c).is_empty() else 0
	return n


# What the skill takes of its own accord with nothing picked (its behaviours' defaults()), for the HUD's preview.
func defaults_of(caster: Unit, skill: Skill) -> Array[Unit]:
	var c := cast_of(caster, skill, caster, caster.rank(skill), false)
	var out: Array[Unit] = []
	for bh in skill.behaviours:
		for t in bh.defaults(c):
			if t not in out:
				out.append(t)
	return out


# The one place an attack roll is built (cast(), chain.gd chain_hits(), Heavy Strike's last roll; attack_odds() unrolled):
# d20 + bonus against defense, at edge (summed, then held to one either way), with what its roller's stats
# say of any attack it makes: its crit range (crit_range(): Backstab, Discipline), glancing (Glancing Strike,
# its effects asking for the strike tag: a Strike skill's attack at disadvantage, a miss whose better die would
# land a glance), advantage if `tags` has ambush, opening_rolls (+ that to its first that many rolls a use) and its friction (Unit.friction,
# loops(): at disadvantage, - that). `tags` the attack's (hit_tags(): its skill's among them, strike for a
# Strike skill). The attacker's modifier itself is the caller's: Unit.attack_mod(skill).
static func attack_check(u: Unit, s: Skill, bonus: int, defense: int, edge: int, tags: Array[StringName] = [], friction := -1) -> Check:
	var glancing := u.stat(&"glancing", tags) > 0.0
	if glancing:
		edge -= 1
	if &"ambush" in tags:
		edge += 1  # an ambush (ambushes()) is at advantage by default: the foe was caught out
	var rub := u.friction if friction < 0 else friction  # a forecast names the friction of a roll still to come
	if rub > 0:
		edge -= 1
	var opening := roundi(u.stat(&"opening_rolls", tags))
	var c := Check.attack(bonus + (opening if u.rolls_made < opening else 0) - rub, defense).edge(clampi(edge, -1, 1)).keen(crit_range(u, tags))
	c.glancing = glancing
	return c


# Faces below a natural 20 u's attack rolls crit on (and glance on, missing): crit_range (Backstab: rank)
# and the points of Discipline it's burning.
static func crit_range(u: Unit, tags: Array[StringName] = []) -> int:
	return discipline_keen(u) + maxi(roundi(u.stat(&"crit_range", tags)), 0)


# Rolls attack c by caster on target (attack_check()), counted among the caster's rolls this battle, and
# tells who listens: attacked (the faces) and attack_rolled (the whole outcome: a Check.Roll, hit, crit or glance).
func roll_attack(caster: Unit, target: Unit, c: Check) -> Check.Roll:
	var rub := caster.friction  # (what c was made with: attack_check())
	var hit := resolve(c)
	hit.friction = rub
	if not hit.hit:
		_dex_dodge(caster, target, hit)
	if ambushes(caster, target):
		caster.ambush_rolls += 1  # (a miss spends it too)
		Unit.altered()
	caster.rolls_made += 1
	var v := use_of(caster)
	hit.use = v.id if v else 0
	if v and v.chain.has(FRICTION):
		v.chain[FRICTION][1] += 1
		caster.friction = _friction_next(v)
	attacked.emit(caster, target, hit.d20, hit.total, hit.target)
	attack_rolled.emit(caster, target, hit)
	if hit.hit:  # what its sprite may flourish on: a critical, or a hit it was unlikely to land
		var f: Dictionary = _flair.get_or_add(caster, {"crit": false, "chance": 1.0})
		f["crit"] = f["crit"] or hit.crit
		f["chance"] = minf(f["chance"], Check.outcomes(c)[0])
	if hit.hit:
		_passed(caster)
	if hit.crit and hit.hit:
		react(&"crit", target, caster)  # a critical: reactions to it (Chaser)
	if not hit.hit and not target.plating.is_empty():
		_plate_blocks(caster, target, c, hit, v)
	return hit


# A missed attack (roll hit of check c, in use v): each armor slot a skill gives its target (Unit.plated_defense()) whose
# Defense made the difference - the attack would have hit without it - blocked it, and its skill's slot_blocked() hooks
# run with the damage the blow was worth (its skill's damage at the attacker's rank: none known, none done).
func _plate_blocks(caster: Unit, target: Unit, c: Check, hit: Check.Roll, v: Behaviour.Volley) -> void:
	var t: Tier = v.skill.tier(caster.rank(v.skill)) if v and v.skill else null
	var power := 0
	if t:
		var tags := hit_tags(caster, v.skill, target, self)
		power = maxi(roundi((t.power + damage_dice(caster, t.dice, tags) + (caster.mod(caster.wielded(t.stat, tags), tags) if t.stat else 0)) * (1.0 + caster.stat(&"damage", tags))), 1)
	for pair in target.plated_defense():
		if pair[1] > 0 and Check.outcome(c, hit.d20, maxi(hit.d20, hit.other), hit.target - pair[1]) != Check.MISS:
			for bh in pair[0].behaviours:
				bh.slot_blocked(self, target, target.own_rank(pair[0]), power)


# --- Skill uses (Behaviour.Volley; docs/plans/w3-strike.md)

# The skill use u has under way, or null: opened by its outermost cast() or cast_at() and holding everything
# inside it - its attack rolls (opening_rolls counts within one), an automatic repeat an effect sets off
# (Strike!'s restrike, Jugular's recast) - until that returns. A use picked afresh (aimed again, or chosen in
# an interrupt: Chaser) is a new one.
func use_of(u: Unit) -> Behaviour.Volley:
	return _uses.get(u)


# Opens caster's use of skill, unless one is under way (then null: it's part of that one).
func _begin_use(caster: Unit, skill: Skill) -> Behaviour.Volley:
	if _uses.has(caster):
		return null
	var v := Behaviour.Volley.new()
	_use_count += 1
	v.id = _use_count
	v.battle = self
	v.caster = caster
	v.skill = skill
	caster.rolls_made = 0
	if caster == interrupter and not _interrupt_chain.is_empty():
		v.chain = _interrupt_chain  # an interrupt granted to carry a use on (a Chaser's chase): it joins that chain
	caster.friction = _friction_next(v)
	_uses[caster] = v
	v.first = first_to_act(caster)
	if not Unit.planning():
		_open(v)
	return v


# Asks every passive on v's caster's side to open it (Behaviour.opening(): Harmony's First Chair adds impact).
func _open(v: Behaviour.Volley, side: Array[Unit] = []) -> void:
	for o in side if not side.is_empty() else members(v.caster.faction):
		for x in o.on_passives:
			for h in x.skill.behaviours:
				h.opening(self, o, x.rank, v)


# The impact its passives added to the use under way (Volley.impact): every blow and heal of it carries it.
func impact_of(caster: Unit) -> int:
	var v := use_of(caster)
	return v.impact if v else 0


# The impact caster's use of s would carry were it opened now, for a forecast (damage_range(): the HUD's preview and the AI's
# score read it): the use under way's own, else the one its side's passives would add to a fresh one (opening(), the same
# hook _begin_use() asks, on a Volley nothing keeps). Pure: opening() only adds to the Volley.
func impact_ahead(caster: Unit, s: Skill) -> int:
	var v := use_of(caster)
	if v:
		return v.impact
	v = Behaviour.Volley.new()
	v.battle = self
	v.caster = caster
	v.skill = s
	var side := members(caster.faction)  # (one read of it: the AI asks this for every skill and target it weighs)
	v.first = first_to_act(caster, side)
	_open(v, side)
	return v.impact


# Whether caster, as its side's turn goes, would be the first of its side to use a skill in it (acted: a use done). Not on another side's turn (a reaction). The one reading of "first to act" (First Chair).
func first_to_act(caster: Unit, side: Array[Unit] = []) -> bool:
	return turn == caster.faction and not (side if not side.is_empty() else members(caster.faction)).any(func(o: Unit): return acted.get(o, -1) == turns_begun)


const FRICTION := &"friction"  # in a use chain: [rolls free, attack rolls since it began looping]


# A skill of caster's tagged friction (Chaser, Jugular) loops its use under way at `rank` (its rank through its
# holder's modifiers): a chase, a recast. From then on, across the use and the uses it sets off (Volley.chain),
# each attack roll past the first `rank` is at disadvantage and - 1 more for each after it (the first past them -1;
# Unit.friction, attack_check()). The first to loop a chain sets its rolls free; another doesn't add to them.
# A skill without the tag loops freely (Strike!'s restrikes, bounded at three). True if the chain has friction now.
# skill by caster goes again at once on target, free, at rank impact ri (Behaviours/critical.gd: Jugular's natural 20), while
# target stands and fewer than RECAST_LIMIT run in a row; friction makes each past the first rank worse (loops()).
func again(caster: Unit, skill: Skill, target: Unit, ri: int) -> void:
	if not target.is_alive() or _recasts >= RECAST_LIMIT:
		return
	_recasts += 1
	loops(caster, skill, ri)
	cast(caster, skill, target, true)
	_recasts -= 1


func loops(caster: Unit, skill: Skill, rank: int) -> bool:
	var v := use_of(caster)
	if not v or not skill or &"friction" not in caster.skill_tags(skill):
		return false
	if not v.chain.has(FRICTION):
		v.chain[FRICTION] = [maxi(rank, 0), 0]
	caster.friction = _friction_next(v)
	return true


# The friction on the next attack roll in use v's chain: past its free rolls, 1, 2, ... (0 if none).
static func _friction_next(v: Behaviour.Volley) -> int:
	var f: Array = v.chain.get(FRICTION, [])
	return maxi(f[1] + 1 - f[0], 0) if not f.is_empty() else 0


# The friction on the roll `ahead` rolls after u's next (0: the next), for a forecast. In a use, or in an interrupt
# granted to carry a chain on (a Chaser's chase: u.friction is 0 until its use opens), the chain's count; else
# whatever u.friction says, one more a roll (the forecast of a use that has none, a test's own).
func friction_ahead(u: Unit, ahead := 0) -> int:
	var v := use_of(u)
	var chain: Dictionary = v.chain if v else (_interrupt_chain if u == interrupter else {})
	var f: Array = chain.get(FRICTION, [])
	if f.is_empty():
		return u.friction + ahead if u.friction > 0 else 0
	return maxi(f[1] + 1 + ahead - f[0], 0)


# An attack of caster's use landed on t for `dealt` (roll hit, with bonus, defense and edge): its passives'
# striking() hooks may change what lands (Heavy Strike holds it back). What lands.
func strike_hit(caster: Unit, skill: Skill, t: Unit, hit: Check.Roll, dealt: int, tags: Array[StringName], bonus: int, defense: int, edge: int) -> int:
	var v := use_of(caster)
	if not v:
		return dealt
	v.stage = &"hit"
	v.skill = skill
	v.target = t
	v.tags = tags
	v.roll = hit
	v.landed = v.struck.get(t, 0)
	v.bonus = bonus
	v.defense = defense
	v.edge = edge
	v.dealt = dealt
	for h in caster.hooks():
		h[0].striking(self, caster, h[1], v)
	v.struck[t] = v.landed + 1
	return v.dealt


# The use is over: for each unit it landed on, its caster's passives say what of it lands as one more blow
# (striking() at &"end": Heavy Strike's pool), which lands as any blow (_blow()); then it closes.
func _end_use(v: Behaviour.Volley) -> void:
	var hooks := v.caster.hooks() if v.caster.is_alive() else []
	for t: Unit in v.struck:
		if hooks.is_empty():
			break
		if not is_instance_valid(t):
			continue
		v.stage = &"end"
		v.target = t
		v.landed = v.struck[t]
		v.dealt = 0
		v.missed = false
		for h in hooks:
			h[0].striking(self, v.caster, h[1], v)
		if v.dealt > 0 and is_instance_valid(t) and t.is_alive():
			_blow(v.caster, t, v.dealt, v.tags)
	v.caster.friction = 0
	v.caster.uses_turn += 1  # a skill used this turn (first_use effects stop: Surge)
	Unit.altered()
	_uses.erase(v.caster)


# A blow that lands outside a skill's own steps (a use's pooled damage: Heavy Strike): its damage on t, Starblade's
# refill beside it, the ground it stands on, and a kill counted.
func _blow(caster: Unit, t: Unit, n: int, tags: Array[StringName]) -> void:
	var before := t.hp
	t.hit(n, tags, caster)
	if next_to(caster.cell, t.cell):
		blown(caster, t, n)
	if t.hp < before:
		expose(t.cell, tags, caster)
	if not t.is_alive():
		caster.gain(&"kill", 1)


# What a hit for `power` deals as roll r landed: double on a critical, half (rounded down, at least 1) on a glance.
static func as_rolled(power: int, r: Check.Roll) -> int:
	if r and r.crit:
		return power * 2
	if r and r.glance:
		return maxi(floori(power / 2.0), 1)
	return power


# The edge on a skill's attack roll: its own advantage or disadvantage, plus its behaviours' (Gank),
# no more than one either way.
static func edge_of(skill: Skill, c: Behaviour.Cast) -> int:
	var n := -1 if skill.disadvantage else (1 if skill.advantage else 0)
	if c:
		for bh in skill.behaviours:
			n += bh.edge(c)
	return clampi(n, -1, 1)


# What using skill on target saves caster of its price, summed over its behaviours (Behaviour.rebate()):
# x off the price before the roll (what the forecast shows and _cast() pays), y back on a hit.
func rebate(caster: Unit, skill: Skill, target: Unit, foe: bool) -> Vector2:
	var r := Vector2.ZERO
	if target and skill.behaviours.any(func(x: Behaviour): return x and x.overrides(&"rebate")):  # (the cast is a read of the target: only for a behaviour that asks it)
		var c := cast_of(caster, skill, target, caster.rank(skill), foe)
		for bh in skill.behaviours:
			r += bh.rebate(c)
	return Vector2(clampf(r.x, 0.0, 1.0), clampf(r.y, 0.0, 1.0))


# The share of skill's price that using it on `targets` takes off before it's paid: what every one of
# them grants (rebate().x), as the one price paid for a spread cast is shared by them all. 0 where there
# is no unit to ask (a tile cast on thin air).
func price_cut(caster: Unit, skill: Skill, targets: Array[Unit]) -> float:
	var cut := 1.0
	var asked := false
	for t in targets:
		if t != null and t != caster:
			asked = true
			cut = minf(cut, rebate(caster, skill, t, not Faction.friends(t.faction, caster.faction)).x)
	return cut if asked else 0.0


# Whether caster could pay for skill on target (after walking `steps` first): at the price a behaviour
# takes a share off (price_cut(), Poach), the one _cast() would pay. What the HUD's reach and the AI's
# strike both ask, with a target to ask. `believed`: by what the caster takes its AP cost to be (a Modest one over-reports it, Perception.skew():
# it keeps some AP back once it has begun spending, never refusing its first action), what the AI plans by; the cast itself pays the true price.
func can_afford(caster: Unit, skill: Skill, target: Unit, steps := 0.0, believed := false) -> bool:
	var margin := Perception.skew(caster, &"cost", Perception.SELF) if believed else 1.0
	return caster.can_afford_after(skill, steps, price_cut(caster, skill, [target] as Array[Unit]), 1.0 if margin == 1.0 or caster.idle() else margin)


# Defense a cast's behaviours give its target against it (Spike).
static func guard_of(c: Behaviour.Cast) -> int:
	var n := 0
	if c:
		for bh in c.skill.behaviours:
			n += bh.guard(c)
	return n


# How many times o has used a skill on t this battle, hit or miss, ally or foe (itself aside): the
# targeting memory (Poach: one it never has).
func aimed(o: Unit, t: Unit) -> int:
	return _aimed.get(o, {}).get(t, 0)


# Whether caster's attack on target ambushes it: its first attack roll out of concealment or a disguise - as it
# attacks, the target can't place it, or it's concealed from the target or unseen (Read), or its trickery
# fools the target (Read.deceived: Clever Disguise, a persona, a front) - and none made as one
# since its side's turn began (Unit.ambush_rolls, counted by roll_attack()); then its next `fusillade`
# rolls too (Ambush Fusillade), seen or not. An ambushing hit carries the ambush tag (hit_tags()), so
# effects, contingencies and rules keyed on ambush count on it (Gank, Sally, Wary); and attack_check() gives
# every attack carrying it advantage, no skill needed. A Wary target (Unit.wary(): _wary_check(), Paranoia) is never ambushed.
func ambushes(caster: Unit, target: Unit) -> bool:
	if target.wary() or target.vigilant(Vigil.tuning().proof):
		return false
	if caster.ambush_rolls > 0:
		return caster.ambush_rolls <= roundi(caster.stat(&"fusillade"))
	var held: Variant = caster.held(target)  # asked for each skill it weighs on the same target, in a planning stretch: once, while neither has moved
	if held != null and held[1] == caster.cell and held[2] == target.cell:
		return held[0]
	var r := read(target, caster)
	var out := not r.located() or r.concealed or not r.seen or (r.deceived and not Faction.friends(target.faction, caster.faction))  # or out of a disguise: its lie fools a foe (Read.deceived)
	caster.hold(target, [out, caster.cell, target.cell])
	return out


# Taken out of the fight: u was downed (a heart spent), went Downed, or was killed - the one place each
# such moment is told (neutralized), how saying which; unshape() (a forced end to a shape) comes here too.
# A cast under way whose target it was hears of it (Behaviour.felled(): Poach).
func neutralize(u: Unit, how: StringName) -> void:
	neutralized.emit(u, u.last_hit_by, how)
	for c in _resolving.duplicate():
		if c.target == u:
			for bh in c.skill.behaviours:
				bh.felled(c, how)
	for w in _wears:  # the use under way that did it: by the blow that struck it, or aimed at it
		if w.target == u or (w.caster == u.last_hit_by and u.last_hit_by != u):
			w.felled[u] = how
	for o: Unit in units.values():
		if o != u and o.is_alive():
			for x in o.on_passives:  # (Unit.hooks(), with the skill each comes from: one that eased its holder's exhaustion signs it, Deathlust)
				var worn := o.exhaustion.total()
				for h in x.skill.behaviours:
					h.neutralized(self, o, x.rank, u, u.last_hit_by, how)
				if o.exhaustion.total() < worn - 0.0001:
					passive(o, x.skill, 0, &"exhaustion")


# A use of s was paid for (Unit.paid) inside a cast: held open, aimed at the cast's target, until the
# outermost cast is done and _settle_wear() lets its caster's passives say what of it is kept.
func _on_paid(u: Unit, s: Skill, w: Exhaustion.Wear) -> void:
	if _casting == 0 or w.gain <= 0.0:
		return
	w.target = _aims.back() if not _aims.is_empty() else null
	_wears.append(w)


# The outermost cast is over: each use paid in it (Wear) goes through its caster's passives' wearing()
# hooks, and what they took off its gain is relieved - the one generic place a passive may cancel or
# lower the exhaustion a skill used would add.
func _settle_wear() -> void:
	var open := _wears
	_wears = []
	for w in open:
		w.caster.exhaustion.open.erase(w.skill)  # its cast is over: potency() reads the skill fresh again
		for x in w.caster.on_passives:  # a passive that kept some of the use off its count signs itself (Deathlust)
			for h in x.skill.behaviours:
				var kept := w.uses
				h.wearing(self, w.caster, x.rank, w)
				if w.uses < kept - 0.0001:
					passive(w.caster, x.skill, 0, &"exhaustion")
		w.uses *= resolved.kept(w)  # Resolve eases what a skill in service of an order or a pro-social target adds
		w.caster.exhaustion.relieve(w.gain - w.uses, w.skill)


# Forces u out of whatever shape it is in - a beast's form (Beastshape) or a mist (Vaporize) - by `by`
# (any source: the Effect stat unshape reaches it through drive()). Neutralized as &"unshaped" if anything
# ended; false if u was in none. Choosing to turn back (Beastshape again) is not this: no neutralize().
func unshape(u: Unit, _by: Unit = null) -> bool:
	var was := false
	if u.form:
		u.unshape()
		shaped.emit(u, &"", &"")
		was = true
	for x in u.slots:
		if x.on and x.skill.passive and x.skill.toggle and x.skill.effects.any(func(e: Effect): return e.stat == "mist"):
			u.toggle(x.skill)
			was = true
	if was:
		neutralize(u, &"unshaped")
	return was


# --- Reactions and interrupts (docs/plans/reactions.md)

# A moment units may react to: every unit on the field whose switched-on passives' behaviours react
# (Behaviour.react()) is asked, in a fixed order (reactors()), each passive at most once, and only while
# its holder reacts() (not Jammed, not stopped). c is the cast under way (its target is what a reaction
# swaps); null when there's none. Returns the moment as the reactions left it.
func react(trigger: StringName, subject: Unit, by: Unit = null, c: Behaviour.Cast = null, make := Callable()) -> Behaviour.Reaction:
	var r := Behaviour.Reaction.new()
	r.battle = self
	r.trigger = trigger
	r.subject = subject
	r.by = by
	r.cast = c
	r.locked = c != null and c.locked
	_reacting += 1
	for o in reactors(subject, by):
		for x in reactions_of(o, REACTION):  # (what reacts carries the reaction tag: skill.py check)
			if make.is_valid() and r.cast == null:  # `make`: the moment's cast, built only once a reaction is asked about it (a read of its target: w15-aiturn)
				r.cast = make.call()
				r.locked = r.cast.locked
			react_with(r, o, x)
	_reacting -= 1
	if r.cast:
		r.cast.locked = r.locked
	return r


# Asks one passive x of holder's about moment r, if it may: holder reacts() and x hasn't reacted to r.
# True when it did (told by reacted, counted by times_reacted()).
func react_with(r: Behaviour.Reaction, holder: Unit, x: Slot) -> bool:
	if r.done.any(func(d: Array): return d[0] == holder and d[1] == x.skill) or not holder.reacts():
		return false
	r.skill = x.skill
	r.rolled = []
	var did := false
	var was := _cause
	_cause = {by = holder, skill = x.skill}
	for bh in x.skill.behaviours:
		did = bh.react(r, holder, x.rank) or did
	_cause = was
	if did:
		r.done.append([holder, x.skill])
		var n: Dictionary = _reacted.get_or_add(holder, {})
		n[x.skill] = n.get(x.skill, 0) + 1
		_reacted_turn[[holder, x.skill]] = [turns_begun, reacted_this_turn(holder, x.skill) + 1]
		reacted.emit(holder, x.skill, r)
		passive(holder, x.skill, 0, &"")
	return did


# The order units are asked about a moment: who brought it about, then whom it happens to, then the rest
# by distance from that one (ties in the field's order).
func reactors(subject: Unit, by: Unit = null) -> Array[Unit]:
	var rest: Array[Unit] = []  # (whom it happens to is asked even at 0 HP: Final Act, as it falls)
	for o: Unit in units.values():
		if o != subject and o != by and o.is_alive() and o not in rest:
			rest.append(o)
	rest = Command.nearest_first(rest, subject.cell)
	var out: Array[Unit] = []
	for o in [by, subject]:
		if o and (o.is_alive() or o == subject) and o not in out:
			out.append(o)
	out.append_array(rest)
	return out


# u's switched-on passives that have behaviours (any may react), top to bottom of its hotbar, then the
# rest in their order: the order its reactions resolve in, and Snapping Turtle's.
static func reactions_of(u: Unit, tag := &"") -> Array[Slot]:
	var out: Array[Slot] = []
	out.assign((u.on_passives_tagged(tag) if tag != &"" else u.on_passives).filter(func(x: Slot): return not x.skill.behaviours.is_empty()))
	var at := func(x: Slot) -> int:
		var i := u.hotbar.find(x.skill)
		return i if i >= 0 else 1000 + out.find(x)
	out.sort_custom(func(a: Slot, b: Slot): return at.call(a) < at.call(b))
	return out


# The one call every passive that acts on a unit makes so the player can see it (passive_fired; docs/plans/w7-passives.md):
# u, the skill (null: a stat acting by itself, as Luck), the amount of stat it moved and how that was rounded (Luck.rounded()).
# Only when it really acts: never from a preview, a plan or the AI's weighing.
func passive(u: Unit, skill: Skill, amount: int, stat: StringName, rounded := 0) -> void:
	passive_fired.emit(u, skill, amount, stat, rounded)


# A first in this fight for u, signed over it as a passive's is (passive_fired, null skill: "Grudge", "Smitten"): an interesting
# turn of its behaviour (AI's tempers) or a consequence worth the player's eye, shown the first time only so plain turns stay
# quiet. Anything may call it; false when u has shown `what` before. Only when it really happens (never from a plan).
func first_time(u: Unit, what: StringName) -> bool:
	var seen: Dictionary = _firsts.get_or_add(u, {})
	if what in seen:
		return false
	seen[what] = true
	passive(u, null, 0, what)
	return true


# How many times u's passive s has reacted this battle (Final Act: once).
func times_reacted(u: Unit, s: Skill) -> int:
	return _reacted.get(u, {}).get(s, 0)


# How many times u's passive s has reacted in the turn now (turns_begun counts every side's turns): a reaction limited to so many a turn (Reflex).
func reacted_this_turn(u: Unit, s: Skill) -> int:
	var at: Array = _reacted_turn.get([u, s], [])
	return at[1] if not at.is_empty() and at[0] == turns_begun else 0


# The moment a cast begins, once it is paid for and before it lands anything: the reaction trigger &"cast" (subject and by: its caster; r.cast: the
# cast, whose skill and target say what it is; a cast on a tile has no target). Any reaction may answer it - Reflex uses its holder's first skill on a
# caster it notices. False when the cast is not to go on: its caster was interrupted meanwhile (interrupt(): Jam, a stun) or fell. A cast made
# in answer to a moment (_reacting) is no moment of its own: reactions to casts go one level deep and never answer one another.
func _cast_moment(caster: Unit, skill: Skill, target: Unit) -> bool:
	if _reacting > 0:
		return true
	var broke: int = _broken.get(caster, 0)
	react(&"cast", caster, caster, null, cast_of.bind(caster, skill, target, caster.rank(skill), skill.hostile))
	return caster.is_alive() and _broken.get(caster, 0) == broke


# u answers a moment out of turn by using skill s on target at once (a reaction that casts: Reflex), paid from its `pool` AP alone (&"move": its
# dex AP; nothing from its other pools), at the price s has for it (Energy and other costs as ever). What it doesn't spend stays in the pool.
# False, and nothing spent, when it has none of that AP, s doesn't reach target, or it can't pay. A cast made here is no moment to react to
# (_cast_moment()). The pool lent as skill AP (or what s pays with) for the length of the cast.
func react_cast(u: Unit, s: Skill, target: Unit, pool := &"move") -> bool:
	if s == null or target == null or not u.is_alive() or not target.is_alive():
		return false
	var held := 0.0
	for p in u.ap:
		if p.only == pool:
			held += p.amount
	if held <= 0.0001:
		return false
	var kept := u.ap
	var lent := AP.new(held, s.pays_with if s.pays_with else &"skill")
	u.ap = [lent] as Array[AP]
	Unit.altered()
	_reactor = u
	var done := can_afford(u, s, target) and cast(u, s, target)  # (cast() says no to a target out of reach, nothing spent)
	_reactor = null
	u.ap = kept
	Unit.altered()
	var spent := held - lent.amount
	for p in kept:
		if p.only == pool:
			var take := minf(p.amount, spent)
			p.amount -= take
			spent -= take
	Unit.altered()
	return done


# The cast under way, innermost (what a hook given no cast asks about: Interject's "a hit not aimed at it").
func resolving() -> Behaviour.Cast:
	return _resolving.back() if not _resolving.is_empty() else null


# u gets an interrupt: `actions` skill uses, free of AP, out of turn. It opens once nothing is being cast
# (at once, if nothing is), after any granted before it; while open only u acts, and the interrupted turn
# resumes when it's done (end_interrupt()). `only` (Skill -> highest rank), not empty: its only actives meanwhile,
# each at no more than that rank (Unit.allowed: Chaser) - the HUD and the AI pick among them as any. `chain`
# (a Volley's), not empty: its uses join that use chain (Chaser: its chases count, friction carries on).
# `aim`: no one picks; it uses its first allowed skill on that unit at once (Opportunist), the interrupt over after.
# `close`: tiles it may step, free, toward the aim to bring it into reach first (close_in(); Pack Hunt's packmates).
func grant_interrupt(u: Unit, actions := 1, only: Dictionary = {}, chain: Dictionary = {}, aim: Unit = null, close := 0) -> void:
	_interrupts.append([u, actions, only, chain, aim, close, _cause])
	if _casting == 0 and _reacting == 0:
		_open_interrupt()


func _open_interrupt() -> void:
	while interrupter == null and not _interrupts.is_empty() and phase == Phase.TURNS:
		var next: Array = _interrupts.pop_front()
		var u: Unit = next[0]
		if not u.is_alive() or u.stopped():
			_settle(u)
			continue
		interrupter = u
		_interrupt_left = next[1]
		u.allowed = next[2]  # only these skills, each at no more than its rank (Chaser), while it lasts
		_interrupt_chain = next[3]
		_interrupt_ap = AP.new(INTERRUPT_AP, &"skill")
		u.ap.push_front(_interrupt_ap)  # drawn before any skill-only AP of its own
		Unit.altered()
		interrupt_cause = {by = next[6].get("by"), skill = next[6].get("skill"), aimed = next[4] != null} if not next[6].is_empty() else {}
		interrupt_began.emit(u)
		if next[4] != null:
			if next[4].is_alive() and next[5] > 0:
				close_in(u, _first_active(u), next[4], next[5])
			if not (next[4].is_alive() and u.is_alive() and cast(u, _first_active(u), next[4])) and interrupter == u:
				end_interrupt()  # it couldn't (out of reach, can't pay): the moment passes
		elif not (directed.is_valid() and directed.call(u)):
			AI.interrupt(self, u)  # no one to ask: the AI picks, as headless simulations and the real game alike


# The cause of the interrupt next in line ({} if none, or it has none): the HUD asks, as one ends, whether the next is part of the same beat.
func queued_cause() -> Dictionary:
	return _interrupts[0][6] if not _interrupts.is_empty() else {}


# Allies resolving their orders together (F269; Settings `allies_together`, off by default): the allies' turn-end batch (Command.idle()) is one
# window in which a fall changes nothing for the rest of it. Each fallen unit is out of the fight (is_alive() false: no one aims at it) but keeps its
# tile, so no ally's kill opens a path or a flank for the next one to walk, whichever order they go in; the fall itself (_on_died(): its tile freed,
# loot, XP, a side lost) comes as the window closes, at the turn's end or together_end().
var together := false
var _fallen_together: Array[Unit] = []
var plans: Dictionary[Unit, Unit] = {}  # each unit of the window's batch -> the foe it aimed at before any blow landed (AI.plan()); AI.act() takes its own as it resolves


static func allies_together() -> bool:
	return Prefs.get_pref("allies_together", false)


func together_begin(batch: Array[Unit] = []) -> void:  # an action: logged (journal), its body _act_together_begin()
	var e := journal.open(&"together_begin", [batch])
	_act_together_begin(batch)
	journal.close(e)


func _act_together_begin(batch: Array[Unit] = []) -> void:
	together = true
	plans = AI.plan(self, batch)  # they all aim from the board as it is now


# The window closes: each unit that fell in it falls now, in the order it did (one that was got back up meanwhile does not).
func together_end() -> void:  # an action: logged (journal), its body _act_together_end()
	var e := journal.open(&"together_end", [])
	_act_together_end()
	journal.close(e)


func _act_together_end() -> void:
	if not together:
		return
	together = false
	plans.clear()
	var fallen := _fallen_together.duplicate()
	_fallen_together.clear()
	for u: Unit in fallen:
		if is_instance_valid(u) and not u.is_alive():
			_on_died(u)


var _once := {}  # [unit, key] -> the turns_begun it last did that (once_a_turn())


# Whether u has yet to do `key` in this turn (turns_begun counts every side's turns): the rule for a follow-up that comes
# once a turn (Pack Hunt). `take`: and now it has done it.
func once_a_turn(u: Unit, key: StringName, take := false) -> bool:
	var at := [u, key]
	var free: bool = _once.get(at, -1) != turns_begun
	if take:
		_once[at] = turns_begun
	return free


# The skill u would strike foe with out of turn, as an interrupt aimed at it does (grant_interrupt()'s `aim`: Opportunist, Pack Hunt):
# its first active, if it is hostile, reaches foe (or would within `close` free steps, closing()) and u can pay for it. Else null.
func free_strike(u: Unit, foe: Unit, close := 0) -> Skill:
	if u.actives.is_empty() or not u.is_alive() or u.stopped():
		return null
	var s := u.actives[0]
	if not (s.hostile and can_afford(u, s, foe)):
		return null
	return s if in_reach(u, s, foe) or (close > 0 and not closing(u, s, foe, close).is_empty()) else null


const CLOSE_EDGE := {&"rear": 1.0, &"flank": 0.5}  # what closing() counts a tile's side of the foe for, x its pull


# The tiles u would step, one at a time, up to n of them, to bring foe into reach of s: the shortest such walk over free tiles beside
# one another (ties: the one that ends nearest foe, less `pull` x its edge: 1 behind the foe, half that on its flank, by the way the foe
# faces, Unit.side_of(): the packmate takes the backstab tile over the one in front), on ground it may stand on and that does it no
# harm (no void, trap or harmful ground). Empty: it reaches already, or cannot get there in n. Pure.
func closing(u: Unit, s: Skill, foe: Unit, n: int, pull := 0.0) -> Array[Vector2i]:
	var want := skill_range(u, s, foe) + 0.0001
	var goal := Vector2(foe.cell)
	if Vector2(u.cell).distance_to(goal) <= want:
		return []
	var came := {u.cell: u.cell}
	var edge: Array[Vector2i] = [u.cell]
	for _step in n:
		var next: Array[Vector2i] = []
		var best := Vector2i.ZERO
		var near := INF
		for at in edge:
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var c: Vector2i = at + Vector2i(dx, dy)
					if came.has(c) or not on_map(c) or unit_at(c) != null or not footing(u, c) or terrain(c).is_trap() or terrain(c).worth() < 0:
						continue
					came[c] = at
					next.append(c)
					var d := Vector2(c).distance_to(goal)
					if d <= want:
						var value: float = d - pull * CLOSE_EDGE.get(foe.side_of(c), 0.0) if pull > 0.0 else d
						if value < near:
							best = c
							near = value
		if near < INF:
			var path: Array[Vector2i] = []
			var c := best
			while c != u.cell:
				path.push_front(c)
				c = came[c]
			return path
		edge = next
	return []


# u steps up to n tiles toward foe, free (no movement or AP paid, as a pull or a push is), until s reaches it (closing()): the walk
# a follow-up cause gives its striker so it joins the blow instead of sitting it out (grant_interrupt()'s `close`). The tiles walked.
func close_in(u: Unit, s: Skill, foe: Unit, n: int) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if s == null or in_reach(u, s, foe):
		return path
	var from := u.cell
	for c in closing(u, s, foe, n, PackTuning.current().flank):
		if not move(u, c):
			break
		path.append(c)
	if not path.is_empty():
		u.turn(path[-1] - from)
		_arrive(u, path[-1])
		traveled.emit(u, from, path)
	return path


# The first of u's allowed actives (Unit.allowed), for an interrupt aimed at someone.
func _first_active(u: Unit) -> Skill:
	return u.actives[0] if not u.actives.is_empty() else null


# The interrupter is done, or passes (the HUD's End turn, the AI with nothing to do): its free AP goes,
# a unit held up at 0 HP falls (Final Act), and the next interrupt opens, or the turn resumes.
func end_interrupt() -> void:  # an action: logged (journal), its body _act_end_interrupt()
	var e := journal.open(&"end_interrupt", [])
	_act_end_interrupt()
	journal.close(e)


func _act_end_interrupt() -> void:
	var u := interrupter
	if not u:
		return
	interrupter = null
	u.allowed = {}
	_interrupt_chain = {}
	u.ap.erase(_interrupt_ap)
	Unit.altered()
	_interrupt_ap = null
	_interrupt_left = 0
	interrupt_ended.emit(u)
	interrupt_cause = {}
	_settle(u)
	_open_interrupt()


# A unit held up at 0 HP (Unit.staying) falls, as it would have, unless it got back above 0 meanwhile.
func _settle(u: Unit) -> void:
	if u.staying:
		u.staying = false
		if u.hp <= 0:
			_settling = u  # the same fall, resumed: not a moment to react to again
			u.fall()
			_settling = null


# u, at 0 HP, is about to fall (Unit.falling): its reactions (and others') have their say; one may hold
# it up until its interrupt is done (Final Act).
func _on_falling(u: Unit, hold: Dictionary) -> void:
	if phase != Phase.TURNS or u == _settling:
		return
	var r := react(&"fallen", u, u.last_hit_by, resolving())
	hold.stay = r.stay
	u.staying = r.stay  # (Unit sets it too, once this returns: set now, so its interrupt can open at once)
	if _casting == 0 and _reacting == 0:
		_open_interrupt()


# The free AP an interrupt lent u (none unless it's the interrupter): the HUD shows its own AP without it.
func free_ap(u: Unit) -> float:
	return _interrupt_ap.amount if u == interrupter and _interrupt_ap else 0.0


# One of the interrupter's skill uses is done: the last of them ends its interrupt.
func _spent_interrupt(u: Unit) -> void:
	if u == interrupter:
		_interrupt_left -= 1
		if _interrupt_left <= 0:
			end_interrupt()


# The tags a skill's damage carries for its caster: its own and its modifiers' (Unit.skill_tags(): a Fire
# Insignia's fire), plus its weapon's blows (Skill.weapon_tag:
# Strike - blunt bare-handed) and its behaviours' (Behaviour.blow_tags(): Smite - Eros's love, Urlo's energy). Given
# the foe it's used on and the battle: ambush, if it ambushes (ambushes()); and flank or rear, if it comes
# at the foe from the side or behind (Unit.side_of(): a rear attack also takes Unit.REAR_EDGE off Defense).
static func hit_tags(caster: Unit, skill: Skill, foe: Unit = null, b: Battle = null) -> Array[StringName]:
	var out: Array[StringName] = caster.skill_tags(skill).duplicate()
	if foe and b and b.ambushes(caster, foe) and &"ambush" not in out:
		out.append(&"ambush")
	if foe and foe != caster:
		var side := foe.side_of(caster.cell)  # the cone test: from its flank or rear (Unit.side_of())
		if side != &"front":
			out.append(side)
	if skill.weapon_tag:
		var blow: StringName = (caster.wielding().damage_tag if caster.wielding() else &"blunt")
		if blow and blow not in out:
			out.append(blow)
	for bh in skill.behaviours:
		for t in (bh.blow_tags(caster) if bh else []):
			if t not in out:
				out.append(t)
	return out


# Takes up to n enchantments off t's items, weapon first, then armor and trinket: each becomes its plain
# self (Item.enchant 0). How many came off.
func disenchant(t: Unit, n: int) -> int:
	var done := 0
	for slot in [&"weapon", &"armor", &"trinket"]:
		var it: Item = t.get(slot)
		if done < n and it and it.enchant > 0:
			it = it.duplicate()
			it.enchant = 0
			t.set(slot, it)
			done += 1
	t.refit()
	return done


# Whom an automatic skill (Sing) lands on: the nearest units in range the caster can place, allies
# and foes alike, no more than its rank.
func auto_targets(caster: Unit, skill: Skill) -> Array[Unit]:
	var out: Array[Unit] = []
	for o: Unit in units.values():
		if o != caster and o.is_alive() and read(caster, o).located() and in_reach(caster, skill, o):
			out.append(o)
	out.sort_custom(func(x: Unit, y: Unit): return Vector2(x.cell).distance_to(Vector2(caster.cell)) < Vector2(y.cell).distance_to(Vector2(caster.cell)))
	return out.slice(0, caster.mods(skill).irank(caster.rank(skill), &"rank_range"))  # how many it reaches: rank range


# A leader: the player's unit, or one whose party others are in (Unit.follows). What a Disturbance
# has an easy time of (Behaviours/disturb.gd).
func leads(u: Unit) -> bool:
	return u == player or units.values().any(func(o: Unit): return o.follows == u and o.is_alive())


# A traitor in the party of a leader on another side (Unit.follows): it acts on that leader's turn
# too, on whatever AP its own turn left it, pretending (Command).
func posing(u: Unit) -> bool:
	return u.follows != null and u.follows.faction != u.faction


# A traitor won't do as it's told, or acted on its own side's turn when it should have rested: its
# leader looks harder at it, at advantage.
func _refuse(u: Unit) -> void:
	refused.emit(u, u.follows)
	doubt(u.follows, u, 1)


# Whether foe t walks toward caster's skill (Sing): only enraptured - convinced the caster is its ally,
# with no suspicion of it - taking it for support. A suspicious one won't, but the song works on its
# suspicion: the skill's check (Skill.check, with suspicion: Sing's wis; skill_check()) takes a stack off.
# One that isn't convinced, with none to
# take, the song does nothing to (it may well walk up to hit the caster all the same). Planned (Unit.planning():
# a foresee, the AI weighing), it only predicts: a suspicious one isn't drawn whatever the roll, so none is rolled.
func lured(caster: Unit, skill: Skill, t: Unit) -> bool:
	if t.suspects(caster) == 0:
		return read(t, caster).attitude(t) == &"ally"
	if Unit.planning():
		return false
	var vs := skill_check(caster, skill, t)
	contested.emit(caster, t, vs.mine.total, vs.theirs.total)
	if vs.won:
		suspect(t, caster, -1)
	return false


# o grows n stacks more suspicious of t, a unit or a tile (fewer, for a negative n; none left, it
# trusts it again). Of an enemy unit or a tile, it passes the word on (spread()) - unless it was told.
# Found out for itself (not told), its detective stat is recon it keeps on t (note()).
func suspect(o: Unit, t: Variant, n := 1, told_of := false) -> void:
	var who: Unit = t if t is Unit else unit_at(t)  # suspicion of a tile works on whoever hides there
	var pleased := n > 0 and who != null and who.faction != o.faction and (o.stat(&"unmask_gain") > 0 or o.stat(&"uncover_gain") > 0)
	var was: Read = read(o, who) if pleased else null
	var before: Read = (read(o, t) if not pleased or t is Vector2i else was) if n > 0 else null
	var hid := _hidden_from(o, who) if pleased else 0
	var first := o.suspects(t) == 0
	var k := o.suspects(t) + n
	if k > 0:
		o.suspicion[t] = k
	else:
		o.suspicion.erase(t)
	_doubt_changed(o, who)  # (a read reads it: a turn's stretch finds afresh what it reaches)
	if pleased:
		_dialysis(o, who, was, hid)
	var sleuth := roundi(o.stat(&"detective")) if n > 0 and not told_of else 0
	if sleuth > 0:
		note(o, t, sleuth)  # Detective: what it found out for itself, it reads better from now on
	if n > 0:
		if first:
			discovered.emit(o, t)
		if _sees_through(before, read(o, t)):
			unmasked.emit(o, t, before)
	if n > 0 and not told_of and o.faction and not (t is Unit and Faction.friends(o.faction, t.faction)):
		spread(o, t)


# o's suspicion of `who` (or of its tile) moved: in a stretch a change ends (Unit.changed()), what was found of the two goes (their held
# values: Perception.trick_rank() is held on who per viewer) and the planners' located/tile reads (_located(), _tile_read()) go; the rest
# stands, so the word spreading through a side (spread(): a read before and after each ally told) is found in one stretch, not one an ally.
func _doubt_changed(o: Unit, who: Unit) -> void:
	if Unit.reading <= 0 or Unit.reading > Unit._turn_level:
		return
	o.forget()
	if who:
		who.forget()
	_seen_epoch = -1
	_tiles_epoch = -1


# o has grown suspicious of t, an enemy or a tile: it tells each ally within WORD + its cha mod tiles (at least 1)
# that's awake and doesn't suspect t yet, which grows a stack suspicious of it in turn - and doesn't
# pass it on. The passives of t, or of whoever stands on that tile, can stop the word (Behaviour.lets_word(): Bandwagon).
# Walks the units itself (not units_in()): each suspect() changes who is left to ask (a stack's riders grow suspicious together, a told ally no longer
# suspects nothing), so the filter must run as it goes, on a copy of the list (units.values() is one: nothing it does can reshuffle the walk).
func spread(o: Unit, t: Variant) -> void:
	var who: Unit = t if t is Unit else unit_at(t)
	var reach := maxi(WORD + o.mod(&"charisma"), 1)
	for a: Unit in units.values():
		if a == o or not a.is_alive() or a.asleep() or not Faction.friends(a.faction, o.faction) or a.suspects(t) > 0 \
				or Command.tiles(a.cell, o.cell) > reach:
			continue
		var heard := who == null or who.hooks().all(func(h: Array): return h[0].lets_word(self, who, h[1], o, a))
		if heard:
			suspect(a, t, 1, true)
		told.emit(o, a, t, heard)


# Analysis Dialysis: o satisfies its patron, Sweet Nothings back for it, unmasking an enemy t it took
# for friendly or neutral (unmask_gain), or taking levels of concealment off one hiding (uncover_gain
# a level). was: o's read of t before; hid: the levels t hid from o by.
func _dialysis(o: Unit, t: Unit, was: Read, hid: int) -> void:
	var now := read(o, t)
	if was.attitude(o) in [&"ally", &"ignore"] and now.attitude(o) not in [&"ally", &"ignore"] and now.faction != null:
		o.gain(&"patron", roundi(o.stat(&"unmask_gain")))
	var off := hid - _hidden_from(o, t)
	if off > 0:
		o.gain(&"patron", roundi(o.stat(&"uncover_gain")) * off)


# Whether a read `now` sees through what `was` couldn't: a lie it took (deceived) that no longer
# fools it, or something it couldn't make out (net below 0) now plain.
static func _sees_through(was: Read, now: Read) -> bool:
	return (was.deceived and not now.deceived) or (was.net < 0 and now.net >= 0)


# Whether u, walking `path`, could end it hiding (Perception.cover(), travel()): hiding now, or by what lies at the end
# of the walk (a zone, the ground's effects) or on it (what it puts on whoever steps there, fire, marks). Not so, and
# nobody can see it vanish: _sightings() isn't worth its reads.
func _may_hide(u: Unit, path: Array[Vector2i]) -> bool:
	Unit.begin_read()
	var may := Perception.cover(self, u) > 0 or Perception._levels(self, path[-1], u).values().any(func(x): return x > 0)
	Unit.end_read()
	if may:
		return true
	var ground := terrain(path[-1])
	if not ground.effects.is_empty() or not ground.at_end.is_empty():
		return true
	for c in path:
		if not terrain(c).afflicts.is_empty() or c in flames or c in marks:
			return true
	return false


# Who makes out t's side and place right now (awake, it in their sight): unit -> its read, for
# _vanish() to compare after something that may hide it.
func _sightings(t: Unit) -> Dictionary:
	var out := {}
	Unit.begin_read()
	for o: Unit in units.values():
		if o != t and o.is_alive() and not o.asleep():
			var r := read(o, t)
			if r.located() and r.faction != null:
				out[o] = r
	Unit.end_read()
	return out


# Those of `before` (_sightings()) that no longer make out t's side or place though it's still well
# within their sight: it vanished before their very eyes. Each takes it to be of the side it seemed
# to be until it sees otherwise (Unit.assumed: Perception), and its trickery still fools them as it
# would (Perception._lie()).
func _vanish(t: Unit, before: Dictionary) -> void:
	if not t.is_alive():
		return
	for o: Unit in before:
		if not o.is_alive() or o.asleep() or in_range(o, t) < 2:
			continue
		var r := read(o, t)
		if not r.located() or r.faction == null:
			o.assumed[t] = before[o].faction
			vanished.emit(o, t, before[o])


# The concealment levels t hides from o by, before o's senses.
func _hidden_from(o: Unit, t: Unit) -> int:
	return Perception._levels(self, t.cell, t, true, o).values().reduce(func(sum, x): return sum + x, 0)


# o looks harder at t, which fools it: d20 + its Recon rank (wis mod + recon; the better of two within rank - lie tiles,
# or with edge 1; the worse of two with edge -1) against t's own check, d20 + its lie, its Trickery rank toward o (Perception.trick_rank():
# cha mod, trickery, clout with o's side, Conspire) - its dissonance penalty (a less believable lie, the more it lies). Meeting it,
# o grows a stack more suspicious of t.
# o's side of the check carries `inquire` (what adds to checks overcoming trickery: Inquisitor), t's does not. A Defiant t rolls at advantage (Bio.edge()).
func doubt(o: Unit, t: Unit, edge := 0) -> bool:
	if o.has_tag(&"undead") and &"undead" in t.shows_tags and Faction.friends(o.faction, t.faction):
		return false  # the dead take their own at their word: no check against its persona (Grave Aura)
	var lie := roundi(Perception.trick_rank(t, o, self, null, false))
	var inquiry := Perception.inquiry(t)
	var close := Command.tiles(o.cell, t.cell) <= Perception.recon_rank(o, inquiry) - lie
	if edge >= 0 and ProjectionSpell.of(self, t) != null:
		edge = maxi(edge, IllusionTuning.current().vibe_edge)  # a projection and its caster give it away to a keen eye: a vibe
	var rank_bonus := roundi(Perception.recon_rank(o, inquiry) - o.mod(&"wisdom"))  # its recon, the rest of its Recon rank
	var vs := check(o, &"wisdom", t, &"", {bonus = rank_bonus, edge = -1 if edge < 0 else (1 if edge > 0 or close else 0), their_bonus = lie - t.dissonance_penalty() - Memories.ease(o, t, lie), their_edge = Bio.edge(t, &"trickery"), tags = inquiry, their_tags = []})
	if vs.won:
		if lie > 0 and o.faction != t.faction:
			Memories.learn(o, t)  # a trick seen through: a lesson, kept once it rests
		suspect(o, t)
	doubted.emit(o, t, vs.mine.total, vs.theirs.total)
	return vs.won


# One opening look still owed (lazy_looks): the next unit takes it. False once none are left.
func look_ahead() -> bool:  # an action: logged (journal), its body _act_look_ahead()
	var e := journal.open(&"look_ahead", [])
	var r := _act_look_ahead()
	journal.close(e, r)
	return r


func _act_look_ahead() -> bool:
	while not _to_look.is_empty():
		var u: Unit = _to_look.pop_front()
		if is_instance_valid(u) and u.is_alive() and u.faction == turn:
			_look_harder(u)
			break
	return not _to_look.is_empty()


# Every opening look still owed, now: as the turn ends. u: only u's, as it acts (AI.act()): its look comes
# as its own turn does, after those who acted before it.
func looks_done(u: Unit = null) -> void:  # an action: logged (journal), its body _act_looks_done()
	var e := journal.open(&"looks_done", [u])
	_act_looks_done(u)
	journal.close(e)


func _act_looks_done(u: Unit = null) -> void:
	if u:
		if u in _to_look:
			_to_look.erase(u)
			_look_harder(u)
		return
	while look_ahead():
		pass


# t was hurt by `by`, free of any action: what fools it, it looks harder at (doubt()); what it can't
# make out - hidden, or not placed at all - it inspects where the blow came from (inspect(): on a pass, a
# stack of suspicion of that tile and of `by`).
# A hostile blow of caster's has hurt target: a moment its holders' reactions answer (&"struck", once the blow is done:
# Pack Hunt calls its packmates in after it). Not for a target already down.
func _struck(caster: Unit, skill: Skill, target: Unit) -> void:
	if skill.hostile and target.is_alive() and caster.is_alive():
		react(&"struck", target, caster)


func _hurt_by(t: Unit, by: Unit) -> void:
	if not t.is_alive() or by == null or by == t:
		return
	var r := read(t, by)
	if r.deceived:
		doubt(t, by)
	elif r.net < 0 and by.is_alive():
		inspect(t, by.cell)


# As its side's turn starts, u looks harder (doubt()) at each enemy it can place that fools it: the
# enraptured come round on their own, given time. And it inspects the nearest suspicious thing it
# hasn't before (_first_look()).
func _look_harder(u: Unit) -> void:
	if u.asleep():
		return
	var seen: Dictionary[Unit, Read] = {}  # what it made out of each foe, for _first_look() to reuse until a doubt changes anything
	Unit.begin_read()  # reads only: each unit's effects are found once, until a doubt (it suspects, and may learn)
	for t: Unit in units.values():
		if t.faction != u.faction and t.is_alive():
			var r := read(u, t)
			seen[t] = r
			if r.deceived and r.located():
				Unit.end_read()
				doubt(u, t)
				seen.clear()
				Unit.begin_read()
	var near := suspicious(u, seen)  # in the same stretch: nothing has changed since the last read
	Unit.end_read()
	Mirage.glance(self, u)
	_inspect_first(u, near)
	_wary_check(u)


# The Wary check (Glossary: wary), as u's side's turn starts (_look_harder()). Who makes it: a unit of high wisdom
# (Difficulty.stat_at(WARY_WIS): 14), or any with something adding to Wary checks (a check effect tagged wary: the
# Wary passive, Hypervigilance) or with hypervigilance. Against what: the least concealment (_hidden_from()) among
# the units hidden from it within its perception range - foes only (not friends, not a neutral side); with
# hypervigilance any unit at all, neutrals and allies too (false positives). None hidden: no check, nothing rolled.
# It rolls d20 + wis mod, at advantage, against d20 + that concealment, as inspect() does. Passing, it and its
# friends within its cha mod in tiles (at least 1) become Wary (WARY) until its next turn ends - never cutting a
# longer Wary short (Paranoia's) - and wary_passed tells the HUD.
static var WARY: Effect:
	get: return load("res://Effects/wary.tres")
const WARY_WIS := &"high"
const WARY_TAGS: Array[StringName] = [&"wary"]


func _wary_check(u: Unit) -> void:
	if not u.is_alive() or u.asleep():
		return
	Unit.begin_read()
	var hyper := u.stat(&"hypervigilance") > 0.0
	var keen := hyper or Perception.recon_rank(u, WARY_TAGS) >= floori((Difficulty.stat_at(WARY_WIS) - 10) / 2.0) or u.check_bonus(&"wisdom", &"offensive", WARY_TAGS) > 0
	var low := -1
	var reach := perception_range(u)
	if keen:
		for t: Unit in units.values():
			if t == u or not t.is_alive() or (reach >= 0.0 and Command.tiles(u.cell, t.cell) > reach):
				continue
			if not hyper and (Faction.friends(t.faction, u.faction) or (t.faction and t.faction.neutral)):
				continue
			var hid := _hidden_from(u, t)
			if hid > 0 and (low < 0 or hid < low):
				low = hid
	Unit.end_read()
	if low < 0 or not check(u, &"wisdom", null, &"", {edge = 1, their_bonus = low, tags = WARY_TAGS}).won:
		return
	var alerted: Array[Unit] = [u]
	var near := maxi(u.mod(&"charisma"), 1)
	alerted.append_array(units_in(u.cell, near, func(o: Unit): return o != u and o.is_alive() and Faction.friends(o.faction, u.faction)))
	for o in alerted:
		var n := 1 + (1 if o.faction == turn else 0)  # through the turns to come, until its next one ends (tick(): its side's turn doesn't count)
		if not (WARY in o.timed and o.timed[WARY].turns >= n):
			o.afflict(WARY, n)
	wary_passed.emit(u, alerted)


# Tiles where o makes out something suspicious but not what: a hint (a vague shape, a vibe) of a
# hidden trap or a hidden unit there, or one it already suspects and still can't make out; or an ally
# whose tags it sees scrambled (Haluca). Nearest first.
func suspicious(o: Unit, known: Dictionary[Unit, Read] = {}, centre: Variant = null, reach := 0) -> Array[Vector2i]:
	Unit.begin_read()  # all reads, nothing changed: each unit's effects are found once (Unit._effects())
	var out: Array[Vector2i] = []
	for c in maybe_suspicious(o):
		if centre != null and Command.tiles(centre, c) > reach:
			continue  # not asked about (survey())
		var r := read(o, c)
		if c != o.cell and (r.hint != "" or (o.suspects(c) > 0 and r.net < 0)):
			out.append(c)
	var plain := o.faction != null and o.scrambled() == null  # else every unit is read: an ally's tags may be scrambled (Haluca)
	for t: Unit in units.values():
		if t != o and t.is_alive() and t.cell not in out:
			if centre != null and Command.tiles(centre, t.cell) > reach:
				continue
			if plain and t not in known:
				match _plain(o, t):
					0, 2:
						continue  # beyond its sight, or in plain view: nothing odd about it
					1:
						out.append(t.cell)  # too far to tell what it is: a vague shape
						continue
			var r: Read = known[t] if t in known else read(o, t)
			if r.located() and (r.hint != "" or (o.suspects(t) + o.suspects(t.cell) > 0 and r.net < 0) or (t.faction == o.faction and o.scrambles(t))):
				out.append(t.cell)
	Unit.end_read()
	out.sort_custom(func(x: Vector2i, y: Vector2i): return Vector2(x).distance_to(Vector2(o.cell)) < Vector2(y).distance_to(Vector2(o.cell)))
	return out


# What o makes of t without reading it, where nothing hides t from it (no zone over its tile, no concealment effect
# on it) and o's recon is enough to make it out where it can: in_range() 0 nothing at all, 1 a vague shape (a hint,
# Perception._range()), 2 plain sight; -1 where it can't tell without a read. A walk's end asks for a read of every
# unit (suspicious(), _sightings()), the AI for one of everyone: those far off and plain cost a fraction of the work.
const _KINDS: Array[StringName] = [&"", &"dark", &"light", &"sound", &"fog"]  # Perception.KINDS' keys
const _SHADE: Array[StringName] = [&"sound", &"sight"]  # what Perception.trickery() adds to its plain one


func _plain(o: Unit, t: Unit) -> int:
	if zones.any(func(z: Zone): return t.cell in z.levels) or t.stat(&"concealment", _KINDS, o) > 0:
		return -1
	var friends := Faction.friends(o.faction, t.faction)
	if friends:
		return 2
	var seen := in_range(o, t)
	if seen == 0:
		return -1 if not _seers.is_empty() and pinged(o.faction).get(t) == t.cell else 0
	var recon: float = Perception.net_recon(o, Perception.sizing(t)) + (studied[o.faction].get(t, 0) if o.faction in studied else 0) + (noticed[o].get(t, 0) if o in noticed else 0)  # as _read() takes it
	if recon < (0.0 if seen == 2 else -2.0):
		return -1
	if seen == 1 and (o.assumed.has(t) or (Perception.recon_rank(o) <= -3 and Perception.fronts(t)) or t.stat(&"trickery", _SHADE, o) > 0 or t.stat(&"trickery", [] as Array[StringName], o) > 0 or t.clout(o.faction) > 0):
		return -1  # a lie or a guess the real read would take into account (Perception.unit())
	return seen


# o's read of t where _plain() says it is far off (0 or 1), else null.
func _afar(o: Unit, t: Unit) -> Read:
	match _plain(o, t):
		0:
			return Perception.nothing()
		1:
			return Perception.vague(o, t)
	return null


# The tiles that could look suspicious to o, for suspicious() to read: only concealment levels give a
# tile a hint (Perception.tile(); recon only adds), and those come from darkness over it, hidden ground
# (a trap), marks laid hidden from it, or o's own suspicion of it. Reading every tile of a plane as big as the Meadows' grows,
# for every unit, every turn, was what slowed it.
func maybe_suspicious(o: Unit) -> Array[Vector2i]:
	var out: Dictionary[Vector2i, bool] = {}
	for z in zones:
		if not z.allied:
			for c in z.levels:
				out[c] = true
	var sees := perception_range(o)  # where sight is limited, what o can't perceive can't look odd to it
	for c in _maybe_hidden(o.cell if sees >= 0.0 else null, sees):
		if hidden(c):
			out[c] = true
	for c in marks:  # a mark hidden from o (Mark.told()): its tile may look odd (Perception.tile())
		if marks[c].any(func(m: Mark): return not m.told(o)):
			out[c] = true
	for k in o.suspicion:
		if k is Vector2i:
			out[k] = true
	var kept: Array[Vector2i] = []
	for c: Vector2i in out:
		if map.get_cell_source_id(c) != -1 and (sees < 0.0 or Vector2(c).distance_to(Vector2(o.cell)) <= sees + 0.0001):
			kept.append(c)
	return kept


# Every cell that could be hidden (hidden()): those layered over or trapped (their terrain isn't the
# map's), and those painted with a tile whose terrain is concealed - found by tile, not cell by cell;
# or, given a centre `around`, among the tiles within `r` of it only (cells_near()).
func _maybe_hidden(around: Variant = null, r := -1.0) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	out.assign(layers.keys() + snares.keys())
	if _concealed_tiles.is_empty() and map.tile_set:
		_concealed_tiles.append([])  # looked: the first entry marks it, whatever's found
		var ts := map.tile_set
		for i in ts.get_source_count():
			var src := ts.get_source(ts.get_source_id(i)) as TileSetAtlasSource
			if not src:
				continue
			for t in src.get_tiles_count():
				var at := src.get_tile_id(t)
				for a in src.get_alternative_tiles_count(at):
					var alt := src.get_alternative_tile_id(at, a)
					var d := src.get_tile_data(at, alt)
					var ter: Terrain = d.get_custom_data("terrain") if d and ts.get_custom_data_layer_by_name("terrain") >= 0 else null
					if ter and ter.concealment > 0:
						_concealed_tiles.append([ts.get_source_id(i), at, alt])
	if around != null:
		var kinds := {}
		for k in _concealed_tiles.slice(1):
			kinds[k] = true
		for c in cells_near(around, r) if not kinds.is_empty() else []:
			if [map.get_cell_source_id(c), map.get_cell_atlas_coords(c), map.get_cell_alternative_tile(c)] in kinds:
				out.append(c)
		return out
	for k in _concealed_tiles.slice(1):
		out.append_array(map.get_used_cells_by_id(k[0], k[1], k[2]))
	return out


# The first time o sees something suspicious, it inspects the nearest such thing it hasn't yet.
func _first_look(o: Unit, known: Dictionary[Unit, Read] = {}) -> void:
	_inspect_first(o, suspicious(o, known))


# o inspects the first of these suspicious tiles (suspicious()) it hasn't noticed.
func _inspect_first(o: Unit, near: Array[Vector2i]) -> void:
	for c in near:
		if c not in o.noticed:
			o.noticed[c] = true
			inspect(o, c)
			return


const SURVEY_TAGS: Array[StringName] = [&"survey"]  # what its looking around asks its recon rank with


# As its side's turn ends, o looks around (asleep, it doesn't): the nearest suspicious things within its
# recon rank (wis mod + recon + insight) in tiles, one of them - more often than not. With wis mod 0 or less it looks only at what's
# beside it, once every (1 - wis mod) turns: at 0, every turn; at -1, every other. Each turn in a row
# it has rested widens its look by a tile, takes in one thing more and adds +1 to its checks, up to
# its wis. Moving last with Eyes Forward, it looks ahead instead (_look_ahead()).
func _watch(o: Unit) -> void:
	if _look_ahead(o):
		return
	var m := roundi(Perception.recon_rank(o, SURVEY_TAGS))
	if m <= 0:
		o.unwatched += 1
		if o.unwatched < 1 - m:
			return
	o.unwatched = 0
	survey(o, o.cell, o.rested_turns)


# o inspects around `center` as if it had rested `rested` turns in a row (capped at its wis): the
# suspicious things within max(wis mod, 1) + rested tiles of it, nearest the centre first, 1 + rested
# of them, at +rested. Its turn's end (_watch()).
func survey(o: Unit, center: Vector2i, rested: int) -> int:
	var r := mini(rested, roundi(o.stat(&"wisdom")))
	var reach := maxi(roundi(Perception.recon_rank(o, SURVEY_TAGS)), 1) + r
	var near := suspicious(o, {}, center, reach)
	near.sort_custom(func(x: Vector2i, y: Vector2i): return Command.tiles(center, x) < Command.tiles(center, y))
	var n := 0
	for c in near.slice(0, 1 + r):
		o.noticed[c] = true
		inspect(o, c, center, r)
		n += 1
	_observe(o, center, reach)
	return n


# A Detective (stat detective) also observes the unconcealed within `reach` of `center`: what it makes
# out but not fully (a foe short of its skills and effects, net 0..2; a tile short of its worth, net 0) it gains
# its rank in recon on (note()), until it reads it fully. Everything it reads, concealed or not, goes by
# its own read(), so what others lend it (Coordinate, Study) counts.
func _observe(o: Unit, center: Vector2i, reach: int) -> void:
	var rank := roundi(o.stat(&"detective"))
	if rank <= 0:
		return
	Unit.begin_read()
	var seen: Array = []
	for t: Unit in units_in(center, reach, func(t: Unit): return t.is_alive() and not Faction.friends(o.faction, t.faction)):
		var r := read(o, t)
		if r.located() and r.net >= 0 and r.net < 3:
			seen.append(t)
	for c in _box(center, reach):
		if c != o.cell and Command.tiles(center, c) <= reach and unit_at(c) == null and read(o, c).net == 0:
			seen.append(c)
	Unit.end_read()
	for k in seen:
		note(o, k, rank)



# An investigation skill's look (Observe, Eyes Forward): o inspects every one of `cells` but its own,
# at +bonus, from `center`. How many it grew suspicious of.
func search(o: Unit, cells: Array, center: Variant = null, bonus := 0) -> int:
	var found := 0
	if o.faction and o.faction not in swept:
		swept[o.faction] = {}
	for c: Vector2i in cells:
		if o.faction and c != o.cell:
			swept[o.faction][c] = turns_begun
		if c != o.cell and inspect(o, c, center, bonus):
			o.noticed[c] = true
			found += 1
	return found


# Eyes Forward: a unit ending its turn on a move looks ahead the way it went - rank + recon rank tiles on,
# rank to either side - inspecting every tile there, in place of looking around. False if it didn't.
func _look_ahead(o: Unit) -> bool:
	var rank := roundi(o.stat(&"eyes_forward"))
	var dir := o.facing
	var strode := o.striding
	o.striding = false
	if rank <= 0 or not strode or dir == Vector2.ZERO:
		return false
	var ahead := rank + Perception.recon_rank(o, SURVEY_TAGS)
	var strip: Array[Vector2i] = []
	var r := ceili(ahead + rank + 1.0)
	for c in _box(o.cell, r):
		var rel := Vector2(c - o.cell)
		var along := rel.dot(dir)
		if along > 0.0 and along <= ahead + 0.5 and absf(rel.cross(dir)) <= rank + 0.5:
			strip.append(c)
	search(o, strip)
	return true


# The cells of the map within r tiles of c, either way: a square to look over, rather than every cell.
func _box(c: Vector2i, r: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			var x := c + Vector2i(dx, dy)
			if map.get_cell_source_id(x) != -1:
				out.append(x)
	return out


# What looking at c from a distance costs o's check: nothing beside it; further off, a point a tile
# from `center` (where it's looking from, or around: Observe), cut to tiles / (rank + 1) by Special
# Eyes.
func distance_penalty(o: Unit, center: Vector2i, c: Vector2i) -> int:
	if Command.tiles(o.cell, c) <= 1:
		return 0
	return Command.tiles(center, c) / (roundi(o.stat(&"keen_eyes")) + 1)


# o investigates a tile: d20 + its wis mod + bonus - the distance penalty, against d20 + the
# concealment there - a hidden enemy's, or a trap's it wasn't told of. Meeting it, it grows a stack
# more suspicious of the tile (of what hides there), and of the enemy hiding on it. With nothing
# hidden there, there's nothing to find: no roll. An ally there whose tags o sees scrambled (Haluca):
# the same check against the spell's roll sets them straight (untangled). edge: at advantage (a Survey's).
# The check carries `survey`: what adds to checks learning of tiles adds to this (Surveyor).
func inspect(o: Unit, c: Vector2i, center: Variant = null, bonus := 0, edge := 0) -> bool:
	var t := unit_at(c)
	var hiding := Perception.cover(self, t) if t and t.faction != o.faction else 0
	var snare: Snare = snares.get(c)
	var trap := terrain(c).concealment if hidden(c) and not (snare and o in snare.known) else 0
	for m in marks_at(c):  # what's laid on it that o wasn't told of
		if not m.told(o):
			trap = maxi(trap, m.concealment)
	var mixed := t != null and t.faction == o.faction and o.scrambles(t)
	if hiding <= 0 and trap <= 0 and not mixed:
		return false
	o.animate(&"investigating")  # a check to make: it takes a better look
	var look := {bonus = bonus - distance_penalty(o, center if center != null else o.cell, c), edge = edge, tags = [&"survey"]}
	if mixed and hiding <= 0 and trap <= 0:
		var a := o.scrambled()
		var seen := check(o, &"wisdom", null, a.roll, look)  # against the roll it scrambled with, spent
		if seen.won:
			a.through.append(t)
		untangled.emit(o, t, seen.mine.total, a.roll)
		return seen.won
	look.their_bonus = maxi(hiding, trap)  # what hides it rolls too: a d20 + that
	var seen := check(o, &"wisdom", null, &"", look)
	if seen.won:
		suspect(o, c)
		if hiding > 0:
			suspect(o, t)
	inspected.emit(o, c, seen.mine.total, seen.theirs.total)
	return seen.won


# u prays to its god (Unit.deity(); Pray), at rank r, on `target` (Drael's alone isn't on itself).
# Ramut: its side waits r turns less for the Ire. Eros: up to r units within r tiles that can see u -
# the nearest first - lose a stack of suspicion of it (only those that see it: it's no help in
# hiding). Sol: darkness within r tiles is gone. Urlo: enchants r unenchanted items of its allies
# within r tiles (Unit.enchant()). Luun: the ground within r tiles under darkness for r turns that
# conceals only its side, a level. Drael: r ranks of debuffs off the target, highest rank first
# (cleanse()). Vetruvis: the ground within r tiles is disturbed earth its enemies wade through, for r
# turns.
func pray(u: Unit, r: int, target: Unit = null) -> void:
	match u.deity():
		&"ramut":
			hastened[u.faction] = hastened.get(u.faction, 0) + r
		&"eros":
			var near := Command.nearest_first(units_in(u.cell, r, func(o: Unit): return o != u and o.is_alive() and o.suspects(u) > 0 and not o.asleep() and read(o, u).located()), u.cell)
			for o: Unit in near.slice(0, r):
				suspect(o, u, -1)
		&"sol":
			for z in zones.filter(func(x: Zone): return x.kind == &"dark"):
				for c in z.levels.keys():
					if Command.tiles(u.cell, c) <= r:
						z.levels.erase(c)
			zones.assign(zones.filter(func(x: Zone): return not x.levels.is_empty()))
		&"urlo":
			var left := r
			var near := Command.nearest_first(members(u.faction).filter(func(o: Unit): return Command.tiles(o.cell, u.cell) <= r), u.cell)
			for o: Unit in near:
				left -= o.enchant(left)
		&"luun":
			var levels: Dictionary[Vector2i, int] = {}
			for c in cells_near(u.cell, r):
				if Command.tiles(u.cell, c) <= r:
					levels[c] = 1
			zones.append(Zone.new(&"dark", levels, r, u.faction, true))
		&"drael":
			cleanse(target if target else u, r)
		&"vetruvis":
			for c in cells_near(u.cell, r):
				if Command.tiles(u.cell, c) <= r:
					lay_mark(c, earthwork(u, r))
	prayed.emit(u, u.deity(), r)


# What pray() at rank r would act on now, by u's god, for the AI (AI._radiate(): AiTuning.pray_worth each): Ramut the r turns its
# side's Ire comes sooner; Eros the units it would calm (suspicious, seeing it); Sol the dark tiles it would clear; Urlo the items it
# would enchant; Luun its allies the darkness would cover, with a foe in sight of it; Drael the debuff ranks it would lift off target;
# Vetruvis the foes within r tiles. 0 with no god, or nothing to act on. Pure: one match beside pray()'s, so a new god's prayer brings its worth.
func pray_worth(u: Unit, r: int, target: Unit = null) -> float:
	var near := func(c: Vector2i) -> bool: return Command.tiles(u.cell, c) <= r
	match u.deity():
		&"ramut":
			return float(r)
		&"eros":
			return float(mini(units_in(u.cell, r, func(o: Unit): return o != u and o.is_alive() and o.suspects(u) > 0 and not o.asleep() and read(o, u).located()).size(), r))
		&"sol":
			var n := 0
			for z in zones:
				if z.kind == &"dark":
					n += z.levels.keys().filter(near).size()
			return float(n)
		&"urlo":
			var n := 0
			for o: Unit in members(u.faction):
				if near.call(o.cell):
					for slot in [&"weapon", &"armor", &"trinket"]:
						var item: Item = o.get(slot)
						n += 1 if item and not item.enchanted() and not item.honed() and item.scales() else 0  # (as Unit.enchant() picks them)
			return float(mini(n, r))
		&"luun":
			var foes := units_in(u.cell, r + 6, func(o: Unit): return o.is_alive() and not Faction.friends(o.faction, u.faction))
			return 0.0 if foes.is_empty() else float(members(u.faction).filter(func(o: Unit): return o.is_alive() and near.call(o.cell)).size())
		&"drael":
			var t := target if target else u
			var n := 0
			for e: Effect in t.timed:
				if e.helps() < 0 and e.stat != "ire":
					n += t.timed[e].rank
			return float(mini(n, r))
		&"vetruvis":
			return float(units_in(u.cell, r, func(o: Unit): return o.is_alive() and not Faction.friends(o.faction, u.faction)).size())
	return 0.0


# Takes r ranks of debuffs (effects that hurt it) off t, the highest-ranked first: each loses ranks
# until it has none left, or r runs out. Ramut's Ire isn't Drael's to lift. How many ranks came off.
func cleanse(t: Unit, r: int) -> int:
	var n := _strip(t, r, -1)
	t.cleansed.emit(t, n)  # its figure sighs with relief (Unit._felt_relief: looks only)
	return n


# The same for buffs (effects that help it): Drael's Smite.
func dispel(t: Unit, r: int) -> int:
	return _strip(t, r, 1)


# Takes r ranks of t's effects that help it (way 1) or hurt it (-1), the highest-ranked first - but a
# debuff to be overcome (the overcome stat: Curse of the Coyote) before any. An effect easy to remove
# (Effect.ease: Level Down 2, Level Up 4) loses that many ranks for each spent. A postponing buff gone,
# what it held lands (Unit.release()).
func _strip(t: Unit, r: int, way: int) -> int:
	var those := t.timed.keys().filter(func(e: Effect): return e.helps() == way and e.stat != "ire")
	those.sort_custom(func(x: Effect, y: Effect): return x.stat == "overcome" if (x.stat == "overcome") != (y.stat == "overcome") else t.timed[x].rank > t.timed[y].rank)
	var left := r
	for e: Effect in those:
		if left <= 0:
			break
		var a: Unit.Applied = t.timed[e]
		var off := mini(left * e.ease, a.rank)
		a.rank -= off
		left -= ceili(off / float(e.ease))
		if a.rank <= 0:
			t.timed.erase(e)
			Unit.altered()
	t.release()
	t._arrange()  # a level effect may have gone
	t.refit()  # or Asphyxia
	return r - left


# A unit hid (its roll: a skill's investigated roll), or moved while hidden (`along` its path): it
# leaves debris on tiles around it - around the path, one fewer - by their tags (debris_kind()). How
# much and how far off goes by how well it hid (LITTER): a good job (CLEAN_HIDE or more) leaves 1-2,
# 2-4 tiles off; a middling one (FAIR_HIDE) 2-3, 1-3 off; a poor one 3-4, within 2.
func _scatter(u: Unit, roll: int, along: Array[Vector2i] = []) -> void:
	var band: Array = LITTER[0 if roll >= CLEAN_HIDE else (1 if roll >= FAIR_HIDE else 2)]
	var n := rng.randi_range(band[0][0], band[0][1]) - (1 if not along.is_empty() else 0)
	var from: Array[Vector2i] = along.duplicate()
	if from.is_empty():
		from.append(u.cell)
	var spots: Array[Vector2i] = []
	var near := {}
	for p in from:
		for c in cells_near(p, band[1][1]):
			near[c] = true
	for c: Vector2i in near:
		var d := 99
		for p in from:
			d = mini(d, Command.tiles(p, c))
		if c != u.cell and c not in along and d >= band[1][0] and d <= band[1][1] and debris_kind(c) != "":
			spots.append(c)
	for i in mini(n, spots.size()):
		var k := rng.randi_range(i, spots.size() - 1)
		var c := spots[k]
		spots[k] = spots[i]
		spots[i] = c
		debris[c] = Debris.new(debris_kind(c), u, turns_begun)
		debris[c].far = band[1][1]


# What u's hiding is worth, for the debris moving leaves: the roll its concealment was put on with
# (Hide's), else a fresh d20 + its dex mod.
func _hide_roll(u: Unit) -> int:
	var best := 0
	for e in u.timed:
		if e.stat == "concealment":
			best = maxi(best, u.timed[e].roll)
	return best if best > 0 else resolve(Check.side(u.check_mod(&"dexterity", &"defensive"), Check.Kind.CHECK).edge(1 if covered(u.cell) else 0)).total


# Debris goes once its hider is revealed (no concealment left, or fallen), or has gone further from
# it than it could have been left (Debris.far) + the hider's dex mod: the trail's cold.
func _tidy_debris() -> void:
	for c in debris.keys():
		var d: Debris = debris[c]
		if not is_instance_valid(d.by) or not d.by.is_alive() or Perception.cover(self, d.by) <= 0 \
				or Command.tiles(d.by.cell, c) > d.far + d.by.mod(&"dexterity"):
			debris.erase(c)


# A tag that only says what the ground is made of, for debris (DEBRIS_KINDS).
static func material(tag: StringName) -> bool:
	return DEBRIS_KINDS.any(func(k: Array): return tag in k[0])


# The debris a hiding unit leaves on c: by the tile's tags, then the area's (DEBRIS_KINDS); "" for none.
func debris_kind(c: Vector2i) -> String:
	for tags in [terrain(c).tags, area_tags]:
		for k in DEBRIS_KINDS:
			if k[0].any(func(t: StringName): return t in tags):
				return k[1]
	return ""


# Debris o can make out (it reads the ground there) that its own side didn't leave: clues to where
# enemies hide.
func evidence(o: Unit) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in debris:
		if debris[c].faction != o.faction and read(o, c).net >= 0:
			out.append(c)
	return out


# Its enemies that can see u: awake foes that make it out in plain sight (net -1 or better, seen).
func watchers(u: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for o: Unit in units.values():
		if not Faction.friends(o.faction, u.faction) and o.is_alive() and not o.asleep():
			var r := read(o, u)
			if r.net >= -1 and r.seen:
				out.append(o)
	return out


# Investigating on contact: a unit coming beside a hidden foe - from any tile of its walk - looks into
# what hides it, against the roll the hider made (investigate()); and foes beside where a hiding unit
# ends up look into it the same way.
func _contact(u: Unit, passed: Array[Vector2i]) -> void:
	for o: Unit in units.values():
		if o == u or not o.is_alive() or Faction.friends(o.faction, u.faction):
			continue
		if passed.any(func(c: Vector2i): return next_to(c, o.cell)):
			_feel(u, o)  # u brushes past o
		if next_to(u.cell, o.cell):
			_feel(o, u)  # o finds u beside it
	for o: Unit in units.values():  # an illusion it came beside (or passed by) it takes a last look at
		if o.illusion and o != u and o.is_alive() and not Faction.friends(o.faction, u.faction) and (next_to(u.cell, o.cell) or passed.any(func(c: Vector2i): return next_to(c, o.cell) or c == o.cell)):
			o.illusion.touched(self, o, u)


# o, in contact with h, looks into the hiding skill on h it hasn't already seen through, against its roll.
func _feel(o: Unit, h: Unit) -> void:
	if o.asleep() or not h.is_alive():
		return
	for e in h.timed:
		var a := h.timed[e]
		if e.stat == "concealment" and a.skill and a.skill.investigated() and a.roll > 0 and o not in a.known_to:
			investigate(h, a.skill, [o] as Array[Unit], a.roll)
			return


# Each of `eyes` looks into what skill just did to u (Hide, Clever Disguise): d20 + its wis mod -
# the better of two d20s within (wis mod - rank) tiles of u - against the roll u made using it.
# Meeting it, it sees through the skill's effects on u for as long as they last.
func investigate(u: Unit, skill: Skill, eyes: Array[Unit], against: int) -> void:
	for o in eyes:
		o.animate(&"investigating")
		var close := is_close(o, u, skill)
		var look := check(o, &"wisdom", null, against, {edge = 1 if close else 0, tags = [&"inquire"] + u.tags})  # (u's tags too: an aficionado of what u is looks harder, Unit.familiar_with())  # against the hider's roll, spent
		var total := look.mine.total
		if look.won:
			for e in skill.effects:
				if e in u.timed:
					u.timed[e].known_to.append(o)
					Unit.altered()
		investigated.emit(o, u, skill, total, against, close)


# The roll `target` makes using `skill` cast by `caster` (cast()): d20 + its mod in the skill's stat (as the
# caster's skill tags check it) + the caster's rank impact `ri` - its dissonance, at advantage under cover.
static func guise(caster: Unit, skill: Skill, target: Unit, ri: int, cover := false) -> Check:
	return Check.side(target.check_mod(skill.stat(), &"defensive", caster.skill_tags(skill)) + ri - target.dissonance_penalty(), Check.Kind.CHECK).edge(1 if cover else 0)


# Whether o is near enough to u to look at what `skill` did to it at advantage: within (wis mod - rank) tiles.
static func is_close(o: Unit, u: Unit, skill: Skill) -> bool:
	return Command.tiles(o.cell, u.cell) <= Perception.recon_rank(o, Perception.inquiry(u)) - u.rank(skill)


# The chance (0-1) at least one of `eyes` sees through `skill` as caster uses it on target (investigate()):
# the guise is one roll for them all, so each of its totals is weighed in turn, then each watcher's look
# against it (their odds are independent after it). The HUD's forecast and the AI read this.
static func seen_odds(caster: Unit, skill: Skill, target: Unit, eyes: Array[Unit], b: Battle = null) -> float:
	var ri := caster.mods(skill).irank(caster.rank(skill), &"rank_impact")
	var hiding := skill.effects.any(func(e: Effect): return e.stat == "concealment")
	var p := 0.0
	for f in Check.totals(guise(caster, skill, target, ri, hiding and b != null and b.covered(target.cell))):
		var unseen := 1.0
		for o in eyes:
			unseen *= 1.0 - odds(o, &"wisdom", null, f[0], {edge = 1 if is_close(o, target, skill) else 0, tags = [&"inquire"] + target.tags})
		p += f[1] * (1.0 - unseen)
	return p


# u's awake allies, itself among them, whose Self-evaluation reaches it: they see the rolls it makes.
func evaluators(u: Unit) -> Array[Unit]:
	return units_in(u.cell, func(o: Unit) -> float: return o.evaluates(), func(o: Unit) -> bool: return o.faction == u.faction and o.is_alive() and o.evaluates() > 0 and not o.asleep())


# A roll u just made using skill (d20, and its total), seen if one of its evaluators() is in reach.
func evaluate(u: Unit, skill: Skill, d20: int, total: int) -> bool:
	if evaluators(u).is_empty():
		return false
	evaluated.emit(u, skill, d20, total)
	return true


# The chance (0-1) an attack with s by u hits t: the d20 rolls that reach t's Defense, and those in crit
# range that don't (a glance: attack_odds()). Given the battle, its behaviours' say on the roll too (edge(), guard(): Gank, Spike).
# A skill whose declared check stands in place of the roll (a save, Drown's drag): the chance it wins
# that (skill_odds(), the one check helper's odds), a drag's penalty over the tiles to its spot.
# `eyes`: the unit reading the forecast (the player's selected one in the HUD, an AI unit weighing its own attack or a foe's): it reads the dex
# dodge (dodge_stakes(), as it judges it); null: no judging (Prediction: past its guesses). 
# `guess` >= 0: the Defense the viewer takes t to have (Read.believed(): what it makes out, a lie too, or a stand-in
# when it can't; the AI and the HUD both pass it); a tagged Defense (rear, magical) still moves it as it moves t's own.
static func hit_chance(u: Unit, s: Skill, t: Unit, b: Battle = null, guess := -1, eyes: Unit = null) -> float:
	if t != u and not Faction.friends(t.faction, u.faction) and Glare.carries(u, s):
		return Glare.odds(u, s, t, u.mods(s).irank(u.rank(s), &"rank_impact"))[0]  # a glare: past its dodge and save (no armor roll)
	if s.check and not s.check.suspicion and t != u and not Faction.friends(t.faction, u.faction):
		var spot: Variant = b.drag_spot(u, s, t) if b and s.drags() else null
		return skill_odds(u, s, t, b, {tiles = Command.tiles(t.cell, spot)} if spot != null else {})
	if t != u and not Faction.friends(t.faction, u.faction):
		for bh in s.behaviours:
			if bh.stands_in():  # its own contest in place of the roll (Level Down, Death)
				return bh.odds(u, s, t, u.mods(s).irank(u.rank(s), &"rank_impact"), b)
	if not s.attacks():
		return 1.0
	return attack_odds(u, s, t, b, guess, 0, 0, -1, eyes)[0]


# The chances (0-1) of an attack with s by u on t, unrolled as cast() rolls it (attack_check(): its crit range,
# glancing, opening rolls): [hit (glances among them), critical, glance]. hit_chance()'s first; the HUD's
# forecast and the AI read the glance share (half damage). `guess` as hit_chance()'s. `ahead`: the roll that many
# rolls on in the use (friction_ahead(): the AI weighs a Strike's later rolls, a chase's first), `plus` to hit on it; `rub` (not -1): the
# friction it has, whatever the chain says (a follow-up a crit would set off, not begun: Behaviour.Forecast.loops).
static func attack_odds(u: Unit, s: Skill, t: Unit, b: Battle = null, guess := -1, ahead := 0, plus := 0, rub := -1, eyes: Unit = null) -> Array[float]:
	var c: Behaviour.Cast = b.cast_of(u, s, t, u.rank(s), true) if b and not s.behaviours.is_empty() else null
	var req: Array = b.requirement(u, s, t, u.rank(s)) if b else [0, 0, 0, 0, 0.0]  # its contingency, as cast() reads it
	var tags := c.tags if c else hit_tags(u, s, t, b)
	var defense := (t.defense(tags) if guess < 0 else guess + t.defense(tags) - t.defense()) + guard_of(c)
	var bonus := u.attack_mod(s) + s.roll_per_rank * u.mods(s).irank(u.rank(s), &"rank_impact") + s.roll_bonus + int(req[0]) + passion(u, t) + u.check_bonus(u.attack_stat(s), &"offensive") + u.focus_forecast(s) + plus
	var edge := edge_of(s, c) + int(req[2])
	var friction: int = rub if rub >= 0 else (b.friction_ahead(u, ahead) if b else u.friction + ahead)
	var out := Check.outcomes(attack_check(u, s, bonus, defense, edge, tags, friction))
	if not b or not eyes:
		return out
	var dodge := b.dodge_stakes(u, s, t, eyes)  # the dex dodge (F135): [caught, unable, dex part lost]
	if dodge[0] + dodge[1] <= 0.0:
		return out
	var dex := roundi(dodge[2])
	var mix: Array[float] = [0.0, 0.0, 0.0]
	for pair in [[1.0 - dodge[0] - dodge[1], 0], [dodge[0], dex], [dodge[1], floori(dex * dex_lost + 0.0001)]]:
		if pair[0] <= 0.0:
			continue
		var o := out if pair[1] == 0 else Check.outcomes(attack_check(u, s, bonus, defense - pair[1], edge, tags, friction))
		for i in 3:
			mix[i] += o[i] * pair[0]
	return mix


# What s deals in u's hands, before the target's Defense and mitigation: {lo, hi, avg}
# over all its hits; empty if it deals none. Read as cast() reads it - its tier, dice and hits at its
# rank impact, its stat at its stat impact (u's modifiers: Unit.mods()), its weapon - and, given its
# target and the battle, its contingency's + damage (requirement()) and u's damage effects on the blow's tags
# (hit_tags(): Sally on an ambush). The HUD's forecast (HUD._hurt())
# and the AI's score (AI.score()) both read it.
static func damage_range(u: Unit, s: Skill, t: Unit = null, b: Battle = null) -> Dictionary:
	var r := u.rank(s)
	var ri := u.mods(s).irank(r, &"rank_impact")
	if not s.tier(ri):
		return {}
	var known := b != null and t != null
	var foe := known and t != u and not Faction.friends(t.faction, u.faction)
	var blow := hit_tags(u, s, t, b) if known else u.skill_tags(s)
	var req: Array = b.requirement(u, s, t, r) if known else [0, 0, 0, 0, 0.0]
	var acts: Behaviour.Cast = null
	if known and not s.behaviours.is_empty():  # its behaviours' bonus() and bonus_dice() (Spike, Bludgeon): a Cast of the blow, as cast_of() makes but on the tags read here
		acts = Behaviour.Cast.new()
		acts.battle = b
		acts.caster = u
		acts.target = t
		acts.meant = t
		acts.skill = s
		acts.rank = r
		acts.foe = foe
		acts.mods = u.mods(s)
		acts.tags = blow
	var bl := blow_of(u, s, t, b, ri, foe, blow, passion(u, t), int(req[1]), b.impact_ahead(u, s) if b else 0, acts)  # the plan's Blow: the one reckoning of a hit (CastPlan)
	if not known:
		bl.kept = 1  # (who it rolls against decides Backstab's rolls)
	return {lo = bl.lo(), hi = bl.hi(), avg = bl.avg()}


# What a hit with s by u on t would do beyond damage_range(), as its behaviours foresee it
# (Behaviour.foresee(): Kick's tile, Displace's move) and its own forced-move effects (shove, fear, entrance:
# foresee_drive()): {lo, hi: more HP off t, notes: a line for each rider, riders, spill, afflicts: for the AI}. The HUD's
# forecast (HUD._hurt()) and the AI's score (AI.score()) both read it. Empty: nothing more.
func foresee(u: Unit, s: Skill, t: Unit) -> Dictionary:
	Unit.begin_read()  # a planning stretch wherever it is asked (the HUD's forecast, a reaction weighed inside a cast): it predicts, rolling nothing (Unit.planning())
	var out := _foresee_all(u, s, t)
	Unit.end_read()
	return out


func _foresee_all(u: Unit, s: Skill, t: Unit) -> Dictionary:
	var taken := _foresee_taken(u, s, t)
	if taken.is_empty():
		return _foresee(u, s, t)
	var out := _foresee(u, s, t)  # a blow that takes reserves (siphon, drain) says so besides: {taken: {lo, hi} points off the target's Energy and reserves, as a hit would, notes}
	if out.is_empty():
		out = {lo = 0, hi = 0, notes = [] as Array[String], riders = 0.0, spill = 0.0, afflicts = 0.0, worth = 0.0}
	out.taken = taken
	out.notes.append("Takes %s Energy" % (str(taken.lo) if taken.lo == taken.hi else "%d-%d" % [taken.lo, taken.hi]))
	return out


# What a hit of s by u on t would take off t's Energy and reserves (tagged siphon or energy: Unit.siphon(), drain()), through its mitigation, a powered
# unit's weakness to a siphon, and no more than it holds: {lo, hi, siphon}; {} for a skill that takes none.
func _foresee_taken(u: Unit, s: Skill, t: Unit) -> Dictionary:
	if not t or t == u or not s.for_foes():
		return {}
	var tags := hit_tags(u, s, t, self)
	var sipho := &"siphon" in tags
	if not sipho and &"energy" not in tags:
		return {}
	var d := damage_range(u, s, t, self)
	if d.is_empty():
		return {}
	var k := (1.0 - t.mitigation(tags)) * (Unit.POWER_SIPHON if sipho and t.powered() else 1.0)
	var held := t.siphonable(not sipho)
	return {lo = mini(roundi(d.lo * k), held), hi = mini(roundi(d.hi * k), held), siphon = sipho}  # (siphon: it takes Overcharge and reserves too, in Unit.siphon_order(); else Energy alone: the HUD's bands)


func _foresee(u: Unit, s: Skill, t: Unit) -> Dictionary:
	if not t or (not s.behaviours.any(func(x: Behaviour): return x.foresees()) and not s.effects.any(func(e: Effect): return DRIVES.has(StringName(e.stat)))):
		return {}
	var foe := t != u and not Faction.friends(t.faction, u.faction)
	var c := cast_of(u, s, t, u.rank(s), foe)
	var out := {lo = 0, hi = 0, notes = [] as Array[String], riders = 0.0, spill = 0.0, afflicts = 0.0, worth = 0.0}
	var found: Array[Dictionary] = []
	for bh in s.behaviours:
		found.append(bh.foresee(c))
	if t != u and not (s.dual and foe):  # its effects land on the target (cast()); a forced move is read where it would end
		for e in s.effects:
			var dir: int = DRIVES.get(StringName(e.stat), 0)
			if dir != 0:
				var n := roundi(e.amount * (c.impact_rank() if e.per_rank else c.rank) * (c.mods.statf(maxf(u.mod(e.by_mod), 0.0), &"stat_impact") if e.by_mod else 1.0))
				found.append(foresee_drive(u, t, u.cell, dir, n, false, VERBS.get(StringName(e.stat), "Drives it")))
	for f in found:
		var notes: Array = f.get("notes", [])
		out.lo += int(f.get("lo", 0))
		out.hi += int(f.get("hi", 0))
		out.notes.append_array(notes)
		out.riders += float(f.get("riders", notes.size()))
		out.spill += float(f.get("spill", 0.0))
		out.worth += float(f.get("worth", 0.0))
		out.afflicts = minf(out.afflicts + float(f.get("afflicts", 0.0)), 1.0)
		out.harms = out.get("harms", 0.0) + float(f.get("harms", 0.0))
	return out if out.hi > 0 or not out.notes.is_empty() or out.spill != 0.0 or out.worth != 0.0 or out.get("harms", 0.0) > 0.0 else {}


# What f reads with u standing on c, where it could walk to, rather than where it is (foresee() from there: the AI
# lining up a shove), u put back where it was; null if c is taken or u is sharing a tile. A planning question: nothing
# is felt, spoken or sprung on the way.
func standing(u: Unit, c: Vector2i, f: Callable) -> Variant:
	var home := u.cell
	if c == home:
		return f.call()
	if inside.has(u) or unit_at(c) or not on_map(c):
		return null
	var steadied: Variant = u.steadied
	move(u, c)
	var out: Variant = f.call()
	move(u, home)
	u.steadied = steadied
	return out


# f weighed, not done (the AI pricing its tiles, an expected walk): a planning stretch (Unit.planning(): a song predicts, a check
# rolls nothing) that leaves the rng as it found it. What f draws on it (a line's coin flips: contest()) it draws in order, as it
# would, and all of it is put back, so the real walk or act that follows draws the same. Returns f's value. The one seam for it.
func planned(f: Callable) -> Variant:
	Unit.begin_read()
	var state := rng.state
	var out: Variant = f.call()
	rng.state = state
	Unit.end_read()
	return out


const PUSH := 0.5  # riders a tile a forced move takes its foe is worth (foresee_drive(): the AI weighs a rider at AI.RIDER)
const VERBS := {&"shove": "Shoves it", &"fear": "Frightens it", &"entrance": "Draws it"}  # a forced-move effect's line in the forecast


# Where displace() (the same arguments) would take t, read without moving it: {went: tiles, left: tiles
# unspent, into: the unit it stops against (null: the edge, or it went all the way), end: the tile it ends on}.
func course(t: Unit, from: Vector2i, dir: int, n: int, teleport := false) -> Dictionary:
	var line := Vector2(t.cell - from).normalized() * signf(dir)
	var at := t.cell
	var went := 0
	var into: Unit = null
	if teleport:
		for k in range(n, 0, -1):
			var c := Vector2i((Vector2(t.cell) + line * k).round())
			if c != t.cell and c != from and on_map(c) and not unit_at(c) and (dir > 0 or Command.tiles(t.cell, c) < Command.tiles(t.cell, from)):
				return {went = k, left = n - k, into = null, end = c}
		return {went = 0, left = n, into = null, end = at}
	for k in range(1, n + 1):
		var c: Vector2i
		if dir < 0:
			if next_to(at, from):
				break
			var d := from - at
			c = at + Vector2i(signi(d.x), signi(d.y))
		else:
			c = Vector2i((Vector2(t.cell) + line * k).round())
			if c == at:
				continue
		var other := unit_at(c) if on_map(c) else null
		if not on_map(c) or (other and other != t):
			into = other
			break
		at = c
		went += 1
	return {went = went, left = n - went, into = into, end = at}


# The forecast of a forced move by `by` (Behaviour.foresee()'s shape, from course()): a line saying how far
# and where t ends; its tiles are riders at PUSH each; a push stopped short slams (`lo`, `hi`, as _slam()
# deals it, and `spill` for the unit it struck, an ally of `by` or an aloof neutral counting against).
func foresee_drive(by: Unit, t: Unit, from: Vector2i, dir: int, n: int, teleport := false, verb := "Drives it") -> Dictionary:
	var run := course(t, from, dir, n, teleport)
	var out := {lo = 0, hi = 0, notes = [] as Array[String], riders = PUSH * run.went}
	var line := "%s %d tile%s %s to (%d, %d)" % [verb, run.went, Prep.s(run.went), "toward the caster" if dir < 0 else ("away" if teleport else "back"), run.end.x, run.end.y]
	if dir > 0 and not teleport and run.left > 0:
		var slam: int = SLAM * run.left
		out.lo = slam
		out.hi = slam
		line += ", then slams %s (%d each)" % [run.into.name if run.into else "the edge", slam]
		if run.into:
			var spared: bool = Faction.friends(run.into.faction, by.faction) or (run.into.faction != null and run.into.faction.aloof and not grudge(by, run.into))  # an ally, or a neutral that leaves it be
			out.spill = slam * (-1.0 if spared else 1.0)
	out.notes.append(line)
	return out


# A hostile skill aimed at a tile rather than at a unit the caster can make out (the player's
# Unrestricted-click): whoever is there takes it as an ordinary cast. If it doesn't land - nobody there, or
# not quite in reach of what is - it's spent on thin air, as long as the tile itself was in reach
# of a Medium target. Returns &"hit", &"miss", or &"" when it couldn't be tried at all.
func attempt(caster: Unit, skill: Skill, c: Vector2i) -> StringName:  # an action: logged (journal), its body _act_attempt()
	var e := journal.open(&"attempt", [caster, skill, c])
	var r := _act_attempt(caster, skill, c)
	journal.close(e, r)
	return r


func _act_attempt(caster: Unit, skill: Skill, c: Vector2i) -> StringName:
	if not _acting(caster) or skill not in caster.actives or not skill.for_foes() or skill.behaviour(&"zone") or not on_map(c):
		return &""
	var t := unit_at(c)
	if t and t != caster and cast(caster, skill, t):
		return &"hit"
	if Vector2(caster.cell).distance_to(Vector2(c)) > skill_range(caster, skill) + 0.0001 or not caster.pay_for(skill):
		return &""
	used.emit(caster, skill, c, 0)
	var broke := not t and expose(c, hit_tags(caster, skill), caster)
	if broke:
		shattered.emit(caster, c)
	_done_casting(caster, true, skill)  # spent on thin air: an interrupter's action all the same
	return &"shattered" if broke else &"miss"


# Hitting a unit, or attacking, gives away where it is: a hidden one loses a level of concealment
# until its side's next turn starts.
func _lose_cover(u: Unit) -> void:
	if Perception.cover(self, u) > 0:
		u.exposed += 1


# Skills cast on a cell, within area_reach(): most do what their behaviours do there (Behaviour.apply_at():
# Darkstone's zone, Flamewall, Solar and Wildfire's cones, Observe, Shields Up!, Well Up); trap skills (Snare) lay a trap there (lay());
# channeled skills (Metea) begin channeling there, and once begun strike where they can (detonate()).
# A Rift is channeled unless `held` is false (Alt-click): then its count starts at once.
func cast_at(caster: Unit, skill: Skill, c: Vector2i, held := true, chose := "", fall := false, charge: Array = []) -> bool:  # an action: logged (journal), its body _act_cast_at()
	var e := journal.open(&"cast_at", [caster, skill, c, held, chose, fall] + ([charge] if not charge.is_empty() else []))
	var r := _act_cast_at(caster, skill, c, held, chose, fall, charge)
	journal.close(e, r)
	return r


func _act_cast_at(caster: Unit, skill: Skill, c: Vector2i, held := true, chose := "", fall := false, charge: Array = []) -> bool:
	if not rest_allows(caster, skill):
		return false
	if _casting == 0:
		_chosen = chose
		_set_charge(caster, charge)
	_casting += 1
	var opened := _begin_use(caster, skill)
	var done := _cast_at(caster, skill, c, held, fall)
	if opened:
		_end_use(opened)
		if done:
			acted[caster] = turns_begun
	_casting -= 1
	if _casting == 0:
		_chosen = ""
		_set_charge(null, [])
	_done_casting(caster, done, skill)
	if done:
		_commit_rest(caster, skill)
	return done


func _cast_at(caster: Unit, skill: Skill, c: Vector2i, held := true, fall := false) -> bool:
	if not _acting(caster) or skill not in caster.actives or not skill.on_tile() or not on_map(c):
		return false
	if (caster.stat(&"mist") > 0.0) != skill.mist_only():
		return false  # a mist only Coalesces (Vaporize)
	if not caster.shaped_allows(skill):
		return false  # a beast's mind (Beastshape)
	var taking := cast_of(caster, skill, null, caster.rank(skill), skill.hostile)
	if skill.behaviours.any(func(x: Behaviour): return x and x.cast_at(taking, c)):
		return not taking.refused  # a behaviour took it over (Rift used again: the channel stops, and the rift's count starts; Metea strikes)
	if Vector2(caster.cell).distance_to(Vector2(c)) > area_reach(caster, skill) + 0.0001:
		return false
	if not skill.behaviours.all(func(x: Behaviour): return not x or x.fits_at(self, caster, c, fall)):
		return false  # not a tile it can be aimed at (a Jump onto void)
	var at := unit_at(c)
	if not caster.pay_for(skill, price_cut(caster, skill, [at] as Array[Unit])):
		return false
	caster.face(c)
	if not _cast_moment(caster, skill, null):
		used.emit(caster, skill, c, 0)
		return true  # interrupted as it began: paid for, and nothing lands
	_burn(caster, skill)
	var landing := cast_of(caster, skill, null, caster.rank(skill), skill.hostile)
	landing.held = held
	_land(landing, c)  # its behaviours' apply_at() (Flamewall, Solar, Observe, a trap, a Rift, a channel begun...)
	caster.striding = false
	if fall and caster.is_alive() and not footing(caster, caster.cell):
		caster.slay()  # it meant to land on void and did (unrestricted): it falls, as _restack() has it
	used.emit(caster, skill, c, 0)
	return true


# A trap skill's trap, laid into the ground at c: `plan` (Behaviours/trap.gd) with its concealment and dice
# multiplier times the setter's rank, plus the setter's mod in its bonus stat; its wounds (Snare:
# Bleeding) last rank + that mod turns, at least 1. The setter knows it;
# for skills tagged trap, so do allies within its charisma mod in tiles (at least 1; trap_word
# multiplies that: Hazard Expert), and with trap_word, allies further off get a vibe of it.
func lay(u: Unit, skill: Skill, c: Vector2i, plan: Terrain) -> Snare:
	var r := u.mods(skill).irank(u.rank(skill), &"rank_impact")  # its trap's per-rank strength
	var ground := terrain(c)
	var t: Terrain = ground.duplicate()
	t.name = plan.name
	var tags: Array[StringName] = []
	tags.assign(ground.tags + plan.tags)
	t.tags = tags
	t.concealment = plan.concealment * r
	t.kind = plan.kind
	t.looks_like = StringName(ground.name)
	t.shape = plan.shape
	t.vibe = plan.vibe
	t.dice = plan.dice
	t.times = plan.times * r
	var stags := u.skill_tags(skill)
	t.bonus = plan.bonus + (u.mod(plan.bonus_stat, stags) if plan.bonus_stat else 0)
	t.damage_tags = plan.damage_tags
	t.blast = plan.blast
	t.reveals = plan.reveals
	t.level = r
	t.wounds = plan.wounds
	t.wound_turns = maxi(r + (u.mod(plan.bonus_stat, stags) if plan.bonus_stat else 0), 1)
	var snare := Snare.new(t, u)
	snare.known[u] = true
	if &"trap" in stags:
		var word := maxf(u.mod(&"charisma"), 1.0) * (1.0 + u.stat(&"trap_word"))
		for o in members(u.faction):
			if roundi(Vector2(o.cell).distance_to(Vector2(u.cell))) <= word:
				snare.known[o] = true
		snare.word = u.stat(&"trap_word") > 0.0
	snares[c] = snare
	_restack(c)
	revealed.erase(c)
	return snare


# caster begins channeling skill on c (Behaviours/channel.gd's apply_at(): Metea), ending any channel it held.
func begin_channel(caster: Unit, skill: Skill, c: Vector2i) -> void:
	end_channel(caster)
	caster.channel = Unit.Channel.new(skill, c)
	channeled.emit(caster, skill, c)


# A channeled skill (Metea; Behaviours/channel.gd's cast_at()) strikes, for its smaller strike AP and cost: an explosion on c,
# which must be within (its side's turns since the channel began) tiles of where it was cast - only that tile, the turn
# it's cast - hitting every unit within `blast` tiles of it (the channel's radius at the caster's rank) but the caster.
# The channel ends.
func detonate(caster: Unit, skill: Skill, c: Vector2i, blast: float) -> bool:
	var ch := caster.channel
	if Command.tiles(ch.at, c) > ch.turns or not caster.pay_strike(skill):
		return false
	caster.channel = null
	var r := caster.rank(skill)
	var m := caster.mods(skill)
	var ri := m.irank(r, &"rank_impact")
	var tags := hit_tags(caster, skill)
	var t := skill.tier(ri)
	var hit := {}
	var blasting := cast_of(caster, skill, null, r, skill.hostile)
	var danger: Array[Vector2i] = []
	danger.assign(cells_near(c, blast).filter(func(at: Vector2i): return Vector2(at).distance_to(Vector2(c)) <= blast + 0.0001))
	for o: Unit in units_in(c, blast, func(o: Unit): return o != caster and o.is_alive(), true, true):
		area_blow(blasting, o, func(w: Unit, share: float):
			var power := maxi(t.power + roll(t.dice) * (ri if skill.dice_per_rank else 1) + (m.stat(caster.mod(t.stat, tags), &"stat_impact") if t.stat else 0) + int(requirement(caster, skill, w, r)[1]), 1) if t else 0
			var was := w.hp
			w.hit(power * share * (1.0 + caster.stat(&"damage", tags)), tags, caster)  # (share: what its Evade left)
			hit[w] = hit.get(w, 0) + was - w.hp
			_lose_cover(w)
			if not w.is_alive() and w.faction != caster.faction:
				caster.gain(&"kill", 1), Callable(), danger)
	_lose_cover(caster)
	for at in cells_near(c, blast):
		if Vector2(at).distance_to(Vector2(c)) <= blast + 0.0001:
			expose(at, tags, caster)
	used.emit(caster, skill, c, hit.values().reduce(func(sum, x): return sum + x, 0))
	exploded.emit(caster, skill, c, hit)
	return true


# Where a channeled skill can strike now: tiles within (turns since it began) of where it was cast.
func strike_tiles(u: Unit) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if u.channel:
		for c in cells_near(u.channel.at, u.channel.turns):
			if Command.tiles(u.channel.at, c) <= u.channel.turns:
				out.append(c)
	return out


# --- Items in battle

# Whether u's items can change now: on its side's turn, or once the battle is over.
func outfitting(u: Unit) -> bool:
	return phase == Phase.OVER or _acting(u)


# AP an item takes u to put on or use now (Item.ap_cost(): trinkets 1, weapons 2, armor 10 - dex mod):
# none once the battle's over.
func item_ap(it: Item, u: Unit = null) -> float:
	return it.ap_cost(u) if it and phase == Phase.TURNS else 0.0


# AP putting it on takes u now (taking things off is free).
func equip_ap(u: Unit, it: Item) -> float:
	return item_ap(it, u)


# Puts it on u, paying equip_ap() from its general AP. False (nothing changes) if it can't - or if
# what's in that slot is bound on (Shackles: unshackle() first).
func equip(u: Unit, it: Item, slot := "") -> bool:  # an action: logged (journal), its body _act_equip()
	var e := journal.open(&"equip", [u, it, slot])
	var r := _act_equip(u, it, slot)
	journal.close(e, r)
	return r


func _act_equip(u: Unit, it: Item, slot := "") -> bool:
	var there: Item = u.get(slot if slot else it.slot) if it else null
	if not outfitting(u) or not u.can_wear(it) or (there and there.binding) or u.ap_for(&"equip") < equip_ap(u, it) - 0.0001:
		return false
	if slot and slot != it.slot and not (it.slot == "armor" and slot in u.plate_slots()):
		return false
	u.pay(equip_ap(u, it), &"equip")
	u.equip(it, slot)
	return true


# Takes what's in u's slot off, free. What came off, or null if it couldn't.
func unequip(u: Unit, slot: String) -> Item:  # an action: logged (journal), its body _act_unequip()
	var e := journal.open(&"unequip", [u, slot])
	var r := _act_unequip(u, slot)
	journal.close(e, r)
	return r


func _act_unequip(u: Unit, slot: String) -> Item:
	var it: Item = u.get(slot)
	if not it or not outfitting(u) or it.binding:  # shackles come off through unshackle()
		return null
	return u.unequip(slot)


# After a Meditation (respec_room), u moves up to that many points from some core stats into others
# (Unit.respec_by()), all or nothing. The room is spent either way. True if they shifted.
func respec(u: Unit, changes: Dictionary) -> bool:  # an action: logged (journal), its body _act_respec()
	var e := journal.open(&"respec", [u, changes])
	var r := _act_respec(u, changes)
	journal.close(e, r)
	return r


func _act_respec(u: Unit, changes: Dictionary) -> bool:
	if u.respec_room <= 0:
		return false
	var room := u.respec_room
	u.respec_room = 0
	if changes.is_empty() or not u.respec_by(changes, room):
		return false
	respecced.emit(u, changes)
	return true


# u works at its shackles on its turn, for their rank in AP whatever comes of it: &"unlock" takes them
# off once they're no longer locked (Shackled has run out, or been cleansed); &"pick" lockpicks them
# (a dex check at their `picks` difficulty, their rank); &"pry" pries them apart (str, `prised`). Off,
# its stowed trinket goes back on and the shackles fall away. True if they came off.
func unshackle(u: Unit, how: StringName) -> bool:  # an action: logged (journal), its body _act_unshackle()
	var e := journal.open(&"unshackle", [u, how])
	var r := _act_unshackle(u, how)
	journal.close(e, r)
	return r


func _act_unshackle(u: Unit, how: StringName) -> bool:
	var it := u.trinket
	if not it or not it.binding or not _acting(u) or u.ap_for(&"equip") < it.ranked() - 0.0001:
		return false
	if how == &"unlock" and u.shackled():
		return false
	var diff: StringName = it.picks if how == &"pick" else (it.prised if how == &"pry" else &"")
	if how != &"unlock" and diff == &"":
		return false
	u.pay(it.ranked(), &"equip")
	var done := true
	if how != &"unlock":
		var stat := &"dexterity" if how == &"pick" else &"strength"
		var dc := Difficulty.dc(diff, it.ranked())
		var roll := check(u, stat, null, dc)
		done = roll.won
		freed.emit(u, how, roll.mine.total, dc, done)
	else:
		freed.emit(u, how, 0, 0, true)
	if done:
		for e in u.timed.keys().filter(func(x: Effect): return x.stat == "shackled"):
			u.timed.erase(e)
			Unit.altered()
		u.trinket = u.stowed
		u.stowed = null
		u.refit()
	return done


# Uses an item, paying its AP: a consumable from the stash, used up (a Heart: an extra life for good),
# or the one in u's trinket slot that restores something (a potion: Item.restores; restore()), which
# empties it until the battle ends (Item.empty; refill()). False if it can't.
func use_item(u: Unit, it: Item) -> bool:  # an action: logged (journal), its body _act_use_item()
	var e := journal.open(&"use_item", [u, it])
	var r := _act_use_item(u, it)
	journal.close(e, r)
	return r


func _act_use_item(u: Unit, it: Item) -> bool:
	if it == null or it.readable() or it.between_battles() or not outfitting(u) or not (it.slot == "consumable" or (it == u.trinket and it.usable())):
		return false  # (a book is read: study(); a tonic is for between battles: Item.instil())
	if not u.pay(item_ap(it, u), &"equip"):
		return false
	Knowledge.use_chart(it, where)  # a chart adds rank to what's known of its place
	u.hearts += it.hearts if it.slot == "consumable" else 0
	var worn := it == u.trinket  # before restoring: Energy overflowing it soaks into a copy (Item.soaks)
	if it.restores:
		restore(u, it)
	if worn:
		u.trinket = it.emptied()
	return true


# u reads a book (Item.readable()), paying its AP: a medium charisma check and a medium intelligence check, both rolled. Passing both, it
# may take one change the book offers (Item.tweaks(), Unit.tweak(): the HUD asks the player, an AI unit takes Unit.fancy()); the book is
# used up either way, the caller's to take from the stash. {} if it can't read it, else {passed, tweaks: the offer (none on a fail), cha, int: how each went}.
func study(u: Unit, it: Item) -> Dictionary:  # an action: logged (journal), its body _act_study()
	var e := journal.open(&"study", [u, it])
	var r := _act_study(u, it)
	journal.close(e, r)
	return r


func _act_study(u: Unit, it: Item) -> Dictionary:
	if it == null or not it.readable() or not outfitting(u) or not u.pay(item_ap(it, u), &"equip"):
		return {}
	var cha := check(u, &"charisma", null, Difficulty.dc(&"medium")).won
	var mind := check(u, &"intelligence", null, Difficulty.dc(&"medium")).won
	var passed := cha and mind
	return {passed = passed, tweaks = it.tweaks() if passed else [], cha = cha, int = mind}


# Emptied trinkets (potions) fill up again: as each battle ends, for everyone (and a starter's, as it's
# put on: starter()).
static func refill(u: Unit) -> void:
	if u.trinket and u.trinket.empty:
		u.trinket = u.trinket.filled()


# A potion's restoring: (its share x rank) of the max of what it restores, rounded by luck, + the
# user's mod in restore_mod + restore_flat (Health Potion: 15% of max HP + con mod; Sweet Something:
# 1 Sweet Nothing). What it gave back.
func restore(u: Unit, it: Item) -> int:
	var r: Reserve = it.reserve if it.restores == &"reserve" else null
	var most: int = u.max_hp if it.restores == &"hp" else (u.max_energy if it.restores == &"energy" else u.pools().get(r, 0))
	var n := maxi(u.rounded(most * it.restore_share * it.ranked()) + (u.mod(it.restore_mod) if it.restore_mod else 0) + it.restore_flat, 0) + it.held
	match it.restores:
		&"hp":
			var was := u.hp
			var raw: float = most * it.restore_share * it.ranked()
			u.heal(n, true, Luck.rounded(raw, u.rounded(raw)))
			return u.hp - was
		&"energy":
			return u.grant_energy(n)
	if r:
		var was := u.store(r)
		u.set_store(r, was + n)
		u.note_recovery(r, u.store(r) - was)
		return u.store(r) - was
	return 0


# What side f takes home from the battle: the items units of other sides dropped, and the scenario's
# rewards if it won.
func winnings(f: Faction) -> Array[Item]:
	var out: Array[Item] = []
	for pair in spoils:
		if pair[1] != f:
			out.append(pair[0])
	if won(f):
		out.append_array(rewards)
	return out


# How far from the caster an area skill can be centred: radius + radius_per_rank x rank.
func area_reach(caster: Unit, skill: Skill) -> float:
	return skill.span(caster)


# A tile whose terrain is still concealed (an unsprung trap).
func hidden(c: Vector2i) -> bool:
	return terrain(c).concealment > 0 and c not in revealed


# What o makes out of a unit or a tile. Linked by Coordinate, it makes out as much as the best of the
# others in its link do, up to the link's rank in levels better than it would alone (linked()).
func _linked_read(o: Unit, target: Variant, shared := 0.0) -> Read:
	var r := _read(o, target, shared)
	var link := o.linked()
	if link == null or (target is Unit and target == o):
		return r
	var best := r.net
	for p in linked(o):
		if not (target is Unit and p == target):
			best = maxi(best, _read(p, target).net)
	var lift := mini(best - r.net, link.rank)
	return r if lift <= 0 else _read(o, target, lift + shared)


# What o makes out, with what its synergized partners make out filling the gaps: the clearest of them. What a partner passes on is less
# the poorer its charisma (Judgement.shares(): a recon level lost per level of it short, none at all from the very poor), and a Sycophant's
# report is skewed (Perception.report()): the more capable allies and itself, the less foes, unless o's wisdom sees through it.
func read(o: Unit, target: Variant) -> Read:
	var r := _read_held(o, target)
	if Unit.verify_fx and Unit.reading > 0 and Unit.reading == Unit._action_level:
		_verify_read(o, target, r)
	return r


# (Tests, verify) A read in a cast's stretch (Unit.hold_action()) against the same read found afresh, the stretch's caches out of it (a
# stretch of its own, under an epoch of its own); a difference is a change that called neither changed() nor altered() (Unit.fx_stale).
func _verify_read(o: Unit, target: Variant, held: Read) -> void:
	var was := [Unit._epoch, Unit.reading, Unit._turn_level]
	_verify_epoch -= 1
	Unit._epoch = _verify_epoch
	Unit.reading = 0
	Unit._turn_level = 0
	var fresh := _read_held(o, target)
	Unit._epoch = was[0]
	Unit.reading = was[1]
	Unit._turn_level = was[2]
	var diff := Read.differ(held, fresh)
	if diff.is_empty():
		return
	Unit.fx_stale += 1
	if Unit.fx_stale <= 60:
		print("STALE read %s of %s: %s differ at %s" % [o.name, target.name if target is Unit else str(target), diff, " < ".join(get_stack().slice(2, 8).map(func(f): return "%s:%d" % [f.function, f.line]))])


static var _verify_epoch := -1000000  # (verify) epochs of their own for the fresh reads, below any a stretch takes


func _read_held(o: Unit, target: Variant) -> Read:
	Unit.begin_read()  # its effects held still for the read's length (Unit._effects())
	if target is Unit and target != o and sight and not Faction.friends(o.faction, target.faction):
		var far := _afar(o, target)  # too far to make out, with nothing hiding it: what that reads as, without the work of Perception.unit()
		if far:
			Unit.end_read()
			return far
	var r := _linked_read(o, target)
	if not (target is Unit and target == o):
		for p in synergized(o):
			if target is Unit and p == target:
				if p.tempered(&"sycophant"):
					r = Perception.report(self, p, o, p, r)  # it brags
				continue
			var drop := Judgement.shares(p)
			if drop < 0:
				continue  # too poor a speaker to pass anything on
			var pr := _linked_read(p, target, -float(drop * JudgementTuning.current().share_drop))
			if clearer(pr, r):
				r = Perception.report(self, p, o, target, pr) if p.tempered(&"sycophant") and target is Unit else pr
	Unit.end_read()
	return r


func _read(o: Unit, target: Variant, extra := 0.0) -> Read:
	if o.faction in studied:
		extra += studied[o.faction].get(target, 0)  # studied in preparation (prepare())
	if o in noticed:
		extra += noticed[o].get(target, 0)  # learned on its own (note(): bumping into it unseen)
	if not target is Unit:
		return Perception.tile(self, o, target, extra)
	var r := Perception.unit(self, o, target, extra)
	r.dead_eye = o.restless()
	r.kin = r.dead_eye and target.has_tag(&"undead")
	r.restless = target in restless and o in restless[target]
	r.grudge = grudge(o, target)
	return r


# Whether an aloof side (Faction.aloof) has turned on the other's: o and t, one of them a unit of a neutral side, the neutral unit has
# lost enough bond to the other's side to take it for a foe (Bonds.turned(): its temper's limit, its side following, bar its individualists).
# Till then it leaves everyone be and is left be (Read.attitude()); after, it and that whole side are foes both ways, nobody else.
func grudge(o: Unit, t: Unit) -> bool:
	if o == t or Faction.friends(o.faction, t.faction):
		return false
	return (o.faction != null and o.faction.aloof and t.faction != null and bonds.turned(o, t.faction)) \
			or (t.faction != null and t.faction.aloof and o.faction != null and bonds.turned(t, o.faction))


# o gains n recon levels on k (a unit or a tile), its own, for the battle (_read()): bumping into a unit
# it couldn't place (travel()). Anything that teaches one unit about another can add here.
func note(o: Unit, k: Variant, n := 1) -> void:
	var mine: Dictionary = noticed.get_or_add(o, {})
	mine[k] = mine.get(k, 0) + n


# The others o shares what it makes out with: those Coordinate linked along with it (the same caster's
# link, still on them), alive.
func linked(o: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	var link := o.linked()
	if link == null:
		return out
	for p: Unit in units.values():
		if p != o and p.is_alive() and p.linked() and p.linked().by == link.by:
			out.append(p)
	return out


# Each takes the other for a teammate (Command: only teammates give each other orders or share a
# party). A persona's stance can put it on the wrong team in an ally's eyes (Read.attitude()); not
# making out its side at all, they still trust it.
func teammates(a: Unit, c: Unit) -> bool:
	return a == c or (_trusts(a, c) and _trusts(c, a))


func _trusts(o: Unit, t: Unit) -> bool:
	if o != t and o.vigilant(Vigil.tuning().distrust):
		return false  # Hypervigilance: it trusts no one
	if o.stance == "Traitor" and o.faction != t.faction:
		return true  # it pretends to
	var r := read(o, t)
	return r.faction == null or r.attitude(o) == &"ally"


# Dice as Vector2i(count, sides): Vector2i(1, 6) is d6.
func roll(dice: Vector2i) -> int:
	var sum := 0
	for i in dice.x:
		sum += rng.randi_range(1, dice.y)
	return sum


# The damage dice of a blow by caster carrying tags, rolled damage_rolls() times, the highest kept
# (Behaviour.rolls(): Backstab). One roll draws exactly as roll() does.
func damage_dice(caster: Unit, dice: Vector2i, tags: Array[StringName]) -> int:
	var best := roll(dice)
	for i in damage_rolls(caster, tags) - 1:
		best = maxi(best, roll(dice))
	return best


# How many times caster's blow carrying tags rolls its damage dice: the most any of its switched-on passives
# asks (Behaviour.rolls()), at least 1. What the forecast (damage_range()) reads too.
static func damage_rolls(caster: Unit, tags: Array[StringName]) -> int:
	var n := 1
	for x in caster.on_passives:
		for h in x.skill.behaviours:
			n = maxi(n, h.rolls(caster, x.rank, tags))
	return n


# The average of the best of n rolls of dice (the blow's damage dice kept highest: damage_rolls()): the sum of
# dice.x dice of dice.y faces, n times over - exact, from the sum's distribution.
static func best_average(dice: Vector2i, n: int) -> float:
	var pmf := {0: 1.0}  # sum -> chance, of dice.x dice
	for i in dice.x:
		var next := {}
		for k in pmf:
			for f in range(1, dice.y + 1):
				next[k + f] = next.get(k + f, 0.0) + pmf[k] / dice.y
		pmf = next
	var sums := pmf.keys()
	sums.sort()
	var below := 0.0  # P(one roll <= the sum before this one)
	var avg := 0.0
	for k in sums:
		var upto: float = below + pmf[k]
		avg += k * (pow(upto, n) - pow(below, n))  # P(best == k)
		below = upto
	return avg


# Skill range (Skill.span(): the starter spells' grows with int mod) + the caster's reach (its reach
# stat, +0.05 per size point) + 0.02 per size point of the target (bigger targets are easier to
# reach). No target: a Medium one.
func skill_range(caster: Unit, skill: Skill, target: Unit = null) -> float:
	var size: float = target.stat(&"size") if target else float(MEDIUM)
	return skill_reach(caster, skill) + 0.02 * size


# skill_range() less the target's part (0.02 of its size): what a planner asking about many targets from one place works out once.
func skill_reach(caster: Unit, skill: Skill) -> float:
	var held: Variant = caster.held(skill)  # asked about each foe in turn, in a planning stretch: once
	if held != null:
		return held
	var out := skill.span(caster) + caster.stat(&"reach") + 0.05 * caster.stat(&"size")
	caster.hold(skill, out)
	return out


# Circle geometry. A near miss (within Luck.MARGIN) is rounding: in only if the caster is luckier.
func in_reach(caster: Unit, skill: Skill, target: Unit) -> bool:
	var over := Vector2(caster.cell).distance_to(Vector2(target.cell)) - skill_range(caster, skill, target)
	if over <= 0.0001:
		return true
	return over < Luck.MARGIN and caster.luck - target.luck > 0


# A use luck alone made possible signs itself (passive(), "Luck +n"): from the clover slot (Unit.clover(): working only
# while lucky), or a target in reach only by luck's rounding (in_reach()). Asked once a use is paid for, never in planning.
func _lucky_use(caster: Unit, skill: Skill, target: Unit) -> void:
	var c := caster.clover()
	if c >= 0 and c < caster.hotbar.size() and caster.hotbar[c] == skill:
		var luck := caster.luck
		if luck > 0:
			passive(caster, null, luck, &"luck")
	elif target and target != caster and Vector2(caster.cell).distance_to(Vector2(target.cell)) > skill_range(caster, skill, target) + 0.0001:
		var net := caster.luck - target.luck
		if net > 0:
			passive(caster, null, net, &"luck")


# --- Movement

# Walks the straight line toward `dest` (see walk()), paying movement and the same AP per step.
# A trap it stops on springs. Ground a unit standing still passes by (Meander: Unit.passes_by())
# does nothing to it. Held, it must break free first (_break_free()). Returns the tiles passed.
func travel(u: Unit, dest: Vector2i) -> Array[Vector2i]:  # an action: logged (journal), its body _act_travel()
	var e := journal.open(&"travel", [u, dest])
	var r := _act_travel(u, dest)
	journal.close(e, r)
	return r


func _act_travel(u: Unit, dest: Vector2i) -> Array[Vector2i]:
	var passed: Array[Vector2i] = []
	if not _acting(u) or dest == u.cell or u == interrupter:  # an interrupt is skill uses, no walking
		return passed
	if not _dares_walk(u, dest):  # it believes the walk kills it and balked: nothing walked, nothing paid
		return passed
	if held_by(u) and not _break_free(u):
		return passed
	var w := walk(u, dest)
	passed = w.path
	var costs: Array[float] = w.costs
	var hop := _cross(u, passed, costs)  # a powered portal on the way: it comes out on its pair, the walk goes on from there
	if w.squeezed > 0 and w.squeezed <= passed.size():  # a step only luck paid for, and it stood or passed there
		passive(u, null, u.luck, &"luck")
	if w.blocker and not read(u, w.blocker).located():  # it walked into something it couldn't place: that it's there, at least
		note(u, w.blocker)
		bumped.emit(u, w.blocker)
	if not passed.is_empty():
		var from := u.cell
		var sights := _sightings(u) if _may_hide(u, passed) else {}  # those watching it step into cover (_vanish())
		var touched := range(passed.size()).filter(func(i: int): return not u.passes_by(terrain(passed[i]), i + 1))
		var began := u.steps  # the tiles it had walked before this (_toll())
		u.walked(passed.size(), costs.reduce(func(sum, x): return sum + x, 0.0))
		for k: StringName in w.bag:
			u.tally[k] = u.tally.get(k, 0) + w.bag[k]
		if sight:
			for i in range(passed.size() - 1):  # ground it walked past joins explored too (the last cell: when it plans)
				_mark_seen(u, passed[i])
		var blind := obscured(passed[-1])  # what's under the leaves it walks onto, it can't see
		move(u, passed[-1])
		u.strays()  # walked apart from its partner, or its pet from it: no longer following closely (Field Training)
		_tow(u, from, passed[-1])
		u.blind_on = passed[-1] if blind else null
		for i in touched:  # stepping in happens on the unit's own turn, which isn't one of those counted
			ground_afflicts(u, terrain(passed[i]))
		u.turn(passed[-1] - from)  # the vector of the whole walk, start to finish
		u.striding = true
		for c in passed:  # trodden into the ground
			debris.erase(c)
		for c in passed:  # walking into fire, and onto marks
			if c in flames and u.is_alive():
				flame(u, flames[c], "walks into fire")
			if c in marks and u.is_alive():
				_trigger(u, c, &"enter")
		_toll(u, passed, began)  # what it costs to walk, tile by tile
		if Perception.cover(self, u) > 0:
			_scatter(u, _hide_roll(u), passed)
			_vanish(u, sights)
		_tidy_debris()
		_contact(u, passed)
		traveled.emit(u, from, passed)
		for k in range(0, hop.size(), 2):
			ported.emit(u, hop[k], hop[k + 1])
		_through(u)
		if terrain(u.cell).is_trap() and passed.size() - 1 in touched:
			spring(u.cell, u)
		if passed.size() - 1 in touched and u.is_alive():
			Mirage.step(self, u, u.cell)  # an illusion laid as ground (Illusory Spikes)
		if hop.is_empty() or passed[-1] != hop[-1]:
			_portal(u)  # a powered portal where the walk ends (Starway)
		if u.is_alive():
			_first_look(u)
			UNDEAD.settle(self, u)  # Restless Dead ?? seen walking, as a cast is
			if _beside(u):
				react(&"beside", u, u)  # (Opportunist)
				if _casting == 0 and _reacting == 0:
					_open_interrupt()
	return passed


# Whether another unit stands next to u: the moment a walk ends beside someone (react(&"beside"), a cheap gate).
func _beside(u: Unit) -> bool:
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var o := unit_at(u.cell + Vector2i(dx, dy))
			if o != null and o != u:
				return true
	return false


# u, having moved from `from` to `to`, drags along whoever it holds by a grip with tow (Hitch): up to
# that many tiles the same way, a tile at a time, stopping at anything in the way.
func _tow(u: Unit, from: Vector2i, to: Vector2i) -> void:
	var dir := Vector2(to - from).normalized()
	for o: Unit in units.values().duplicate():
		var a := held_by(o) if o != u else null
		if a == null or a.by != u:
			continue
		var n := roundi(o.stat(&"tow"))
		var start := Vector2(o.cell)
		for k in range(1, n + 1):
			var c := Vector2i((start + dir * k).round())
			if c == o.cell:
				continue
			if not on_map(c) or not move(o, c):
				break


# Those u holds in a grapple (held_by(): Drown, Hitch).
func holding(u: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for o: Unit in units.values():
		var a := held_by(o) if o != u else null
		if a and a.by == u:
			out.append(o)
	return out


# Any grapple u is in lets go, as holder or held: a forced move breaks it.
func _break_grips(u: Unit) -> void:
	var a := held_by(u)
	if a:
		_let_go(u, a.skill)
	for o in holding(u):
		_let_go(o, held_by(o).skill)


# A grip with tow lasts only its holder's turn: as u's side's turn ends, it lets go of those it holds so.
func _release_tows(u: Unit) -> void:
	for o: Unit in units.values().duplicate():
		var a := held_by(o) if o != u else null
		if a and a.by == u and o.stat(&"tow") > 0.0:
			_let_go(o, a.skill)


# The grip holding u (a grapple: Drown's effects), or null.
func held_by(u: Unit) -> Unit.Applied:
	for e in u.timed:
		var a := u.timed[e]
		if a.lasting and a.skill and a.skill.holds():
			return a
	return null


# What trying to break free costs u in movement: 1 + its holder's mod in the grip's stat tiles (at
# least 1); 0 when nothing holds it.
func escape_cost(u: Unit) -> float:
	var a := held_by(u)
	if a == null:
		return 0.0
	return float(maxi(1 + a.by.mod(a.skill.stat(), a.by.skill_tags(a.skill)), 1)) if a.by else 1.0


# Held, u tries to move away from its holder: it spends escape_cost() movement, then d20 + its mod in
# the grip's stat against its holder's (the holder keeps it on a tie). Won, the grip's gone and it
# walks on with what movement it has left. A holder that's fallen, or isn't beside it, has let go.
func _break_free(u: Unit) -> bool:
	var a := held_by(u)
	var by := a.by
	var s := a.skill
	if not by or not by.is_alive() or not _within_grip(by, u):
		_let_go(u, s)
		return true
	var cost := escape_cost(u)
	if u.move_left() < cost - 0.0001:
		return false
	u.walked(0, cost)
	var vs := check(u, s.stat(), by, s.stat(), {role = &"defensive", tags = by.skill_tags(s), ties = false})  # the holder wins ties
	struggled.emit(u, by, vs.mine.total, vs.theirs.total)
	if vs.won:
		_let_go(u, s)
		return true
	return false


# The walk toward `dest`: {line, path, costs, blocker} - the straight line, the tiles kept, what each
# cost, and the unit that stopped it short, if one did (it couldn't stand on its tile, or couldn't pay to
# pass it). Leaving a tile costs its exit, entering costs its enter (plus the unit's move_cost effects
# for that ground), and moving through another unit costs pass_cost(). Stops where movement or AP
# runs out, before a hole, short of other units (they can be passed, not stood on), and on a trap.
# Short by a fraction, net luck can squeeze one more tile in - but never luckily onto ground the
# unit doesn't know is bad.
# `expected` gives the walk as `u` sees it coming: ground it can't make out counts as plain, units it
# can't locate aren't in the way, and it is planned() (the rng left as it was: the real walk takes this line).
# Whether u goes ahead with walking to dest: the way it expects to go (walk() `expected`) and what it believes that costs it
# (CertainDeath.walk_loss()); believed fatal, the wis check (CertainDeath.gate()). The player's walks and the AI's (its orders too) alike.
func _dares_walk(u: Unit, dest: Vector2i) -> bool:
	Unit.begin_read()  # (weighing only: each unit's effects found once for the walk's reads)
	var path: Array = walk(u, dest, true).path
	var loss := death.walk_loss(u, path) if not path.is_empty() else 0.0
	Unit.end_read()
	if path.is_empty() or (loss <= 0.0 and CertainDeath.dread(u) <= 0):
		return true  # (no loss: believed fatal only by one Dread convinced)
	return death.gate(u, loss, loss, [u.name, u.cell, dest, "walk"])


func walk(u: Unit, dest: Vector2i, expected := false) -> Dictionary:
	return planned(_walk.bind(u, dest, true)) if expected else _walk(u, dest, false)


func _walk(u: Unit, dest: Vector2i, expected: bool) -> Dictionary:
	_lure_open()
	var ground := func(c: Vector2i) -> Terrain:
		return terrain(c) if not expected or _tile_read(u, c).net >= 0 else PLAIN
	var in_way := func(c: Vector2i) -> Unit:
		var o := unit_at(c)
		return o if o and o != u and (not expected or _located(u, o)) else null
	var blocked := func(c: Vector2i) -> bool:
		return in_way.call(c) != null
	var path: Array[Vector2i] = []
	var costs: Array[float] = []
	var blocker: Unit = null
	var bag := {}  # its steps' hooks' scratch (Behaviour.step_cost()); kept on the unit as it walks (Unit.tally)
	var squeezed := 0  # the step (1 the first) luck squeezed in, 0 none: travel() signs it
	var left := u.move_left() - escape_cost(u)
	if held_by(u) and not expected:
		left = 0.0  # held: travel() breaks it free first
	if u.resting or u.panicked():
		left = minf(left, float(maxi(maxi(u.meander(), u.rest_move()) - u.steps, 0)))  # committed to resting (a rest skill used): it walks no further than still() allows
	var ln := route(u, dest, line(u.cell, dest, u.luck, u))  # the straight line, bent round what it knows is bad (route())
	var from: Terrain = ground.call(u.cell)
	for c in ln:
		if not on_map(c) or left <= 0.0001:
			break
		var t: Terrain = ground.call(c)
		var other: Unit = in_way.call(c)
		var cost := stride(u, path[-1] if not path.is_empty() else u.cell, c, from, t, bag, other, expected)
		if cost > left + 0.0001:
			var unknown_bad := t.worth() < 0 and not _tile_read(u, c).known_bad()
			if Luck.settle(left / cost, u.luck, not unknown_bad, false) < 1:
				if other and cost - pass_cost(u, other) <= left + 0.0001:
					blocker = other  # it could have paid for the ground, not for getting past
				break
			cost = left  # squeezed in on what was left
			squeezed = path.size() + 1
		left -= cost
		costs.append(cost)
		path.append(c)
		from = t
		if t.is_trap() and not blocked.call(c) and not u.passes_by(t, path.size()):
			break  # stepped on a trap
	while not path.is_empty() and blocked.call(path[-1]):  # units can be passed, not stood on
		blocker = in_way.call(path[-1])
		path.pop_back()
		costs.pop_back()
	_lure_close()
	return {line = ln, path = path, costs = costs, blocker = blocker, bag = bag, squeezed = squeezed}


# What one step of u's costs in movement, from tile `prev` (ground `from`) onto c (ground `t`) with `other`
# in the way: the one price walk() pays, the HUD's reach and preview show and route() weighs, so they
# can't disagree. Entering and leaving the ground, wading, obstruction, its passives' step_cost() hooks
# (Peel; `bag` is their scratch for the walk so far) and moving through the unit in the way.
func stride(u: Unit, prev: Vector2i, c: Vector2i, from: Terrain, t: Terrain, bag: Dictionary, other: Unit, expected := false) -> float:
	var cost := _cost(u, from, t) * wading(u, c, expected) + mark_cost(u, c, expected) + obstruction(u, c, expected) + lure_cost(u, c)
	for h in u.hooks():
		cost = h[0].step_cost(self, u, h[1], prev, c, cost, bag)  # Peel
	return cost + (pass_cost(u, other) if other else 0.0)


# The ground u makes out on c: what's there, or plain where it can't make it out: hidden, or (sight on) ground its
# side has never seen (explored[side], filled from u's own sight as it plans; the fog of war's memory).
func known_ground(u: Unit, c: Vector2i) -> Terrain:
	if sight:
		if _marked_at.get(u) != u.cell:
			_mark_seen(u)
		if not explored[u.faction].has(c):
			return PLAIN
	return terrain(c) if _tile_read(u, c).net >= 0 else PLAIN


# u's sight from where it stands joins its side's explored ground (once per cell it plans from; one disc, not the side's).
func _mark_seen(u: Unit, from := u.cell) -> void:
	_marked_at[u] = from
	var seen: Dictionary = explored.get_or_add(u.faction, {})
	var at := Vector2(from)
	var reach := perception_range(u)
	for c in cells_near(from, reach):
		if Vector2(c).distance_to(at) <= reach + 0.0001:
			seen[c] = true


# Whether u can place unit o where it stands (read(u, o).located()), for a planner: in a stretch (Unit.begin_read()) kept for it while neither
# has moved (a walk asks of every unit along its line, and the walks of every candidate tile after it ask the same again).
func _located(u: Unit, o: Unit) -> bool:
	if Unit.reading <= 0:
		return read(u, o).located()
	if _seen_epoch != Unit._epoch or _seen_by != u or _seen_at != u.cell:
		_seen.clear()
		_seen_epoch = Unit._epoch
		_seen_by = u
		_seen_at = u.cell
	var kept: Variant = _seen.get(o)
	if kept != null and kept[0] == o.cell:
		return kept[1]
	var out := read(u, o).located()
	_seen[o] = [o.cell, out]
	return out


# u's read of tile c, for a planner (route(), reckon_reach()): in a stretch (Unit.begin_read()) the same read is kept for
# the stretch, while u stands where it did, so the eight routes of one approach read each tile once. Callers don't change it.
func _tile_read(u: Unit, c: Vector2i) -> Read:
	if Unit.reading <= 0:
		return read(u, c)
	if _tiles_epoch != Unit._epoch or _tiles_by != u or _tiles_at != u.cell:
		_tiles.clear()
		_tiles_epoch = Unit._epoch
		_tiles_by = u
		_tiles_at = u.cell
	var r: Read = _tiles.get(c)
	if r == null:
		r = read(u, c)
		_tiles[c] = r
	return r


# How many hazard estimates u can make a turn: its int mod and its foresight stat (Effect: skills and
# items raise it). Below 0 it plans as if the way were safe: no "?" on the HUD's forecast (HUD.drain()),
# and its route isn't steered round what it knows is bad (route()).
func foresight_allowance(u: Unit) -> int:
	return u.mod(&"intelligence") + roundi(u.stat(&"foresight"))


# What stepping onto c would cost u that an observer reading it as `r` can foresee, by pool (&"hp",
# &"ap"): the one estimate behind the HUD's forecast (HUD.hazard()) and what route() steers by. A known
# trap's dice (times x the average + bonus) and its wounds; the effects ordinary ground it has read
# puts on whoever steps there (afflicts); and fire on the tile (1d8 + its setter's wis mod, at least 1:
# flame(), plainly visible to everyone). Effects that last count each tick they take HP: a bleed (dice
# average + the setter's mod, at least 1, else its amount: _bleed()) and poison (amount x max HP) every
# turn of their length; winded takes AP once. All before mitigation, as a hit isn't rolled. {}: nothing
# foreseen. Only what `r` makes out counts: an unseen trap or ground it can't read owes nothing.
# `nth`, when c is the nth tile of a walk (1 on), adds the toll of u's own per_tile effects (Footsore) for it,
# as _toll() takes it, Meander's wards included (`tolls` false: not - route() leaves out what every tile owes
# alike), and leaves out the trap and the ground's afflicts that standing still (Meander: passes_by()) passes
# by, as travel() does; 0, c on no walk: none of that. `ends`: c is where the walk ends, so what the ground
# puts on whoever ends its turn there (at_end: Magic Stew) counts too.
func hazard(u: Unit, c: Vector2i, r: Read, nth := 0, ends := false, tolls := true) -> Dictionary:
	var out := {}
	if nth > 0 and tolls:
		for e: Effect in u.timed.keys():
			if e.stat == "per_tile" and not u.wards(u.timed[e].rank, nth):
				_owe(out, &"hp", e.amount * (u.timed[e].rank if e.per_rank else 1.0) * u.timed[e].scale)
	var t := terrain(c)
	var by: Unit = null
	var passed := nth > 0 and u.passes_by(t, nth)  # standing still, it walks over the ground without touching it
	if r.trap == true and not passed:
		_owe(out, &"hp", t.times * t.dice.x * (t.dice.y + 1) / 2.0 + t.bonus)
		by = snares[c].by if c in snares and is_instance_valid(snares[c].by) else null
		for e in t.wounds:
			_owe_wound(out, u, e, maxi(t.wound_turns, 1), t.level, by)
	if r.net >= 0 and not passed:
		for l in Mirage.mirages(self, c):  # an illusion's blow as far as the walker still takes it for one (F234)
			var share := Mirage.weight(u, c, l)
			if share > 0.0 and l.terrain.is_trap():
				_owe(out, &"hp", share * (l.terrain.times * l.terrain.dice.x * (l.terrain.dice.y + 1) / 2.0 + l.terrain.bonus))
	for e in r.afflicts if not passed else ([] as Array[Effect]):  # what ordinary ground does to whoever steps on it, for its turns
		_owe_wound(out, u, e, maxi(e.turns if e.turns else t.turns, 1), 1, null)  # (travel() puts them on at rank 1)
	for e in r.at_end if ends else ([] as Array[Effect]):  # and to whoever ends its turn there (end_turn(): the tick takes that turn)
		_owe_wound(out, u, e, maxi(e.turns if e.turns else t.turns, 1), 1, null)
	if ends:  # and what the live sources whose signal reaches it put on it (Power Siphon), as likely as it fails to weather it (siphon_fail(): the check end_turn() rolls)
		var fail := siphon_fail(u, c)
		for e in circuit_ends(c):
			_owe_wound(out, u, e, 1, 1, null, fail)
	for m: Mark in r.marks:  # what the marks it knows of would put on it
		if m.on == &"enter" and m.hits(u):
			for e in m.effects:
				_owe_wound(out, u, e, maxi(e.turns if e.turns else m.effect_turns, 1), m.rank, m.by if is_instance_valid(m.by) else null)
	if c in flames:
		_owe(out, &"hp", maxf(4.5 + flames[c].bonus, 1.0))
	if ends and r.net >= 0 and not u.has_tag(&"floating") and not u.has_tag(&"flight") and gives_way(c):  # a bridge on its last unpowered round: it ends its walk on what is about to break over void
		_owe(out, &"hp", float(u.hp))
	return out


# The HP the wounds on u will take as its turn ends, before any blow: each bleed (not one put on this turn: _bleed()) and its poison, all before mitigation, as hazard(). For
# CertainDeath (what u believes it will lose), so a unit bleeding out sees its death coming.
func ticking(u: Unit) -> float:
	var out := {}
	for e: Effect in u.timed:
		if e.stat == "bleed" and u.timed[e].since != turns_begun:
			_wound(out, u, e, 1, u.timed[e].rank, u.timed[e].by)
	_owe(out, &"hp", u.stat(&"poison") * u.max_hp)
	return float(out.get(&"hp", 0.0))


# The medium Constitution check u weathers its circuit's at_end with on c, its options (the highest source rank the penalty: Power Siphon).
func _weather(c: Vector2i) -> Dictionary:
	return {"penalty": signal_rank(c), "tiles": 1}


# The chance u fails to weather what the live sources feeding c put on whoever ends a turn there: 1 - the odds of the one check end_turn() rolls
# (odds(): the same sides), so the AI and the forecast weigh a siphon by how likely it lands, not as a sure loss. 0 where no source feeds c.
func siphon_fail(u: Unit, c: Vector2i) -> float:
	return 0.0 if circuit_ends(c).is_empty() else 1.0 - Battle.odds(u, &"constitution", null, Difficulty.dc(&"medium"), _weather(c))


# `chance`: the share of its cost owed (it may not land: a Con check to weather it).
func _owe_wound(out: Dictionary, u: Unit, e: Effect, ticks: int, level: int, by: Unit, chance := 1.0) -> void:
	var was := out.duplicate()
	_wound(out, u, e, ticks, level, by)
	if chance < 1.0:
		for k in out:
			out[k] = was.get(k, 0.0) + (out[k] - was.get(k, 0.0)) * chance


func _wound(out: Dictionary, u: Unit, e: Effect, ticks: int, level: int, by: Unit) -> void:
	match e.stat:
		"bleed":
			_owe(out, &"hp", ticks * maxf(((e.dice.x * (e.dice.y + 1) / 2.0 + (by.mod(e.dice_mod) if by and e.dice_mod else 0)) if e.dice != Vector2i.ZERO else e.amount), 1.0))
		"poison":
			_owe(out, &"hp", ticks * e.amount * (level if e.per_rank else 1) * u.max_hp)
		"winded":
			_owe(out, &"ap", e.amount * (level if e.per_rank else 1))
		"power_siphon":  # its HP share, less what the Power it gives is worth to a unit with a Power reserve (room left, siphon_power_hp each)
			var gain := mini(maxi(roundi(e.amount * u.max_energy), 1), u.max_energy - u.energy) if u.powered() else 0
			_owe(out, &"hp", maxf(roundf(e.amount * u.max_hp), 1.0) - gain * AiTuning.current().siphon_power_hp)


func _owe(out: Dictionary, key: StringName, n: float) -> void:
	if n > 0.0:
		out[key] = out.get(key, 0.0) + n


# What a hazard() weighs against the way round, in movement: HAZARD_TILES a point of HP, 1 a point of
# anything else. A known trap, detrimental ground or `bad` (a known mark that would harm the walker:
# Mark.harms()) counts at least a tile, whatever the estimate says - but not a trap `passed` by (Meander) - and
# a tile it suspects something of (Read.hint) at least SUSPECT_TILES, if `wary` (a walk goes only by what it
# knows; the AI choosing where to head is wary too: route()'s price). A tile it has `doubt` stacks of suspicion of
# and still can't make out (r.net below 0, hint or none: told of it, say) is wary of by SUSPECT_TILES a stack, up to SUSPECT_STACKS.
func dread(owed: Dictionary, r: Read, bad := false, passed := false, wary := false, doubt := 0) -> float:
	var n := 0.0
	for key in owed:
		n += owed[key] * (HAZARD_TILES if key == &"hp" else 1.0)
	if (r.known_bad() and not (passed and r.trap == true)) or bad:
		n = maxf(n, 1.0)
	if wary and r.hint != "":
		n = maxf(n, SUSPECT_TILES)
	if wary and doubt > 0 and r.net < 0:
		n = maxf(n, SUSPECT_TILES * mini(doubt, SUSPECT_STACKS))
	return n


# The walk's tiles: the straight line `ln` from u to dest, or - when it crosses ground u knows to be
# harmful (a known trap, fire, ground it has read as bad or that afflicts: dread() above 0) - the way
# round it that's cheapest in movement plus dread, if that beats the line's own (a tie keeps the line:
# it only goes round when the way round costs about the same). Only what u knows steers it (read(), never
# the true map; unseen ground counts as plain, units it can't locate aren't in the way), and one with
# a negative foresight allowance plans optimistically, regardless of hazards. Costs come from stride(),
# which walk() pays too, so the plan and the walk can't disagree. Leaves the rng as it was.
# `price`, a Dictionary if given (`wary`: true in it also weighs ground it suspects something of, dread()), is filled with {cost}: what the tiles returned cost it in all (movement, units in the
# way included - stride()'s pass_cost() - plus dread, less what marks draw it): the AI's approach weighs
# the cells it might head for by it (AI._approach()), so it and the walk read one price.
func route(u: Unit, dest: Vector2i, ln: Array[Vector2i], price: Variant = null) -> Array[Vector2i]:
	Unit.begin_read()  # planning only: each unit's effects are found once (Unit._effects())
	_lure_open()
	var out := _route(u, dest, ln, price)
	_lure_close()
	Unit.end_read()
	return out


func _route(u: Unit, dest: Vector2i, ln: Array[Vector2i], price: Variant = null) -> Array[Vector2i]:
	var blind := foresight_allowance(u) < 0
	if (ln.size() < 2 or blind) and price == null:
		return ln
	var dreads := {}  # tile (and, for one that stands still, how far along: Meander passes ground by) -> its dread, read once
	var wards := u.meander()
	var wary: bool = price != null and price.get(&"wary", false)
	var unjudged := {&"on": false}  # (a lambda copies a plain variable) the AI's planning (a `price`) found hazards on the line but has no move guess left to judge them: it plans as if the way were safe
	var dread_of := func(c: Vector2i, nth: int) -> float:
		var key: Variant = c if wards <= 0 else [c, mini(nth, wards + 1)]
		if unjudged.on:
			return 0.0
		if key not in dreads:
			var r := _tile_read(u, c)
			dreads[key] = dread(hazard(u, c, r, nth if wards > 0 else 0, c == dest, false), r, r.marks.any(func(m: Mark): return m.harms(u)), wards > 0 and u.passes_by(terrain(c), nth), wary, u.suspects(c) if wary else 0)
			if Memories.any(u) and r.net < 0:  # ground it can't make out now, but remembers as harmful (F132)
				dreads[key] = maxf(dreads[key], Memories.dread(u, c))
		return dreads[key]
	var danger := 0.0
	var pulled := false  # a known helpful mark on the line's ground, or near enough to bend it
	var near_lo := Vector2i(mini(u.cell.x, dest.x), mini(u.cell.y, dest.y)) - Vector2i(STEER_MARGIN, STEER_MARGIN)
	var near_hi := Vector2i(maxi(u.cell.x, dest.x), maxi(u.cell.y, dest.y)) + Vector2i(STEER_MARGIN, STEER_MARGIN)
	for c in marks:
		if c.x >= near_lo.x and c.y >= near_lo.y and c.x <= near_hi.x and c.y <= near_hi.y and lure(u, c) > 0.0:
			pulled = true
			break
	for i in ln.size():
		danger += dread_of.call(ln[i], i + 1) if on_map(ln[i]) else 0.0
	if price != null and danger > 0.0 and not prediction.guess(u, Prediction.MOVE, [u.cell, dest], roundi(u.stat(&"foresight"))):  # the AI spends a move guess on a walk with hazards (the HUD's walk key: Prediction): none left, it can't judge them
		unjudged.on = true
		danger = 0.0
	var lo := Vector2i(mini(u.cell.x, dest.x), mini(u.cell.y, dest.y)) - Vector2i(STEER_MARGIN, STEER_MARGIN)
	var hi := Vector2i(maxi(u.cell.x, dest.x), maxi(u.cell.y, dest.y)) + Vector2i(STEER_MARGIN, STEER_MARGIN)
	var hops := _hops(u, lo, hi) if not blind and not portals.is_empty() else {}  # powered portals it knows of near the walk: entry -> exit, a free step
	var searching := (danger > 0.0 or pulled or not hops.is_empty()) and ln.size() >= 2 and not blind
	if not searching and price == null:
		return ln
	var grounds := {}
	var ground_of_known := func(c: Vector2i) -> Terrain:
		if c not in grounds:
			grounds[c] = known_ground(u, c)
		return grounds[c]
	var cost_of := func(prev: Vector2i, c: Vector2i, bag: Dictionary, nth: int) -> float:
		var other := unit_at(c)
		return maxf(stride(u, prev, c, ground_of_known.call(prev), ground_of_known.call(c), bag, other if other and other != u and _located(u, other) else null, true) + dread_of.call(c, nth) - lure(u, c), 0.0) \
				+ 0.00001 * Geometry2D.get_closest_point_to_segment(Vector2(c), Vector2(u.cell), Vector2(dest)).distance_to(Vector2(c))  # ties hug the line
	var bound := 0.0  # the line's own: movement and dread
	var bag := {}
	var prev := u.cell
	for i in ln.size():
		bound += cost_of.call(prev, ln[i], bag, i + 1) if on_map(ln[i]) else INF
		prev = ln[i]
	if price != null:
		price.cost = bound
	if not searching:
		return ln
	var best := {u.cell: 0.0}
	var came := {}
	var bags := {u.cell: {}}
	var depth := {u.cell: 0}  # tiles walked to reach each
	var hopped := {}  # the cells reached by a portal's hop
	var open: Array[Vector2i] = [u.cell]
	var done := {}
	while not open.is_empty():
		var at: Vector2i = open[0]
		for c in open:
			if best[c] < best[at]:
				at = c
		open.erase(at)
		if at == dest:
			break
		if at in done:
			continue
		done[at] = true
		if at in hops and hops[at] not in done and best[at] < best.get(hops[at], INF) - 0.000001:  # a powered portal: its pair is a free step on (travel()'s _cross())
			var out_at: Vector2i = hops[at]
			best[out_at] = best[at]
			came[out_at] = at
			bags[out_at] = bags[at].duplicate()
			depth[out_at] = depth[at]
			hopped[out_at] = true
			if out_at not in open:
				open.append(out_at)
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var c := at + Vector2i(dx, dy)
				if (dx == 0 and dy == 0) or c in done or not on_map(c) or c.x < lo.x or c.y < lo.y or c.x > hi.x or c.y > hi.y:
					continue
				var b: Dictionary = bags[at].duplicate()
				var g: float = best[at] + cost_of.call(at, c, b, depth[at] + 1)
				if g < bound - 0.001 and g < best.get(c, INF) - 0.000001:
					best[c] = g
					came[c] = at
					bags[c] = b
					depth[c] = depth[at] + 1
					if c not in open:
						open.append(c)
	if dest not in came or best[dest] >= bound - 0.001:
		return ln
	if price != null:
		price.cost = best[dest]
	var out: Array[Vector2i] = []
	var step := dest
	while step != u.cell:
		if step not in hopped:  # a hop's far end isn't walked: the entry's step carries it over (_cross()), or ends the walk on it (_portal())
			out.push_front(step)
		step = came[step]
	return out


# The powered Starways u knows of within the walk's box [lo, hi]: entry -> where stepping on it comes out (_exit_of()), for the
# portals whose pair lies in the box too. Known: it makes the ground out as a portal (known_ground(): unseen ground counts as plain).
func _hops(u: Unit, lo: Vector2i, hi: Vector2i) -> Dictionary:
	var out := {}
	for c: Vector2i in portals:
		if c.x < lo.x or c.y < lo.y or c.x > hi.x or c.y > hi.y:
			continue
		var to := _exit_of(u, c)
		if to != c and to.x >= lo.x and to.y >= lo.y and to.x <= hi.x and to.y <= hi.y and &"portal" in known_ground(u, c).tags:
			out[c] = to
	return out


# Extra movement for u to move through o's tile: o's size, less a share per point of dex mod - u's,
# and o's too if they're allies (it steps aside) - and per point of strength mod with Relay (u's,
# and an ally o's: it gives u a shove). Only Relay can take it below 0, a boost onward.
func pass_cost(u: Unit, o: Unit) -> float:
	if hollow(u, o):
		return 0.0  # an illusion it sees through: nothing there to pass
	var ally := o.faction == u.faction
	var off := PASS_SHARE * (u.mod(&"dexterity") + (o.mod(&"dexterity") if ally else 0))
	var relay := _relay(u) + (_relay(o) if ally else 0.0)
	var cost := o.stat(&"size") * (1.0 - off - relay)
	return cost if relay > 0.0 else maxf(cost, 0.0)


# Whether o is an illusion (a unit tagged illusion) that u sees right through: the caster's own side always does, any other
# unless o's trickery still fools it (Perception.fools(): its recon, less its suspicion). To u it has no substance: u passes
# through it at no cost (pass_cost()) and neither can hurt the other (_on_taking_hit()).
func hollow(u: Unit, o: Unit) -> bool:
	return &"illusion" in o.tags and (Faction.friends(u.faction, o.faction) or not Perception.fools(self, u, o))


# A caster that presents a kit (Perception.tips_off()) used a skill outside it: each viewer it fools that sees it do it grows suspicious.
func _tip_off(caster: Unit, skill: Skill, _at: Variant, _dealt: int) -> void:
	if caster.shows_skills.is_empty() or skill.hostile or skill in caster.shows_skills or &"subtle" in caster.skill_tags(skill):
		return
	for o: Unit in units.values():
		if o.is_alive() and Perception.tips_off(self, o, caster, skill):
			suspect(o, caster, IllusionTuning.current().tip_stacks)


# A projection's caster walked: its image goes the same way (ProjectionSpell.mirror()).
func _mirror(u: Unit, from: Vector2i, _path: Array[Vector2i]) -> void:
	var image := ProjectionSpell.of(self, u)
	if image != null and image != u:
		image.illusion.mirror(self, image, u.cell - from)


# An illusion is gone from the map and the battle before its spell runs out (a recast replaces it): as it fades, no fall to pay out.
func end_illusion(u: Unit) -> void:
	_fade(u)


# What entering c costs a foe u on top, within the reach of each lure (a unit with placate: its stat less the tuning's offset,
# in tiles) that still fools it: IllusionTuning.lure_cost, the most of them and not summed. One that sees through it, or its
# side, pays nothing (Blinthe's Beautiful Boy).
func lure_cost(u: Unit, c: Vector2i) -> float:
	if not u:
		return 0.0
	var tuning := IllusionTuning.current()
	for pair: Array in _lure_list():  # [lure, its reach in tiles], in the units' order
		var o: Unit = pair[0]
		if o != u and o.is_alive() and not hollow(u, o) and Command.tiles(o.cell, c) <= pair[1] - tuning.lure_reach_offset:
			return tuning.lure_cost
	return 0.0


# The units that lend placate and are alive, with their placate stat rounded, found once per search (_lure_open()/_lure_close(): walk, route,
# reckon_reach, plan_evasion price a stride tile by tile, and nothing a lure is made of changes meanwhile: a search only reads) and found
# afresh by each call outside one, so a lure that appears, dies or moves is never missed.
var _lures: Variant = null  # the scope's list; null outside one (or before its first stride)
var _lure_scopes := 0


func _lure_list() -> Array:
	if _lures != null:
		return _lures
	var out := []
	for o: Unit in units.values():
		if o.is_alive() and o.lends(&"placate"):
			out.append([o, roundi(o.stat(&"placate"))])
	if _lure_scopes > 0:
		_lures = out
	return out


func _lure_open() -> void:
	_lure_scopes += 1


func _lure_close() -> void:
	_lure_scopes -= 1
	if _lure_scopes <= 0:
		_lure_scopes = 0
		_lures = null


func _relay(u: Unit) -> float:
	return maxf(u.stat(&"relay"), 0.0)  # its Effect is per str mod (Relay): through its holder's modifiers (Modifiers.effect())


# --- Tile marks
# One-use tile effects laid by skills (Mark): a mark on a cell carries effects, a trigger and a lifetime.
# docs/plans/tile-marks.md. Traps stay Snares (they are the ground), fire stays Flames (damage rolled
# every time); disturbed earth is a Mark (earthwork()).

# Lays m on c, over any already there, and tells its side's units it's there (Mark.known).
func lay_mark(c: Vector2i, m: Mark) -> Mark:
	var st: Array = marks.get_or_add(c, [] as Array[Mark])
	for old: Mark in st.duplicate():
		if old.kind == m.kind and old.faction == m.faction:
			st.erase(old)  # laid again by its side: it's renewed, not doubled
	st.append(m)
	for o in members(m.faction):
		m.known[o] = true
	return m


func marks_at(c: Vector2i) -> Array[Mark]:
	var out: Array[Mark] = []
	out.assign(marks.get(c, []))
	return out


func has_mark(c: Vector2i, kind: StringName) -> bool:
	return marks_at(c).any(func(m: Mark): return m.kind == kind)


# The marks on c that o knows of: what its read of the tile makes out (Read.marks).
func known_marks(o: Unit, c: Vector2i) -> Array[Mark]:
	var out: Array[Mark] = []
	if c in marks:
		out.assign(read(o, c).marks)
	return out


func _drop_mark(c: Vector2i, m: Mark) -> void:
	var st: Array = marks.get(c, [])
	st.erase(m)
	if st.is_empty():
		marks.erase(c)


# Disturbed earth (Pray, to Vetruvis): its side's enemies wade through it, EARTHWORK_COST times the usual,
# for r of its side's turns. Not used up by those who cross it.
func earthwork(u: Unit, r: int) -> Mark:
	var m := Mark.new(&"earthwork", u)
	m.name = "Disturbed earth"
	m.who = &"foes"
	m.turns = r
	Unit.altered()
	m.uses = 0
	m.wade = EARTHWORK_COST
	m.tint = Color(0.55, 0.38, 0.2)
	return m


# u comes onto c (walking, travel(); placed, place()) or ends its turn there (end_turn()): each mark there
# set for that trigger that fits it goes off, putting its effects on u, and is used up if it's a one-off.
func _trigger(u: Unit, c: Vector2i, on: StringName) -> void:
	for m in marks_at(c):
		if m.on != on or not m.hits(u) or not u.is_alive() or (m.uses == 0 and m.effects.is_empty()):
			continue  # (what only makes the ground dear to cross - disturbed earth - has nothing to trigger)
		var from: Unit = m.by if is_instance_valid(m.by) else null
		for e in m.effects:
			var n := e.turns if e.turns else m.effect_turns
			var a := u.afflict(e, n + (1 if on == &"end" else 0), m.rank)  # one turn is until its turn ends; as it ends, that tick doesn't count
			a.total = n
			Unit.altered()
			a.by = from
			a.since = turns_begun
			drive(u, e, a)
		if m.uses > 0:
			m.uses -= 1
			if m.uses == 0:
				_drop_mark(c, m)
		marked.emit(c, u, m)


# What walking the tiles `passed` costs u for what hurts it by the tile: each of its per_tile effects
# takes its HP (as its damage tags, environmental if none) for each tile past what Meander passes by
# (Unit.wards(): the effect's rank is its level); `began` is the tiles it had walked before this walk.
func _toll(u: Unit, passed: Array[Vector2i], began: int) -> void:
	for e: Effect in u.timed.keys():
		if e.stat != "per_tile" or e not in u.timed:
			continue
		var a: Unit.Applied = u.timed[e]
		var each: float = e.amount * (a.rank if e.per_rank else 1.0) * a.scale
		var tags: Array[StringName] = e.tags if not e.tags.is_empty() else ([&"environmental"] as Array[StringName])
		for i in passed.size():
			if not u.is_alive():
				return
			if not u.wards(a.rank, i + 1, began):
				toll_paid.emit(u, u.hit(each, tags, a.by if is_instance_valid(a.by) else null))


# A trap goes off: most are revealed for good (Terrain.reveals), and it hits whoever stepped on it
# plus anyone in its blast, putting its wounds on them at its level (Snare: Bleeding). Units with Wary
# V (trap_power) make the traps they set off hit their enemies harder.
func spring(c: Vector2i, by: Unit) -> void:
	var t := terrain(c)
	if t.reveals:
		revealed[c] = true
	sprung.emit(c, by)
	var raw := roll(t.dice) * t.times + t.bonus
	for v in units_in(c, func(x: Unit) -> float: return INF if x == by else t.blast, Callable(), true):
		var boost := 1.0 + (by.stat(&"trap_power") if v.faction != by.faction else 0.0)
		react(&"hit", v, snares[c].by if c in snares and is_instance_valid(snares[c].by) else null)  # (no cast to swap)
		v.hit(raw * boost, t.damage_tags)
		for e in t.wounds:  # + 1 on its own turn, which doesn't count
			var a: Unit.Applied = v.afflict(e, t.wound_turns + (1 if v.faction == turn else 0), t.level)
			a.by = snares[c].by if c in snares else null
			a.since = turns_begun


# Movement to step from one tile onto the next: leaving costs `from`'s exit, entering costs `to`'s
# enter, plus the unit's move_cost effects for that ground (u may be null: terrain only), times
# wading().
func step(u: Unit, from: Vector2i, to: Vector2i) -> float:
	return _cost(u, terrain(from), terrain(to)) * wading(u, to) + mark_cost(u, to) + obstruction(u, to)


# Obstruct: what entering c costs u on top, for each foe of u beside c with Obstruct: the larger of half
# the size penalty of moving through that foe (pass_cost()) and half its con mod / 10, + 25% a rank.
# A foe that has lost its reactions (Jammed, helpless: Unit.reacts()) doesn't obstruct.
# Its allies pass freely. `expected`: only foes u can locate count (walk()).
func obstruction(u: Unit, c: Vector2i, expected := false) -> float:
	if not u:
		return 0.0
	var extra := 0.0
	for o: Unit in units.values():
		if o == u or not next_to(o.cell, c) or not o.is_alive() or Faction.friends(o.faction, u.faction):
			continue
		var n := o.stat(&"obstruct")
		if n <= 0.0 or not o.reacts() or (expected and not _located(u, o)):
			continue
		extra += maxf(0.5 * maxf(pass_cost(u, o), 0.0), 0.5 * o.mod(&"constitution") / 10.0) * (1.0 + 0.25 * n)
	return extra


# What a known helpful mark on c (Mark.helps(): Charge!) takes off stepping onto it, in movement: HELP_PULL,
# once however many there are. What route() and the AI's approach weigh; never what the walk pays.
func lure(u: Unit, c: Vector2i) -> float:
	if c not in marks or u == null:
		return 0.0
	return HELP_PULL if known_marks(u, c).any(func(m: Mark): return m.helps(u)) else 0.0


# What the marks on c make entering it cost u, as a multiplier (wading(): disturbed earth, Pray to Vetruvis,
# costs its side's enemies EARTHWORK_COST times as much) and as movement more (mark_cost(): Routed!), on
# top of whatever the ground and u's effects already make it cost. `expected`: only the marks u knows.
func wading(u: Unit, c: Vector2i, expected := false) -> float:
	var n := 1.0
	for m in _marks_for(u, c, expected):
		n *= m.wade
	return n


func mark_cost(u: Unit, c: Vector2i, expected := false) -> float:
	var n := 0.0
	for m in _marks_for(u, c, expected):
		n += m.cost
	return n


# The entry marks on c that trigger on u: all of them, or (expected) the ones it knows are there.
func _marks_for(u: Unit, c: Vector2i, expected: bool) -> Array[Mark]:
	var out: Array[Mark] = []
	if not u or c not in marks:
		return out
	for m: Mark in (known_marks(u, c) if expected else marks_at(c)):
		if m.on == &"enter" and m.hits(u):
			out.append(m)
	return out


func _cost(u: Unit, from: Terrain, to: Terrain) -> float:
	if u and u.has_tag(&"flight"):  # aloft (Hollow Bones): the ground below costs nothing to leave, 1 to enter, nothing drags
		return maxf(1.0 + u.stat(&"move_cost", to.tags), 0.0)
	if u and &"void" in to.tags and u.has_tag(&"floating"):  # void bears a floater up (Floaty): 1 to enter, as firm ground; a walker pays its 99
		return maxf(from.exit + 1.0 + u.stat(&"move_cost", to.tags), 0.0)
	var swims := u != null and to.depth > 0 and u.has_tag(&"aquatic")  # water is plain going to the aquatic: 1 to enter, nothing dragging (a Pike)
	var cost := maxf(from.exit + (1.0 if swims else to.enter + to.drag) + (u.stat(&"move_cost", to.tags) if u else 0.0), 0.0)
	if u and u.form and &"tunneler" in FORMS[u.form][2] and to.tags.any(func(t: StringName): return t in TUNNELS):
		cost = maxf(cost / maxi(u.form_rank, 1), minf(cost, 1.0))  # a mole: stone and dirt's cost cut by its rank, to 1
	return cost


# The straight line from a to b as ceil(distance) distinct tiles, each the one nearest its point
# on the line (never one already passed). Equally near tiles go through contest(): better and
# cheaper ground (entering and leaving it) for the lucky, worse for the unlucky, a coin at luck 0.
func line(a: Vector2i, b: Vector2i, luck: int, u: Unit = null) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var n := ceili(Vector2(a).distance_to(Vector2(b)) - 0.0001)
	var s := signi(luck)
	for k in range(1, n):
		var p := Vector2(a).lerp(Vector2(b), float(k) / n)
		var near := []
		for x in [floori(p.x), ceili(p.x)]:
			for y in [floori(p.y), ceili(p.y)]:
				var c := Vector2i(x, y)
				if c not in near and c != a and c != b and c not in path:
					near.append(c)
		if near.is_empty():
			near = [Vector2i(p.round())]
		var prev: Vector2i = path.back() if path else a
		path.append(contest(near, [
			func(c: Vector2i) -> float: return -snappedf(Vector2(c).distance_to(p), 0.0001),
			func(c: Vector2i) -> int: return int(on_map(c)),
			func(c: Vector2i) -> int: return s * terrain(c).worth(),
			func(c: Vector2i) -> float: return -s * (step(u, prev, c) + terrain(c).exit),
		])[0])
	if n > 0:
		path.append(b)
	return path


func on_map(c: Vector2i) -> bool:
	return map.get_cell_source_id(c) != -1


# Whether u could stand on c, put down there (a jump's landing: Behaviours/jump.gd): on the map and not void, unless it
# floats or flies (_cost()). `fall` (the player's unrestricted click on a landing): void will do, the unit means to fall. Who
# stands there already is the caller's to ask. No unit lands on void otherwise (the AI never passes fall).
func footing(u: Unit, c: Vector2i, fall := false) -> bool:
	return on_map(c) and (fall or &"void" not in terrain(c).tags or u.has_tag(&"floating") or u.has_tag(&"flight"))


# The tiles on the map within r + 0.5 of c: every tile within r by either measure (as the crow flies,
# or Command.tiles()' rounded one), for the caller to narrow by its own. Only the box around c is
# walked, clipped to the map's used rect, so the work is the area's, not the map's (the Meadows' plane
# grows as the party explores). "The tiles within so many of here" goes through this, never a loop over
# map.get_used_cells().
func cells_near(c: Vector2i, r: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if r < 0.0:
		return out
	var n := ceili(r) + 1
	var box := Rect2i(c - Vector2i(n, n), Vector2i(2 * n + 1, 2 * n + 1)).intersection(map.get_used_rect())
	for x in range(box.position.x, box.end.x):
		for y in range(box.position.y, box.end.y):
			var at := Vector2i(x, y)
			if Vector2(at).distance_to(Vector2(c)) <= r + 0.5 and map.get_cell_source_id(at) != -1:
				out.append(at)
	return out


# What whoever's on c deals with: its top layer, composed with each beneath while the one above passes
# (Leaves over glass over grass) - or its ground alone, bare. Cached until the stack changes.
func terrain(c: Vector2i) -> Terrain:
	if layers.get(c, []).is_empty():
		return ground_of(c)
	if c not in _views:
		_views[c] = _compose(c)
	return _views[c]


# --- Light from the ground (docs/plans/wt2-dress.md; tileparts 2.3: one tag drives visuals and rules)
# Ground whose view carries the light tag (a Glow ?? part implies it; a layer may lay it) sheds glare: a light Zone (Perception's light
# concealment kind: "a glare that hurts to look at") of its Terrain.level (at least 1), radiated as signal is (radiate(): a level a tile
# less each tile out). It is the ground's, no side's: it never wears off, and goes when the ground does. The Ground layer draws the
# same tag as a glow (tiles.d/20-dress.json). No shipped map has light ground.

# c's ground or layers changed: its light is looked at again, and the glare redrawn only when it changed.
func _relight(c: Vector2i) -> void:
	var t := terrain(c)
	var p := maxi(t.level, 1) if &"light" in t.tags else 0
	if p == _lit.get(c, 0):
		return
	if p > 0:
		_lit[c] = p
	else:
		_lit.erase(c)
	if light_zone == null:
		light_zone = Zone.new(&"light", {} as Dictionary[Vector2i, int], 1 << 30, null)
	var levels: Dictionary[Vector2i, int] = {}
	var field := radiate(_lit)
	for at: Vector2i in field:
		if field[at][0] > 0 and on_map(at):
			levels[at] = field[at][0]
	light_zone.levels = levels
	if levels.is_empty():
		zones.erase(light_zone)
	elif light_zone not in zones:
		zones.append(light_zone)


# The map as its scene painted it: light ground found once, by the tiles that carry a light terrain (no whole-map loop), and any layer's.
func _light_scene() -> void:
	var ts := map.tile_set
	for n in ts.get_source_count() if ts else 0:
		var id := ts.get_source_id(n)
		var src := ts.get_source(id) as TileSetAtlasSource
		if src == null:
			continue
		for i in src.get_tiles_count():
			var at := src.get_tile_id(i)
			for k in src.get_alternative_tiles_count(at):
				var alt := src.get_alternative_tile_id(at, k)
				var t: Terrain = src.get_tile_data(at, alt).get_custom_data("terrain")
				if t != null and &"light" in t.tags:
					for c in map.get_used_cells_by_id(id, at, alt):
						_relight(c)
	for c in layers:
		_relight(c)


# The tile beneath every layer: a trap laid in it, else what the map paints.
func ground_of(c: Vector2i) -> Terrain:
	if c in snares:
		return snares[c].terrain
	var d := map.get_cell_tile_data(c)
	var t: Terrain = d.get_custom_data("terrain") if d else null
	return t if t else PLAIN


# --- Tile stacks
# A cell's ground (ground_of()) with layers laid on top: leaves, glass, starpanes, startiles. A unit
# deals with the top layer; one that passes (Leaves; an overlay starpane) lets the one beneath act too,
# and so on down to the ground. Damage reaching a tile makes its layers react (expose()).

func lay_layer(c: Vector2i, t: Terrain, through := t.passes) -> Layer:
	var l := Layer.new(t, through)
	layers.get_or_add(c, []).push_front(l)
	_register(c, t)
	_restack(c)
	return l


# An illusion laid as ground at c (Mirage): a layer of `t` (tagged illusion) that its caster's side `by` sees through. `rank`: the trickery it
# carries (0: the terrain's level); `turns`: of its caster's side's turns it holds (0, or no caster: it lasts).
func lay_mirage(c: Vector2i, t: Terrain, by: Unit = null, rank := 0, turns := 0) -> Layer:
	var l := lay_layer(c, t, true)
	l.by = by
	l.faction = by.faction if by else null
	l.rank = rank if rank > 0 else maxi(t.level, 1)
	l.turns = turns
	Unit.altered()
	return l


# A star tile an astral skill lays at c for `by` (Starbuilding: Behaviours/star_place.gd): an overlay over ground, on its
# own over void (it bridges it). It seals `points` + `share` of max of `by`'s Power until this layer is destroyed (broken,
# cracked or lifted: Unit.seal(), its source the layer still being what was laid); `lapse` rounds unpowered it breaks
# (_repair_tiles()); `power` is its rank as a signal source and charges it to match (a generator: a fifth of capacity a rank).
func lay_star(c: Vector2i, t: Terrain, by: Unit, points := 0, share := 0.0, lapse := 0, power := 0) -> Layer:
	var l := lay_layer(c, t, _overlays(c, t))
	l.lapse = lapse
	l.brittle = true
	if power > 0 and t.power_rank > 0:
		l.power = power
		charge[c] = mini(ceili(float(STAR_CAPACITY) * power / 5.0), STAR_CAPACITY)
	var pool: Variant = by.power_pool()
	if pool != null and (points > 0 or share > 0.0):
		by.seal(pool, points, func() -> bool: return l in layers.get(c, []) and l.terrain == t, share)
	return l


# Whether t laid at c is an overlay on what's there: not over void, which a star tile bridges on its own.
func _overlays(c: Vector2i, t: Terrain) -> bool:
	return t.passes and &"void" not in ground_of(c).tags


# Whether c holds star flooring or wiring (a layer tagged star).
func has_star(c: Vector2i) -> bool:
	return layers.get(c, []).any(func(l: Layer): return &"star" in l.terrain.tags)


# Whether c is a star tile the signal reaches: what Starbridge joins and a Starway needs.
func powered_star(c: Vector2i) -> bool:
	return has_star(c) and signal_at(c) >= 0


# Rounds of dark a startile at c has left before it lapses and breaks (_repair_tiles()); -1: none does (nothing lapsing there,
# or the signal reaches it: it would start over).
func lapse_left(c: Vector2i) -> int:
	if signal_at(c) >= 0:
		return -1
	var left := -1
	for l: Layer in layers.get(c, []):
		if l.lapse > 0:
			left = l.lapse - l.dark if left < 0 else mini(left, l.lapse - l.dark)
	return left


# Whether c's footing is about to give way over void: a lapsing star tile on its last round of dark, nothing but void beneath it.
func gives_way(c: Vector2i) -> bool:
	return lapse_left(c) in [0, 1] and &"void" in ground_of(c).tags


# Rounds before the Stardust at c is a startile again (signal reaching it); -1: none regrows there, or no signal does.
func regrow_left(c: Vector2i) -> int:
	if signal_near(c) < 0:
		return -1
	for l: Layer in layers.get(c, []):
		if l.terrain.regrows and l.terrain.repairs_into != "":
			return maxi((l.repair_goal if l.repair_goal > 0 else maxi(signal_near(c), 1)) - l.repairing, 1)
	return -1


func top_layer(c: Vector2i) -> Layer:
	var st: Array = layers.get(c, [])
	return st[0] if not st.is_empty() else null


# The layers whoever's on c deals with: the top, and each beneath while the one above passes.
func reached(c: Vector2i) -> Array[Layer]:
	var out: Array[Layer] = []
	for l: Layer in layers.get(c, []):
		out.append(l)
		if not l.passes:
			break
	return out


# The ground beneath c's layers counts too: every layer down to it passes.
func reaches_ground(c: Vector2i) -> bool:
	var r := reached(c)
	return r.size() == layers.get(c, []).size() and (r.is_empty() or r[-1].passes)


# The deepest thing reached decides what's underfoot; the passing layers above add their drag, exits,
# tags and effects, and the top lends its name.
func _compose(c: Vector2i) -> Terrain:
	var chain: Array[Terrain] = []
	for l in reached(c):
		chain.append(l.terrain)
	if reaches_ground(c):
		chain.append(ground_of(c))
	if chain.size() == 1:
		return chain[0]
	var v: Terrain = chain[-1].duplicate()
	v.douses = chain.any(func(t: Terrain): return t.douses)
	v.tags = v.tags.duplicate()
	v.effects = v.effects.duplicate()
	v.afflicts = v.afflicts.duplicate()
	v.at_end = v.at_end.duplicate()
	v.name = chain[0].name
	for k in range(chain.size() - 2, -1, -1):
		var t: Terrain = chain[k]
		v.drag += t.drag
		v.exit += t.exit
		v.depth += t.depth
		for tag in t.tags:
			if tag not in v.tags:
				v.tags.append(tag)
		v.effects.append_array(t.effects)
		v.afflicts.append_array(t.afflicts)
		v.at_end.append_array(t.at_end)
		v.level = maxi(v.level, t.level)
		if t.save_stat != &"":  # a layer's save, over the ground's (Brainfog)
			v.save_stat = t.save_stat
			v.save_diff = t.save_diff
	return v


# The tile c's layers changed: its view is made again, and whoever stands on it takes the new ground (the one "tile under a
# unit changed" hook: breaking, lifting, laying, mending); standing on void without floating or flying, it falls.
func _restack(c: Vector2i) -> void:
	_views.erase(c)
	_relight(c)
	painted.emit(c)
	var u := unit_at(c)
	if u:
		u.footing = terrain(c)
		u.ground = u.footing.tags
		if u.is_alive() and not footing(u, c):  # the ground under it became void (a bridge broke or lapsed): it falls as if at 0 HP
			u.slay()


# Starpanes and startiles keep the lattice's books (panes, starpower) as they're laid and lost.
func _register(c: Vector2i, t: Terrain) -> void:
	_layer_ver += 1
	if t.pane:
		panes[c] = true
	if t.source and c not in charge:
		starpower[c] = 0.0
		charge[c] = 0


func _unregister(c: Vector2i, t: Terrain) -> void:
	_layer_ver += 1
	if t.pane:
		panes.erase(c)
	if t.source:
		starpower.erase(c)
		charge.erase(c)
	if &"portal" in t.tags and c in portals:
		portals.erase(portals[c])  # the pair is gone with either end
		portals.erase(c)


# A brittle layer breaks into what it leaves (a startile: a cracked startile, then Stardust), or is gone. What's then under
# a unit on it is settled by _restack().
func break_layer(c: Vector2i, l: Layer, by: Unit = null) -> void:
	var was := l.terrain
	_unregister(c, was)
	if was.breaks_into:
		l.terrain = was.breaks_into
		l.repairing = 0
		l.repair_goal = 0
		if l.terrain.regrows:
			l.passes = true  # dust bears nothing: over void, the void shows (the unit on it falls: _restack())
		_register(c, l.terrain)
	else:
		layers[c].erase(l)
	_restack(c)
	layer_broke.emit(c, was, by)


func _lift(c: Vector2i, l: Layer, why: StringName) -> void:
	_unregister(c, l.terrain)
	layers[c].erase(l)
	_restack(c)
	layer_lifted.emit(c, l.terrain, why)


# Damage reaching a tile - aimed at it, over an area, or at whoever's on it - reaches its layers through
# those that pass: brittle ones break to blunt, flammable ones burn away to fire (setting the tile
# alight), windswept ones blow away to wind. A unit on a layer that gave way drops onto what's left.
# True if anything changed.
func expose(c: Vector2i, tags: Array[StringName], by: Unit = null) -> bool:
	var hit := Tags.expand(tags)
	var changed := false
	Mirage.struck(self, c, by)  # a blow goes right through an illusion on the tile
	for l in reached(c):
		var t := l.terrain
		if (t.brittle or l.brittle) and &"blunt" in hit:
			break_layer(c, l, by)
		elif t.flammable and &"fire" in hit:
			_lift(c, l, &"fire")
			if by:
				flames[c] = Flame.new(by, 2)
		elif t.windswept and &"wind" in hit:
			_lift(c, l, &"wind")
		else:
			continue
		changed = true
	var u := unit_at(c)
	if changed and u and u.is_alive():
		_drop(u)
	return changed


# u lands on what's now beneath it: that ground takes it as if it had stepped in.
func _drop(u: Unit) -> void:
	var t := terrain(u.cell)
	ground_afflicts(u, t)
	if t.is_trap():
		spring(u.cell, u)


# What's beneath c can't be made out: its top layer obscures (Leaves), and nobody stands on it.
func obscured(c: Vector2i) -> bool:
	var top := top_layer(c)
	return top != null and top.terrain.obscures and unit_at(c) == null


# Concealment checks on c have advantage: a layer reached there gives cover (Leaves).
func covered(c: Vector2i) -> bool:
	return reached(c).any(func(l: Layer): return l.terrain.cover)


# Glass (unstable): ending its turn on it without resting, having moved more than its dex mod in tiles,
# a unit breaks it and makes a dex check against its own inertia (Unit.inertia(): tiles moved + weight) -
# at disadvantage if it stepped in
# blind (Leaves over it). Failing, it drops through onto what's beneath and ends its turn there.
# Passing, it catches itself: what the ground beneath would do to it this turn's end and as its next
# starts is spared, as it's taken to move off (Unit.steadied).
func _teeter(u: Unit, rested: bool) -> void:
	var glass: Layer = null
	for l in reached(u.cell):
		if l.terrain.unstable:
			glass = l
			break
	if not glass or rested or u.steps <= maxi(u.mod(&"dexterity"), 0):
		return
	var dc := u.inertia()  # how badly it screwed up: how far and how heavy it came
	var roll := check(u, &"dexterity", null, dc, {role = &"defensive", edge = -1 if u.blind_on == u.cell else 0})
	break_layer(u.cell, glass)
	if not u.is_alive():  # it fell with the layer (_restack): nothing left to catch itself
		return
	teetered.emit(u, roll.mine.total, dc, roll.won)
	if roll.won:
		u.steadied = u.cell
		u.steady_turn = u.turns_taken
	else:
		_drop(u)


# Cracked startiles mend, a round at a time, by the signal on them (signal_at(): w22-starfield): each round a
# cracked startile makes progress equal to its signal (0 at a source's edge, SIGNAL_FULL on the source: one
# round), done at SIGNAL_FULL ("Repairing X/5"); in no signal it holds. Done, it upgrades into what it repairs
# into (a startile, a source again, empty).
# A layer with a lapse (a startile its skill laid) counts the rounds it lies outside the signal and breaks at its lapse.
# One that regrows (Stardust) draws on the signal differently: each round in signal it makes a round's
# progress, done in as many as its distance from the nearest source (signal_near()); out of it, it holds.
func _repair_tiles() -> void:
	for c: Vector2i in layers.keys():
		for l: Layer in layers[c].duplicate():
			if l.lapse > 0:
				l.dark = 0 if signal_at(c) >= 0 else l.dark + 1
				if l.dark >= l.lapse:  # unpowered too long: it breaks as blunt damage would (a startile cracks, a crack goes to Stardust)
					l.lapse = 0
					break_layer(c, l)
					continue
			if l.terrain.repairs_into == "":
				continue
			if l.terrain.regrows:
				var near := signal_near(c)
				if near < 0:
					continue
				if l.repair_goal == 0:
					l.repair_goal = maxi(near, 1)
				l.repairing += 1
			else:
				var sig := signal_at(c)
				if sig <= 0:
					continue
				l.repair_goal = SIGNAL_FULL
				l.repairing += sig
			if l.repairing >= l.repair_goal:
				_repaired(c, l)


func _repaired(c: Vector2i, l: Layer) -> void:
	var into: Terrain = load(l.terrain.repairs_into)
	_unregister(c, l.terrain)
	l.terrain = into
	l.repairing = 0
	l.repair_goal = 0
	l.passes = _overlays(c, into)  # mended over void it bridges it again
	_register(c, into)
	_restack(c)
	mended.emit(c, into)


# --- Turns

# As a unit's side starts its turn: Resurrection Sickness takes 10% of its max HP (none if it's at full
# HP: it's cured), regen heals that fraction of its max HP (clearing wounds up to the
# rank of the strongest regen on it), then poison takes that fraction (each rounded by its luck).
func _mend(u: Unit) -> void:
	_pulse(u)
	_frighten(u)
	for it in u.items():
		if it.heat and u.is_alive():  # Ignauldron
			burned.emit(u, u.hit(it.heat * it.ranked(), [&"fire"] as Array[StringName]), it.name)
		if it.burning and u.is_alive():
			var n := u.hit(maxi(u.rounded(0.1 * it.ranked() * u.max_hp), 1), [&"fire"] as Array[StringName])
			burned.emit(u, n, it.name)
	if SICKNESS in u.timed:  # gone if it starts the turn whole; else it takes its toll, never the last HP
		if u.hp >= u.max_hp:
			u.timed.erase(SICKNESS)
			Unit.altered()
		elif u.hp > 0:  # (it never lifts one Downed)
			u.hp = maxi(u.hp - maxi(roundi(SICKNESS.amount * u.max_hp), 1), 1)
	var regen := u.stat(&"regen", u.state_tags())  # regen tagged downed: only while Downed (Bless)
	var flat := u.stat(&"regen_hp")  # Rejuvinate's cha mod
	if regen > 0.0 or flat > 0.0:
		var power := 0
		for pair in u._effects():
			if pair[0].stat in ["regen", "regen_hp"]:
				power = maxi(power, pair[1])
		var raw := regen * u.max_hp + flat
		var hp := Luck.settle(raw, u.luck, true)
		var was := u.hp
		mend(u, hp, power, 0, Luck.rounded(raw, hp))
		if u.hp > was:  # signed by what put the regen on (Rejuvinate), else as Regen itself
			var by := _regen_source(u)
			passive(u, by, u.hp - was, &"hp" if by else &"regen", Luck.rounded(raw, hp) if u.hp - was == hp else 0)  # capped at max HP: not the rounded amount
	var poison := u.stat(&"poison")
	if poison > 0.0 and u.is_alive():
		u.damage(Luck.settle(poison * u.max_hp, u.luck, false))


# The skill behind u's regen, for its sign (passive()): a passive of its own that regens, else what put a regen on it.
func _regen_source(u: Unit) -> Skill:
	for x in u.on_passives:
		for e in x.skill.effects:
			if e.stat in ["regen", "regen_hp"]:
				return x.skill
	for e in u.timed:
		if e.stat in ["regen", "regen_hp"] and u.timed[e].skill:
			return u.timed[e].skill
	return null


# The effect e has just been put on u as a (a.by set): if it's a forced move (shove, fear, entrance) u is driven
# amount tiles x rank x its strength, away from whoever put it on or toward them (displace(), tagged with the
# effect's own name). Shove is instant: nothing stays on. Nobody put it on (a flame): it moves no one.
func drive(u: Unit, e: Effect, a: Unit.Applied) -> void:
	if e.stat == "unshape":
		u.timed.erase(e)  # nothing stays on
		Unit.altered()
		unshape(u, a.by)
		return
	var dir: int = DRIVES.get(StringName(e.stat), 0)
	if dir == 0:
		return
	if a.by and a.by != u and a.by.is_alive() and u.is_alive():
		displace(u, a.by.cell, dir, roundi(e.amount * (a.rank if e.per_rank else 1) * a.strength(e)), false, [StringName(e.stat)] as Array[StringName], a.by)
	if e.stat == "shove" and u.timed.get(e) == a:
		u.timed.erase(e)
		Unit.altered()


# As its side's turn starts, each fear and entrance still on u drives it again - not the turn it was put on,
# which drove it already (drive()) - from where its source stands now.
func _frighten(u: Unit) -> void:
	for e in u.timed.keys():
		if e.stat in ["fear", "entrance"] and u.is_alive() and e in u.timed and u.timed[e].since != turns_begun:
			drive(u, e, u.timed[e])


# As its side's turn ends, each bleed on u takes its dice + the mod of whoever put it on (at least 1) -
# but not the turn it was put on.
func _bleed(u: Unit) -> void:
	for e in u.timed.keys():
		if e.stat == "bleed" and u.is_alive() and u.timed[e].since != turns_begun:
			var by := u.timed[e].by
			var n := roll(e.dice) + (by.mod(e.dice_mod) if by and e.dice_mod else 0) if e.dice != Vector2i.ZERO else roundi(e.amount)
			u.damage(maxi(n, 1))


# Regeneration Pulse, as u's side starts its turn: once every (its side's lives left, at least 1) of
# them - more often as its lives run out - it heals each ally within PULSE_REACH tiles, itself too,
# (1d4 + 5% of their max HP) x its pulse.
func _pulse(u: Unit) -> void:
	var k := roundi(u.stat(&"pulse"))
	if k <= 0:
		return
	u.pulse_wait += 1
	if u.pulse_wait < maxi(lives_left(u.faction), 1):
		return
	u.pulse_wait = 0
	var healed := {}
	for o in members(u.faction):
		if Command.tiles(o.cell, u.cell) <= PULSE_REACH:
			var was := o.hp
			o.healed_by = u
			var share := Luck.settle(0.05 * o.max_hp, o.luck, true)
			o.heal(k * (roll(Vector2i(1, 4)) + share), true, Luck.rounded(0.05 * o.max_hp, share))
			healed[o] = o.hp - was
	pulsed.emit(u, healed)


# A side's lives: the hearts of its units still on the field (fallen ones too), and how many are left.
func lives(f: Faction) -> int:
	var n := 0
	for u: Unit in units.values():
		if u.faction == f:
			n += u.lives()
	return n


func lives_left(f: Faction) -> int:
	var n := 0
	for u: Unit in units.values():
		if u.faction == f:
			n += u.lives_left()
	return n


# u took mortal damage with a heart left: it lies where it fell, holding its tile, beyond harm - no
# effects, nothing it was channeling - until the turn ends (end_turn()).
func _on_downed(u: Unit) -> void:
	u.timed.clear()
	Unit.altered()
	u.disabled.clear()
	u.sync_alt_bar()
	u.disabled_by.clear()
	u.postponed.clear()
	end_channel(u)
	if u not in fallen:
		fallen.append(u)
	downed.emit(u)
	neutralize(u, &"downed")


# u went Downed (down but not out), was saved from it, or died of it: the rules are Downed's.
# caster is about to use skill, one only for foes, on an ally it can't tell is one (hidden, or passing
# for something else: Read.attitude()); a skill for allies and foes alike (dual) does by each what it
# should, as before. First a hidden wis check - the player sees no roll, only what comes of it - at the
# standard difficulty: passing, it holds its fire. The action is spent (AP and cost, as on a miss) but
# cut off as an interrupt cuts it (interrupt(), Jam's: its own hiding, channel, guard end), nothing of
# it reaching the ally, and its side reads that ally better for the rest of the battle - as many recon
# levels as the ally hides from it by (studied, _read()), which normally shows its side. False: it
# didn't catch itself (or can't pay), and the cast goes on.
func _holds_fire(caster: Unit, skill: Skill, ally: Unit) -> bool:
	if not check(caster, &"wisdom", null, Difficulty.dc(&"standard")).won:
		return false
	if not caster.pay_for(skill):
		return false
	interrupt(caster)
	var mine: Dictionary = studied.get_or_add(caster.faction, {})
	mine[ally] = maxi(mine.get(ally, 0), maxi(_hidden_from(caster, ally), 1))
	held_fire.emit(caster, ally)
	used.emit(caster, skill, ally, 0)
	return true


# u put its death off (Unit.defer()): in its own side's turn, that turn's end doesn't count.
func _on_deferring(u: Unit, how: StringName) -> void:
	if how == &"begin":
		u.defer_fresh = u.faction == turn
	borrowed.emit(u, how)


# A side's turn ends: for each of its units on borrowed time (Unit.deferred) a round passes - but the
# one it went on borrowed time in - and what harmed it in its window is replayed in order
# (Unit.replay_harms()). Its last round over, it makes a check against an execute at its defer rank:
# its last stand (cut by how whole it is: Unit.execute_share(), helped by checks tagged execute) against
# d20 + that rank, the execute winning ties. Failing, it falls as it would have (Unit.fall(): Downed, if
# it can); passing, it lives on, at 1 HP if it had none. Then each ages its log of harms.
func _borrowed(side: Array[Unit]) -> void:
	for u in side:
		if u.deferred > 0:
			if u.defer_fresh:
				u.defer_fresh = false
			else:
				u.replay_harms()
				borrowed.emit(u, &"replay")
				u.deferred -= 1
				if u.deferred == 0:
					var r := u.defer_rank
					if check(null, &"", null, last_stand(u, r), {bonus = r}).won:  # d20 + rank against its last stand
						borrowed.emit(u, &"executed")
						u.fall()
					else:
						if u.hp <= 0:
							u.hp = 1
						borrowed.emit(u, &"survived")
		u.age_harms()


func _on_dbno(u: Unit, how: StringName) -> void:
	Downed.changed(self, u, how)
	dbno_changed.emit(u, how)
	if how == &"down":
		neutralize(u, &"down")


# The fallen get up at full HP as the turn ends, each bringing what it summons (a Regeneration Probe)
# onto the nearest free tile. One getting up on its Red Spinel Ring (its last life) gets up at the ring's
# share of its max HP instead, with Resurrection Sickness.
func _revive() -> void:
	for u in fallen.duplicate():
		fallen.erase(u)
		if not is_instance_valid(u):
			continue
		u.reviving = false
		u.refit()  # what was on it (Asphyxia) went as it fell
		var ring: Item = u.trinket if u.ring_lives() > 0 and u.hearts_used > u.lives() - u.ring_lives() else null
		if ring:  # a Red Spinel Ring, spent last: rank x 10% of max HP, more than full past rank 10, and sick for rank turns
			var n := maxi(roundi(u.max_hp * ring.revives * ring.rank), 1)
			u.over_max = maxi(n - u.max_hp, 0)
			u.hp = n
			u.afflict(SICKNESS, ring.rank + (1 if u.faction == turn else 0), ring.rank)
		else:
			u.hp = u.max_hp
		var came: Unit = summon(u.summons, u.faction, u.cell) if u.summons else null
		revived.emit(u, came)


# Brings a unit of `scene` onto side f, on the free tile nearest c. Null if there's no room.
# `unseen_by`: a side that mustn't see it arrive - it lands on the nearest free tile where none of that
# side make it out (read(): perception, concealment, its own hiding, a partner's eyes), or doesn't come
# (null). Where sight isn't limited every unit is seen, so there it's ignored.
func summon(scene: PackedScene, f: Faction, c: Vector2i, unseen_by: Faction = null) -> Unit:
	return bring(scene.instantiate(), f, c, unseen_by)


# summon() for a unit already made (Unit.monster(): Thesis of Theseus): onto side f near c, or freed and null.
func bring(u: Unit, f: Faction, c: Vector2i, unseen_by: Faction = null) -> Unit:
	u.faction = f
	$Units.add_child(u, true)
	var eyes: Array[Unit] = members(unseen_by) if unseen_by and sight else ([] as Array[Unit])
	var spot: Variant
	if eyes.is_empty():
		spot = free_near(c)
	else:
		# The first guess is the nearest tile past every one's perception range (a distance, cheap), read only
		# to confirm; a nearer spot (concealed, hidden) is found only if no such guess reads unseen.
		spot = free_near(c, func(x: Vector2i) -> bool: return beyond_sight(x, eyes) and unseen_at(u, x, eyes))
		if spot == null:
			spot = free_near(c, func(x: Vector2i) -> bool: return unseen_at(u, x, eyes))
	if spot == null:
		$Units.remove_child(u)
		u.free()
		return null
	move(u, spot)
	if not u.died.is_connected(_on_died):  # back from stow(): it still hears
		_listen(u)
	_enlist(f)
	if f == turn:
		u.refresh()
	Unit.altered()  # (one brought in mid-cast, a summon: set up, its bar filled)
	return u


# Side f has a unit on the field mid-fight and needs a place in the turn order. The order is rolled once, from the units there at the time;
# a side that came after (a camp mustering as the Battle is ready, a second wave on a side that had fallen out of the order) was never in it,
# so its units never took a turn (the stall of w43-stalls). It rolls its d20 (its old roll stands if it had one) and takes its place by
# its total, after any tie.
func _enlist(f: Faction) -> void:
	if f == null or f in order or phase != Phase.TURNS:
		return
	if f not in rolls:
		rolls[f] = [roundi(d20())]
	var at := order.size()
	for i in order.size():
		if total(order[i]) < total(f):
			at = i
			break
	order.insert(at, f)


# An illusion's spell ran out: it's gone from the map and the battle, with no fall to pay out (no XP, no drops).
func _fade(u: Unit, how := &"faded") -> void:
	left.emit(u, how)
	stow(u)
	u.queue_free()


# A summoner lets u go (Release: "summons disappear"): off the map as an illusion's end is, with no fall to pay out.
# Its releaser earns StrategyTuning.release_xp of its worth as XP.
func release(u: Unit, by: Unit = null) -> void:
	var share := StrategyTuning.current().release_xp
	if by and is_instance_valid(by) and by.is_alive() and share > 0.0:
		_pay(by, maxi(roundi(u.xp_worth() * share), 1), u, false)
	_fade(u, &"released")


# Takes u off the map, whole and still listened to, to come back later through bring() (a dismissed Pet).
func stow(u: Unit) -> void:
	if inside.has(u):
		inside.erase(u)
	elif unit_at(u.cell) == u:
		units.erase(u.cell)
		_vacated(u.cell)
	$Units.remove_child(u)


# The free tile on the map nearest c (c itself if it's free), or null: looked for in widening boxes,
# so a crowded spot on a big map costs its neighbourhood, not the map. `ok`: what else a tile must be.
func free_near(c: Vector2i, ok := Callable()) -> Variant:
	var used := map.get_used_rect()
	var far := maxi(maxi(absi(c.x - used.position.x), absi(c.x - used.end.x)), maxi(absi(c.y - used.position.y), absi(c.y - used.end.y)))
	var n := 2
	var tried := {}
	while true:
		var free := cells_near(c, n).filter(func(x: Vector2i): return x not in tried and not unit_at(x))
		free.sort_custom(func(x: Vector2i, y: Vector2i): return Vector2(x).distance_to(Vector2(c)) < Vector2(y).distance_to(Vector2(c)))
		for x: Vector2i in free:
			if Vector2(x).distance_to(Vector2(c)) > n and n <= far:
				break  # something nearer may lie outside this box
			tried[x] = true
			if not ok.is_valid() or ok.call(x):  # nearest first: `ok` asked as few times as it can be
				return x
		if n > far:
			return null
		n *= 2
	return null


# Whether c is past every one of `eyes`' perception range: a distance, no read.
func beyond_sight(c: Vector2i, eyes: Array[Unit]) -> bool:
	for o in eyes:
		if Vector2(c).distance_to(Vector2(o.cell)) <= perception_range(o):
			return false
	return true


# Whether none of `eyes` would make u out were it standing on c (read(): located or not).
func unseen_at(u: Unit, c: Vector2i, eyes: Array[Unit]) -> bool:
	return not standing_at(u, c, func(): return eyes.any(func(o: Unit): return o != u and read(o, u).located()))


# What `read` gives with u standing on c (its cell only, no move: nothing is triggered or paid): a forecast from a tile it has yet to walk to.
func standing_at(u: Unit, c: Vector2i, read: Callable) -> Variant:
	var was := u.cell
	u.cell = c
	var out: Variant = read.call()
	u.cell = was
	return out


# The turn passes. A channel held since an earlier turn holds through this one only if its unit met
# rest's requirements (Unit.idle(): no AP spent, no move past Meander); otherwise it ends - one that
# met them keeps its channel instead of resting (Unit.activity()). Units that rested get energy back
# (Unit.recover()); each gets over a use of every skill, more if it rested (Exhaustion.recover()); and every unit awake looks
# around (_watch()); a traitor in another side's party that didn't rest gives
# itself away (_refuse()); held ones take their holder's grip (_grip()), and wounds bleed (_bleed());
# Ramut's Ire looks for a stall (_check_stall()); ground puts its turn-end
# effects on whoever is on it (Magic Stew); a sleeper with an ally beside it wakes up; then timed
# effects count down and zones wear off, and the fallen get back up (_revive()).
func end_turn() -> void:
	var e := journal.open(&"end_turn", [])  # an action: logged (journal)
	Pace.whole(_end_turn)  # whole, at once (end_turn_paced(): over frames)
	journal.close(e)


# end_turn() over as many frames as it needs (Pace: a coroutine, await it): a frame let by between its units and its steps.
func end_turn_paced() -> void:
	var e := journal.open(&"end_turn", [])  # an action: logged (journal), as end_turn() (a replay plays it whole: the same turn end)
	await Pace.paced(self, _end_turn)
	journal.close(e)


func _end_turn() -> void:
	if phase != Phase.TURNS:
		return
	together_end()
	if interrupter:
		end_interrupt()  # an interrupt still open passes as the turn ends
	looks_done()
	var ending := turn
	var was_order := order.duplicate()  # a side can fall out of it below: its successor is still the next one standing
	ending_turn = true  # so _on_died() doesn't pass the turn too: it's passed once, at the end
	var side := members(turn)
	for u in side:
		u.unspent = u.ap_left()  # what it left unspent (Spike)
		_release_tows(u)  # a towing grip lasts its holder's turn
		if u.channel and u.channel.turns > 0 and not u.idle():
			end_channel(u)  # it moved or acted: the channel's lost
		elif u.channel:
			u.channel_held(u.idle())  # a switch of what it runs on carries more over (Unit.toggle())
	for u in side:
		if u.channel:
			for bh in u.channel.skill.behaviours:
				bh.held(self, u)  # Clairvoyance: the pings move, then it ranks up
	for u in side:
		var rested := u.activity() == &"rest"
		if rested:
			_prime(u)
			lie_low(u)
			recover_illusory(u)
			if u.devotions().any(func(vow: SkillTab): return vow.satisfied_by == &"rest_whole") and u.hp >= u.max_hp:
				u.gain(&"patron", 1)  # Hogel: resting whole
		u.recover()
		u.exhaustion.recover(rested, u.mod(&"constitution"))
		_starlight(u)
		u.rested_turns = u.rested_turns + 1 if rested else 0
		u.turns_lived += 1
		if rested:
			Memories.settle(u)  # what it learned stays (Memories)
		if not u.asleep():
			_watch(u)
		Memories.take(self, u)  # what it makes of the ground and others in sight stays, as far as its slots go
		if not u.idle() and posing(u):
			_refuse(u)
		await Pace.breathe()
	for l in Memories.leaders(self, ending):
		Memories.reach(self, l)  # the allies near a leader tell it of forces past its sight, now they have taken in theirs
	await Pace.breathe()
	for u in side:
		_grip(u)
		_bleed(u)
		if u.is_alive() and u.cell in flames:
			flame(u, flames[u.cell], "ends its turn in fire")
		if u.is_alive() and u.cell in marks:
			_trigger(u, u.cell, &"end")
	side = members(turn)  # a grip can drown one, a wound bleed one out
	for u in side:
		_teeter(u, u.idle())
		u.blind_on = null
	side = members(turn)  # a drop can land one on something deadly
	for u in side:
		if u.steadied != null and u.steady_turn != u.turns_taken:
			u.steadied = null  # it stayed a turn on what it caught itself over: no more reprieve
		if u.steadied == u.cell:
			continue  # caught itself this turn: spared what the ground beneath does at turn's end
		for e in u.footing.at_end if u.footing else ([] as Array[Effect]):
			u.afflict(e, (e.turns if e.turns else u.footing.turns) + 1)  # + 1: the tick below takes this turn
		var ends := circuit_ends(u.cell)
		if not ends.is_empty() and not check(u, &"constitution", null, Difficulty.dc(&"medium"), _weather(u.cell)).won:
			for e in ends:  # and what the live sources of its circuit put on, unless it weathers it: a medium Constitution check, the source's rank a penalty (Power Siphon)
				u.afflict(e, maxi(e.turns, 1) + 1)
	for u in side:
		if u.asleep() and side.any(func(o: Unit): return o != u and next_to(o.cell, u.cell)):
			u.wake()
	await Pace.breathe()
	for u in side:
		u.tick()
	for u in side:
		if u.illusion and Illusion.ILLUSORY not in u.timed:
			_fade(u)  # its spell has run out
	await Pace.breathe()
	UNDEAD.settle(self)  # a Disturbed that ran out lays its undead to rest
	for u in members(turn):
		_siphon(u)
		_sap(u)
		_synergize(u)
	for u in members(turn):
		_starkind(u, true)
	for z in zones.filter(func(x: Zone): return x.faction == turn):
		z.turns -= 1
	zones.assign(zones.filter(func(x: Zone): return x.turns > 0))
	for c in flames.keys():
		if flames[c].faction == turn:
			flames[c].turns -= 1
			if flames[c].turns <= 0:
				flames.erase(c)
	_drain(turn)
	_tick_pockets(turn)
	Departure.tick(self, turn)
	if not order.is_empty() and turn == order[-1]:
		_repair_tiles()  # a round has passed
	for c in marks.keys():
		for m: Mark in marks[c].duplicate():
			if m.faction == turn:
				m.turns -= 1
				if m.turns <= 0:
					_drop_mark(c, m)
	await Pace.breathe()
	_tidy_debris()
	_borrowed(members(turn))  # and for those on borrowed time
	Downed.end_round(members(turn))  # a round passes for the Downed
	_revive()
	_check_stall()
	ending_turn = false
	if phase != Phase.TURNS:
		return
	var at := was_order.find(ending)
	for k in range(1, was_order.size() + 1):
		var next: Faction = was_order[(at + k) % was_order.size()]
		if next in order:
			turn = next
			return


# A side's turn ends. If none of its units could make out a single foe it would fight while enemies
# stand (only the Passive or Aggressive they seem to be counts too), the turn was stalled, by the foes
# hiding or posing (concealment, trickery, a front); a turn that wasn't starts its count over. Once
# more turns in a row have stalled than its grace(), Ramut's Ire builds a rank on each of them, a rank
# a stalled turn.
func _check_stall() -> void:
	var side := members(turn)
	var foes: Array = units.values().filter(func(t: Unit): return not Faction.friends(t.faction, turn) and t.is_alive())
	stalling.clear()
	Unit.begin_read()  # only reads until the count below: each unit's effects are found once (Unit._effects())
	var seen := false
	for t: Unit in foes:  # only one a side's sight makes out well (in_range() 2, shared across it) can be told for a foe: the rest aren't read
		var near := not side.is_empty() and in_range(side[0], t) >= 2
		for o: Unit in side:
			if (near or o.assumed.has(t)) and _sees_foe(o, t):
				seen = true
				break
		if seen:
			break
	Unit.end_read()
	if side.is_empty() or foes.is_empty() or seen:
		stalled_turns[turn] = 0
		return
	stalled_turns[turn] = stalled_turns.get(turn, 0) + 1
	for t: Unit in foes:
		if _hides(t):
			stalling.append(t)
	if ire_grace < 0.0 or stalled_turns[turn] <= grace(turn):
		return
	for u in stalling:
		_ire(u)


# Stalled turns in a row side f waits out before the Ire: the units still standing on the smallest side
# in the fight, times ire_grace, less whatever its prayers to Ramut took off (at least 0).
func grace(f: Faction) -> float:
	var counts := {}
	for u: Unit in units.values():
		if u.is_alive():
			counts[u.faction] = counts.get(u.faction, 0) + 1
	var fewest: int = counts.values().min() if not counts.is_empty() else 0
	return maxf(ire_grace * fewest - hastened.get(f, 0), 0.0)


func _sees_foe(o: Unit, t: Unit) -> bool:
	var r := read(o, t)
	return r.located() and r.attitude(o) == &"foe"


# Hides or poses: concealment, trickery or a front of its own.
func _hides(t: Unit) -> bool:
	var kinds: Array[StringName] = [&"dark", &"light", &"sound", &"sight"]
	return t.stat(&"concealment", kinds) > 0 or t.stat(&"trickery", kinds) > 0 or Perception.fronts(t)


# Ramut's Ire builds a rank on u, each defeating a rank of its concealment and trickery, against
# everyone, for the rest of the battle: what it took to stop the stall stays taken.
func _ire(u: Unit) -> void:
	var rank := 1
	for e in IRE.effects:
		rank = (u.timed[e].rank + 1) if e in u.timed else 1
		var a := u.afflict(e, 0, rank)
		a.skill = IRE
		a.lasting = true
	stalled.emit(u, rank)


# Still held as its side's turn ends (a grapple: Drown's effects), its skill's behaviours' gripping() run (grip.gd: u drowns
# while submerged, its drowns dice (x its rank when dice_per_rank) + its holder's mod in the skill's stat) -
# and, fooled by its holder, looks harder at it. A holder that's fallen, or isn't beside it (or on its
# tile) any more, lets go.
func _grip(u: Unit) -> void:
	var a := held_by(u)
	if a == null:
		return
	var by := a.by
	var s := a.skill
	if not by or not by.is_alive() or not _within_grip(by, u):
		_let_go(u, s)
		return
	var before := u.hp
	for bh in s.behaviours:
		if bh:
			bh.gripping(self, u, by, a)  # Behaviours/grip.gd: drowning while submerged
	gripped.emit(u, by, before - u.hp)
	if u.hp < before:
		_hurt_by(u, by)


# A unit left c (moved, fell): a mist that shared the tile has it to itself now.
func _vacated(c: Vector2i) -> void:
	for m: Unit in inside.keys():
		if m.cell == c and not unit_at(c):
			inside.erase(m)
			units[c] = m
			for r: Unit in inside.keys():
				if r.cell == c:
					inside[r] = m  # the rest of a stack ride the one that took the top
			return


# Mist u (Coalescing) moves into t's tile and shares it: inside it, units[] still t's. It leaves when
# it moves or is moved, and has the tile once t is gone from it.
func engulf(u: Unit, t: Unit) -> void:
	_climb(u, t)


const PLANES: Array[StringName] = [&"astral", &"void"]  # the tags of a unit that is of another plane: it arrives planar (portitis())


# A unit arriving from another plane (tag `planar`: a demon through a portal, or an astral or void unit that arrives mid-fight) is dazed by it (Portitis, F266): one Con save (StackTuning: very hard, blurred)
# sets how much of its AP and dex AP is held back (a quarter per rank, 4 ranks the whole) and for how many of its turns (a share of portitis_turns, rounded up).
# A clear pass of the save is no Portitis at all. Returns the share held back (0 to 1).
func portitis(u: Unit) -> float:
	if u.is_alive() and not u.has_tag(&"planar") and PLANES.any(func(p: StringName): return u.has_tag(p)):
		u.tags.append(&"planar")  # a unit of the astral plane or the void (an Olent) that arrives mid-fight comes from another plane all the same (F268)
	if not u.is_alive() or not u.has_tag(&"planar"):
		return 0.0
	var tune := StackTuning.current()
	var vs := check(u, tune.portitis_check, null, Hybrid.dc(tune.portitis_difficulty, tune.portitis_check, tune.portitis_rank), {role = &"defensive", kind = Check.Kind.SAVE, tags = [&"blurry"]})
	var share := Check.blurred([&"blurry"], vs)
	var steps := ceili(share * 4.0)
	if steps <= 0:
		return 0.0
	var turns := maxi(ceili(share * tune.portitis_turns), 1)
	for path in ["res://Effects/portitis.tres", "res://Effects/portitis_dex.tres"]:
		u.afflict(load(path), turns, steps)
	return share


# How many lives u shows (LivesChip, beside its health bar): a stacking unit's are the units riding its tile, itself among them (the books of a Battlestack);
# else the hearts it has left (Unit.lives_left(): the Astral Princess's).
func lives_of(u: Unit) -> int:
	if u.has_tag(&"stacking"):
		return stack_at(u.cell).size()
	return u.lives_left()


# A stack's name as its viewer makes it out (F243): "<count word> Stacked <noun>", the noun by the Read's net (Read.net: below 0 it makes out no details, 0 its name and
# faction, 1 identity, 2 and up its class and more): StackTuning.nouns by level, 0 to 3. A lone unit, or what isn't stacking: its own name, unchanged.
func stack_name(u: Unit, own: String, net: int) -> String:
	var n := stack_at(u.cell).size() if u.has_tag(&"stacking") else 0
	if n < 2:
		return own
	var tune := StackTuning.current()
	var words := tune.count_words
	var level := clampi(net + 1, 0, tune.nouns.size() - 1)
	return "%s Stacked %s" % [words[mini(n - 1, words.size() - 1)], tune.nouns[level]]


# The units on c, top first: the one in units[] (the one that takes the blows), then those sharing its tile in the order they take its place (FIFO).
func stack_at(c: Vector2i) -> Array[Unit]:
	var out: Array[Unit] = []
	var top := unit_at(c)
	if top == null:
		return out
	out.append(top)
	for m: Unit in inside.keys():
		if m.cell == c:
			out.append(m)
	return out


# Unit u (tag `stacking`) climbs onto t's stack (t stacking too, a friend, the stack under StackTuning.height): it rides at the bottom, so every one
# already there falls before it takes a blow. False if it can't.
func ride(u: Unit, t: Unit) -> bool:
	if u == t or not u.has_tag(&"stacking") or not t.has_tag(&"stacking") or not Faction.friends(u.faction, t.faction):
		return false
	var top := unit_at(t.cell)
	if top == null or u.cell == t.cell or stack_at(t.cell).size() >= StackTuning.current().height:
		return false
	_climb(u, top)
	return true


# A hurt top unit of a stack Pops: hops off onto the smallest stack of friends in reach with fewer on it than it left (the farther from its foes, the
# likelier, among equals). The one under it is the top now. False if it isn't on top of a stack or no smaller stack is in reach.
func pop(u: Unit) -> bool:
	var here := stack_at(u.cell)
	if here.size() < 2 or here[0] != u:
		return false
	var tune := StackTuning.current()
	var foes: Array[Unit] = []
	for o: Unit in units.values():
		if o.is_alive() and not Faction.friends(u.faction, o.faction):
			foes.append(o)
	var best: Unit
	var best_n := 0
	var best_far := 0.0
	for t: Unit in units_in(u.cell, tune.pop_reach, func(t: Unit) -> bool: return t != u and t.cell != u.cell and t.is_alive() and t.has_tag(&"stacking") and Faction.friends(u.faction, t.faction)):
		var n := stack_at(t.cell).size()
		if n >= here.size() or n >= tune.height:
			continue
		var far := 0.0
		if tune.pop_away:
			far = 99.0
			for o: Unit in foes:
				far = minf(far, Vector2(o.cell).distance_to(Vector2(t.cell)))
		if best == null or n < best_n or (n == best_n and far > best_far):
			best = t
			best_n = n
			best_far = far
	if best == null:
		return false
	var from := u.cell
	_climb(u, best)
	popped.emit(u, from, u.cell)
	return true


# A stacking unit lost HP: on top of a stack and below StackTuning.pop_below of its max, it may Pop.
func _on_stack_hp(was: int, now: int, u: Unit) -> void:
	var tune := StackTuning.current()
	if now < was and now > 0 and u.is_alive() and float(now) <= tune.pop_below * u.max_hp and rng.randf() < tune.pop_chance:
		pop(u)


func _climb(u: Unit, t: Unit) -> void:
	if inside.has(u):
		inside.erase(u)
	elif unit_at(u.cell) == u:
		units.erase(u.cell)
		_vacated(u.cell)
	u.cell = t.cell
	u.position = map.map_to_local(t.cell)
	inside[u] = t



# u steps out through an escape portal: its side wins the battle at once (the Meadows).
func escape(u: Unit) -> void:
	if phase == Phase.OVER:
		return
	winner = u.faction
	phase = Phase.OVER


# The fog rank at cell c: the strongest of the area's (fog_rank, or 1 for &"fog" in conditions) and any fog zone's level there.
func fog_at(c: Vector2i) -> int:
	var rank := maxi(fog_rank, 1 if &"fog" in conditions else 0)
	for z in zones:
		if z.kind == &"fog":
			rank = maxi(rank, z.levels.get(c, 0))
	return rank


# How far o perceives others in tiles: its wisdom total (+2 for each recon rank past its wis mod) over 1 + the fog rank where it stands; -1 where sight isn't limited.
func perception_range(o: Unit) -> float:
	if not sight:
		return -1.0
	return (o.stat(&"wisdom") + 2.0 * maxf(Perception.recon_rank(o) - o.mod(&"wisdom"), 0.0)) / (1.0 + fog_at(o.cell))  # each rank past wisdom's adds two tiles, as two score points would (a recon penalty takes none away: a range under 0 would read as no limit)


# How far t is within o's side's sight, shared across the side: 2 within half some one of its range
# (it makes out how t looks), 1 within some one's range (only where it is), 0 beyond them all. 2
# where sight isn't limited.
func in_range(o: Unit, t: Unit) -> int:
	if not sight:
		return 2
	var best := 0
	var at := Vector2(t.cell)
	var eyes := _eyes(o)
	for e: Array in eyes[0]:
		var d: float = e[0].distance_to(at)
		if d > e[1] + 0.0001 or (screens and screened(Vector2i(e[0]), t.cell)):
			continue
		if d <= e[1] / 2.0 + 0.0001:
			return 2
		best = 1
	if not eyes[1]:  # o stands outside its side's list (an unplaced one, or a faction of none)
		var d := Vector2(o.cell).distance_to(at)
		var reach := perception_range(o)
		if d <= reach + 0.0001 and not (screens and screened(o.cell, t.cell)):
			if d <= reach / 2.0 + 0.0001:
				return 2
			best = 1
	return best


# Whether brush (the tag: reeds) stands between a and b - LocaleTuning.screen_tiles of its tiles on the straight line, not
# counting either end - so neither makes out the other beyond it, whatever the distance (in_range()). The one line of sight the game has.
func screened(a: Vector2i, b: Vector2i) -> bool:
	var n := ceili(Vector2(a).distance_to(Vector2(b)) - 0.0001)
	var need := LocaleTuning.tuning().screen_tiles
	var got := 0
	for k in range(1, n):
		var c := Vector2i(Vector2(a).lerp(Vector2(b), float(k) / n).round())
		if c != a and c != b and &"brush" in terrain(c).tags:
			got += 1
			if got >= need:
				return true
	return false


# o's side's eyes for in_range(): [[cell as Vector2, perception range] of each member, whether o is among them].
# Kept for the stretch (Unit.begin_read()): a stretch moves no one and changes no stat, so a loop of reads asks it once.
var _eyes_kept := {}
var _eyes_epoch := -1


func _eyes(o: Unit) -> Array:
	if Unit.reading > 0 and _eyes_epoch == Unit._epoch and _eyes_kept.has(o.faction):
		var kept: Array = _eyes_kept[o.faction]
		return [kept[0], kept[1].has(o)]
	var list := []
	var who := {}
	for a: Unit in (members(o.faction) if o.faction else ([] as Array[Unit])):
		list.append([Vector2(a.cell), perception_range(a)])
		who[a] = true
	if Unit.reading > 0:
		if _eyes_epoch != Unit._epoch:
			_eyes_kept.clear()
			_eyes_epoch = Unit._epoch
		_eyes_kept[o.faction] = [list, who]
	return [list, who.has(o)]


# The tiles side f's sight reaches (in_range() >= 1 there: within some living member's perception
# range), as a set; each also joins explored[f]. Beyond them is the fog of war. Empty where sight
# isn't limited (no fog). The work is the members' areas (cells_near()), not the map's.
func sight_cells(f: Faction) -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {}
	if not sight or f == null:
		return out
	if f not in explored:
		explored[f] = {}
	var seen: Dictionary = explored[f]
	for a in members(f):
		var reach := perception_range(a)
		var at := Vector2(a.cell)
		for c in cells_near(a.cell, reach):
			if not out.has(c) and Vector2(c).distance_to(at) <= reach + 0.0001:
				out[c] = true
				seen[c] = true
	return out


# Side f made out foe t at c: where its units will look for it once it's out of sight (AI._hunt()).
# `moves`: how far it makes the foe's walk, when it could read that (0: it couldn't).
func sighted(f: Faction, t: Unit, c: Vector2i, moves := 0.0) -> void:
	if f not in sightings:
		sightings[f] = {}
	var first := t not in sightings[f]
	sightings[f][t] = c
	if first:
		met.emit(f, t)
	if f not in sighted_when:
		sighted_when[f] = {}
	sighted_when[f][t] = {since = turns_begun, moves = moves}


# How many whole rounds ago (turns of all the sides) turn `since` of turns_begun was.
func rounds_since(since: int) -> int:
	var sides := {}
	for u: Unit in units.values():
		sides[u.faction] = true
	return ceili((turns_begun - since) / float(maxi(sides.size(), 1)))


# The round the battle is in (1 as it begins, 0 before any side's turn): the one reading of how long a fight has run, for
# rules that grow with it (Long Night ??: Luun's).
func round_now() -> int:
	return rounds_since(0)


# The tiles foe t could have reached from `from` on `budget` movement, as viewer o can reckon it:
# ground o makes out (known_ground(); the rest plain), every step priced by stride() as t's walk would be
# paid (its movement effects, Peel), no one standing in its way, within `budget` tiles as the crow flies
# (walk() goes in lines). A powered Starway o knows of (as _hops()) is a free hop to its pair, and the crow-line
# starts again there with what is left. Includes `from`.
func reckon_reach(o: Unit, t: Unit, from: Vector2i, budget: float) -> Array[Vector2i]:
	_lure_open()
	var best := {from: 0.0}
	var bags := {from: {}}
	var grounds := {}
	var ground_of := func(c: Vector2i) -> Terrain:
		if c not in grounds:
			grounds[c] = known_ground(o, c)
		return grounds[c]
	var open: Array[Vector2i] = [from]
	var done := {}
	var landings: Array[Vector2i] = []  # pairs of the Starways it could take: the crow-line restarts from each
	while not open.is_empty():
		var at: Vector2i = open[0]
		for c in open:
			if best[c] < best[at]:
				at = c
		open.erase(at)
		if at in done:
			continue
		done[at] = true
		var to := _exit_of(t, at)
		if to != at and &"portal" in known_ground(o, at).tags and best[at] < best.get(to, INF) - 0.000001:
			best[to] = best[at]
			bags[to] = bags[at]
			landings.append(to)
			open.append(to)
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var c := at + Vector2i(dx, dy)
				if (dx == 0 and dy == 0) or c in done or not on_map(c):
					continue
				var bag: Dictionary = bags[at].duplicate()
				var g: float = best[at] + stride(t, at, c, ground_of.call(at), ground_of.call(c), bag, null, true)
				if g <= budget + 0.0001 and g < best.get(c, INF) - 0.000001:
					best[c] = g
					bags[c] = bag
					if c not in open:
						open.append(c)
	var out: Array[Vector2i] = []
	for c: Vector2i in best:
		var near := Vector2(c).distance_to(Vector2(from)) <= budget + 0.0001  # a walk goes in a line: ceil(distance) tiles, not a diagonal's two
		for l in landings:
			near = near or Vector2(c).distance_to(Vector2(l)) <= budget - best[l] + 0.0001
		if near:
			out.append(c)
	_lure_close()
	return out


# A unit took a blow in a cast from a foe it can't place: its side knows which side of it the blow landed
# on (the hit's tags: flank, rear; else front) and how far that skill reaches, not the tile: every tile
# on that side within the skill's reach is where it could have come from. Kept for HIT_TURNS of turns.
func _note_attack(u: Unit, blow: Dictionary) -> void:
	var by: Unit = blow.by
	var cast := resolving()
	if not u.faction or _casting == 0 or not cast or cast.caster != by or not is_instance_valid(by) or by == u or Faction.friends(by.faction, u.faction) or read(u, by).located():
		return
	var side: StringName = &"rear" if &"rear" in blow.tags else (&"flank" if &"flank" in blow.tags else &"front")
	var reach := skill_range(by, cast.skill, u)
	var tiles: Array[Vector2i] = []
	for c in _box(u.cell, ceili(reach)):
		if c != u.cell and Vector2(c).distance_to(Vector2(u.cell)) <= reach + 0.0001 and u.side_of(c) == side:
			tiles.append(c)
	if not attacks.has(u.faction):
		attacks[u.faction] = []
	attacks[u.faction].append({tiles = tiles, since = turns_begun})


# The attacks on side f in the last HIT_TURNS turns that it couldn't place the attacker of.
func attacks_on(f: Faction) -> Array:
	var kept: Array = attacks.get(f, []).filter(func(a: Dictionary): return turns_begun - a.since <= HIT_TURNS)
	attacks[f] = kept
	return kept


# Whether one of f's units searched c within SWEEP_TURNS of turns.
func swept_lately(f: Faction, c: Vector2i) -> bool:
	return turns_begun - swept.get(f, {}).get(c, -999) <= SWEEP_TURNS


# Where side f last made out each foe still standing (forgetting the fallen).
func last_seen(f: Faction) -> Dictionary:
	var out: Dictionary = sightings.get(f, {})
	for t in out.keys():
		if not is_instance_valid(t) or not t.is_alive():
			out.erase(t)
	return out


# --- Pockets: a Rift's domain, an Emergency Exit's refuge
# A pocket is part of the map out of reach (POCKETS on), entered and left only by its doors, the field's
# and its own. It ends when its turns run out: its maker's side come back in a clump beside the field
# door, and whatever else is in it goes with it.

# Whether nothing stands between a and b: every tile on the straight line between is on the map and
# holds no earthwork.
func clear_line(a: Vector2i, b: Vector2i) -> bool:
	for c in line(a, b, 0):
		if c != a and c != b and (not on_map(c) or has_mark(c, &"earthwork")):
			return false
	return true


const RIFT_STEP := 0.5  # a Rift's domain's difficulty per rank
const RIFT_CAP := 2.5  # its ceiling: the rank it stops growing at is RIFT_CAP / RIFT_STEP (V, Rift's max_rank)


# A Rift's domain's difficulty: RIFT_STEP a rank, up to RIFT_CAP.
static func rift_difficulty(rank: int) -> float:
	return clampf(RIFT_STEP * rank, RIFT_STEP, RIFT_CAP)


# Paints terrain t onto c: a tile of the map's tile set that carries it, made at run time if there's
# none - from its own art (Terrain.look), else the placeholder tinted.
func paint(c: Vector2i, t: Terrain, tint := Color.WHITE) -> void:
	_paint_cell(c, t, tint)
	_relight(c)
	painted.emit(c)


func _paint_cell(c: Vector2i, t: Terrain, tint: Color) -> void:
	screens = screens or &"brush" in t.tags
	var ts := map.tile_set
	for n in ts.get_source_count():
		var id := ts.get_source_id(n)
		var from := ts.get_source(id) as TileSetAtlasSource
		for i in from.get_tiles_count() if from else 0:
			var at := from.get_tile_id(i)
			for k in from.get_alternative_tiles_count(at):
				var alt := from.get_alternative_tile_id(at, k)
				if from.get_tile_data(at, alt).get_custom_data("terrain") == t:
					map.set_cell(c, id, at, alt)
					return
	if t.look:
		var own := TileSetAtlasSource.new()
		own.texture = t.look
		own.texture_region_size = ts.tile_size
		var id := ts.add_source(own)  # in the set first: only then do its tiles carry its custom data layer
		own.create_tile(Vector2i.ZERO)
		own.get_tile_data(Vector2i.ZERO, 0).set_custom_data("terrain", t)
		map.set_cell(c, id, Vector2i.ZERO, 0)
		return
	var src := ts.get_source(0) as TileSetAtlasSource
	var alt := src.create_alternative_tile(Vector2i.ZERO)
	src.get_tile_data(Vector2i.ZERO, alt).set_custom_data("terrain", t)
	src.get_tile_data(Vector2i.ZERO, alt).modulate = tint
	map.set_cell(c, 0, Vector2i.ZERO, alt)


func _new_pocket(kind: StringName, by: Unit, skill: Skill, origin: Vector2i) -> Pocket:
	var p := Pocket.new()
	p.kind = kind
	p.by = by
	p.skill = skill
	p.origin = origin
	p.centre = POCKETS + Vector2i(0, 40 * pockets.size())
	var r := 4 if kind == &"domain" else 2
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			var off := Vector2i(x, y)
			if kind == &"refuge" or absi(x) + absi(y) <= r:  # a domain: a diamond; a refuge: a square
				p.cells.append(p.centre + off)
				paint(p.centre + off, PLAIN if kind == &"domain" else STONE, Color(0.85, 1.15, 0.8) if kind == &"domain" else Color(0.6, 0.6, 0.65))
	p.door = p.centre + Vector2i(-r, 0)
	pockets.append(p)
	for c in [origin, p.centre]:
		var m := PortalMark.new()
		m.turns = p.turns
		Unit.altered()
		add_child(m)
		move_child(m, map.get_index() + 1)
		m.position = map.map_to_local(c)
		p.marks.append(m)
	return p


# Rift at c: a door to a domain, open both ways. Channeled, it lasts while the caster channels it (its
# turns infinite), its count (rift_turns()) starting once it stops; cast unchanneled, the count starts
# at once. Demons wait there - a formation at the rift's difficulty, at the caster's level.
func open_rift(by: Unit, skill: Skill, c: Vector2i, held := true) -> bool:
	var r := by.mods(skill).irank(by.rank(skill), &"rank_impact")  # its difficulty and its count are what rank does
	if not can_rift(by, skill, c):
		return false
	var p := _new_pocket(&"domain", by, skill, c)
	if held:
		end_channel(by)
		by.channel = Unit.Channel.new(skill, c)
	else:
		p.turns = rift_turns(r)
		Unit.altered()
		for m in p.marks:
			m.turns = p.turns
			Unit.altered()
	if demons not in order:
		order.append(demons)  # their turns come too
	var f: Formation = load(RIFT_FORMATION)
	var roster := f.roster(rift_difficulty(r))
	for i in roster.size():
		var u := summon(roster[i], demons, p.centre + Vector2i(2, 0) + (f.offsets[i] if i < f.offsets.size() else Vector2i(0, i)))
		if u:
			u.level = by.level
			u.refresh()
	if held:
		channeled.emit(by, skill, c)
	return true


# How many of its maker's side's turns a Rift stays once its count starts: 3 x its difficulty.
static func rift_turns(rank: int) -> int:
	return ceili(3.0 * rift_difficulty(rank))


# Skills its items lent went with them (Unit.lost_skills): a channel on one stops, a Rift's count starting as it
# does; a switch of what it runs on (Mana) in progress is a channel, and ends the same.
func _on_lost_skills(u: Unit, skills: Array[Skill]) -> void:
	if u.channel and u.channel.skill in skills:
		end_channel(u)


# u stops channeling whatever it was: its skill's behaviours hear it (Behaviour.unchanneled(): a Rift's count starts, close_rift()).
func end_channel(u: Unit) -> void:
	if u.channel:
		for x in u.channel.skill.behaviours:
			if x:
				x.unchanneled(self, u)
	u.channel = null


# u is interrupted (Jam): everything it keeps up by constant attention ends - its channel (a Rift's
# count starts), hiding (what lasts until it moves: Hide), Shields Up!'s guard, a primed Chant, and the
# watch it builds resting turns in a row (survey()). What ended, by name: &"channel", &"hiding",
# &"guard", &"chant", &"watch".
func interrupt(u: Unit) -> Array[StringName]:
	var ended: Array[StringName] = []
	if u.channel:
		end_channel(u)
		ended.append(&"channel")
	for e in u.timed.keys():
		var a: Unit.Applied = u.timed[e]
		if a.until_move:
			u.timed.erase(e)
			Unit.altered()
			if &"hiding" not in ended:
				ended.append(&"hiding")
		elif a.skill and a.skill.behaviour(&"guard"):
			u.timed.erase(e)
			Unit.altered()
	if u.guard:
		u.guard = false
		ended.append(&"guard")
	if u.unprime():
		ended.append(&"chant")
	if u.rested_turns > 0:
		u.rested_turns = 0
		ended.append(&"watch")
	_broken[u] = _broken.get(u, 0) + 1
	interrupted.emit(u, ended)
	return ended


# u, channeling a skill that senses (Clairvoyance), senses every foe its side can't see (none of it has
# it located, pings aside) within `reach` tiles of where it stands, walls or not. Each is pinged at its
# tile - its side then knows where it is and nothing more (Perception.unit(), HUD.view()) - and u grows
# `stacks` more suspicious of that tile (Clairvoyance: rank impact). The channel's pings before are dropped.
func ping(u: Unit, reach: int, stacks := 1) -> void:
	scried.emit(u, reach)
	var ch := u.channel
	ch.pings.clear()
	if u not in _seers:
		_seers.append(u)
	var side := members(u.faction)
	_blind_to_pings = true
	for t: Unit in units_in(u.cell, reach, func(t: Unit): return t.is_alive() and not Faction.friends(t.faction, u.faction) and not side.any(func(a: Unit): return read(a, t).located())):
		ch.pings[t] = t.cell
	_blind_to_pings = false
	for t in ch.pings:
		suspect(u, ch.pings[t], stacks)


# Where side f has sensed foes by Clairvoyance: foe -> the tile it was pinged at, over every channel of
# it its units hold (none while ping() looks).
func pinged(f: Faction) -> Dictionary[Unit, Vector2i]:
	var out: Dictionary[Unit, Vector2i] = {}
	if _blind_to_pings or _seers.is_empty():
		return out
	_seers.assign(_seers.filter(func(u: Unit): return is_instance_valid(u) and u.is_alive() and u.channel))
	for u in _seers:
		if u.faction == f:
			out.merge(u.channel.pings)
	return out


# Whether a Rift can open at c: free dry ground, in a clear line from its caster below rank III.
func can_rift(by: Unit, skill: Skill, c: Vector2i) -> bool:
	return not unit_at(c) and depth(c) == 0 and (by.rank(skill) >= 3 or clear_line(by.cell, c))


# Its maker stops channeling its Rift: its count starts (rift_turns()), the doors still open both ways;
# when it runs out, its maker's side comes back and the domain goes, with whatever else is in it.
func close_rift(by: Unit) -> bool:
	var s := by.channel.skill if by.channel else null
	by.channel = null
	for p in pockets:
		if p.by == by and p.kind == &"domain" and p.turns < 0:
			p.turns = rift_turns(by.mods(s).irank(by.rank(s), &"rank_impact") if s else 1)
			Unit.altered()
			for m in p.marks:
				m.turns = p.turns
	return true


func _in_pocket(c: Vector2i) -> Pocket:
	for p in pockets:
		if c in p.cells:
			return p
	return null


# The free tile of pocket p nearest c, its door left clear.
func free_near_in(p: Pocket, c: Vector2i) -> Vector2i:
	var best := p.centre
	var d := INF
	for x in p.cells:
		if x != p.door and not unit_at(x) and Vector2(x).distance_to(Vector2(c)) < d:
			best = x
			d = Vector2(x).distance_to(Vector2(c))
	return best


# A walk that ends on a door goes through it: the field door into its pocket, the pocket's own back out
# beside the field door.
func _through(u: Unit) -> void:
	for p in pockets:
		if p.open and u.cell == p.origin:
			move(u, free_near_in(p, p.door + Vector2i(1, 0)))
			return
		if u.cell == p.door and p.open:
			var out: Variant = free_near(p.origin + Vector2i(1, 0))
			if out != null:
				move(u, out)
			return


# Pockets count down as their maker's side ends its turns; one that runs out ends.
func _tick_pockets(side: Faction) -> void:
	for p in pockets.duplicate():
		if p.turns > 0 and p.by and p.by.faction == side:
			p.turns -= 1
			for m in p.marks:
				m.turns = p.turns
			if p.turns <= 0:
				end_pocket(p)


# Its maker's side back in a clump beside the field door; whatever else is in it goes with it.
func end_pocket(p: Pocket) -> void:
	for u: Unit in units.values() + inside.keys():
		if u.cell in p.cells and u.is_alive():
			if p.by and Faction.friends(u.faction, p.by.faction):
				var out: Variant = free_near(p.origin)
				if out != null:
					move(u, out)
			else:
				units.erase(u.cell)
				inside.erase(u)
				u.queue_free()
	for c in p.cells:
		map.erase_cell(c)
	for m in p.marks:
		m.queue_free()
	pockets.erase(p)


# Whether `by` can still hold u: beside it, or engulfing it on its own tile (a mist Undine).
func _within_grip(by: Unit, u: Unit) -> bool:
	return by.cell == u.cell or next_to(by.cell, u.cell)


# --- Water
# Water's depth is in unit sizes: deeper than a unit's size, it's submerged (and so can be drowned).

# How deep the water on c stands: its ground's and each Flood's laid on it, added up.
func depth(c: Vector2i) -> int:
	return terrain(c).depth


# Whether u is under water: deeper than its size, or engulfed by whoever holds it on its own tile.
func submerged(u: Unit) -> bool:
	if depth(u.cell) > _size(u) and not u.has_tag(&"flight"):  # aloft over deep water; one held under goes down with its holder
		return true
	var a := held_by(u)
	return a != null and a.by != null and a.by.cell == u.cell


# Lays a ranked copy of `base` (ranked()) over c at `rank` for `turns` of its setter's side's turns (Behaviours/layer.gd: Well Up's Flood,
# Fogbank's Brainfog; any terrain laid by rank): a layer over what's there. Laid again over a layer of the same base, it keeps the stronger
# and the longer. Ground that douses puts out fire there. The layer laid or raised; null for rank 0 or off the map.
func lay_ranked(c: Vector2i, base: Terrain, rank: int, turns: int, by: Unit = null) -> Layer:
	if rank <= 0 or not on_map(c):
		return null
	for l: Layer in layers.get(c, []):
		if l.rank > 0 and l.terrain.get_meta(&"ranked_from", null) == base:
			if rank > l.rank:
				l.rank = rank
				l.terrain = ranked(base, rank)
			l.turns = maxi(l.turns, turns)
			_restack(c)
			if base.douses:
				douse(c)
			return l
	var l := lay_layer(c, ranked(base, rank), true)
	l.rank = rank
	l.turns = turns
	l.faction = by.faction if by else turn
	if base.douses:
		douse(c)
	return l


# Floods c to `rank` deep (a Flood: water, slowing movement, putting out fire; drains as its setter's side ends its turns).
func flood(c: Vector2i, rank: int, turns: int, by: Unit = null) -> void:
	lay_ranked(c, FLOOD, rank, turns, by)


# Lays Brainfog over c at `rank`: whoever it meets there (ground_afflicts()) saves or has its information clouded.
func fog(c: Vector2i, rank: int, turns: int, by: Unit = null) -> void:
	lay_ranked(c, BRAINFOG, rank, turns, by)


var _ranks := {}  # base terrain -> {rank: its copy}


# `base` at `rank`, a copy made once: its depth and drag x rank (a Flood: base depth 1, so rank deep, and named by it: "Flood III");
# ground that afflicts gets the rank as its level (the save's difficulty and the effects' rank) and its afflictions last rank turns.
func ranked(base: Terrain, rank: int) -> Terrain:
	var made: Dictionary = _ranks.get_or_add(base, {})
	if rank not in made:
		var t: Terrain = base.duplicate()
		t.set_meta(&"ranked_from", base)
		t.depth = base.depth * rank
		t.drag = base.drag * rank
		if base.depth > 0:
			t.name = "%s %s" % [base.name, Skill.roman(rank)]
		if not base.afflicts.is_empty():
			t.level = rank
			var fx: Array[Effect] = []
			for e: Effect in base.afflicts:
				var f: Effect = e.duplicate()
				f.turns = rank  # lasts as long as the layer
				fx.append(f)
			t.afflicts = fx
		made[rank] = t
	return made[rank]


# What c's ground puts on u as it steps or lands there: its afflicts, for their turns, unless u saves
# (Terrain.save_stat: a check at save_diff imposed at the ground's level). `at`: the cell if not u's own.
func ground_afflicts(u: Unit, t: Terrain) -> void:
	if t.afflicts.is_empty() or (t.save_stat != &"" and check(u, t.save_stat, null, Difficulty.dc(t.save_diff, t.level)).won):
		return
	for e in t.afflicts:
		u.afflict(e, (e.turns if e.turns else t.turns) + 1, t.level)


# Puts out fire on c (water, a Flood).
func douse(c: Vector2i) -> void:
	flames.erase(c)


# Floods drain as their setter's side ends its turns.
func _drain(side: Faction) -> void:
	for c: Vector2i in layers.keys():
		for l: Layer in layers[c].duplicate():
			if l.rank > 0 and l.turns > 0 and l.faction == side:
				l.turns -= 1
				if l.turns <= 0:
					layers[c].erase(l)
					_restack(c)


func _let_go(u: Unit, s: Skill) -> void:
	for e in s.effects:
		u.timed.erase(e)
		Unit.altered()
	for e in u.timed.keys():
		if u.timed[e].lasting and u.timed[e].skill == s:
			u.timed.erase(e)  # a grip its behaviour put on (Hitch)
			Unit.altered()


# Forced movement (Behaviours/displace.gd, Kick, Send Off, the shove, fear and entrance effects): t moves up
# to n tiles from `from` - away (dir 1) along the line from it through t, or toward it (dir -1), a step at a
# time straight for it, stopping beside it - a tile at a time, stopping short of the map's edge, a hole or
# another unit. Ground it's moved over does nothing to it. Only a unit's own doing turns it (docs/plans/w3-facing.md): a
# push, a draw or a teleport leave its facing as it was, but fear and entrance (SELF_DRIVEN) are the unit walking
# itself - it faces along the way it went and pays the tiles in movement and AP, whatever it has left.
# Teleporting, it goes straight to the furthest free tile on that line, n tiles out or nearer (place(): a
# trap there springs), never past `from`. Returns the tiles it went (0: none).
# Whoever moved lets go: a grapple t is held in, or holds others in, ends (_let_go()). Driven away and
# stopped short by a unit or the edge, t takes SLAM blunt damage for each tile unspent - and the unit it
# struck the same (docs/plans/fear.md). `tags` (shove, fear, entrance) ride on the move (driven) and on that
# damage, so effects and passives tagged so count on it; `by` is who drove it, credited with the blow.
func displace(t: Unit, from: Vector2i, dir: int, n: int, teleport := false, tags: Array[StringName] = [], by: Unit = null) -> int:
	var line := Vector2(t.cell - from).normalized() * signf(dir)
	var start := t.cell
	var went := 0
	var hit := false
	var own := tags.any(func(x: StringName): return x in SELF_DRIVEN)
	var cost := 0.0
	if teleport:
		for k in range(n, 0, -1):
			var c := Vector2i((Vector2(start) + line * k).round())
			if c != start and c != from and on_map(c) and not unit_at(c) and (dir > 0 or Command.tiles(start, c) < Command.tiles(start, from)) and place(t, c):
				went = k
				break
	else:
		for k in range(1, n + 1):
			var c: Vector2i
			if dir < 0:
				if next_to(t.cell, from):
					break
				var d := from - t.cell
				c = t.cell + Vector2i(signi(d.x), signi(d.y))
			else:
				c = Vector2i((Vector2(start) + line * k).round())
				if c == t.cell:
					continue
			var prev := t.cell
			if not on_map(c) or not move(t, c):
				if dir > 0:
					hit = _slam(t, c, n - went, tags, by)
				break
			if _fall_through(t, c):
				went += 1
				break
			if own:
				cost += stride(t, prev, c, terrain(prev), terrain(c), {}, null)
			went += 1
	if went > 0:
		if own:
			t.turn(t.cell - start)
			t.walked(went, cost)
		_break_grips(t)
	if went > 0 or hit:
		driven.emit(t, by, tags, went, hit)
	return went


# SLAM blunt damage to t for each of the `left` tiles it didn't get, driven into c (the unit there, or the
# map's edge); the unit takes the same. True if it hurt (the push was stopped, with tiles to spare).
func _slam(t: Unit, c: Vector2i, left: int, tags: Array[StringName], by: Unit) -> bool:
	if left <= 0 or not t.is_alive():
		return false
	var hurt: Array[StringName] = [&"blunt"]
	hurt.append_array(tags.filter(func(x: StringName): return x not in hurt))
	var other := unit_at(c) if on_map(c) else null
	t.hit(SLAM * left, hurt, by)
	if other and other != t and other.is_alive():
		other.hit(SLAM * left, hurt, by)
	return true


# Draws t up to n tiles toward `to`, a step at a time, stopping beside it or at anything in the way (displace()).
func pull(t: Unit, to: Unit, n: int, tags: Array[StringName] = [], by: Unit = null) -> int:
	return displace(t, to.cell, -1, n, false, tags, by)


# Drives t up to n tiles straight away from `from` (displace()). Returns the tiles it went.
func push(t: Unit, from: Unit, n: int, tags: Array[StringName] = [], by: Unit = null) -> int:
	return displace(t, from.cell, 1, n, false, tags, by)


# Teleports t up to n tiles straight away from `from` (displace()). False if no tile on the line is free.
func send(t: Unit, from: Unit, n: int) -> bool:
	return displace(t, from.cell, 1, n, true) > 0


# Puts u on c without walking there (a teleport): no movement paid, no trail of debris, nothing
# brushed past on the way - but a trap there springs, and it takes its first look around.
func place(u: Unit, c: Vector2i) -> bool:
	if not move(u, c):
		return false
	if _fall_through(u, c):
		return true
	_arrive(u, c)
	_portal(u)
	return true


# u was just put on c by something other than its own walking (forced move, teleport, jump). With no footing there (void,
# and it neither floats nor flies) it falls through: slain as at 0 HP, by the one route downed or removed units take, and
# told (fell_through). True if it fell. Walkers never path onto void (_cost() 99), so only forced moves reach this.
func _fall_through(u: Unit, c: Vector2i) -> bool:
	if not u.is_alive() or footing(u, c):
		return false
	fell_through.emit(u)
	u.slay()
	return true


# What a unit put on c without walking meets there.
func _arrive(u: Unit, c: Vector2i) -> void:
	if terrain(c).is_trap():
		spring(c, u)
	if u.is_alive():
		Mirage.step(self, u, c)
	if c in marks and u.is_alive():
		_trigger(u, c, &"enter")
	if u.is_alive():
		_first_look(u)


# Portal tiles (tag portal: a Starway) come in pairs. Stepping onto one that is powered (a star tile the signal reaches),
# a unit comes out on its pair, if that's free: a teleport (place() without the chain: no second hop), where it stood or
# where a walk ends. Not a walk's passing tiles.
func pair_portals(a: Vector2i, b: Vector2i) -> void:
	portals[a] = b
	portals[b] = a


# Where u stepping onto `from` would come out: its pair when powered and free, else `from`.
func _exit_of(u: Unit, from: Vector2i) -> Vector2i:
	if from not in portals or not u.is_alive() or unit_at(portals[from]) or not (signal_at(from) >= 0 or not has_star(from)):
		return from
	return portals[from]


# A walk that passes a powered portal (not its last tile) comes out on the pair, and goes on if the next step is beside it
# (and through a second Starway there, and so on); otherwise it ends there. Edits the path and costs in place (a hop costs
# nothing); [entry, exit, entry, exit...] for the hops it made.
func _cross(u: Unit, path: Array[Vector2i], costs: Array[float]) -> Array[Vector2i]:
	var hops: Array[Vector2i] = []
	var i := 0
	while i < path.size() - 1:
		var to := _exit_of(u, path[i])
		if to == path[i]:
			i += 1
			continue
		var entered := path[i]
		var rest := path.slice(i + 1)
		var rest_costs := costs.slice(i + 1)
		path.resize(i + 1)
		costs.resize(i + 1)
		path.append(to)
		costs.append(0.0)
		hops.append_array([entered, to] as Array[Vector2i])
		if maxi(absi(rest[0].x - to.x), absi(rest[0].y - to.y)) > 1:
			break
		path.append_array(rest)
		costs.append_array(rest_costs)
		i += 2  # on from the tile after the exit (stepping back onto the exit's own portal isn't a hop)
	return hops


func _portal(u: Unit) -> void:
	var from := u.cell
	var to := _exit_of(u, from)
	if to == from:
		return
	if move(u, to):
		_arrive(u, to)
		ported.emit(u, from, to)


# A heal: its wounds of rank `power` or less cleared (an effect's wound flag), then hp back, plus
# per_wound for each wound cleared (First Aid: rank). Returns the wounds cleared. A debuff to be overcome
# on t (the overcome stat: Curse of the Coyote) takes it instead: it wears max(power, 1) of its ranks away,
# and the heal does nothing else. rounded: how luck rounded the hp (Luck.rounded(): Unit.heal()). tags: the heal's own (its skill's: Unit.heal(), the healed stat).
func mend(t: Unit, hp: int, power: int, per_wound := 0, rounded := 0, tags: Array[StringName] = []) -> int:
	for e: Effect in t.timed.keys():
		if e.stat == "overcome" and e.helps() < 0:
			t.timed[e].rank -= maxi(power, 1)
			if t.timed[e].rank <= 0:
				t.timed.erase(e)
				Unit.altered()
			return 0
	var n := 0
	for e in t.timed.keys():
		if e.wound and t.timed[e].rank <= power:
			t.timed.erase(e)
			Unit.altered()
			n += 1
	t.heal(hp + per_wound * n, true, rounded, tags)
	return n


# Where a dragging skill (Drown) would take t: the nearest free ground with its tag, by how far t
# must be dragged, that the caster could walk to (within what its AP buys); null if there's none.
func drag_spot(caster: Unit, skill: Skill, t: Unit) -> Variant:
	return drag_spot_to(caster, skill.drags(), t)


# The same for ground tagged `tag` (Behaviours/drag.gd).
func drag_spot_to(caster: Unit, tag: StringName, t: Unit) -> Variant:
	var best: Variant = null
	var walk := caster.move_left()
	for c in cells_near(caster.cell, walk):
		if tag not in terrain(c).tags or (unit_at(c) and unit_at(c) != t):
			continue
		if Command.tiles(caster.cell, c) > walk:
			continue
		if best == null or Command.tiles(t.cell, c) < Command.tiles(t.cell, best) or (Command.tiles(t.cell, c) == Command.tiles(t.cell, best)
				and Command.tiles(caster.cell, c) < Command.tiles(caster.cell, best)):
			best = c
	return best


# Off a dragging skill's contest roll: its check's range penalty a tile it must drag the foe (Drown: 1),
# less (rank - 1) a tile (SkillCheck.penalty()).
static func drag_penalty(skill: Skill, rank: int, n: int) -> int:
	return skill.check.penalty(rank, n) if skill.check else 0


# Drags t onto `to` and the caster in beside it: onto free ground with the tag if there's any (Drown:
# submerging both), else the nearest free tile. Ground passed over does nothing to either.
func drag(caster: Unit, t: Unit, to: Vector2i, tag: StringName) -> void:
	move(t, to)
	var best := []
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var c := to + Vector2i(dx, dy)
			if c == to or not on_map(c) or (unit_at(c) and unit_at(c) != caster):
				continue
			var key := [int(tag in terrain(c).tags), -Command.tiles(caster.cell, c)]
			if best.is_empty() or key > best[0]:
				best = [key, c]
	if not best.is_empty() and best[1] != caster.cell:
		move(caster, best[1])


# What a persona of rank p can put forward through Personify: stances (Friendly from II, the wrong
# team from III), a level it claims (II), and a name from its pools (III).
static func stances(p: int) -> Array[String]:
	var out: Array[String] = [""]
	if p >= 2:
		out.append("Friendly")
	if p >= 3:
		out.append_array(["Enemy", "Aggressive", "Passive", "Traitor"])
	return out


# Personify's active half (Skill.hybrid): pays its AP, then changes what u's persona puts forward, as
# far as its persona rank allows - up to its Personify rank of changes a use (persona_changes()). It
# advertises while it puts anything forward, and stops once it puts nothing (or clears it all).
# changes: {vibe: Array[String] (I), stance: String (II: Friendly; III: the rest), shows_level: int
# (II; 0: none claimed), tags: Array[StringName] (identity, III), adjective, noun: String (III),
# clear: bool (everything off, as one change)}.
func personify(u: Unit, s: Skill, changes: Dictionary) -> bool:
	if not _acting(u) or not s.hybrid or u.rank(s) == 0 or persona_changes(u, s, changes) > u.rank(s) or not u.pay_for(s):
		return false
	var p := persona_rank(u, s)
	if changes.get("clear", false):
		changes = {vibe = [], stance = "", shows_level = 0, tags = [], adjective = "", noun = ""}
	if changes.get("stance", u.stance) in stances(p):
		u.stance = changes.get("stance", u.stance)
	if p >= 2:
		u.shows_level = maxi(changes.get("shows_level", u.shows_level), 0)
	if p >= 1 and changes.has("vibe"):
		u.shows_vibe.assign(changes.vibe)
	if p >= 3 and changes.has("tags"):
		u.shows_tags.assign(changes.tags)
	if p >= 3 and (changes.has("adjective") or changes.has("noun")):
		u.set_alias(changes.get("adjective", ""), changes.get("noun", ""))
	var forward := not (u.shows_vibe.is_empty() and u.shows_tags.is_empty()) or u.stance != "" or u.shows_level > 0 or u.alias != ""
	if forward != u.is_on(s):
		u.toggle(s)
	used.emit(u, s, u, 0)
	return true


# How many things `changes` changes about u's persona: its stance, the level it claims and the name it
# goes by count one each; each vibe word or identity tag put on or taken off, one each. Clearing it
# all is one.
static func persona_changes(u: Unit, _s: Skill, changes: Dictionary) -> int:
	if changes.get("clear", false):
		return 1
	var n := 0
	for k in ["stance", "shows_level"]:
		if changes.has(k) and changes[k] != u.get(k):
			n += 1
	if (changes.has("adjective") or changes.has("noun")) and (changes.get("adjective", "") + " " + changes.get("noun", "")).strip_edges() != u.alias:
		n += 1
	for pair in [["vibe", u.shows_vibe], ["tags", u.shows_tags]]:
		if changes.has(pair[0]):
			var now: Array = changes[pair[0]]
			n += now.filter(func(x): return x not in pair[1]).size() + pair[1].filter(func(x): return x not in now).size()
	return n


# u's persona rank with s switched on.
static func persona_rank(u: Unit, s: Skill) -> int:
	return roundi(u.stat(&"persona")) + (0 if u.is_on(s) else u.rank(s))


func _acting(u: Unit) -> bool:
	if u == _reactor:
		return phase == Phase.TURNS and u.is_alive() and not u.stopped()  # answering a moment (react_cast()), whoever's turn it is
	if interrupter:
		return u == interrupter and phase == Phase.TURNS and u.is_alive() and not u.stopped()  # only it, until it's done
	return phase == Phase.TURNS and (u.faction == turn or (posing(u) and u.follows.faction == turn)) and u.is_alive() and not u.stopped()


# Touching, diagonals included.
static func next_to(a: Vector2i, b: Vector2i) -> bool:
	return a != b and absi(a.x - b.x) <= 1 and absi(a.y - b.y) <= 1


# The sides in turn order that count toward the battle's end: all but neutral ones (Starmen).
func fighting() -> Array[Faction]:
	var out: Array[Faction] = []
	out.assign(order.filter(func(f: Faction): return not f.neutral))
	return out


# The map's objectives as side f is told of them (objectives), one line each; blanks dropped.
func objective_lines(f: Faction) -> Array[String]:
	var out: Array[String] = []
	for o in objectives:
		for l: String in String(o.call(f)).split("\n", false):
			out.append(l)
	return out


# How many sides are still fighting, allies counting as one.
func sides_left() -> int:
	var heads: Array[Faction] = []
	for f in fighting():
		if not heads.any(func(h: Faction): return Faction.friends(h, f)):
			heads.append(f)
	return heads.size()


# A side holding the field once the battle's over (allies hold it together), or null.
func victor() -> Faction:
	if winner:
		return winner if phase == Phase.OVER else null
	var left := fighting()
	return left[0] if phase == Phase.OVER and sides_left() == 1 and not left.is_empty() else null


# Whether side f won: the battle's over, it's still standing, and it or an ally holds the field.
func won(f: Faction) -> bool:
	return victor() != null and Faction.friends(victor(), f) and members(f).size() > 0


# --- The star lattice (the Astral Envoy)

func on_lattice(c: Vector2i) -> bool:
	return c in panes or c in starpower


# The starpower source c draws on: the fullest of the live sources feeding the signal on a lattice tile c (the
# cached field, _field(): its own, or the circuit's). Null if it's off the lattice or fed by none (empty sources are dead).
func star_source(c: Vector2i) -> Variant:
	if not on_lattice(c):
		return null
	var best: Variant = null
	for g: Vector2i in _field().get(c, [0, 0, []])[2]:
		if best == null or charge[g] > charge[best]:
			best = g
	return best


# How much faster Power comes back on c: x2 linked to a source with a little Power in it, up to x5 to a
# full one; x1 off the lattice, or linked only to empty sources.
func star_rate(c: Vector2i) -> float:
	var s: Variant = star_source(c)
	if s == null or charge[s] <= 0:
		return 1.0
	return lerpf(STAR_SLOW, STAR_FAST, charge[s] / float(STAR_CAPACITY))


# As its side's turn ends, on the lattice: Power back at star_rate() x its resting rate ((con mod +
# wis mod) / 2, at least 1), whatever it did; Energy that isn't Power gets STAR_ENERGY of the boost.
func _starlight(u: Unit) -> void:
	var m := star_rate(u.cell)
	if m <= 1.0:
		return
	var k := maxi(u.rounded((u.mod(&"constitution") + u.mod(&"wisdom")) / 2.0), 1)
	var n := u.rounded(k * m) if u.powered() else u.rounded(k * (m - 1.0) * STAR_ENERGY)
	u.grant_energy(n)  # also forwards n to a reserve acting as Power (Starpower)
	u.grant_power(u.rounded(k * m) - n)  # which comes back by the whole boost: the rest


# The at_end of each live source feeding c's signal (_field(): its own reach, or through the powered
# wiring of its circuit), c itself aside (its own ground already counts): a generator's Power
# Siphon reaches whoever ends a turn on its platform or beside its wires.
func circuit_ends(c: Vector2i) -> Array[Effect]:
	var out: Array[Effect] = []
	var f: Array = _field().get(c, [])
	if f.is_empty():
		return out
	for g: Vector2i in f[2]:
		if g == c:
			continue
		for l: Layer in layers.get(g, []):
			if l.terrain.source:
				for e in l.terrain.at_end:
					if e not in out:
						out.append(e)
	return out


# The highest rank among the sources feeding c's signal (c itself aside): the penalty on weathering their at_end.
func signal_rank(c: Vector2i) -> int:
	var r := 0
	for g: Vector2i in _field().get(c, [0, 0, []])[2]:
		if g != c:
			r = maxi(r, _rank(g))
	return r


# --- Signal: astral power as a field (docs/plans/w22-signal.md)
# Sources radiate signal (radiate()): a generator its charge's worth (a tile per 20%, up to
# its rank), a starpane its rank while its circuit is live. Star flooring needs it: Stardust regrows in
# it (_repair_tiles()). Worked out again only when layers or charge change (_signal_key), never per read.

# Signal from {cell: power} sources (any source: a generator, one a skill lays): each reaches `power`
# tiles out, a tile less left each tile away, Manhattan (a diagonal step costs 2), through anything.
# cell -> [signal left (power - distance, 0 at its edge), the nearest reaching source's distance, what
# feeds it (feeds[source] of each source reaching it, merged)].
static func radiate(sources: Dictionary, feeds := {}) -> Dictionary:
	var out := {}
	for s: Vector2i in sources:
		var p: int = sources[s]
		if p <= 0:
			continue
		var by: Array = feeds.get(s, [])
		for dx in range(-p, p + 1):
			var w := p - absi(dx)
			for dy in range(-w, w + 1):
				var c := s + Vector2i(dx, dy)
				var d := absi(dx) + absi(dy)
				var f: Array = out.get(c, [])
				if f.is_empty():
					out[c] = [p - d, d, by.duplicate()]
					continue
				f[0] = maxi(f[0], p - d)
				f[1] = mini(f[1], d)
				for g in by:
					if g not in f[2]:
						f[2].append(g)
	return out


# The board's sources: [{cell: power}, {cell: the live sources it carries}]. A layer with a power_rank
# that holds charge radiates min(rank, a tile per 20% of it); one that holds none (a starpane) its rank
# if its lattice circuit (side-on, on_lattice()) holds a ranked source with charge in it.
func signal_sources() -> Array:
	var comp := {}
	var live: Array = []  # each circuit's live sources
	for c: Vector2i in panes.keys() + starpower.keys():
		if c in comp:
			continue
		var lv: Array = []
		comp[c] = live.size()
		live.append(lv)
		var queue: Array[Vector2i] = [c]
		while not queue.is_empty():
			var at: Vector2i = queue.pop_back()
			if charge.get(at, 0) > 0 and _rank(at) > 0:
				lv.append(at)
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = at + d
				if n not in comp and on_lattice(n):
					comp[n] = comp[c]
					queue.append(n)
	var power := {}
	var feeds := {}
	for c: Vector2i in layers:
		var r := _rank(c)
		if r <= 0:
			continue
		var lv: Array = live[comp[c]] if c in comp else []
		var p := mini(r, floori(float(SIGNAL_FULL) * charge[c] / STAR_CAPACITY)) if c in charge else (r if not lv.is_empty() else 0)
		if p > 0:
			power[c] = p
			feeds[c] = lv
	return [power, feeds]


func _rank(c: Vector2i) -> int:
	var r := 0
	for l: Layer in layers.get(c, []):
		r = maxi(r, l.power if l.power > 0 and l.terrain.power_rank > 0 else l.terrain.power_rank)
	return r if r > 0 or c not in starpower else SIGNAL_FULL  # an unranked source holding charge (a startile) radiates up to full


func _field() -> Dictionary:
	var key := [_layer_ver, panes.hash(), charge.hash()]
	if key != _signal_key:
		_signal_key = key
		var s := signal_sources()
		_signal = radiate(s[0], s[1])
	return _signal


# Signal left on c (0 at a source's edge); -1: none reaches it (unpowered).
func signal_at(c: Vector2i) -> int:
	return _field().get(c, [-1])[0]


# How far c is from the nearest source whose signal reaches it; -1: none does.
func signal_near(c: Vector2i) -> int:
	var f: Array = _field().get(c, [])
	return f[1] if not f.is_empty() else -1


# Power Siphon, as its side's turn ends: it loses its power_siphon share of max HP and gains that share of its
# max Power (Energy, unless powered), each at least 1.
func _siphon(u: Unit) -> void:
	var k := u.stat(&"power_siphon")
	if k <= 0.0 or not u.is_alive():
		return
	if not _on_source(u.cell):  # on a source (generator, startile, starpane) it is fed, not drained
		u.damage(maxi(roundi(k * u.max_hp), 1))
	u.grant_energy(maxi(roundi(k * u.max_energy), 1))


# Whether c holds a signal source or starwork (a generator, startile or starpane).
func _on_source(c: Vector2i) -> bool:
	return c in starpower or c in panes or _rank(c) > 0


# How far a unit's sap reaches another: a tile side-on, +0.25 a size step past Medium of each, so
# larger units reach (and are reached on) diagonals.
func sap_reach(u: Unit, o: Unit) -> float:
	return 1.0 + 0.25 * (maxi(_size(u) - MEDIUM, 0) + maxi(_size(o) - MEDIUM, 0))


func _size(u: Unit) -> int:
	return roundi(u.stat(&"size")) if u.race else u.size


# Starsap, as its side's turn ends: it drains its sap in Energy (Power) from each unit of another side
# in sap_reach(), HP once their Energy runs out, into its own Power; what it can't hold fills the
# starpower sources, emptiest first. Once every source is full, it saps no more.
func _sap(u: Unit) -> void:
	var n := roundi(u.stat(&"sap"))
	if n <= 0 or (not charge.is_empty() and charge.values().all(func(x: int): return x >= STAR_CAPACITY)):
		return
	var drained := {}
	var got := 0
	for o: Unit in units_in(u.cell, func(o: Unit) -> float: return sap_reach(u, o), func(o: Unit) -> bool: return not Faction.friends(o.faction, u.faction) and o.is_alive(), true):
		if not o.is_alive():
			continue  # felled by what an earlier one drained (the loop used to ask as it went)
		var off := mini(o.energy, n)
		o.energy -= off
		o.damage(n - off)
		drained[o] = n
		got += n
	if drained.is_empty():
		return
	got -= u.grant_energy(got)
	var sources := charge.keys()
	sources.sort_custom(func(a: Vector2i, b: Vector2i): return charge[a] < charge[b])
	for c: Vector2i in sources:
		var put := mini(got, STAR_CAPACITY - charge[c])
		charge[c] += put
		got -= put
	sapped.emit(u, drained)


# Starkind, as its side's turn starts or ends: ending it off the lattice, it loses (1 - 0.2 x rank) of
# its max HP. On the lattice at full Power, it grows a Reforming stack each time; otherwise it loses
# one. Once its stacks reach its level, it reforms (Unit.reforms_into: a Starman) at full strength.
func _starkind(u: Unit, ending: bool) -> void:
	var k := u.starkind()
	if k <= 0 or not u.is_alive():
		return
	var on := on_lattice(u.cell)
	if ending and not on:
		u.damage(maxi(ceili(maxf(1.0 - 0.2 * k, 0.0) * u.max_hp), 1))
		if not u.is_alive():
			return
	var stacks: int = u.timed[REFORMING].rank if REFORMING in u.timed else 0
	stacks = stacks + 1 if on and u.energy >= u.max_energy else maxi(stacks - 1, 0)
	if stacks <= 0:
		u.timed.erase(REFORMING)
		Unit.altered()
		return
	var a := u.afflict(REFORMING, 1, stacks)
	a.rank = stacks
	a.lasting = true
	if stacks >= u.lv() and u.reforms_into:
		var c := u.cell
		units.erase(c)
		u.get_parent().remove_child(u)
		var now := summon(load(u.reforms_into), u.faction, c)
		reformed.emit(u, now)
		u.queue_free()


# --- Beastshape

# Beasts a Druid can take the form of (Beastshape): form -> [the ground it thrives on (tile tags), the
# biomes it belongs to, its traits]. A mote thrives on any elemental ground (MOTES). Traits count as
# its tags while shaped (Unit.has_tag()). Traits built: haste (+rank movement), tunneler (stone and dirt
# cost rank times less, to 1), elementstrike (its Strikes carry the ground's element, rank uses:
# Elemental Strike's way) and aquatic (a pike: water costs 1 to enter, never drowns - _cost(), _grip()). Climber, blindsense,
# floating, siphon and coalesce wait (docs/todo/classes.md: Druid).
const FORMS := {
	&"rabbit": [[&"grass", &"dirt"], [&"sylvan", &"montane", &"xeric", &"nival"], [&"haste"]],
	&"squirrel": [[&"wood", &"leaves", &"brush", &"shrubbery"], [&"sylvan", &"montane"], [&"climber"]],
	&"mole": [[&"stone", &"dirt", &"rock"], [&"sylvan", &"montane", &"xeric"], [&"blindsense", &"tunneler"]],
	&"wisp": [[&"star", &"void"], [&"astral"], [&"siphon", &"floating"]],
	&"pike": [[&"water", &"wet"], [&"thalassic"], [&"aquatic"]],
	&"mote": [[], [&"astral"], [&"elementstrike", &"coalesce"]],
}
# Elemental ground a mote thrives on: tile tag -> [the element its Strikes carry, the elemental it
# would Coalesce into].
const MOTES := {
	&"water": [&"water", "Undine"], &"wet": [&"water", "Undine"], &"dark": [&"dark", "Wraith"], &"light": [&"light", "Seraph"],
	&"magic": [&"magical", "Sandestin"], &"stone": [&"earth", "Oread"], &"rock": [&"earth", "Oread"], &"earth": [&"earth", "Oread"],
	&"grass": [&"nature", "Sprite"], &"leaves": [&"nature", "Sprite"], &"shrubbery": [&"nature", "Sprite"], &"fire": [&"fire", "Ifrit"],
	&"sand": [&"air", "Djinn"], &"desert": [&"air", "Djinn"], &"ice": [&"ice", "Hrimling"], &"snow": [&"ice", "Hrimling"],
}
const TUNNELS: Array[StringName] = [&"stone", &"dirt", &"rock"]


# The beast u could become where it stands: [form, element] for the first of FORMS of a biome it
# picked thriving on its ground (a mote: the first elemental tag there), or [] for none. `among`: only
# these forms, whatever its biomes (a Pet: the ground alone picks, Behaviours/pet.gd).
func form_for(u: Unit, among: Array = []) -> Array:
	var biomes := u.biomes()
	for f: StringName in FORMS:
		if among.is_empty() and not (FORMS[f][1] as Array).any(func(b: StringName): return b in biomes):
			continue
		if not among.is_empty() and f not in among:
			continue
		if f == &"mote":
			for t in u.ground:
				if t in MOTES:
					return [f, MOTES[t][0]]
		elif (FORMS[f][0] as Array).any(func(t: StringName): return t in u.ground):
			return [f, &""]
	return []


# --- Sol's fire

# Fire a unit takes from a burning tile: 1d8 + its setter's wis mod (at least 1), fire and
# environmental (Flamedance wards it).
func flame(u: Unit, f: Flame, why: String) -> void:
	var by: Unit = f.by if is_instance_valid(f.by) else null
	react(&"hit", u, by)  # a moment with no cast to swap (Behaviour.Reaction.cast is null): the ground did it
	var n := u.hit(maxi(roll(Vector2i(1, 8)) + f.bonus, 1), [&"fire", &"environmental"] as Array[StringName], by)
	burned.emit(u, n, why)


# Evading (Glossary: Evadable): a dex check against dc. Passing, none of it lands (0); failing by a
# quarter of the dc or less, half (0.5); otherwise all of it (1). Without its reactions (Unit.reacts(): Jammed,
# helpless), it can't try: all of it.
func evade(u: Unit, dc: int) -> float:
	if not u.reacts():
		evaded.emit(u, 0, dc, 1.0)
		return 1.0
	var roll := check(u, &"dexterity", null, dc, {role = &"defensive"})
	var share := 0.0 if roll.won else (0.5 if roll.mine.total >= ceili(dc * 0.75) else 1.0)
	evaded.emit(u, roll.mine.total, dc, share)
	return share


# --- Evade (docs/plans/w28-evade-core.md)

# Moving out of an area to escape its blow: a dex check in place of the usual one, rank rungs easier, a rung harder for each tile it
# must travel (Evasion.rungs()), its movement paid in AP (Unit.walked()).
const EVADE_DIFFICULTY := &"standard"  # what an area with no difficulty of its own sets for an Evade

# What u can do to Evade the tiles `danger`: an Evasion shaped by its passives (Behaviour.evading()), starting at `reach` tiles
# (card 9: a unit that escapes only by its armor's dex part gets 1 or more here). reach 0 at the end: it can't.
func evasion_for(u: Unit, danger: Array[Vector2i], reach := 0) -> Evasion:
	var ev := Evasion.new()
	ev.unit = u
	ev.danger = danger
	ev.reach = reach
	for h in u.hooks():
		h[0].evading(self, u, h[1], ev)
	return ev


# Fills in ev's untargeted tile: the nearest one within its reach that u can stand on and pay to reach (what its AP buys, move_left(): a walk's price
# tile by tile along the line, stride()), fewest tiles then cheapest. False: none (not reacting, held, no reach, no tile, no AP).
func plan_evasion(ev: Evasion) -> bool:
	_lure_open()
	var planned := _plan_evasion(ev)
	_lure_close()
	return planned


func _plan_evasion(ev: Evasion) -> bool:
	var u := ev.unit
	if ev.reach <= 0 or not u.is_alive() or not u.reacts() or held_by(u) or u.cell not in ev.danger:
		return false
	var best := []
	for c in cells_near(u.cell, ev.reach):
		var n := Command.tiles(u.cell, c)
		if n < 1 or n > ev.reach or c in ev.danger or unit_at(c) != null or not footing(u, c) or terrain(c).is_trap():
			continue
		var cost := 0.0
		var prev := u.cell
		var from := terrain(u.cell)
		for at in line(u.cell, c, u.luck, u):
			var t := terrain(at)
			cost += stride(u, prev, at, from, t, {}, unit_at(at))
			prev = at
			from = t
		cost /= 1.0 + ev.efficiency
		if cost > u.move_left() + 0.0001:
			continue
		if best.is_empty() or n < best[0] or (n == best[0] and cost < best[1] - 0.0001):
			best = [n, cost, c]
	if best.is_empty():
		return false
	ev.tiles = best[0]
	ev.cost = best[1]
	ev.cell = best[2]
	return true


# u Evades: plans (plan_evasion()), rolls its dex check against a `tag` difficulty at `rank` (+ flat) moved evasion.rungs() rungs
# (Difficulty.shifted()), and pays for the move whatever comes of it. Passing, or failing by a quarter of the DC or less, it ends on
# the tile it made for (unless it stays: Limbo); failing worse, it's caught where it stood, all of it landing (evade()).
# Returns the share that lands, or -1 when it can't Evade at all (the area's own check applies).
func evade_moving(ev: Evasion, tag: StringName, rank: int, flat := 0) -> float:
	if not plan_evasion(ev):
		return -1.0
	var u := ev.unit
	var share := evade(u, Difficulty.shifted(tag, rank, ev.rungs()) + flat)
	var from := u.cell
	u.walked(0 if ev.stay else ev.tiles, ev.cost)
	if share < 1.0 and not ev.stay and move(u, ev.cell):
		_arrive(u, ev.cell)
		u.turn(ev.cell - from)
		evasion_moved.emit(u, from, ev.cell)
	return share


# The dex part of armor (Unit.armor_dex()): a foe's attack that missed u by no more than that only missed because u is nimble, and
# nimble means moving: u must Evade to a tile the blow doesn't target (evasion_for(), reach DEX_REACH, a dex check against an
# EVADE_DIFFICULTY at the attacker's rank, its passives easing it: Evasive Technique, Limbo, Blade Dance). Making it, the miss stands;
# caught, or unable to move at all (no move AP, no free tile, held, not reacting), the dex part is restricted - DEX_LOST of it
# stops counting - and the near miss is a hit. docs/plans/w28-dex-dodge.md.
const DEX_REACH := 1  # tiles every unit may step to dodge by its armor's dex
static var dex_dodges := true  # off: dex always armors (a sim or test may switch it)
static var dex_lost := 1.0  # the share of the dex part a unit that can't Evade loses (1: all of it)

func _dex_dodge(caster: Unit, target: Unit, hit: Check.Roll) -> void:
	if not dex_dodges or caster == target or not hit.check or hit.check.is_fixed or Faction.friends(caster.faction, target.faction):
		return
	var dex := target.armor_dex()
	var short := -hit.margin()
	if dex <= 0 or short > dex or not target.is_alive():
		return
	var v := use_of(caster)
	var rank := caster.rank(v.skill) if v and v.skill else 1
	var danger: Array[Vector2i] = [target.cell]
	var share := evade_moving(evasion_for(target, danger, DEX_REACH), EVADE_DIFFICULTY, maxi(rank, 1))
	if share < 0.0 or share >= 1.0:  # it couldn't move, or was caught moving: the dex part is restricted
		if short <= floori(dex * dex_lost + 0.0001) or share >= 1.0:
			hit.judge(Check.HIT)


# What a forecast of u's attack with s on t makes of the dex dodge (_dex_dodge(): the target must Evade to keep a near miss), as u
# `eyes` judges it (Perception.judge(): a poor judge reads less of it, ForecastTuning; one reading its own dodge, all of it). [chance the Evade is caught moving (the whole dex
# part stops counting), chance it can't Evade at all (dex_dodges' dex_lost share of it stops counting), the dex part]; zeros when
# nothing is at stake. The chances are as the dodge would roll them: the same Evasion, difficulty at s's rank, the target's dex check.
func dodge_stakes(u: Unit, s: Skill, t: Unit, eyes: Unit = null) -> Array[float]:
	var none: Array[float] = [0.0, 0.0, 0.0]
	if not dex_dodges or u == t or Faction.friends(u.faction, t.faction) or not s.attacks():
		return none
	var dex := t.armor_dex()
	if dex <= 0 or not t.is_alive():
		return none
	var ev := evasion_for(t, [t.cell] as Array[Vector2i], DEX_REACH)
	var caught := 0.0
	var unable := 1.0
	if planned(func() -> bool: return plan_evasion(ev)):  # a forecast, never the dodge: pricing its tiles' lines flips coins (Battle.planned(): the rng put back)
		var dc := Difficulty.shifted(EVADE_DIFFICULTY, maxi(u.rank(s), 1), ev.rungs())
		caught = 1.0 - Battle.odds(t, &"dexterity", null, ceili(dc * 0.75), {role = &"defensive"})  # (evade(): under a quarter off the DC is only half)
		unable = 0.0
	var tune := ForecastTuning.current()
	var read := clampf(tune.read_floor + (1.0 - tune.read_floor) * pow(clampf(Perception.judge(eyes if eyes else u, 1.0, eyes == t, &"", -1.0, t), 0.0, 1.0), tune.read_curve), 0.0, 1.0)
	return [caught * read, unable * read, float(dex)]


# Using a skill from a burning slot (Unit.burning_slots()) burns its user.
func _burn(u: Unit, s: Skill) -> void:
	var hot := u.burning_slots()
	for i in u.span(s):  # one that takes several slots burns once, from the first of its slots alight
		if i in hot:
			var n := u.hit(hot[i][0], [&"fire"] as Array[StringName], hot[i][1])
			burned.emit(u, n, "its slot burns")
			return


# Discipline (a toggle): an attack on a foe burns all the AP its user has left (not dex move AP) into
# it (Unit.disciplined, for this attack). What that buys is its points, discipline_points(): each is
# DISCIPLINE_HIT to hit, DISCIPLINE_DAMAGE x the attack's stat mod (at least 1) more damage, and a whole
# one a face lower to crit on. Holding a reserve that aims (Focus), it gets half the points back into
# it, rounded up. The less it has spent this turn, the more there is to burn.
func _discipline(u: Unit, s: Skill, foe: bool) -> void:
	u.disciplined = 0
	if u.stat(&"discipline") <= 0.0 or not foe or not (s.attacks() or s.chains()):
		return
	var left := 0.0
	for p in u.ap:
		if p.only != &"move":
			left += p.amount
	var burn := floori(left + 0.0001)
	if burn > 0 and u.pay(burn, &"skill"):
		u.disciplined = burn
		for r in u.pools():  # a steadied mind: Focus comes back a little
			if r.aims and u.pools()[r] > 0:
				u.set_store(r, u.store(r) + ceili(discipline_points(u) / 2.0 - 0.0001))
		disciplined.emit(u, burn)


# What a AP burned at Discipline rank r buys: a ^ (r / (r + 1)). One AP is one point at any rank; past
# that returns diminish, less so each rank, flattening toward one point an AP (docs/plans/small-notes.md).
static func discipline_curve(a: float, r: float) -> float:
	return pow(a, r / (r + 1.0)) if a > 0.0 and r > 0.0 else 0.0


# u's points of Discipline on the attack it's making (0 between attacks).
static func discipline_points(u: Unit) -> float:
	return discipline_curve(u.disciplined, u.stat(&"discipline"))


static func discipline_hit(u: Unit) -> int:
	return roundi(discipline_points(u) * DISCIPLINE_HIT)


static func discipline_keen(u: Unit) -> int:
	return floori(discipline_points(u) + 0.0001)


# The damage share it adds to s's hits: DISCIPLINE_DAMAGE a point, times s's stat mod (at least 1).
static func discipline_damage(u: Unit, s: Skill) -> float:
	if u.disciplined <= 0:
		return 0.0
	return discipline_points(u) * DISCIPLINE_DAMAGE * maxi(u.mod(u.wielded(s.stat(), u.skill_tags(s)), u.skill_tags(s)), 1)


# Priming (the prime stat: Chant), as its side's turn ends with it having waited (rested) through it: each
# such effect primes it (Unit.prime()) for the tags it bears - its next skill of them a rank higher, and its
# next rank gains of a reserve they pay for one more each.
func _prime(u: Unit) -> void:
	for p in u.effects_of(&"prime"):
		var r := roundi(p[0].amount * (p[1] if p[0].per_rank else 1))
		if r > 0:
			u.prime(p[0].tags, r)
			chanted.emit(u, r)


# A unit that rests on brush (the tag: reeds) tries to hide, as if it had cast Hide there for free (LocaleTuning.lie_low, at its own rank in
# it or lie_low_rank): rolled against those watching it, which may see through it, its trail scattered and those who saw it
# step into cover noting it (cast(), investigated). Resting turn's end (end_turn()).
func lie_low(u: Unit) -> void:
	var hide := LocaleTuning.tuning().lie_low
	if hide == null or not u.is_alive() or &"brush" not in terrain(u.cell).tags:
		return
	var r := maxi(u.rank(hide), LocaleTuning.tuning().lie_low_rank)
	var ri := u.mods(hide).irank(r, &"rank_impact")
	var eyes := watchers(u)
	var sights := _sightings(u)
	var g := resolve(guise(u, hide, u, ri, covered(u.cell)))
	var seen := evaluate(u, hide, g.d20, g.total)
	for e in hide.effects:
		var n := e.turns if e.turns else hide.lasts(r, u)
		var a := u.afflict(e, n, ri if e.per_rank else r)
		a.total = n
		a.fades = hide.fades
		a.until_move = hide.until_move
		a.skill = hide
		a.by = u
		a.since = turns_begun
		a.roll = g.total
		a.evaluated = seen
	investigate(u, hide, eyes, g.total)
	_scatter(u, g.total)
	_vanish(u, sights)


# --- Last stands, Level Down and Death

# A general defensive check of the whole unit: d20 + its average stat mod (Unit.average_mod()). Against
# an execute (Death, at its rank), cut by how hurt it is: x (HP left / max HP, Unit.execute_share()) /
# rank - and a check that executes, so check effects tagged execute add to it (Unit.check_bonus()).
func last_stand(u: Unit, execute := 0) -> int:
	return resolve(stand_roll(u, execute).cut(stand_share(u, execute))).total


# The d20 of u's last stand (last_stand()), uncut: what a forecast enumerates (Check.totals(): Level Down's odds).
static func stand_roll(u: Unit, execute := 0) -> Check:
	return Check.check(stand_bonus(u, execute), 0, Check.Kind.LAST_STAND)


# What a last stand adds to its d20 (last_stand()), and the share of it that counts.
static func stand_bonus(u: Unit, execute := 0) -> int:
	var bonus := u.check_bonus(&"", &"defensive", [&"execute"] as Array[StringName]) if execute > 0 else 0
	return u.average_mod() + u.best_defensive_bonus() + bonus


static func stand_share(u: Unit, execute := 0) -> float:
	return u.execute_share() / execute if execute > 0 else 1.0


# The share of a foe's defensive check that counts against an execute (a skill tagged execute, its own
# tag or a modifier's: Unit.skill_tags()) at rank
# r: its HP left / max HP (Unit.execute_share(): full while hale) / r, as Death cuts a last stand. 1
# against anything else.
# `by`: the skill, or its tags as its caster uses it (Unit.skill_tags()).
static func executed(t: Unit, by: Variant, r: int) -> float:
	var tags: Array = by.tags if by is Skill else by
	return t.execute_share() / maxi(r, 1) if &"execute" in tags else 1.0


# What skill's contingency (Skill.requires) gives caster using it on target at rank r: [hit, damage,
# edge], all 0 unmet. Its share and payoff go through the caster's modifiers (lambda: Modifiers.share(),
# pay()); a penalty's payoff (below 0) lambda leaves as it is.
# Its + hit also carries Density's or Diluted's shift on every check it makes (Modifiers.check).
func requirement(caster: Unit, skill: Skill, target: Unit, r: int) -> Array:
	var q := skill.requires
	var shift := caster.mods(skill).check
	if q == null:
		return [shift, 0, 0, 0, 0.0]
	var m := caster.mods(skill) if q.beneficial() else Modifiers.NONE
	var allies := units.values().filter(func(o: Unit): return Faction.friends(o.faction, caster.faction))
	if not q.met(caster, target, r, m.share(q.share), allies, roundi(caster.stat(&"concealment")), target != null and target != caster and ambushes(caster, target)):
		return [shift, 0, 0, 0, 0.0]
	return [m.pay(q.hit) + shift, m.pay(q.damage), q.edge, m.pay(q.turns), q.strength * m.potency if q.strength > 0.0 else q.strength]



# Impassioned Fighter: what its holder adds to a skill's primary mod used on a unit beside it.
static func passion(caster: Unit, target: Unit) -> int:
	return roundi(caster.stat(&"impassioned")) if target and target != caster and next_to(caster.cell, target.cell) else 0


# How strong a skill that decays with distance (Rejuvinate: Skill.decays) lands from caster on target:
# less its share a tile past the first between them, at least 0 - none off when the caster would pay
# for it wholly with mana. 1 for other skills.
func decay(caster: Unit, skill: Skill, target: Unit) -> float:
	if skill.decays <= 0.0:
		return 1.0
	var fund: Variant = caster.funding(skill)
	if fund is Reserve and (fund as Reserve).name == "Mana":
		return 1.0
	return maxf(1.0 - skill.decays * maxi(Command.tiles(caster.cell, target.cell) - 1, 0), 0.0)


# --- Synergy

# The others o shares what it makes out with (and, one way, a unit that Transmits to it: _transmits()): its leader, or its party, where either of the two has
# Synergy (leaders share with their whole party, members with their leader) - within the leader's
# command range of its party (Command.party_reach_of(): a Quartz Ring makes it endless).
func synergized(o: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for p: Unit in units.values():
		if p == o or not p.is_alive() or p.faction != o.faction:
			continue
		if _transmits(p, o):
			out.append(p)  # Transmit: p shares all it makes out with o, a unit of its side within its reach (F251)
			continue
		if not (p.follows == o or o.follows == p):
			var scan := o if _scans(o) else (p if _scans(p) else null)  # a raised unit with Synergy (the Scanner) shares with its whole side (F251)
			if scan != null and Command.tiles(o.cell, p.cell) <= Command.party_reach_of(scan.raised_by):
				out.append(p)
			continue
		var lead := p if o.follows == p else o
		if (o.stat(&"synergy") > 0.0 or p.stat(&"synergy") > 0.0) and Command.tiles(o.cell, p.cell) <= Command.party_reach_of(lead):
			out.append(p)
	return out


# Whether a, by Transmit (Effect stat `transmit`, its rank in tiles), shares all it makes out with b, a unit of its side within that reach.
func _transmits(a: Unit, b: Unit) -> bool:
	var reach := a.stat(&"transmit")
	return reach > 0.0 and Command.tiles(a.cell, b.cell) <= reach


# Whether u is a raised unit (a summoned drone) with Synergy and its summoner still standing: its reads are its side's (synergized()).
func _scans(u: Unit) -> bool:
	return u.raised_by != null and is_instance_valid(u.raised_by) and u.raised_by.is_alive() and u.stat(&"synergy") > 0.0


# The clearer of two reads: more detail, then HP made out, then not fooled.
static func clearer(a: Read, b: Read) -> bool:
	if a.net != b.net:
		return a.net > b.net
	if (a.hp != null) != (b.hp != null):
		return a.hp != null
	return b.deceived and not a.deceived


# As its side's turn ends, o gets its own first look at what its synergized partners make out that it
# needs a check for: suspicious tiles (inspect()), and units under a deceiving skill they saw through
# (investigate(), against that skill's roll). Once each.
func _synergize(o: Unit) -> void:
	for p in synergized(o):
		for c in suspicious(p):
			if c not in o.noticed:
				o.noticed[c] = true
				inspect(o, c)
		for t: Unit in units.values():
			if t == o or o.noticed.has(t):
				continue
			for e in t.timed:
				var a: Unit.Applied = t.timed[e]
				if a.skill and a.skill.investigated() and p in a.known_to and o not in a.known_to:
					o.noticed[t] = true
					investigate(t, a.skill, [o] as Array[Unit], a.roll)
					break


# u fell: its foes standing near share its worth (_share()), two shares to whoever struck it last,
# wherever it stands (if still standing and not on u's side). A unit pays out for falling only once.
func _award(u: Unit) -> void:
	if u.paid_fall:
		return
	u.paid_fall = true
	var k := u.last_hit_by
	if k and (not is_instance_valid(k) or not k.is_alive() or Faction.friends(k.faction, u.faction)):
		k = null
	_share(u, k, false)


# u, down or dead, was brought back by `by` (a resurrection, or healed back up from going down): its
# side standing near shares its worth (_share()), two shares to `by`. A unit pays out for this only
# once. Hearts and a Red Spinel Ring get a unit up on their own: nobody brings it back.
func rescued(u: Unit, by: Unit) -> void:
	if by and by != u and is_instance_valid(by):
		brought_back.emit(u, by)  # every time: a life saved again is saved again
	if u.paid_rise:
		return
	u.paid_rise = true
	_share(u, by if by and by != u and is_instance_valid(by) and by.is_alive() else null, true)


# u's worth (Unit.xp_worth()), split in shares: one for each unit standing within XP_NEAR of it - its
# foes as it falls, its side as it's saved - and two for k (the one who felled or saved it, if any).
# Each share rounds, at least 1 XP. The riders of a stack share like anyone else (units_in's `riders`).
# The player's starter keeps its levels for the next battle (Game.level, Game.xp).
func _share(u: Unit, k: Unit, saved: bool) -> void:
	var near := units_in(u.cell, XP_NEAR, func(o: Unit) -> bool: return o != u and o != k and o.is_alive() and Faction.friends(o.faction, u.faction) == saved, true, true)  # a stack's riders are in the fight: they share too
	var shares := near.size() + (2 if k else 0)
	if shares == 0:
		return
	var each := u.xp_worth() / float(shares)
	if k:
		_pay(k, maxi(roundi(each * 2.0), 1), u, saved)
	for o in near:
		_pay(o, maxi(roundi(each), 1), u, saved)


func _pay(o: Unit, n: int, from: Unit, saved: bool) -> void:
	if o.level >= Unit.MAX_LEVEL:
		return
	var levels := o.gain_xp(n)
	if o == player:
		Game.level = o.level
		Game.xp = o.xp
		Game.equipped = o.get_equipped()  # a level may have auto-equipped something
	gained_xp.emit(o, n, levels, from, saved)


# What a unit leaves as it falls: a roll of its loot table, and the pack it was still carrying (Unit.pack: armor it never
# got to put on), each as its own item - the pack spills whole, emptied, so nothing is dropped twice.
func _drops(u: Unit) -> Array[Item]:
	var out: Array[Item] = []
	var it := u.loot.roll(rng) if u.loot else null
	if it:
		out.append(it)
	out.append_array(u.pack)
	u.pack.clear()
	return out


func _on_died(u: Unit) -> void:
	if together and u not in _fallen_together:
		_fallen_together.append(u)  # it fell inside a together window: it still holds its tile till every ally has resolved (together_end())
		return
	if inside.has(u):
		inside.erase(u)
	elif unit_at(u.cell) == u:
		units.erase(u.cell)
		_vacated(u.cell)
	u.timed.clear()  # nothing ticks for the dead
	Unit.altered()
	end_channel(u)
	neutralize(u, &"killed")
	_award(u)
	for it in _drops(u):
		spoils.append([it, u.faction])
		dropped.emit(u, it)
	if u.reverts_to:  # a Starman falls back into a Starmote, keeping what Power it had
		var mote := summon(load(u.reverts_to), u.faction, u.cell)  # (a Starman)
		if mote:
			mote.energy = u.energy
			reverted.emit(u, mote)
	for o in units.values():
		if o.faction == u.faction:
			return  # faction still standing
	if u.faction in lasting:
		return  # more of them will come
	var i := order.find(u.faction)
	order.erase(u.faction)
	zones.assign(zones.filter(func(z: Zone): return z.faction != u.faction))  # nothing left to tick them
	for c in marks.keys():
		for m: Mark in marks[c].duplicate():
			if m.faction == u.faction:
				_drop_mark(c, m)
	if sides_left() < 2:
		phase = Phase.OVER
	elif turn == u.faction and not ending_turn:
		turn = order[i % order.size()]  # (a turn that is ending passes itself: end_turn())


func _enter(p: Phase) -> void:
	match p:
		Phase.INITIATIVE:
			order = roll_initiative()
			phase = Phase.TURNS if sides_left() > 1 else Phase.OVER
		Phase.TURNS:
			turn = order[0]
		Phase.OVER:
			for u: Unit in $Units.get_children():
				u.refund_auto()  # the player has its units back
				refill(u)
