class_name Unit
extends Node2D

signal hp_changed(was: int, now: int)
signal energy_changed(was: int, now: int)
signal overcharge_changed(was: int, now: int)  # its Overcharge buffer (overcharge) changed
signal reserve_changed(r: Reserve, was: int, now: int)
signal died(u: Unit)
signal leveled_up(u: Unit)  # level_up(): it gained a level (its glow flashes: _on_leveled_up(); the HUD sizes the glow by level)
signal taking_hit(u: Unit, blow: Dictionary)  # hit(): about to take blow.damage (from blow.by, tagged blow.tags; blow.raw: before mitigation); listeners may change it (Battle: Molothrus)
signal took_hit(u: Unit, blow: Dictionary)  # hit(): the blow as it lands, after taking_hit's listeners had their say (blow.damage final, maybe 0): reactions read this (its wince, _winced)
signal healed_short(u: Unit, wasted: int)  # heal(): wasted HP of a heal could not land, for Illusion Damage holds that room (u.healed_by is the healer: Battle makes it suspicious)
signal cleansed(u: Unit, ranks: int)  # Battle.cleanse(): ranks of debuffs came off it (its figure sighs with relief: _felt_relief; looks only)
signal being_healed(u: Unit, heal: Dictionary)  # heal(): about to get heal.hp back; listeners may take a cut (Battle: Molothrus)
signal recovered(u: Unit, pool: Variant, n: int)  # n came back to pool (&"hp", &"energy" or a Reserve) by heal(), grant_energy() or note_recovery() - never regen (Battle: RecoveryEndurance)
signal downed(u: Unit)  # it took mortal damage with a heart left: it gets up again as the turn ends (Battle._on_downed())
signal falling(u: Unit, hold: Dictionary)  # _landed(): it reached 0 HP; a listener may set hold.stay to hold it up there (Battle: Final Act)
signal lost_skills(u: Unit, skills: Array[Skill])  # skills stopped being equipped (an item taken off, a slot lost, unequipped: _sync_granted(), _arrange(), bar_clear()): Battle ends a channel on one
signal paid(u: Unit, s: Skill, wear: Exhaustion.Wear)  # pay_for(): one use of s, now counted in its exhaustion (Battle holds it open until its cast is over: Behaviour.wearing())
signal docking(u: Unit, d: Dictionary)  # dock_ap(): d.left AP are about to come off it past its own Con AP; listeners may absorb some, lowering d.left (Battle: Behaviour.docking(): Load Bearing)
signal disabling(u: Unit, d: Dictionary)  # disable(): d.skills are about to be switched off for d.turns by d.by (null: nobody); d.curse a curse's - listeners may change d.turns (Battle: Behaviour.disabling(): Coyote Charm, Coyote Scepter)
signal forgetting(u: Unit, now: bool)  # sync_forgotten(): it lost its memories (now true: the forgotten stat came on it) or got them back (false) - whoever holds a unit's memories lets go and returns them (Battle: _on_forgetting())
signal slaying(u: Unit, d: Dictionary)  # slay(): an instant death, with HP left; a listener may set d.defer to put it on borrowed time for that many rounds instead (Battle: Behaviour.slain(): an enchanted Coyote Charm)
signal dbno_changed(u: Unit, how: StringName)  # Downed (Scripts/Downed.gd), not the hearts' going down: &"down", &"saved", or what it died of (Downed.succumb())

# Stats with a base value on the unit; effects add to these and to any other named stat.
const CORE: Array[StringName] = [&"strength", &"dexterity", &"constitution", &"intelligence",
		&"wisdom", &"charisma", &"movement", &"reach", &"size"]
const BASE_AP := 10.0
const REAR_EDGE := 1  # Defense an attack from behind takes off its target: +1 to hit (defense(), side_of())
# The general trees, on the far right of the skills screen (general_trees()). Loaded on first use, not by a
# class-level preload: a preload here made Unit.gd's compile load the trees, their skills and Behaviour.gd,
# which needs Unit back - a cycle that left ~18 skills unloadable (Behaviour.gd "non-existent").
static var _general_trees: Array[SkillTab] = []
static func general_tree_list() -> Array[SkillTab]:
	if _general_trees.is_empty():
		for n in ['general', 'general_martial', 'general_specialist', 'general_caster', 'general_student', 'general_journeyman', 'general_scout', 'general_dancer']:
			_general_trees.append(load("res://Trees/" + n + ".tres"))
	return _general_trees
const POSTURES: Array[StringName] = [&"offensive", &"supportive", &"defensive"]  # how a skill can be used (Skill.serves())
const FURY_MOD := -5  # the mod of a stat of 1: a mental stat under Mindless Fury (mod())
const MENTAL: Array[StringName] = [&"intelligence", &"wisdom", &"charisma"]  # the stats of mental checks (bracing)
const MONSTER := "res://Roles/monster.tres"  # the Monster class: monster() builds one of a path
const FLEX := "Flex Tree"  # the choice of flex trees levelling offers (flex_choice()): its box's heading, and its picks' key in picked
const INVERTED := "Inverted"  # the choice of flex trees an inverted page sells for base stats (invert_choice(), buy_flex())
# The states a unit plays (animate()) -> the animation of its frames (Units/<Name>.tres, Util/anim.py) that
# shows it; one its frames lack falls back to waiting, then default (a lone base image: as it always was).
const ANIMS := {&"attacking": &"attacking", &"hit": &"hit", &"investigating": &"investigating", &"waiting": &"waiting"}
const PACED := ["movement", "initiative"]  # the Effect stats whose statuses slow or haste it (moods())
const FLEX_PAY := {&"martial": MENTAL, &"specialist": [&"strength", &"intelligence"], &"magical": [&"strength", &"dexterity", &"constitution"]}  # what an inverted page takes for a flex tree, by its type (SkillTab.flex_type()): martial a mental stat, specialist str or int, caster a physical stat
const FLEX_PRICE := 1  # base-stat points an inverted page takes for a flex tree, for good (buy_flex())
const FLEX_FLOOR := 6  # no inverted page takes a base stat below this (buy_missing())
const FLEX_SLACK := 2  # a generalist takes up a flex tree with each base stat this much below its floor (flex_needs())
const SPECIALIST_EDGE := 2  # tiers sooner a class with the Specialist tree reaches the other trees through Martialist and Thaumaturgist (_general_need())
const PLATE := "plate_"  # a slot a skill gives it beyond armor's own is named for the skill: plate_power_armor (u.get(slot) and u.set(slot, item) reach it, so the sheet and the outfit treat it as any slot)
const SUFFICIENT := 2  # the con or str mod that lets armor that eases heavy armor's drag lift it (armor_drag())
const CLASS_HP := 5  # a class unit's max HP before what its levels bring (Battle.from_role(); level_hp()) - its level 1 total is 5 + con mod + vigor, a Fighter 10
const SLOTS := 4  # skill slots at level 1; one more every 4 levels (slot_count()), plus any skills grant
const ENERGY_COLOR := Color("#e8c547")
const POWER_SIPHON := 1.5  # a siphon takes this much more from a powered unit (siphon()): Power is easier to siphon
static var OVERCHARGE: Effect:
	get: return load("res://Effects/overcharge.tres")
static var PRIMED: Effect:
	get: return load("res://Effects/primed.tres")
const OVERCHARGE_COLOR := Color("#6fd8e4")  # the unit card's Overcharge row: energy's own colour
const POWER_COLOR := Color("#f2a93b")  # Energy that's Power (Powerful): yellow tinted orange, pulsing white above 75% and blue when full
const HP_COLOR := Color("#3fbf4f")
const SHAPE_EDGE := Color("#8a8f9c")  # glow of a unit whose side can't be told
const SHAPE := Color(0.03, 0.03, 0.03)  # what a silhouette is painted: one that might be a monster in the brush (Read.silhouette())
const UI_LAYER := 2  # visibility_layer of a unit's bars and glow (a canvas cull-mask bit the HUD clears while the UI is hidden)
const GLOW := 0.55  # how strongly a unit glows in its side's colour
const MARK_TIME := 1.0  # seconds a mark (pop_mark(): ? suspected, ! seen through) takes to pop and fade
const DESATURATE := preload("res://Scenes/UI/desaturate.gdshader")
const GLOW_SHADER := preload("res://Scenes/UI/unit_glow.gdshader")  # shapes its glow: where it faces, and what later builds add (glow_param())
const HEADING_SIGHT := &"high"  # the wisdom a viewer needs to see which way a unit faces (Difficulty.stat_at: 14), as a lean in its glow
const HEADING := 0.5  # how much stronger the glow is on the side it faces, at its most (a share of its alpha): a lean, not a pointer
const FLASH := 2.0  # a level up flashes the glow this much stronger, settling back over FLASH_TIME
const FLASH_TIME := 0.6
const REACH_PER_LEVEL := 0.03  # a glow is this much larger per level above the viewer's side's average, smaller per level below
const REACH_MAX := 0.15  # ... never more than this either way
const PROMINENCE := 1.6  # a commandable unit's glow, this much stronger; x2 in high contrast
# The four strengths a unit's glow takes when the HUD has something to say with it (set_glow();
# HUD.glow_of()): barely for one out of reach this turn, somewhat for one only a walk that can't be
# counted on reaches, mostly for one a sure walk reaches, fully for one ready now.
enum Intensity { BARELY, SOMEWHAT, MOSTLY, FULLY }
const INTENSITY: Array[float] = [0.3, 0.65, 1.25, PROMINENCE]  # each strength's glow, times GLOW: the plain glow (1) sits between somewhat and mostly
const INTENSITY_SIZE: Array[float] = [0.8, 0.9, 1.15, 1.3]  # ...and how large it spreads
const DOWN_TILT := 1.35  # radians: a Downed unit lies over on its side (_lie())
const DOWN_SAT := 0.55  # ...and keeps this share of its colour, however the HUD sets it
const CONTRAST_GLOW := 1.6  # high contrast: glows this much stronger again
const TRIM_DARKEN := 0.45  # bar trim: the side's primary, this much darker
const BAR_WIDTH := 24.0


# A channel it holds (Metea): the skill, where it was cast, and its side's turns since.
class Channel:
	var skill: Skill
	var at: Vector2i
	var turns := 0
	var rank := 0  # Clairvoyance: its rank for this channel, rising each turn end it holds
	var pings: Dictionary[Unit, Vector2i] = {}  # Clairvoyance: the foes it sensed -> where (Battle.clairvoy())
	var switch: Variant  # a switch between what it runs on (Unit.toggle()): what it switches to, a Reserve or &"energy"; null: not a switch
	var from: Variant  # ...and what it leaves
	var held := 0  # ...and its side's turn ends it has held through idle (Unit.channel_held()): what it carries over

	func _init(s: Skill, c: Vector2i) -> void:
		skill = s
		at = c


# A seal (Effect stat seal): points of a pool locked out of its usable max until `source` is gone (seal()).
class Seal:
	var pool: StringName  # pool_id(): &"energy", or a reserve's name lowercased (&"mana")
	var points := 0  # locked as points...
	var share := 0.0  # ...or as this share of the pool's max, whichever the effect said
	var source: Variant  # what holds it: a Callable (true while it holds), an Object (a node or summon: valid, and alive if a Unit), or null (until the battle ends)
	var debt := false  # it may drive the pool into debt (Starnest)


# A timed effect on this unit: turns left, and the rank of the skill that applied it.
class Applied:
	var turns: int  # 0 with until_move: no limit
	var rank: int
	var fades := false  # when its turns run out, it loses a rank a turn instead of ending (Clever Disguise)
	var until_move := false  # ends once its holder moves, rather than standing still (Hide; still())
	var known_to: Array[Unit] = []  # units that saw through it (Battle.investigate()): it doesn't count against them
	var skill: Skill  # the skill that put it on, if one did
	var roll := 0  # what investigators must beat: its user's one roll as it was put on (Clever Disguise: d20 + cha mod + rank)
	var evaluated := false  # an ally's Self-evaluation saw that roll, so its side knows it
	var by: Unit  # the unit that put it on (a grapple's holder)
	var since := -1  # the side's turn it was put on (Battle.turns_begun): a bleed doesn't take that one
	var lasting := false  # no limit: it lasts until something ends it (a grapple: breaking free), or all battle (Ramut's Ire)
	var through: Array[Unit] = []  # allies its holder has seen straight through it (Haluca: their tags unscrambled; Battle.inspect())
	var total := 0  # the turns it was put on for: an arc's strength goes by how far through them it is (wauaw)
	var scale := 1.0  # its strength, set as it was put on

	func _init(t: int, r: int) -> void:
		turns = t
		rank = r

	# How strong it is now, for effect e: its scale, and for an arc (Effect.arc) the steps it has
	# climbed - one a turn to the middle of its turns, then back down (5 turns: 1, 2, 3, 2, 1).
	func strength(e: Effect) -> float:
		if not e.arc or total <= 0:
			return scale
		var i := clampi(total - turns, 0, total - 1)
		return scale * (mini(i, total - 1 - i) + 1)


@export var cell: Vector2i
@export var faction: Faction
@export var role: Role
@export var race: Race
@export var nick := ""  # the name the player gave it (node names get sanitised)
@export var title := ""  # "of Red"
@export var level := 1
@export var xp := 0  # experience toward its next level (gain_xp(): xp_to_next())
@export var look: Texture2D  # sprite; falls back to the role's, then the scene's
@export var live_folk := false  # a folk doll drawn as a live part tree (FolkTree, docs/folk/tree.md) over its sprite, frame for frame, not its baked frames (also: project setting gambeson/folk/live_tree)
@export var doll: Paperdoll  # a figure composed from parts (addons/paperdoll), worn over `look` (kept as its icon): it plays the same animations, and what it has equipped dresses it (Item.parts, DollLook)
@export var tags: Array[StringName] = []  # what it is, beyond race and role (monster, undead...)
@export var vibe := ""  # the impression it gives off ("Smouldering", "Reeking")
@export var aura := 0  # -2 ominous .. +2 benevolent
# How its AI acts beyond the usual: craven (won't advance without an ally it reads as higher-level
# near: SwarmTuning.craven_reach, AI._craven()); lure (serene and still until unmasked, singing, drowning and raking what comes into reach: AI._ambush()).
@export var behaviour := &""
# Whom it heals first (AI._heal()): benevolent (the default: those most in need), pragmatic (its MVPs,
# by the level it reads, when a heal wouldn't go to waste) or loyal (its party first).
@export var tends := &""
@export var god := &""  # whom it prays to (Pray), one of God.pantheon(); empty: its class's (Role.god)
@export var uncontrolled := false  # on the player's side, but it takes no orders and joins no party: it acts on its own (the Astral Envoy's shades)
@export var with_player := false  # joins whichever side the player's starter is on (Battle._ready(): the Astral Envoy's villagers and shades)
@export var hearts := 0  # extra lives of its own, on top of its items' (lives())
@export var loot: Loot  # what it may drop as it falls (Battle._on_died())
@export var death_effect: SpriteFXEffect  # how it leaves the map instead of the plain fade (death_fx()); null: its items', then its type's (Tuning/death_fx.tres)
@export var pack: Array[Item] = []  # armor it carries to put on in a plate slot it has empty (AI._dress(): what it does with a spare turn); not worn, so it counts for nothing till it is
@export var summons: PackedScene  # comes with each heart it spends, as it gets up (the Astral Princess: a Regeneration Probe)
@export_file("*.tscn") var reverts_to := ""  # what it falls back into as it dies, on its tile (a Starman: a Starmote; Battle._on_died()) - a path: the two scenes name each other
@export_file("*.tscn") var reforms_into := ""  # what it becomes once its Reforming stacks reach its level (a Starmote: a Starman; Battle._starkind())
@export var hunts: Array[Faction] = []  # sides its AI goes after first (Starmen: the Stellar Order; AI.HUNT)
@export var bio: Bio  # how it behaves (its AI), looks, what it's made of and whom it has standing with (Scripts/Bio.gd)

@export_group("Persona")  # what it advertises; the Persona skill's rank says how much
# The side it presents as, to those it fools (Read.stance): Friendly (rank 2) passes for their ally;
# from rank 3 it can claim the wrong team - Enemy (hostile), Aggressive (to be avoided), Passive
# (mostly ignored), Traitor (against its real allies, for its real enemies).
@export var stance := ""  # "", Friendly, Enemy, Aggressive, Passive or Traitor
@export var shows_skills: Array[Skill] = []  # rank 2: the skills it passes for its own to those it fools (Sing: Heal; Read.skills)
@export var shows_level := 0  # rank 2: the level it claims to those it fools (0: it advertises its own)
@export var shows_vibe: Array[String] = []  # rank 1
@export var shows_tags: Array[StringName] = []  # rank 3: identity
@export var shows_adjectives: Array[String] = []  # rank 3: the first word of the name it goes by, one picked per battle ("Radiant")
@export var shows_nouns: Dictionary[String, String] = {}  # rank 3: the second, each with text standing in for its sprite ("Lady": ";)")
@export var extra_dissonance := 0  # on top of what its persona puts forward (dissonance())
@export var intention := ""  # what it means to do, read by insight (the Astral Princess: "Purge evil")
@export var strategy: Array[StringName] = []  # how it picks its targets, read by insight, driving its AI (AI._best_target()): closest, strongest, weakest
@export_group("")
@export var innate: Array[Slot] = []  # from the unit's kind (villagers: Strike); the role adds its own
@export var learned: Array[Slot] = []  # per unit
# Skills on the hotbar by slot, null where empty (see Skill.fits_bar() and slot_kinds()): its equipped
# skills (equipped()), the only ones that work. Left empty, it fills at setup: pillars in the last sure
# slots, actives and toggles from the left, always-on passives from the right (the bottom). A skill that takes several
# slots (Skill.slots_taken()) is in its first slot alone; the slots after it are null here and covered() (a save keeps ids).
@export var hotbar: Array[Skill] = []
@export var lore: Array[Skill] = []  # accrued knowledge: skills it has come to know of and can unlock
var path_auto := false  # a summoned Monster (monster()): take_path() spends its points as an NPC's
var player_unit := false  # the player's own (a roster member, the starter: from_dict(), Battle.starter()): not an NPC, bio or not (npc())
var auto_spent := 0  # purchases auto_spec() made for a player's unit out of the player's hands (spec_due()), undone as it's back (refund_auto())
static var hard := false  # Settings "Hard": every unit spends its own points as it levels (spec_due(); HUD sets it from Prefs)
@export var skill_points := 0  # one per level gained, spent unlocking skills (unlock())
var last_hit_by: Unit  # who last struck it (hit()): whoever's blow kills it gets two shares of its XP (Battle._award())
var harmed := 0  # HP it has lost this fight, from anything (damage(): cleared by Battle._listen()): what punishes a flippant unit (temper())
var _forgot := false  # forgotten() as sync_forgotten() last said
var wrongs: Dictionary[Faction, int] = {}  # blows it has landed on each side this fight (hit(): cleared by Battle._listen()): who a vindictive unit holds a grudge against (AI._grudge())
var paid_fall := false  # it has paid out its XP for falling (Battle._award()): a unit pays once...
var paid_rise := false  # ...and once more for being brought back (Battle.rescued())
var waived: Dictionary[Skill, Skill] = {}  # general-tree skills learned through a waiver -> the skill that waived their needs (Generalist): they stop working without it (lapsed())
var element := &""  # the element its Strikes carry when imbued or with Elemental Mastery (Behaviours/imbue.gd)
var imbued := 0  # Strike uses left carrying its element (Elemental Strike)
var form := &""  # the beast it's shaped into (Beastshape: rabbit, squirrel, mole, wisp, mote, pike; Battle.FORMS), body and mind; "" itself
var form_turns := 0  # its turns left as one
var form_rank := 0  # the rank it was shaped at
static var HASTE: Effect = _haste()
var disciplined := 0  # AP burned into the attack it's making (Discipline: Battle._discipline()); 0 between them
var leaned: Array[Skill] = []  # skills learned while an item's lent skill carried a prerequisite (unlock()): they stop working once their prerequisites aren't met without it (lapsed(), counts())
var _judging := false  # lapsed() is working out whether a leaned skill's prerequisites hold: nothing it reads may touch effects (they read lapsed()): _skippable() stands down
var _bare := false  # counts() is reading prerequisites as if nothing were lent (unlock(): was a lent skill needed?)
var purchases: Array = []  # [skill, points] for each unlock and raise, in order: a level curse takes the last back first (unranked())
var builds: Array = []  # its lettered builds (Builds.gd), A first: a build each (the kit of skills, ranks, trees, picks and bar it takes up), {} for a letter not made; empty: just the one, as it stands
var build := 0  # the lettered build it is in now (an index into builds); the live skills are that one's, and to_dict() writes them back into it
var trees_granted: Array[StringName] = []  # general trees opened to it beyond its class's (grant_tree(): an adventure's reward)
var flex_extra := 0  # flex trees it may take up beyond what its levels offer (flex_slots()): a page buying them with base stats, an adventure
var _flex: TreeChoice  # flex_choice(), kept so the skills screen and pick() see the same choice
var _inv: TreeChoice  # invert_choice(), likewise
@export var picked: Array[String] = []  # the trees it has picked on its class's own tab, as "TreeChoice/Tab" (Role.choices: pick()); set in a scene or by monster(), a pre-selection
@export var extra_slots := 0  # sure slots past 4 + level / 4, for NPCs and monsters that need them

@export var max_hp := 10:
	set(m):
		if Snapshot.restoring:  # restored as it was (Snapshot.restore()): stored, nothing follows
			max_hp = m
			return
		max_hp = m
		if hp > m:
			hp = m
		if is_node_ready():
			_show_bars()
@export var max_energy := 10:
	set(m):
		if Snapshot.restoring:  # restored as it was (Snapshot.restore()): stored, nothing follows
			max_energy = m
			return
		max_energy = m
		if energy > m:
			energy = m
		if is_node_ready():
			_show_bars()
@export var reserves: Dictionary[Reserve, int] = {}  # extra energy types -> max (Icor: mana 12)

@export_group("Equipment")
@export var armor: Item:  # sets its Defense (none: dex mod + con mod; see armor_defense())
	set(v):
		armor = v
		altered()
		_dress()
@export var weapon: Item:  # can let its strength attacks use another stat (wielded())
	set(v):
		weapon = v
		altered()
		_dress()
@export var trinket: Item:  # Heart Up
	set(v):
		trinket = v
		altered()
		_dress()
		if banner:
			banner.queue_redraw()  # its trim shows as a banner

var plating: Dictionary[StringName, Item] = {}  # the armor worn in the slots its skills give beyond the first, by slot name (plate_slot(); plate_skills())

@export_group("Stats")
@export var strength := 5
@export var dexterity := 5
@export var constitution := 5
@export var intelligence := 5
@export var wisdom := 5
@export var charisma := 5
@export var movement := 5  # its pace (MoveTuning.pace_norm: 5 walks at the pools' own efficiency); no cap on tiles, AP buys them (move_left())
@export var reach := 0.0  # added to skill ranges; weapons and passives raise it
@export var size := 3  # Medium, when the unit has no race

# Starts at 0 and fills in _ready, so bars get an initial hp_changed(0, max_hp).
var hp := 0:
	set(v):
		if Snapshot.restoring:  # restored as it was (Snapshot.restore()): stored, nothing follows
			hp = v
			return
		v = clampi(v, Downed.floor_hp(self), max_hp + over_max)  # below 0 only while Downed
		if v == hp:
			return
		var was := hp
		hp = v
		changed()
		if v <= max_hp:
			over_max = 0
		hp_changed.emit(was, v)
		_landed(was, v)
		_ability_check()


# What comes of its HP going from was to v (the hp setter; fall()): nothing while its death is put off
# (Borrowed Time); on its last life a defer stat puts its death off before Downed has its say; Downed
# lingers, is saved or dies past its limit; else a heart goes, or it dies.
func _landed(was: int, v: int) -> void:
	if deferred > 0 or staying:
		pass  # it can't die meanwhile
	elif v <= 0 and was > 0 and dbno == null and not reviving and _held_up():
		pass  # held up at 0 HP for now (Final Act); Battle has it fall() after
	elif v == 0 and was > 0 and dbno == null and not reviving and lives_left() <= 0 and defer():
		pass
	elif Downed.takes(self, was, v):  # Downed: on its last life it lingers at 0 or below, is saved, or dies past its limit
		pass
	elif v == 0 and not reviving and lives_left() > 0:  # local v, not hp: a listener may have changed hp re-entrantly
		hearts_used += 1
		reviving = true
		downed.emit(self)
	elif v == 0:
		died.emit(self)


var staying := false  # held up at 0 HP by a reaction to its fall, until it has acted (Battle.grant_interrupt(): Final Act); alive meanwhile


# Asks its listeners whether it's held up at 0 HP for now (falling): true if it is.
func _held_up() -> bool:
	var hold := {stay = false}
	falling.emit(self, hold)
	staying = hold.stay
	return staying


# --- Deferred death (the defer stat: Borrowed Time)
# On its last life, taken to 0 HP with a defer stat, it doesn't die - once a battle. For that many of its
# side's rounds (deferred) it can't: its HP stops at 0, it acts as ever. It keeps a log of what harmed it
# (harms: HP lost, debuffs put on) over the last `defer` rounds; as each of its rounds ends while its death
# is put off, the log is replayed in order through the usual paths (damage(), afflict()) - unless
# something intervenes, that takes it back to 0. The last round over, a check against an execute at
# that rank (Battle._borrowed()): failing, it falls as it would have (fall(): Downed, if it can).
signal deferring(u: Unit, how: StringName)  # &"begin", &"replay", &"survived", &"executed" (Battle._borrowed())
var deferred := 0  # rounds its death is still put off
var defer_rank := 0  # the defer it went on borrowed time at: the replay window and the execute's rank
var deferred_once := false
var defer_fresh := false  # it went on borrowed time in its own side's turn: that turn's end doesn't count (Battle sets it)
var harms: Array[Dictionary] = []  # {at: rounds, hp: n} or {at, effect, turns, rank}, oldest first, while it has a defer stat
var rounds := 0  # its side's turns ended since the battle began (Battle._borrowed())
var replaying := false  # what it suffers now is the log replayed: not logged again


# Its defer, rounded: how many rounds its death would be put off, and how far back it keeps its log.
func defers() -> int:
	return roundi(stat(&"defer"))


# Puts its death off, if it can (the hp setter, at 0 HP on its last life): true if it did. `n`: for that
# many rounds rather than its defer stat's (slay(): a behaviour lending it borrowed time).
func defer(n := -1) -> bool:
	if n < 0:
		n = defers()
	if deferred_once or n < 1:
		return false
	deferred_once = true
	defer_rank = n
	deferred = defer_rank
	deferring.emit(self, &"begin")
	return true


# Logs a harm while it has a defer stat (damage(), afflict()), unless it's the log replayed.
func _log_harm(h: Dictionary) -> void:
	if replaying or (deferred <= 0 and defers() < 1):
		return
	h.at = rounds
	harms.append(h)


# Its side's round is over (Battle._borrowed()): what's older than its window drops out of its log.
func age_harms() -> void:
	rounds += 1
	var keep := maxi(defer_rank if deferred > 0 else defers(), 1)
	harms.assign(harms.filter(func(h: Dictionary): return h.at > rounds - keep))


# The log replayed in order, through the usual paths, none of it logged again.
func replay_harms() -> void:
	replaying = true
	for h in harms.duplicate():
		if h.has(&"hp"):
			damage(h.hp)
		else:
			afflict(h.effect, h.turns, h.rank)
	replaying = false


# Instant death (Death, Luun's Smite): it dies with HP left - the one place that happens. Its listeners
# may put it on borrowed time instead (slaying, d.defer: an enchanted Coyote Charm), else its HP goes to 0
# and it falls as it would (a heart, Downed, Borrowed Time's defer stat). With no HP left it's no instant
# death: it just falls.
func slay() -> void:
	if hp > 0:
		var d := {defer = 0}
		slaying.emit(self, d)
		defer(int(d.defer))
	hp = 0


# Its borrowed time is up and the execute took it: it falls as its death would have had it - a Downed
# skill puts it down, else it dies.
func fall() -> void:
	deferred = 0
	slain_from = hp
	if hp > 0:
		hp = 0
	else:
		_landed(1, 0)

# The default energy every unit has; reserves (mana...) are extra.
var energy := 0:
	set(v):
		if Snapshot.restoring:  # restored as it was (Snapshot.restore()): stored, nothing follows
			energy = v
			return
		v = _level_to(&"energy", energy, v)
		if v == energy:
			return
		var was := energy
		energy = v
		changed()
		energy_changed.emit(was, v)

# Overcharge: an extra buffer spent before its own Energy or reserve on a cost (pay_for()), while the
# Overcharge status lasts (add_overcharge(); it decays in tick()). Spent to 0, the status ends.
var overcharge := 0:
	set(v):
		if Snapshot.restoring:  # restored as it was (Snapshot.restore()): stored, nothing follows
			overcharge = v
			return
		v = maxi(v, 0)
		if v == overcharge:
			return
		var was := overcharge
		overcharge = v
		if v == 0:
			timed.erase(OVERCHARGE)
		altered()
		overcharge_changed.emit(was, v)

var stores: Dictionary[Reserve, int] = {}  # current amount of each reserve (below 0: debt, see _level_to())
var seals: Array[Seal] = []  # what is locked out of its pools (seal()); each lifts as its source is gone (locked())
var gain_carry: Dictionary = {}  # pool_id() -> the fraction of a point a gain made in debt left over (_level_to())
var ap: Array[AP] = []  # refilled at the start of each of this unit's faction turns
var moved := 0.0  # movement points walked this turn (the AP they cost: walked())
var steps := 0  # tiles walked this turn (still())
var resting := false  # a rest skill was used this turn: it is committed to resting, and may neither walk nor use a skill that isn't a rest one (rest_blocks())
var ground: Array[StringName] = []  # tags of the tile it stands on (Battle keeps this current)
var footing: Terrain  # the tile it stands on, whose effects it has while there (Battle keeps this current)
var blind_on: Variant = null  # a cell it walked onto this turn without seeing under its leaves (Battle.obscured()): checks there come at disadvantage
var steadied: Variant = null  # the cell where it caught itself as glass gave way: spared that ground's effects until it moves off or a turn passes (Battle._teeter())
var steady_turn := -1  # turns_taken when it did
var respec_room := 0  # how far each stat may shift now, a Meditation just done (Battle.respec())
var stowed: Item  # the trinket shackles bound on it took the place of: back on as they come off (Behaviours/bind.gd)
var unease := 0.0  # Anxiety: what it carries of it (Battle.anxiety); takes from its intelligence mod and its good behaviours
var unease_checks := 0  # the composure checks it has made this fight (each makes the next harder)
var timed: Dictionary[Effect, Applied] = {}  # effects others put on this unit
var exposed := 0  # concealment levels lost to attacking or being hit (Battle.cast); back as its side's turn starts
var ambush_rolls := 0  # attack rolls it made as ambushes since its side's turn began (Battle.ambushes(): the first out of concealment, + Ambush Fusillade's)
var shown: Read  # how the player's side sees it (see appear()); null: as it is
var hp_rest := 0.0  # HP recovered towards the next whole point (recover())
var rest := 0.0  # energy recovered towards the next whole point (recover())
var alias := ""  # the name its persona goes by (rank 3), picked from its pools as it's set up: "Radiant Lady"
var alias_face := ""  # the stand-in sprite of that name's noun: ";)"
var alias_noun := ""  # that name's noun: "Lady"
var follows: Unit  # the leader whose party it's in (Command.join())
var illusion: Illusion  # the spell that projected it, if it is an illusion (Behaviours/illusion.gd; Battle.hollow())
var raised_by: Unit  # who summoned it (Behaviours/summon_per_rank.gd: the soft cap counts a summoner's own)
var keeper: Unit  # its owner, the only one it takes orders from (Command.via(): others order it through its keeper): a Pet's Ranger
var landed_turn := -1  # turns_taken when it last landed an attack skill on a foe (Partners: a Friendship Disc's pet_ap reads the turn before)
var rapport := 0.0  # a kept unit's growing trust in its keeper (Partners._devote(): turns of a bond and partner skills that hold)
var loyalty := 0  # its loyalty rank (Partners._devote()): its rapport in devote_at steps, up to what its keeper's Bond allows (Partners.cap()); 1 once devoted
var devoted := false  # it has earned Loyal (rapport reached PartnerTuning.devote_at; lost again below devote_keep): a kept unit is Loyal only so
var pet: Unit  # the Pet it keeps (Behaviours/pet.gd), on the map or dismissed (off it, its state kept); null: none
var suspicion := {}  # stacks against the units (and tiles: Vector2i) it's grown suspicious of: each sees through a rank of their trickery and concealment (Battle.suspect())
var illusory := 0  # HP of what it has lost that is Illusion Damage (a blow tagged illusory, a Mentalist's): real to it, but only in its mind. It lasts illusory_turns, heals no other way than resting aware (Battle.recover_illusory()) and fades whole after (hold_illusory(), tick())
var illusory_turns := 0
var illusory_by: Unit  # whose blow it came from (its viewers' awareness reads that source: Perception.illusory_known())
var _pale := 0  # as shown (appear())
var _unsure := false
var illusory_aware := false  # it has seen through it itself (Lunaire passed by a Blur save): to it, it reads as what it is
var illusory_rests := 0  # rests since it last recovered some at wis mod 0 or less (IllusionTuning.rest_every)
var noticed := {}  # tiles where it has inspected something suspicious (Battle._first_look())
var assumed := {}  # units that vanished before its eyes -> the side they seemed to be of: it goes on taking them for that (Battle._vanish(), Perception)
var turns_lived := 0  # its side's turns it has seen this battle (Battle._end_turn): what an opportunist grows bolder by (Bio.boldness())
var memories: Array[Dictionary] = []  # what it carries from rest to rest, in one shared list (Memories: lessons about tricks and hiders); capped by Memories.slots()
var long_recalls: Array[Dictionary] = []  # the long-term tier of recalls: the same shape, much bigger, filled by a rest (Memories.settle()); Brain Drain leaves it
var recalls: Array[Dictionary] = []  # the short-term tier: the places and forces it remembers (Memories.take(): special ground and Locales within wisdom mod + int mod, squads of others within wisdom mod + cha mod)
@export var squad := &""  # the combat group it fights in (F132): units that share one are remembered as one force (Memories); empty: a squad of one
var army := &""  # the army it musters from (Squad.army, set as its squad explodes), empty: none (Generalship: its general orders it)
var directive := {}  # the strategy it is under, if any (Generalship.issue(): strategy, by, weight, cell, target, lead, lent; Unit.temper(), AI._station()); empty: none
var rested_turns := 0  # its side's turns in a row it has rested through: it looks further and better (Battle.survey())
var unwatched := 0  # its turns since it last looked around (Battle._watch(): wis mod 0 or less looks only every few)
var facing := Vector2.ZERO:  # the way it faces (a direction; zero: none yet): set by its steps, by what it aims at (face()), by Shields Up!; side_of() reads it
	set(v):
		facing = v
		_show_heading()
		_flip()
var heading_seen := false  # the viewer reads which way it faces (HUD.look_of()): its glow leans that way
var guard := false  # its shield is up (Shields Up!: Battle._guard(); hit()): it blocks what comes from its front
var striding := false  # moving was the last thing it did this turn (Eyes Forward looks the way it faces)
var mark: Label  # the mark that last popped over it (pop_mark()), while it fades
var _face: Label  # draws a persona's stand-in sprite in place of its own (_show_face())
var _role_slots: Array[Slot] = []  # this unit's copies of its role's innate skills
var _ap_start: Array[float] = []  # each AP pool as its turn started, to tell how hard it worked (activity())
var _walk_ap: Array[float] = []  # of each AP pool, what walking took this turn (activity(): standing still doesn't count)
var _keys: Array = []  # the slot keys the hotbar was last arranged for (_slot_keys(), _arrange())
var _bonus: Array = [0, {}]  # bonus_slots() as last worked out, with the hotbar's hash it was for; _arrange() drops it
var _cover: Array = [0, {}]  # covered() as last worked out, with the hotbar's hash it was for
var _bonus_busy := false  # bonus_slots() is being worked out: equipped() (asked by the modifiers it reads) doesn't ask it again
var _seen: Dictionary[Skill, bool] = {}  # skills it has had since it was set up: one not among them is new, and auto-equips (sync_bar())
var _seen_sig := -1  # _skill_sig() when _seen was last brought up to date (sync_bar(): cheap to check)
static var auto_equip := true  # Settings: new skills, and skills for new slots, go on the bar by themselves (HUD sets it from Prefs)
var hearts_used := 0  # hearts spent getting back up this battle
var reviving := false  # down at 0 HP with a heart spent: it gets up as the turn ends (Battle._on_downed())
var dbno: Downed.State  # Downed, down but not out (a Downed skill on its last life: Tenacity, Enmity): its rounds left and what it has done since; null while it isn't
var endurance := 0  # Recovery Endurance (RE): recoveries it takes before it bites (Scripts/RecoveryEndurance.gd); may run below 0
var burnt := {}  # pool (&"hp", &"energy" or a Reserve) -> max it has lost to Recovery Endurance's rule, for good (refit(), pools())
var uses_turn := 0  # skill uses it has finished this turn (Battle._end_use(); first_use effects: Surge)
var overdriven := false  # ordered past its leader's command caps this turn, under a permit (Drone; Command.order())
var healed_by: Unit  # who last healed it since it went Downed (Battle sets it): whoever saves it gets two shares of its XP (Battle.rescued())
var channel: Channel:  # a channeled skill it's holding (Metea; Battle.cast_at()), or a switch of what it runs on (toggle())
	set(v):
		if Snapshot.restoring:  # restored as it was (Snapshot.restore()): stored, nothing follows
			channel = v
			return
		var was := channel
		channel = v
		if was and was.switch != null and was != v:
			_switched(was)  # however the channel ends (stopped, broken, interrupted, replaced), the switch completes
var paid_for: Skill  # the skill it last paid for (pay_for()), and what with: a Reserve or &"energy" (paid_as())
var paid_with: Variant
var paid_ap := 0.0  # and the AP it took (refund())
var paid_cut := 0.0  # and the share a behaviour took off its price first (Battle.rebate())
var emptied := false  # that payment spent the last of the reserve it came from (focus_bonus())
var reserve_rest: Dictionary[Reserve, float] = {}  # a with_energy reserve's recovery towards its next whole point (recover())
var exhaustion := Exhaustion.new()  # its uses of each skill lately, and what they add to its costs (price(), ap_cost())
var pulse_wait := 0  # its side's turns since it last pulsed (Regeneration Pulse; Battle._pulse())
var _hp_bonus := 0  # what its level, items and passives add to its max HP now (refit())
var respec: Dictionary[StringName, int] = {}  # how far each base stat has been shifted from what it was born with (respec_by())
var over_max := 0  # HP it may hold past its max for now (a Red Spinel Ring past rank 10), gone once it drops to its max
var slain_from := 0  # the HP it had as Death took it: what revival and die-hard effects go by (Behaviours/slay.gd)
var disabled: Dictionary[Skill, int] = {}  # skills switched off (Brainfog) -> its turns left: they can't be used, and passives stop working
var disabled_by: Dictionary[Skill, Skill] = {}  # of those, what switched each off, when it said (disable() `src`): the slot shows its mark and name
var cursed: Dictionary[Skill, bool] = {}  # of those, the ones a curse switched off (Brainfog): their slots quiver
var postponed: Dictionary[Skill, Array] = {}  # disablings held while it postpones them (the postpone stat: Coyote Charm) -> [turns, curse]: they land as it stops (release())
var unspent := 0.0  # AP it had left as its side's last turn ended (Battle.end_turn(): Spike)
const FURY := &"fury"  # tally key: skill uses this turn while helpless, under a permit (Mindless Fury: its rank a turn; stopped())
var tally: Dictionary[StringName, int] = {}  # counts behaviours keep over its turn, across walks (Peel's assisted steps: Battle.travel()); cleared by refresh()
var turns_taken := 0  # its side's turns it has started this battle (refresh(): a Dagger's opening AP)
var rolls_made := 0  # attack rolls it has made in its skill use under way (Battle.roll_attack(), zeroed as a use opens: opening_rolls, Glancing Strike)
var friction := 0  # steps of friction on its next attack roll (Battle.loops(), friction tag): above 0, at disadvantage and - this (Battle.attack_check()); set by Battle per use
var allowed: Dictionary = {}  # Skill -> highest rank: while not empty, its only actives, each at no more than that rank (an interrupt that allows only some: Chaser; Battle.grant_interrupt())

# Every skill entry, its own (_own()) and what its items lend (granted()): a skill listed twice keeps its
# highest rank, its own first on a tie.
var slots: Array[Slot]:
	get:
		var best := {}
		for list: Array[Slot] in [_role_slots, innate, learned, granted()]:  # one pass over _own() and granted(): each skill's first entry of its highest rank
			for s in list:
				if s and s.skill and (s.skill not in best or s.rank > best[s.skill].rank):
					best[s.skill] = s
		var out: Array[Slot] = []
		out.assign(best.values())
		return out

var _held: Array[Skill] = []  # the skills its items lent at the last refit() (_sync_granted())
var _freed: Array = []  # of those, the ones that took no slot (slot_cost() 0)
var _granted: Dictionary[Skill, Slot] = {}  # the slots its items lend, kept while they're worn (granted()): a toggle's state lasts as long

# Its own skill entries, the role's first: what it has learned, one per skill at its highest rank. What its
# items lend (granted()) is not among them: it can't be raised, and doesn't count toward learning anything.
func _own() -> Array[Slot]:
	var best := {}
	for s in _role_slots + innate + learned:
		if s and s.skill and (s.skill not in best or s.rank > best[s.skill].rank):
			best[s.skill] = s
	var out: Array[Slot] = []
	out.assign(best.values())
	return out


# The slots its worn items lend (Item.skills), at the item's rank (Item.skill_rank()): flagged with the item
# (Slot.from). A skill two items lend comes from the higher; one an item stops lending, or that comes off
# with it, drops out (its toggle state with it).
func granted() -> Array[Slot]:
	var out: Array[Slot] = []
	var live := {}
	for it in items():
		for s in it.skills:
			if not s:
				continue
			var r := it.skill_rank(s)
			if s in live and live[s].rank >= r:
				continue
			var x: Slot = _granted.get(s)
			if not x:
				x = Slot.new()
				x.skill = s
				_granted[s] = x
			x.rank = r
			x.from = it
			live[s] = x
	for s in _granted.keys():
		if s not in live:
			_granted.erase(s)
	out.assign(live.values())
	return out


var actives: Array[Skill]:
	get:
		var s: Array[Skill] = []
		var lost := unranked()
		begin_read()  # each rank() asks its effects: found once
		s.assign(slots.filter(func(x: Slot): return not x.skill.passive and (allowed.is_empty() or allowed.has(x.skill)) and equipped(x.skill) and x.skill not in disabled and lost.get(x.skill, 0) < x.rank and not lapsed(x.skill) and rank(x.skill) > 0).map(func(x: Slot): return x.skill))
		end_read()
		return s

# Passive entries that work: equipped (equipped()), on, and not disabled. Every reader of what a passive
# does goes through here, or through equipped() itself.
var on_passives: Array[Slot]:
	get:
		if reading > 0:  # a stretch changes no one's passives (begin_read()): found once, with the effects (_held_fx()), whoever asks (mod() asks it every time)
			return _held_fx(null).vals[&"on_passives"].duplicate()
		return _on_passives()

func _on_passives(tag := &"") -> Array[Slot]:
	var s: Array[Slot] = []
	var lost: Variant = null  # (unranked(), found only once a slot asks: a tagged ask, Battle.react()'s, mostly finds none)
	for x: Slot in slots:
		if x.skill.passive and (tag == &"" or tag in x.skill.tags) and x.on and equipped(x.skill) and x.skill not in disabled:
			if lost == null:
				lost = unranked()
			if lost.get(x.skill, 0) < x.rank and not lapsed(x.skill):
				s.append(x)
	return s


# The on_passives that carry `tag` (Battle.react() asks for the reaction tag): outside a stretch the others aren't checked at all.
func on_passives_tagged(tag: StringName) -> Array[Slot]:
	if reading > 0:
		return on_passives.filter(func(x: Slot): return tag in x.skill.tags)
	return _on_passives(tag)

var passives: Array[Skill]:
	get:
		var s: Array[Skill] = []
		s.assign(on_passives.map(func(x: Slot): return x.skill))
		return s

# What it can do, as others read it: its actives and passives that are on, and what's disabled.
var kit: Array[Skill]:
	get:
		var kept: Variant = held(&"kit")  # asked by every reader of it in a stretch (a read asks twice): once
		if kept != null:
			return kept.duplicate()
		var s: Array[Skill] = actives + passives
		for x in disabled:
			if x not in s:
				s.append(x)
		hold(&"kit", s.duplicate())
		return s

var luck: int:
	get:
		return roundi(stat(&"luck"))

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var glow: Sprite2D = $Glow
@onready var trim: Panel = $BarTrim
@onready var hp_bar: ProgressBar = $HpBar
@onready var energy_bar: ProgressBar = $EnergyBar
@onready var reserve_bar: ProgressBar = $ReserveBar
var second_bar: ProgressBar  # a second reserve's bar, made when it holds two (_layout_bars())
var more_bars: Array[ProgressBar] = []  # a third reserve's, and any further: 1px slivers (the map's bars, as few pixels as they need)
var banner: Node2D  # its trinket's trim (Item.trim()) as a little banner over its shoulder; on the sprite, so a silhouette hides it


func _init() -> void:
	exhaustion.ease = func() -> float: return 1.0 + maxf(stat(&"stamina"), 0.0)  # Stamina: its counts / (rank + 1)
	exhaustion.penalty = func(s: Skill) -> float: return Burnout.penalty(self, s) * wear_penalty() * groomed() * (1.0 - clampf(stat(&"wear_ease"), 0.0, 0.9))  # Burnout: int skills wear harder; wear_ease (Overtime) eases it
	exhaustion.rank = func(s: Skill) -> int: return rank(s)
	exhaustion.weight = func(s: Skill) -> float: return skill_stat(&"exhaust", s) if lends(&"exhaust") else 1.0  # Surge: a use counts x its rank


func _ready() -> void:
	for c: CanvasItem in [glow, trim, hp_bar, energy_bar, reserve_bar]:
		c.visibility_layer = UI_LAYER  # the hide_ui key turns this layer off in the viewport (HUD._set_ui()): bars and glow are UI
	# Skill entries hold per-unit state (rank, toggles), but scenes and roles share them: copy.
	_role_slots.assign((role.innate if role else []).map(func(s: Slot): return s.duplicate()))
	altered()  # (one made in a cast, a summon: what was found of it before it was set up goes)
	innate.assign(innate.map(func(s: Slot): return s.duplicate()))
	learned.assign(learned.map(func(s: Slot): return s.duplicate()))
	picked = picked.duplicate()  # a scene's pre-selection, its own
	take_free()  # what a pre-selected free choice brings (a Monster's path), before its bar is filled
	take_flex()  # an NPC's flex tree, as it is readied
	take_path()  # an NPC's or summoned Monster's path, and the points it's owed
	if npc():
		auto_spec()  # and spends them
	if role and not race:
		race = role.race
	if role and not look:
		look = role.look
	if bio:
		for p in bio.properties:
			for x in p.tags:
				if x not in tags:
					tags.append(x)  # an Aquatic unit counts as water to skills that ask
	_fill_bar()  # first: its looks come from what it has equipped
	_take_looks()
	_pick_alias()
	_show_look()
	banner = Node2D.new()
	banner.name = &"Banner"
	banner.position = Vector2(6, -13)
	banner.draw.connect(_draw_banner)
	sprite.add_child(banner)
	glow.material = ShaderMaterial.new()  # its own: each unit's glow takes its own parameters
	glow.material.shader = GLOW_SHADER
	leveled_up.connect(_on_leveled_up)
	sprite.material = ShaderMaterial.new()
	sprite.material.shader = DESATURATE
	set_saturation(1.0)
	_flip()
	altered()
	_layout_bars()
	_show_faction()
	refit()
	dbno_changed.connect(_lie.unbind(2))
	died.connect(animate.bind(&"defeated").unbind(1))  # its fall plays as it fades (Overlay.fade)
	took_hit.connect(_winced)  # a folk figure flinches from a blow as it goes on with what it was doing (FolkFx)
	recovered.connect(_felt_heal)  # and sighs with relief at a heal, or thanks the healer for a big one (FolkReact)
	cleansed.connect(_felt_relief)  # or when debuffs are taken off it
	hp = max_hp
	endurance = endurance_max()
	_one_replacer()
	for x in slots:
		if alt_tag(x.skill) != &"":
			x.on = false  # every battle starts on the regular bar
	seals.clear()
	gain_carry.clear()
	energy = 0 if runs_on() is Reserve else max_energy  # running on Mana or Stamina: no Energy of its own
	var full := pools()
	for r in full:
		set_store(r, 0 if r.empty else full[r])  # Focus starts empty
	# Its bars follow its HP, Energy and reserves from here: filled above, they're drawn once, below.
	hp_changed.connect(_show_bars.unbind(2))
	energy_changed.connect(_show_bars.unbind(2))
	reserve_changed.connect(_show_bars.unbind(3))
	_show_bars()
	set_process(powered())


# A unit runs on one thing at a time: of the passives standing in for Energy it has on (replacer()), the
# first on its bar stays on, the rest go off.
func _one_replacer() -> void:
	var found := false
	for x in slots:
		if replacer(x.skill) and x.on:
			x.on = not found
			found = true


# Power (powered()) pulses its bar: white above 75%, blue when full.
func _process(_delta: float) -> void:
	_recharge()
	var full := float(energy) / maxi(max_energy, 1)
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)
	var to := Color(0.7, 0.9, 1.8) if full >= 1.0 else Color(1.7, 1.7, 1.7)
	energy_bar.self_modulate = Color.WHITE.lerp(to, beat) if full > 0.75 else Color.WHITE


const NO_RANK := -1000000  # what rank() holds for a skill it hasn't


# Its rank in s as it uses it: what it has learned, plus what rank effects add or take (a Broadsword:
# Strike; Record Striker's curse), a primed boost (primed(): a Chant's next Warlock skill, once) and +1 if the skill is enchanted
# or honed (Tags.quality_rank(): a capstone's weight); 0 if it doesn't have s, or it's cursed down to nothing.
func rank(s: Skill) -> int:
	begin_read()  # its affinity and rank stats: its effects found once
	var kept: Variant = held(&"rank")  # skill -> its rank before a primed Chant, or NO_RANK: a stretch asks for the same few again and again
	if kept == null:
		kept = {}
		hold(&"rank", kept)
	var r: int = kept.get(s, NO_RANK - 1)
	if r == NO_RANK - 1:
		r = base_rank(s) - unranked().get(s, 0)
		r = NO_RANK if r <= 0 else r + roundi(skill_stat(&"rank", s)) + Tags.quality_rank(skill_tags(s))
		kept[s] = r
	end_read()
	if r == NO_RANK:
		return 0
	r = maxi(r + primed(s), 0)
	return mini(r, allowed[s]) if allowed.has(s) else r


# Levels a curse has taken off it (Level Down), from its timed level effects alone (its passives can't
# be read here: they depend on this).
func _cursed_levels() -> int:
	var n := 0.0
	for e in timed:
		if e.stat == "level":
			n += e.amount * (timed[e].rank if e.per_rank else 1) * timed[e].strength(e)
	return maxi(-roundi(n), 0)


# Ranks a level curse has taken back, by skill: each level lost costs a skill point, from its unspent
# ones first; past those, its last purchases are undone, newest first, until the total isn't negative.
# An unlock undone switches the skill off; a raise, a rank off. Back as the curse ends.
func unranked() -> Dictionary:
	var out := {}
	var owed := _cursed_levels() - skill_points
	var i := purchases.size() - 1
	while owed > 0 and i >= 0:
		out[purchases[i][0]] = out.get(purchases[i][0], 0) + 1
		owed -= purchases[i][1]
		i -= 1
	return out


# Its rank in s as it has it: what it learned (own_rank()), or what an item lends (granted()), the higher.
func base_rank(s: Skill) -> int:
	var best := own_rank(s)
	for x in granted():
		if x.skill == s:
			best = maxi(best, x.rank)
	return best


# Its rank in s as learned: what skill points raise (raise_cost()). Items lend ranks that can't be raised.
func own_rank(s: Skill) -> int:
	for x in _own():
		if x.skill == s:
			if x.rank > 0 and s.rank_cost == 0:
				var a := affinity(s)
				if a != 0:  # its points, read on its Affinity's curve: it may rank up or down at once
					return maxi(Unit.rank_for(points_in(s), a, s.max_rank), 1)
			return x.rank
	return 0


# Its Affinity for s: affinity effects tagged with the postures s serves (Skill.serves: Berserker's
# Offender +1 offensive, Unsupportive and Indefensible -1), added up - a skill pulled both ways nets out.
func affinity(s: Skill) -> int:
	var ps: Array[StringName] = []
	for p in POSTURES:
		if s.serves(p, self):
			ps.append(p)
	return (roundi(stat(&"affinity", ps)) if not ps.is_empty() else 0) + guest_affinity(s)


# The Affinity its class and a picked tree bring a skill: +1 for its class's knack (a Ranger's
# Discipline), and what the tree's choice says (a Wizard's guest trees: -1; Mage schools by Mastery:
# 0) - a penalty lifted by enough magic learned (invest: a Ranger's Nature) or, sparing kin, for an
# elemental skill or a tree kin to one it picked (a Druid's guests), and +1 by its talent up to the
# tier it reads (Natural Talent); then its efficiency stacks on the tree (efficiency()).
func guest_affinity(s: Skill) -> int:
	if not role:
		return 0
	var out := 1 if s in role.knack else 0
	for t in role.tabs_of(s):
		for c in role.choices_of(t):
			if not picks(c).any(func(x: SkillTab): return x.name == t.name and x.kind == t.kind):
				continue
			var a := c.affinity
			if a < 0 and ((c.invest > 0 and magic_learned() >= c.invest) or (c.spares_kin and _kin(s, t))):
				a = 0
			if c.talent and role.tier(s) <= roundi(stat(c.talent)):
				a += 1
			return out + efficiency(s, t, a)
	return out


# An efficiency stack is +1 Affinity on a tree's skills - cheaper rank-ups - up to a tier: one for
# each flex slot burned into tree t (burned(): a Warlock's patron, every tier), and whatever its equipped
# passives' behaviours say, given the choice's own `a` (Behaviour.affinity(): Efficiency, a stack up to
# its rank's tier - Bargaining, Acceptance, a Ranger's capstones; Illusionist).
func efficiency(s: Skill, t: SkillTab, a := 0) -> int:
	a += burned(t)
	for x in slots:
		if x.rank > 0 and x.skill.passive and equipped(x.skill):
			for h in x.skill.behaviours:
				a = h.affinity(self, x.rank, s, t, a)
	return a


# The biomes it has picked (a Druid's: astral, sylvan, montane, xeric, nival, thalassic), by name.
func biomes() -> Array[StringName]:
	var out: Array[StringName] = []
	for c in role.choices if role else []:
		for t in picks(c):
			if t.kind == "Biome":
				out.append(StringName(t.name.to_lower()))
	return out


# Takes form f at rank r for `turns` of its turns (Behaviours/beastshape.gd): a rabbit's haste is +rank
# movement; a mote's element goes into its Strikes, rank uses.
func shape(f: StringName, el: StringName, r: int, turns: int) -> void:
	form = f
	form_rank = r
	form_turns = turns
	if &"haste" in Battle.FORMS[f][2]:
		afflict(HASTE, turns, r)
	if el:
		element = el
		imbued = r


# Back to itself.
func unshape() -> void:
	timed.erase(HASTE)
	altered()
	form = &""
	form_turns = 0
	form_rank = 0


# Whether it can use s as it is now: shaped, only Strike, beast skills (tagged beast) and Beastshape (to turn back).
func shaped_allows(s: Skill) -> bool:
	return not form or s.chains() or &"beast" in skill_tags(s) or s.behaviour(&"beastshape") != null


static func _haste() -> Effect:
	var e := Effect.new()
	e.stat = "movement"
	e.per_rank = true
	e.name = "Haste"
	return e


# How many magical skills it has learned (TreeChoice.invest).
func magic_learned() -> int:
	return slots.filter(func(x: Slot): return x.rank > 0 and &"magical" in x.skill.tags).size()


# Whether s on tree t is kin to it (TreeChoice.spares_kin): s carries an element, or a tree it has
# picked names t its kin (a Druid's Thalassic: Currents).
func _kin(s: Skill, t: SkillTab) -> bool:
	if s.tags.any(func(x: StringName): return x in TreeChoice.ELEMENTS):
		return true
	for c in role.choices:
		if c and picks(c).any(func(p: SkillTab): return t.name in p.kin):
			return true
	return false


# Skill points put into s: what was spent on it, or what its rank is worth on the even curve.
func points_in(s: Skill) -> int:
	for x in _own():
		if x.skill == s:
			return x.points if x.points >= 0 else Unit.worth(x.rank, 0)
	return 0


# Skill points rank n is worth on an Affinity's curve, all told. Even (0): 1 to unlock, then 1 + r^2 a
# rank (1, 3, 8, 18: about n^2); +1: n log2 n, no less than n (1, 2, 5, 8, 12); +2 and up: n; -1 and
# down: n^(2 - affinity) (-1: 1, 8, 27).
static func worth(n: int, a: int) -> int:
	if n <= 0:
		return 0
	if a == 0:
		var t := 1
		for r in range(1, n):
			t += 1 + r * r
		return t
	if a >= 2:
		return n
	if a == 1:
		return nlogn(n)
	return roundi(pow(n, 2 - a))


# n log2 n, rounded up, no less than n (1, 2, 5, 8, 12): the +1 Affinity curve, and the XP each level
# takes (xp_to_next()).
static func nlogn(n: int) -> int:
	return maxi(n, ceili(n * log(n) / log(2.0))) if n > 0 else 0


# The rank `points` buy on an Affinity's curve, up to `cap` (0: no cap).
static func rank_for(points: int, a: int, cap := 0) -> int:
	var n := 0
	while worth(n + 1, a) <= points and (cap == 0 or n < cap):
		n += 1
	return n


# An attribute of s for it (range, rank): what its effects add, asked with s's tags (Skill.query()),
# and only effects that list s when they list skills.
func skill_stat(attr: StringName, s: Skill, base := 0.0) -> float:
	if SkillTweak.seen and not tweaks().is_empty():
		return stat(attr, _queried(s, skill_tags(s)), null, s, base)  # (as it uses s: a tweak's tags count)
	return stat(attr, s.query() + (mods(s).tags if emblems() else ([] as Array[StringName])), null, s, base)


# Whether it wears anything putting modifiers on its skills (Item.emblem): the fast way past mods().
func emblems() -> bool:
	for it: Item in [wielding(), armor, trinket]:
		if it and it.emblem != &"":
			return true
	return false


# The modifiers on its use of s (Modifiers.of(): its emblems'): s as it uses it is s plus these.
# Everything that reads a per-rank or per-stat value of s for it goes through them.
func mods(s: Skill) -> Modifiers:
	return Modifiers.of(self, s) if s and (emblems() or SkillTerms.of(s).knobs) else Modifiers.NONE


# s's tags as it uses s: its own, plus the tags its modifiers add (a Fire Insignia: fire), plus what every tweak it carries that
# matches them adds (SkillTweak: the Ring of Blue Blazes' water on fire skills). Every rule that asks what a skill is asks here,
# through whoever uses it; a read of s.tags is the skill as written (its tags line, a tree, the bar's slot types).
func skill_tags(s: Skill) -> Array[StringName]:
	var m := mods(s)
	var tw: Array = tweaks() if SkillTweak.seen else []
	if m.tags.is_empty() and tw.is_empty():
		return s.tags
	var out: Array[StringName] = s.tags.duplicate()
	for t in m.tags:
		if t not in out:
			out.append(t)
	if tw.is_empty():
		return out
	var q := Tags.expand(_queried(s, out))  # what the tweaks match against: as an effect's tags filter reads a skill (Skill.query())
	for pair in tw:
		if _tweak_hits(pair, s, q):
			for t: StringName in pair[0].tweak.adds:
				if t not in out:
					out.append(t)
	return out


# The colour s's effects draw in for it: the first tweak it carries that matches s and tints (alpha 0: s's own colour).
func skill_tint(s: Skill) -> Color:
	var t: Array[StringName] = s.tags.duplicate()
	t.append_array(mods(s).tags)
	return tint_for(_queried(s, t), s)


# ...or a blow's, by its tags (HUD: a damage number - the hit knows its tags, not its skill).
func tint_for(tags: Array, s: Skill = null) -> Color:
	if SkillTweak.seen:
		var q: Array[StringName] = []
		q.assign(tags)
		q = Tags.expand(q)
		for pair in tweaks():
			if pair[0].tweak.tinted() and _tweak_hits(pair, s, q):
				return pair[0].tweak.tint
	return Color(0, 0, 0, 0)


# tags as s is asked by for its attributes (Skill.query(): damage for a skill that deals any): a copy.
static func _queried(s: Skill, tags: Array[StringName]) -> Array[StringName]:
	var out := tags.duplicate()
	if not s.tiers.is_empty() and &"damage" not in out:
		out.append(&"damage")
	return out


func _tweak_hits(pair: Array, s: Skill, q: Array) -> bool:
	var e: Effect = pair[0]
	return (e.tags.is_empty() or e.tags.any(func(x): return x in q)) and (e.skills.is_empty() or s in e.skills) and pair[1] >= e.min_rank


# The tweaks it carries, as [effect, rank] (its effects that hold one, wherever they come from: _gather_effects()). Kept while nothing
# they come from changes (_tweak_key()): skill_tags() is asked in every planner's loop.
var _tweaks: Array = []
var _tweaks_key: Array = [null]
var _tweaks_at: Variant  # where it stood then (a planner's step elsewhere stands on other ground)
var _tweaks_epoch := -1  # the stretch (begin_read()) they were last checked in: within it nothing they come from changes


func tweaks() -> Array:
	if reading > 0 and _tweaks_epoch == _epoch and _tweaks_at == cell and not _filling:
		return _tweaks
	_tweaks_epoch = _epoch if reading > 0 else -1
	_tweaks_at = cell
	var k := _tweak_key()
	if k != _tweaks_key:
		_tweaks_key = k
		_tweaks = []
		for pair in _gather_effects(null):
			if pair[0].tweak:
				_tweaks.append([pair[0], pair[1]])
	return _tweaks


# What its tweaks are found from: its entries and switches (Slot.version), the bar, what it wears, its statuses, its ground, its make.
func _tweak_key() -> Array:
	return [Slot.version, hotbar.hash(), armor, trinket, wielding(), timed.hash(), footing, steadied, bio, disabled.hash(), form]


func is_on(s: Skill) -> bool:
	for x in slots:
		if x.skill == s:
			return x.on
	return false


# Switches a passive that has a toggle on or off. False if the unit has no such skill.
# One that stands in for Energy (Mana, Stamina: replacer()) doesn't switch at once: it begins a channel
# (Channel.switch) from what it runs on now to what it would run on after, completing as the channel
# ends (_switched()); toggled again while switching, it completes now. False while it holds another
# channel. A toggle with a price (AP or cost: Manifest Starchitecture; not a hybrid, Persona pays its own) is paid switching on
# (pay_for()), never off;
# one with an alt_bar effect brings up or puts away that second hotbar (show_bar()).
func toggle(s: Skill) -> bool:
	for x in slots:
		if x.skill == s and s.passive and s.toggle:
			if replacer(s) == null:
				if not x.on and not s.hybrid and (Pricing.ap_for(self, s) > 0.0 or price(s) > 0) and not pay_for(s):
					return false
				x.on = not x.on
				sync_alt_bar()
				return true
			if channel and channel.switch != null and channel.skill == s:
				channel = null
				return true
			if channel:
				return false
			var ch := Channel.new(s, cell)
			ch.from = runs_on()
			ch.switch = &"energy" if x.on else replacer(s)
			channel = ch
			return true
	return false


# The reserve a toggle passive stands in for Energy with (Reserve.replaces): the one it gives (Stamina)
# or opens (Mana); null for any other skill.
static func replacer(s: Skill) -> Reserve:
	if not (s.passive and s.toggle):
		return null
	for r: Reserve in [s.reserve, s.opens]:
		if r and r.replaces:
			return r
	return null


# What it runs on: the reserve of its replacer() passive that's on (and not disabled) - Mana, Stamina -
# or &"energy". Running on a reserve, its own Energy is emptied and doesn't come back (recover()): what
# Energy it holds came some other way, and pays as Energy does.
func runs_on() -> Variant:
	for x in on_passives:
		var r := replacer(x.skill)
		if r and view(r).replaces:
			return r
	var as_reserve := view(&"energy")  # Mana Resonance: its Energy is Mana
	if as_reserve and as_reserve in pools():
		return as_reserve
	return &"energy"


# Whether it's switching what it runs on (toggle()): the channel's target, or null.
func switching() -> Variant:
	return channel.switch if channel else null


# How much a switch held `held` turns carries over: 10% of the max of what it leaves, x the rank of
# the passive switched, x the turns held, rounded down - no more than it has of it.
func carry(from: Variant, s: Skill, held: int) -> int:
	var most: int = max_energy if from is StringName else pools().get(from, 0)
	var have: int = energy if from is StringName else store(from)
	return mini(floori(most * 0.1 * maxi(mods(s).irank(rank(s), &"rank_impact"), 1) * held + 0.0001), have)


# A switch's channel ends: what it leaves goes, all but carry() of it, which comes into what it
# switches to (up to its max); the passive switches, any other replacer it had on going off.
func _switched(ch: Channel) -> void:
	var kept := carry(ch.from, ch.skill, ch.held)
	if ch.from is Reserve:
		set_store(ch.from, 0)
	else:
		energy = 0
	for x in slots:
		var r := replacer(x.skill)
		if r:
			x.on = ch.switch is Reserve and r == ch.switch
	if ch.switch is Reserve:
		set_store(ch.switch, store(ch.switch) + kept)
	else:
		energy += kept
	if is_node_ready():
		_show_bars()


# Its side's turn ends with its channel held (Battle.end_turn()): a switch held through an idle turn
# counts one more turn of carry-over, and completes once it would carry all it has.
func channel_held(was_idle: bool) -> void:
	if not channel or channel.switch == null or not was_idle:
		return
	channel.held += 1
	var have: int = energy if channel.from is StringName else store(channel.from)
	if carry(channel.from, channel.skill, channel.held) >= have:
		channel = null


# Its sure skill slots: 4 + level / 4, rounded down, + any extra (NPCs and monsters) - by the higher of
# its level and its level now (lv()): a level buff adds slots, and slots a curse takes stay on the bar,
# sealed (sealed()).
func slot_count() -> int:
	return _slots_at(maxi(level, lv()))


func _slots_at(l: int) -> int:
	return SLOTS + floori(l / 4.0) + extra_slots


# Its level now: its own, plus level effects (a buff or a curse), at least 1.
func lv() -> int:
	return maxi(level + roundi(stat(&"level")), 1)


# Whether sure slot i is one a level curse took (lv() below its level): it stays, sealed and quivering,
# until the curse ends.
func sealed(i: int) -> bool:
	return i >= _slots_at(lv()) and i < slot_count()


# Slots its passives grant (Basic Magic Skill Slot +1), in the order it learned them, then its items'
# (the Burning Bag): each one's type
# (magical, martial, specialist: it only holds skills carrying that tag), or &"" for an untyped one.
func granted_slots() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_grants().map(func(g: Array): return g[0]))
	return out


# granted_slots(), each with where it comes from: [type, source], the source the granting skill, or
# &"item" for its items' (an enchantment swaps an item for a copy: theirs pool by type). A skill
# unequipped takes its own slots with it, and the skills in them (_arrange()).
func _grants() -> Array:
	var out := []
	if reading == 0 and not lends(&"slots"):
		return out  # nothing it carries grants a slot (lends(): cheaper than finding its passives)
	var modded := emblems()
	var sources: Array = on_passives.map(func(x: Slot): return [x.skill.effects, mods(x.skill).irank(x.rank, &"rank_impact") if modded else x.rank, x.skill]) + items().map(func(it: Item): return [it.effects, it.ranked(), &"item"])
	for t in sources:
		for e: Effect in t[0]:
			if e.stat == "slots":
				for i in roundi(e.amount * (t[1] if e.per_rank else 1)):
					out.append([e.tags[0] if not e.tags.is_empty() else &"", t[2]])
	return out


# Hotbar slots that burn, by index -> [damage, whoever set them alight (null: an item)]: the slots a
# burning item grants (the Burning Bag: 10% x its rank of max HP), and its rightmost slots Cindering
# set alight (10% x its rank of max HP + its caster's wis mod). Using a skill from one burns it
# (Battle._burn()).
func burning_slots() -> Dictionary:
	var out := {}
	var end := slot_count() + granted_slots().size()
	for it in items():
		if it.burning:
			var n := 0
			for e in it.effects:
				if e.stat == "slots":
					n += roundi(e.amount * (it.ranked() if e.per_rank else 1))
			for i in range(end - n, end):
				out[i] = [maxi(rounded(0.1 * it.ranked() * max_hp), 1), null]
	for e in timed:
		if e.stat == "cinders":
			var a := timed[e]
			var dmg := rounded(0.1 * a.rank * max_hp) + (a.by.mod(&"wisdom") if a.by else 0)
			for i in range(maxi(bar_size() - a.rank, 0), bar_size()):
				out[i] = [maxi(dmg, 1), a.by]
	return out


# Every hotbar slot's kind, in order: its sure slots (&""), then the slots its skills grant (their
# type), then the clover slot (&"clover") while level / 4 has something to round.
func slot_kinds() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in _slot_keys():
		out.append(k if k is StringName else k[0])
	return out


# Each hotbar slot's key, what _arrange() sorts skills by: &"" a sure slot, &"clover", or a granted
# slot's [type, source] (_grants()), so a granting skill's slots are told from another's.
func _slot_keys() -> Array:
	var out := []
	for i in slot_count():
		out.append(&"")
	out.append_array(_grants())
	if lv() % 4:
		out.append(&"clover")
	return out


func slot_kind(i: int) -> StringName:
	var kinds := slot_kinds()
	return kinds[i] if i >= 0 and i < kinds.size() else &""


# The clover slot: the one more a lucky unit gets from rounding level / 4 up instead - the last slot,
# while level isn't a multiple of 4 (-1 when it is: there's nothing to round). It only works while the
# unit is lucky; a level that makes the rounding exact turns it into a plain slot.
func clover() -> int:
	return slot_count() + granted_slots().size() if lv() % 4 else -1


# Hotbar slots, the clover slot included (whether it works now or not).
func bar_size() -> int:
	return slot_kinds().size()


# Whether hotbar slot i works now: every slot does but the clover slot, which needs the unit lucky,
# and slots a level curse sealed.
func slot_works(i: int) -> bool:
	return i >= 0 and i < bar_size() and ((i != clover() or luck > 0) and not sealed(i) or _core_at(i))


# Whether slot i holds a Core skill (the core tag: slot-based effects pass it by - a clover, a seal, a bonus slot's terms).
func _core_at(i: int) -> bool:
	var s := skill_at(i) if i < hotbar.size() else null
	return s != null and s.tagged(&"core")


# Its bonus slots (Cram's caster bonus slots), by hotbar index -> [type, rank]: sure slots a skill on its bar
# converts (an Effect "bonus_slots", tagged with the type; amount per rank): the sure slots to its left, past
# pillar skills and slots already converted, right to left. Rank as its modifiers read it (rank_impact: a Density emblem doubles them). A
# bonus slot holds anything (fits()), but its skill works only while it carries the type and no pillar skill
# on the bar is disabled (bonus_off()); wear on a skill there is x rank (slot_penalty(): Burnout.penalty()).
# Read from the hotbar itself, not on_passives: equipped() reads this.
func bonus_slots() -> Dictionary:
	if _bonus_busy or hotbar.is_empty():
		return {}
	var h := hotbar.hash()
	if _bonus[0] == h:
		return _bonus[1]
	_bonus_busy = true
	var out := {}
	var bar := hotbar.duplicate()
	var count := slot_count()  # (asked once: it is a level and its effects)
	for i in range(bar.size() - 1, -1, -1):
		var s: Skill = bar[i]
		var at := mini(i, count) - 1
		for e: Effect in s.effects if s else []:
			if e.stat != "bonus_slots" or base_rank(s) <= 0:
				continue
			var r := mods(s).irank(base_rank(s), &"rank_impact")
			for n in roundi(e.amount * (r if e.per_rank else 1)):
				while at >= 0 and ((bar[at] and bar[at].pillar()) or out.has(at)):
					at -= 1
				if at < 0:
					break
				out[at] = [e.tags[0] if not e.tags.is_empty() else &"", r]
				at -= 1
	_bonus_busy = false
	_bonus = [h, out]
	return out


# Why the skill in bonus slot i doesn't work now, or "" if it does (or i is no bonus slot): a pillar skill on
# the bar is disabled (any: Cram's, or another's), or the skill lacks the slot's type.
func bonus_why(i: int) -> String:
	var b: Variant = bonus_slots().get(i)
	if b == null or i >= hotbar.size():
		return ""
	if hotbar.any(func(x: Skill): return x and x.pillar() and x in disabled):
		return "a pillar skill is disabled"
	var held := skill_at(i)  # a skill spanning several slots must find every one of them fit for it
	if held and held.tagged(&"core"):
		return ""  # Core: no slot's terms reach it
	if held and b[0] != &"" and not held.tagged(b[0]):
		return "not a %s skill" % Skill.CATEGORIES.get(b[0], String(b[0])).to_lower()
	return ""


func bonus_off(i: int) -> bool:
	return bonus_why(i) != ""


# What wear on s is multiplied by for the slot it sits in: a bonus slot's rank (Cram's caster bonus slots), the
# highest of them where it spans several, else 1. Burnout.penalty() reads it.
func slot_penalty(s: Skill) -> float:
	var out := 1.0
	for i in span(s):
		var b: Variant = bonus_slots().get(i)
		if b != null:
			out = maxf(out, float(b[1]))
	return out


# Whether s goes in slot i when slotted by itself (auto-equip, a unit setting up): it fits, and a bonus slot
# only takes a skill it would work in there.
func _suits(s: Skill, i: int) -> bool:
	if s == null:
		return true
	var b: Variant = bonus_slots().get(i)
	return fits(s, i) and (b == null or b[0] == &"" or s.tagged(b[0]))


# --- Skills that take several slots (Skill.slots_taken(): a rarity tag, or SlotCost). Such a skill is on the hotbar at its
# first slot, and the slots after it, as many as it takes, hold nothing of their own: they are covered (covered()). They
# must be one run of slots of a kind (_run_ok()), each fit for it. It works while all of them do (equipped()), a disabling
# takes it whole (disable_order() meets it once), and whatever drops its first slot drops it (bar_clear(), _arrange()).

# The slots another skill's span holds, by index -> the index of the skill covering it. Read from the hotbar alone.
func covered() -> Dictionary:
	var h := hotbar.hash()
	if _cover[0] == h:
		return _cover[1]
	var out := {}
	for i in hotbar.size():
		if hotbar[i]:
			for j in range(i + 1, mini(i + hotbar[i].slots_taken(), hotbar.size())):
				out[j] = i
	_cover = [h, out]
	return out


# The slot holding the skill that has slot i: i itself, or the one before it that spans it; -1 for an empty slot.
func anchor(i: int) -> int:
	if i < 0 or i >= hotbar.size():
		return -1
	return i if hotbar[i] else covered().get(i, -1)


# The skill that has slot i, spanned or not.
func skill_at(i: int) -> Skill:
	var a := anchor(i)
	return hotbar[a] if a >= 0 else null


# Whether slot i holds nothing and is nobody's span.
func slot_free(i: int) -> bool:
	return i >= 0 and i < hotbar.size() and not hotbar[i] and not covered().has(i)


# The slots s has on the bar: its first and those it spans, none if it's off the bar.
func span(s: Skill) -> Array[int]:
	var out: Array[int] = []
	var i := hotbar.find(s) if s else -1
	if i >= 0:
		for j in range(i, mini(i + s.slots_taken(), hotbar.size())):
			out.append(j)
	return out


# Whether s's slots, from i, are there as one run: every slot of one kind (one granting skill's, or the sure slots),
# working and fit for it - as many as it takes. Occupancy aside. `works` false: slots that don't work now count (a skill
# swapped into where another was).
func _run_ok(s: Skill, i: int, works := true) -> bool:
	var c := s.slots_taken()
	var keys := _slot_keys()
	if i < 0 or i + c > keys.size():
		return false
	var kind := _key_name(keys[i])
	for j in range(i, i + c):
		if (works and not slot_works(j)) or not fits(s, j) or _key_name(keys[j]) != kind:
			return false
	return true


# Whether s goes by itself in the run from i: it is there (_run_ok()), empty and suits each slot (_suits()).
func _room(s: Skill, i: int) -> bool:
	if s == null:
		return slot_free(i) and slot_works(i)
	if not _run_ok(s, i):
		return false
	for j in range(i, i + s.slots_taken()):
		if not slot_free(j) or not _suits(s, j):
			return false
	return true


# Whether s can go in hotbar slot i: a typed slot only holds skills carrying its type, and the clover
# slot, filled on its unit's own turn and only working while it's lucky, holds no always-on passive.
func fits(s: Skill, i: int) -> bool:
	var k := slot_kind(i)
	if k == &"clover":
		return s.fits_bar() and (not s.passive or s.toggle)
	return k == &"" or k in s.tags


# --- Equipping
# A unit's learned skills (slots) and what it has equipped: its hotbar. Only equipped skills work, actives
# and passives alike: every reader asks equipped() (on_passives and actives do). Traits (Starkind)
# take no slot and are always equipped (unless suppressed). A skill it gets that it hasn't had before goes on the bar by
# itself (auto-equip, the Settings toggle: Unit.auto_equip) - actives and toggles from the left,
# always-on passives from the right (the bottom), pillars in the last sure slots.

# Whether s is equipped, so working: a trait (Skill.is_trait(): always, unless traits_suppressed()), or on its
# hotbar in a slot a level curse hasn't sealed.
# A pure read: a skill it has newly got is on the bar once whatever gave it calls sync_bar().
func equipped(s: Skill) -> bool:
	if s == null:
		return false
	if slot_cost(s) == 0:
		return not traits_suppressed()
	var i := hotbar.find(s)
	if i < 0:
		return false
	for j in range(i, mini(i + s.slots_taken(), hotbar.size())):
		if _sealed_now(j) or bonus_off(j):
			return false
	return true


# The hotbar slots s takes to be equipped: 0 for a trait and for a skill an item lends it free (link(): any kind, active,
# toggle or passive), else what the skill takes (Skill.slots_taken(): 1, more by rarity or SlotCost). The one place a skill's price in slots is worked out: whatever puts a skill on the bar (bar_place(), equip_skill(),
# auto_fill(), the HUD's drags) asks this, never Skill.fits_bar() alone.
func slot_cost(s: Skill) -> int:
	return 0 if s.is_trait() or link(s) == &"free" else s.slots_taken()


# How its worn items link s to it (?214, the user: "free and auto-equipped by default while eligible"): &"free" (it takes
# no slot and is equipped while worn, whatever kind of skill it is: an always-on passive sits greyed beside the bar, one
# cast or switched is used from there), &"optional" (lent for a slot: left off the bar until it puts it there), or &""
# (s isn't lent, or it learned s as well: then it is its own, and takes its slot). The same skill linked differently by two
# items: free beats optional.
func link(s: Skill) -> StringName:
	var how := &""
	for it: Item in [wielding(), armor, trinket]:  # (items(), less the ones lending nothing: most)
		if it == null or it.skills.is_empty():
			continue
		match it.link(s):
			&"free":
				how = &"free"
			&"optional":
				if how == &"":
					how = &"optional"
	return &"" if how == &"" or own_rank(s) > 0 else how


# The skills it has that take no slot (traits, learned or its own, and skills its items lend free), in the order it holds
# them: what the HUD shows apart from the hotbar, at its far end - greyed, and the ones cast or switched usable there with
# a number past the bar's (HUD.band_skill()). Nothing that walks the hotbar reaches them.
func traits() -> Array[Skill]:
	var out: Array[Skill] = []
	for x in slots:
		if x.rank > 0 and slot_cost(x.skill) == 0 and not x.skill.is_equipment():  # equipment (Armor) isn't listed: it is what an item does
			out.append(x.skill)
	var ordered: Array[Skill] = []  # a weapon tome's skills lead, a trinket tome's trail, the rest keep their order between
	for side in [-1, 0, 1]:
		ordered.append_array(out.filter(func(s: Skill): return tome_place(s) == side))
	return ordered


# Where a skill of a Skill Tome sits among what takes no slot (F189: "As a weapon: it's the leftmost skill. As trinket: rightmost (barring
# pillar skills / low prio)"): -1 a weapon tome's, the far end 1 a trinket tome's, 0 anything else. Pillars hold the hotbar's last sure
# slots and always-on passives (low priority) the bar's bottom, so neither is displaced: a tome's skill is a free lend and goes past the bar.
func tome_place(s: Skill) -> int:
	var w := wielding()
	if w and &"tome" in w.tags and s in w.skills:
		return -1
	if trinket and &"tome" in trinket.tags and s in trinket.skills:
		return 1 if not (s.passive and not s.toggle) else 0
	return 0


# The tome whose skill s is (a weapon's or trinket's), if it lends it.
func tome_of(s: Skill) -> Item:
	for it: Item in [wielding(), trinket]:
		if it and &"tome" in it.tags and s in it.skills:
			return it
	return null


# Whether its traits are suppressed now: a no_traits status is on it (Effects/traits_suppressed.tres). Read from
# its timed statuses alone, as shackled() is: equipped() asks it, so it can't ask the passives.
func traits_suppressed() -> bool:
	return timed.keys().any(func(e: Effect): return e.stat == "no_traits")


# sealed(), read without its passives (they depend on this): a sure slot past what its level, less what
# a level curse takes, gives.
func _sealed_now(i: int) -> bool:
	return i < _slots_at(level) and i >= _slots_at(maxi(level - _cursed_levels(), 1))


# Its equipped skills, slot by slot (null where empty): what a save keeps and the HUD's bar shows. set_equipped() puts
# them back. On a second bar (show_bar()), the regular one it will come back to.
func get_equipped() -> Array[Skill]:
	if bar_key != &"" and bars.has(&""):
		var out: Array[Skill] = []
		out.assign(bars[&""])
		return out
	return hotbar.duplicate()


# --- Second hotbars (alt_bar effects: Manifest Starchitecture's Starchitect bar)
# A toggle with an alt_bar effect tagged t swaps its active slots for a second bar of skills tagged t: pillars and always-on
# passives stay where they are (the build it stands on), every other slot is the second bar's. Each bar keeps its own
# layout (bars, by tag; &"" the regular one): set up by hand as the regular bar is (bar_place() lets only t skills on), filled
# the first time with its learned t skills. Switching back is free and restores the regular bar as it was.
var bars: Dictionary = {}  # bar key (&"": the regular bar; else the alt_bar tag) -> its slots as last left (Array[Skill])
var bar_key := &""  # the bar it shows now


# The tag of the second bar s brings up (its alt_bar effect's), or &"".
static func alt_tag(s: Skill) -> StringName:
	for e in s.effects if s else ([] as Array[Effect]):
		if e.stat == "alt_bar" and not e.tags.is_empty():
			return e.tags[0]
	return &""


# The bar that should be up: the tag of a second-bar toggle that is on and not disabled, else &"" (the regular bar).
# The one place that decides it (sync_alt_bar()).
func want_bar() -> StringName:
	for x in slots:
		if x.on and x.skill not in disabled and alt_tag(x.skill) != &"":
			return alt_tag(x.skill)
	return &""


# Brings up the bar want_bar() says: after a toggle, a disabling, or one ending.
func sync_alt_bar() -> void:
	if not hotbar.is_empty():
		show_bar(want_bar())


# Whether s stays put whichever bar is up: a pillar, or an always-on passive.
static func _bar_fixed(s: Skill) -> bool:
	return s != null and (s.pillar() or (s.passive and not s.toggle))


# Brings up the bar keyed `key` (&"": the regular one), keeping the one it leaves for next time.
func show_bar(key: StringName) -> void:
	if key == bar_key:
		return
	bars[bar_key] = hotbar.duplicate()
	for i in hotbar.size():
		if hotbar[i] and not _bar_fixed(hotbar[i]):
			hotbar[i] = null
			altered()
	bar_key = key
	if bars.has(key):
		var saved: Array = bars[key]
		for i in mini(saved.size(), hotbar.size()):
			var sk: Skill = saved[i]
			if sk and not _bar_fixed(sk) and sk not in hotbar and base_rank(sk) > 0 and _room(sk, i):
				hotbar[i] = sk
				altered()
	else:
		for x in slots:
			if x.rank > 0 and slot_cost(x.skill) > 0 and not _bar_fixed(x.skill) and x.skill not in hotbar and key in Tags.expand(x.skill.tags):
				var i := free_slot(x.skill)
				if i >= 0:
					hotbar[i] = x.skill
					altered()
	_arrange()


# Whether s may go on the bar it shows now: anything on the regular bar; on a second bar, its fixed skills and skills of its tag.
func bar_takes(s: Skill) -> bool:
	return bar_key == &"" or _bar_fixed(s) or bar_key in Tags.expand(s.tags)


# Equips these skills, slot by slot, as far as it can (bar_place(): what it knows, where it fits);
# anything else comes off the bar.
func set_equipped(bar: Array) -> void:
	var was := hotbar.duplicate()
	for i in hotbar.size():
		if hotbar[i] and not hotbar[i].pillar():
			hotbar[i] = null
			altered()
	for i in mini(bar.size(), hotbar.size()):
		if bar[i] is Skill and bar[i] not in hotbar:
			bar_place(bar[i], i)
	_settle(was)


# The auto-equip hook: brings the bar up to date with the skills it has (learned, lent, its role's), cheaply: only when
# what its skill entries hold changed (_skill_sig()). New ones auto-equip (auto_equip); ones it no longer has come off
# the bar. Called by whatever changes its skills (unlock(), refit() for items, _fill_bar(), a test that hands one a
# skill): never by a read, so stat() and equipped() change nothing. A unit still being set up waits for _fill_bar().
func sync_bar() -> void:
	if hotbar.is_empty():
		return
	var sig := _skill_sig()
	if sig == _seen_sig:
		return
	_seen_sig = sig
	var have := {}
	var fresh: Array[Skill] = []
	for x in slots:
		have[x.skill] = true
		if x.skill not in _seen and slot_cost(x.skill) > 0:
			_seen[x.skill] = true
			fresh.append(x.skill)
			if alt_tag(x.skill) != &"":
				x.on = false  # a second bar's switch starts off: it is paid to come up (toggle())
	var gone: Array[Skill] = []
	for sk in _seen.keys():
		if sk not in have:
			_seen.erase(sk)
			gone.append(sk)
	var was := hotbar.duplicate()
	for sk in gone:
		var i := hotbar.find(sk)
		if i >= 0:
			hotbar[i] = null
			altered()
	if auto_equip:
		for sk in fresh:
			equip_skill(sk)
	if not gone.is_empty():
		_settle(was)


# What its skill entries hold, as one number: changes as a skill is learned, lent or dropped.
func _skill_sig() -> int:
	var h := 17
	for list: Array[Slot] in [_role_slots, innate, learned]:
		for x in list:
			h = (h * 31 + (x.skill.get_instance_id() if x and x.skill else 0)) & 0x7fffffffffff
	for sk in _granted:
		h = (h * 31 + sk.get_instance_id()) & 0x7fffffffffff
	return h


# Puts s on the bar where it goes by itself (_auto_slot()), if it isn't there. False if it has nowhere.
func equip_skill(s: Skill) -> bool:
	if s == null or slot_cost(s) == 0 or s in hotbar or base_rank(s) == 0:
		return s != null and (slot_cost(s) == 0 or s in hotbar)
	if not _auto_put(s):
		return false
	_arrange()  # it may grant slots
	return true


# Puts s where _auto_slot() says: on the bar shown, or, if a second bar is up and doesn't take s, on the regular bar
# it will come back to (its saved layout, laid over the hotbar for the moment: pillars and fixed skills are on both).
func _auto_put(s: Skill) -> bool:
	if bar_takes(s):
		var i := _auto_slot(s)
		if i >= 0:
			hotbar[i] = s
			altered()
		return i >= 0
	if s in bars[&""]:
		return true
	var shown := hotbar
	hotbar = bars[&""].duplicate()
	altered()
	var j := _auto_slot(s)
	if j >= 0:
		hotbar[j] = s
		altered()
	bars[&""] = hotbar
	hotbar = shown
	altered()
	return j >= 0


# Where s goes by itself: a pillar in the last free sure slot; an always-on passive in the last free sure
# slot (the bottom of the bar), else the last granted slot it fits - never the clover slot (fits()), and
# a granted slot only past the sure ones, so one granting skill rarely sits in another's slot; anything
# else the first free slot it fits. -1: full.
func _auto_slot(s: Skill) -> int:
	if link(s) == &"optional":
		return -1  # lent optional: its wearer puts it on the bar, it doesn't go by itself
	if s.passive and not s.toggle or s.pillar():
		var sure := mini(slot_count(), hotbar.size())
		var order := range(sure - 1, -1, -1)
		if not s.pillar():
			order += range(hotbar.size() - 1, sure - 1, -1)
		for i in order:
			if _room(s, i):
				return i
		return -1
	return free_slot(s)


# Fills its free slots, as auto_equip does when slots appear: its learned skills that aren't equipped,
# actives and toggles first, in the order it has them.
func auto_fill() -> void:
	var picks := slots.filter(func(x: Slot): return slot_cost(x.skill) > 0 and not x.skill.passive)
	picks.append_array(slots.filter(func(x: Slot): return slot_cost(x.skill) > 0 and x.skill.passive))
	for x in picks:
		if x.skill not in hotbar and base_rank(x.skill) > 0:
			_auto_put(x.skill)


# x rounded down, or up while the unit is lucky (level / 2 for a Gambeson, level / 4 for slots).
func rounded(x: float) -> int:
	return Luck.settle(x, luck, true, false)


# Puts one of the unit's skills in hotbar slot i (one that works and that it fits). A skill already on
# the bar swaps places with whatever is in i - which comes off the bar if it doesn't fit there. Pillar
# skills keep the last sure slots: they can't be moved, and nothing takes their place.
# Pillar skills keep the last sure slots: they can't be moved, and nothing takes their place - one off the
# bar goes only into an empty sure slot. A skill taking several slots (slots_taken()) needs a run of them, each fit for it
# (_run_ok()), and takes the place of every skill with a slot in it; one that swaps with it gets s's old slots if it fits
# them, else it comes off. Whatever drops off the bar by it, or with the slots it took
# (a slot-granting skill moved out), is announced (lost_skills).
func bar_place(s: Skill, i: int) -> bool:
	if i < 0 or i >= hotbar.size() or not s or slot_cost(s) == 0 or base_rank(s) == 0 or not _run_ok(s, i) or not bar_takes(s):
		return false
	var c := s.slots_taken()
	if range(i, i + c).any(func(j: int): return hotbar[j] and hotbar[j].pillar()) or (s.pillar() and (s in hotbar or not slot_free(i) or i >= slot_count())):
		return false
	var was := hotbar.duplicate()
	var old := hotbar.find(s)
	if old >= 0:
		hotbar[old] = null
		altered()
	var hit: Array[int] = []  # the skills it takes the place of: whoever has a slot it needs, spanning or not
	for j in range(i, i + c):
		var a := anchor(j)
		if a >= 0 and a not in hit:
			hit.append(a)
	var swap: Skill = hotbar[hit[0]] if hit.size() == 1 else null
	for a in hit:
		hotbar[a] = null
		altered()
	hotbar[i] = s
	altered()
	if old >= 0 and swap and _run_ok(swap, old, false) and range(old, old + swap.slots_taken()).all(func(j: int): return slot_free(j)):
		hotbar[old] = swap  # one skill for another: it takes the slots s left, if it fits there
		altered()
	_settle(was)
	return true


# Why bar_place(s, i) would refuse, in a line for `who` (their name): "" when nothing more is to be said.
func bar_refusal(s: Skill, i: int, who: String) -> String:
	var kind: String = Skill.CATEGORIES.get(slot_kind(i), "")
	if rank(s) == 0:
		return "%s doesn't know %s" % [who, s.name]
	if s.pillar() or (hotbar[i] and hotbar[i].pillar()):
		return "Pillar skills keep the last slots"
	if sealed(i):
		return "A curse has sealed this slot"
	if not slot_works(i):
		return SkillSlot.NO_LUCK
	if slot_cost(s) > 1:
		return "%s takes %d slots side by side: a run of them that each fit it" % [s.name, slot_cost(s)]
	if kind:
		return "%s slots hold only %s skills" % [kind, kind.to_lower()]
	return ""


# Unequips the skill in slot i (not a pillar). One that granted slots takes them with it, and their skills.
func bar_clear(i: int) -> void:
	var a := anchor(i)  # any slot of a skill spanning several clears it whole
	if a >= 0 and not hotbar[a].pillar():
		var was := hotbar.duplicate()
		hotbar[a] = null
		altered()
		_settle(was)


# After a change to the bar: its slots follow what's equipped (_arrange(), till nothing more drops), and
# the skills no longer on it are announced.
func _settle(was: Array) -> void:
	_arrange()
	var lost: Array[Skill] = []
	for sk in was:
		if sk and sk not in hotbar and sk not in lost:
			lost.append(sk)
	if not lost.is_empty():
		lost_skills.emit(self, lost)


func level_up() -> void:
	level += 1
	skill_points += 1
	altered()
	var was := max_hp
	take_flex()
	take_path()
	_spec_on_level()
	altered()
	refit()
	altered()
	if is_alive():
		hp += maxi(max_hp - was, 0)  # what the level brings, it gets at once
	_arrange()
	altered()
	leveled_up.emit(self)


# --- Experience
# Levels are bought with XP, each one's cost growing n log n: from level n to the next takes
# XP_PER_LEVEL x n log2 n (at least x n: 20, 40, 100, 160, 240... ), up to MAX_LEVEL. A unit is worth
# the mean of its six core stats and its level (xp_worth()), shared by those near it as it falls, or
# as it's brought back (Battle._award(), Battle.rescued()).

const XP_PER_LEVEL := 20
const MAX_LEVEL := 20


# XP it takes to go from level n to the next.
static func xp_to_next(n: int) -> int:
	return XP_PER_LEVEL * nlogn(maxi(n, 1))


# Its base stat total: its six core stats as they stand without effects (what Meditate shifts counts).
func bst() -> int:
	var t := 0
	for s in CORE.slice(0, 6):
		t += roundi(get(s))
	return t


# What felling it (or bringing it back) is worth: its BST and its level, over the seven of them -
# level counts as one more stat - rounded, at least 1 (a level 1 villager 65 / 7: 9; a level 4 Siren
# 82 / 7: 12).
func xp_worth() -> int:
	return maxi(roundi((bst() + level) / 7.0), 1)


# Takes n XP, levelling up as often as it covers the next level's cost. The levels gained. At
# MAX_LEVEL it takes no more.
func gain_xp(n: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	xp += maxi(n, 0)
	var gained := 0
	while level < MAX_LEVEL and xp >= xp_to_next(level):
		xp -= xp_to_next(level)
		level_up()
		gained += 1
	if level >= MAX_LEVEL:
		xp = 0
	return gained


# The first empty hotbar slot that works (and that s fits, given one), or -1.
func free_slot(s: Skill = null) -> int:
	for i in hotbar.size():
		if _room(s, i):
			return i
	return -1


# The skills on offer to it, by where they come from: its class (its options, or its whole skill
# tree), its species, and what it's come to know.
func sources() -> Dictionary:
	return {
		&"class": (role.offered() if role else ([] as Array[Skill])) + general_skills().filter(func(s: Skill): return not role or s not in role.offered()),
		&"species": race.options if race else ([] as Array[Skill]),
		&"knowledge": lore,
	}


# sources(), less the skills it already has and those it can't learn yet: what a skill point could
# unlock.
func options() -> Dictionary:
	var out := {}
	var all := sources()
	for k in all:
		var fresh: Array[Skill] = []
		fresh.assign(all[k].filter(func(x: Skill): return x and rank(x) == 0 and missing(x) == ""))
		out[k] = fresh
	return out


# What stands between it and learning s, apart from skill points: "" if nothing. A stub waits on an
# open question; on a class tree, the skills a branch comes after, and the count of its root's
# skills a capstone needs.
# Its own default skill for a posture (Skill.serves): the first active on its hotbar it can use that
# way now. Null when it has none - the commander's intent order would be wasted (HUD.issue_intent).
func intent_skill(posture: StringName) -> Skill:
	for sk in hotbar:
		if sk and sk.serves(posture, self) and can_afford(sk):
			return sk
	return null


func missing(s: Skill) -> String:
	if s.stub:
		return s.waits()
	if not s.classes.is_empty() and not (role and StringName(role.name.to_lower()) in s.classes):
		return "%s only" % " and ".join(s.classes.map(func(c): return String(c).capitalize()))
	if s.exclusive:
		for x in slots:
			if x.skill != s and x.skill.exclusive == s.exclusive and x.rank > 0:
				return "Not with %s" % x.skill.name
	var gtier := -1
	for g in general_tree_list():
		gtier = g.tier_of(s)
		if gtier >= 0:
			break
	if gtier > 0 and (not role or role.tier(s) < 0):
		return _general_need(s, gtier)[0]
	var learnt := learned.filter(func(x: Slot): return x.skill != s and x.rank > 0).size() + _lent_count(s)
	if s.min_tier > 1 and learnt < s.min_tier - 1:
		return "Learn %d skill%s first (%d so far)" % [s.min_tier - 1, Prep.s(s.min_tier - 1), learnt]
	var homes := role.tabs_of(s) if role else ([] as Array[SkillTab])
	if not homes.is_empty() and not homes.any(func(t: SkillTab): return open_tab(t)):
		return "Pick %s first" % homes[0].title()
	var root := role.root_of(s) if role else null
	if not root:
		return ""
	var why := ""
	for r in _homes(s, root):  # on several trees (a Druid's borrowed skills), the way on any one will do
		var w := _root_missing(r, s)
		if w == "":
			return ""
		if why == "":
			why = w
	return why


# The roots of its class s is on that are open to it (its own, and picked trees'), else just `fallback`.
func _homes(s: Skill, fallback: SkillRoot) -> Array[SkillRoot]:
	var out: Array[SkillRoot] = []
	for r in role.roots:
		if r and r.branch(s):
			out.append(r)
	for t in role.all_tabs():
		if t and open_tab(t):
			for r in t.roots:
				if r and r.branch(s) and r not in out:
					out.append(r)
	if out.is_empty():
		out.append(fallback)
	return out


# What stands between it and s on root r: the skills its branch comes after, reached on r, and the
# count of r's skills a capstone needs.
func _root_missing(r: SkillRoot, s: Skill) -> String:
	var b := r.branch(s)
	var first := b.after.filter(func(x: Skill): return not reached(r, x) and not _skippable(x))
	if not first.is_empty():
		return "Learn %s first" % " and ".join(first.map(func(x: Skill): return x.name))
	if b.needs > 0:
		var have := r.skills().filter(func(x: Skill): return x != s and counts(x)).size()
		if have < b.needs:
			return "Needs %d %s skills (%d so far)" % [b.needs, r.name, have]
	return ""


# Whether it has reached x on root r: learned it, and - for a skill on more than one tree, learned
# on another - what comes before it on r too. A shared skill is one skill, learned and ranked once;
# having it doesn't skip the way to it on another tree.
func reached(r: SkillRoot, x: Skill) -> bool:
	if not counts(x):
		return false
	if not role or role.all_roots().filter(func(o: SkillRoot): return o.branch(x)).size() < 2:
		return true
	return r.branch(x).after.all(func(y: Skill): return reached(r, y) or _skippable(y))


# A step on its trees it may pass over (Reckless Abandon: defensive and supportive skills that don't
# also attack).
func _skippable(x: Skill) -> bool:
	return not _judging and stat(&"abandon") > 0 and (x.serves(&"supportive", self) or x.serves(&"defensive", self)) and not x.serves(&"offensive", self)


# The devoting tabs it has picked (a Warlock's patron, a Cleric's god; a Wizard may have a pact and a
# god), or learned a skill on beyond the shared row: whom it serves (deity(); Hogel's rest).
func devotions() -> Array[SkillTab]:
	var out: Array[SkillTab] = []
	if role:
		for c in role.choices:
			if c and not c.slot():  # a god slot's trees come from whom it serves: they don't decide it
				for t in picks(c):
					if t.devotes and t not in out:
						out.append(t)
		for t in role.tabs:
			if t and t.devotes and _learned_on(t):
				out.append(t)
	return out


# The first of devotions(), or null.
func devotion() -> SkillTab:
	var all := devotions()
	return all[0] if not all.is_empty() else null


# Whether it has learned a skill on t's roots beyond the shared row (its slots' own ranks: base_rank()
# reads Affinity, which reads this).
func _learned_on(t: SkillTab) -> bool:
	var held := _own().filter(func(x: Slot): return x.rank > 0 and role.tab_of(x.skill) == t).map(func(x: Slot): return x.skill)
	return t.roots.any(func(r: SkillRoot): return r and r.skills().any(func(x: Skill): return x in held))


# The trees of choice c it has picked (Unit.pick()), and those a god slot opens without a pick (grants,
# or no more on offer than it may pick: "if there's choice at all"); with none, those it has learned a
# skill on (units authored with their skills, no picks).
func picks(c: TreeChoice) -> Array[SkillTab]:
	var out: Array[SkillTab] = []
	var offer := offered(c)
	for t in offer:
		if t and c.key(t) in picked:
			out.append(t)
	if c.slot() and not offer.is_empty() and (c.grants or (not c.by and offer.size() <= c.picks)):
		for t in offer:
			if t not in out:
				out.append(t)
	if out.is_empty():
		for t in offer:
			if t and _learned_on(t):
				out.append(t)
	return out


# The trees of choice c open to it to pick: a god slot's, what its god offers of the slot's kinds
# (God.pool); a burning choice's, the tree it took up in a choice of god as well (to burn a slot into).
func offered(c: TreeChoice) -> Array[SkillTab]:
	var out: Array[SkillTab] = []
	if not c.slot():
		out.assign(c.all().filter(func(t: SkillTab): return t != null and suits(t)))
		return out
	var g := God.of(deity())
	if g:
		for t in c.all():
			if t and g.has(t, c.kinds):
				out.append(t)
	return out


# Whether tab t of its class is open to it: a tab beside its own, or a tree of a choice it has picked.
func open_tab(t: SkillTab) -> bool:
	var cs := role.choices_of(t)
	return cs.is_empty() or cs.any(func(c: TreeChoice): return picks(c).any(func(x: SkillTab): return x.name == t.name and x.kind == t.kind))


# How many trees of c it may pick: the choice's count, or the rank of the skill that opens it.
func pick_cap(c: TreeChoice) -> int:
	return base_rank(c.by) if c.by else c.picks


# The tree it took up in another choice of god of c's kinds, if c burns (a Warlock's patron, for its
# Flex), else null.
func burnable(c: TreeChoice) -> SkillTab:
	if not c.burns or not role:
		return null
	for o in role.choices:
		if o and o != c and o.gods:
			for t in picks(o):
				if c.kinds.is_empty() or t.kind in c.kinds:
					return t
	return null


# Flex slots burned into tree t (TreeChoice.burns): each an efficiency stack on it (efficiency()).
func burned(t: SkillTab) -> int:
	var n := 0
	if role and t:
		for c in role.choices:
			var b := burnable(c) if c and c.burns else null
			if b and b.name == t.name and b.kind == t.kind:
				n += picked.count(c.key(b))
	return n


# What stands between it and picking tree t of choice c: "" if nothing. Picking is free.
func pick_missing(c: TreeChoice, t: SkillTab) -> String:
	if c.after and rank(c.after) == 0:
		return "Learn %s first" % c.after.name
	var mine := picks(c)
	var b := burnable(c)
	var burning := b != null and b.name == t.name and b.kind == t.kind
	var used := picked.filter(func(k: String): return k.begins_with(c.name + "/")).size()
	if not burning and (mine.any(func(x: SkillTab): return x.name == t.name) or (c.slot() and open_tab(t))):
		return "Picked"
	if c.by and rank(c.by) == 0:
		return "Learn %s first" % c.by.name
	if c == _inv:
		return buy_missing(t)
	if c == _flex:
		var why := flex_missing(t)
		if why == "" and maxi(used, mine.size()) >= pick_cap(c) and flex_next() > 0:
			why = "Next at level %d" % flex_next()
		if why != "":
			return why
	if not offered(c).any(func(x: SkillTab): return x.name == t.name and x.kind == t.kind) and not burning:
		return "Not %s's way" % deity().capitalize() if deity() else "Needs a god"
	var cap := pick_cap(c)
	if maxi(used, mine.size()) >= cap:
		return "Took up %s" % mine[0].title() if cap == 1 and not mine.is_empty() else "Picked %d of %d" % [maxi(used, mine.size()), cap]
	return ""


# Picks tree t of choice c, opening its tab (or burning a slot into it: burned()). False if it can't
# (pick_missing()).
func pick(c: TreeChoice, t: SkillTab) -> bool:
	if pick_missing(c, t) != "":
		return false
	picked.append(c.key(t))
	if take_free():
		sync_bar()
		_arrange()
	refit()
	for r in t.reserves:  # a reserve it brings comes full (a Druid's Astral: mana)
		set_store(r, 0 if r.empty else pools()[r])
	return true


# Learns, at rank I and for nothing, the opening skills (no branch before them) of every tree it has
# picked in a free choice (TreeChoice.free: a Monster's Path, its traits) that it hasn't already. True if
# it learned any. Not a purchase: a level curse doesn't take it back; raise() ranks it as any skill.
func take_free() -> bool:
	var took := false
	for c in role.choices if role else []:
		if c and c.free:
			for t in picks(c):
				for sk in openers(t):
					if own_rank(sk) == 0:
						var x := Slot.new()
						x.skill = sk
						learned.append(x)
						took = true
	return took


# A tree's opening skills: its roots' branches with nothing before them (a Monster path's traits).
static func openers(t: SkillTab) -> Array[Skill]:
	var out: Array[Skill] = []
	for r in t.roots:
		for b in r.branches if r else []:
			if b and b.skill and b.after.is_empty() and b.needs == 0:
				out.append(b.skill)
	return out


# The Monster path the side (its units) holds fewest of: a unit counts for a path if it holds any of that path's
# opening traits (a Siren, a Starman, a Monster of it); ties by rng's roll, else the first. "" if none.
static func fewest_path(side: Array[Unit], rng: RandomNumberGenerator = null) -> String:
	var paths := monster_paths()
	var low := []
	var least := INF
	for p: String in paths:
		var n := 0
		for u in side:
			if (paths[p] as Array).any(func(s: Skill): return u.own_rank(s) > 0):
				n += 1
		if n < least:
			least = n
			low = []
		if n == least:
			low.append(p)
	if low.is_empty():
		return ""
	return low[rng.randi_range(0, low.size() - 1)] if rng and low.size() > 1 else low[0]


# An NPC's (npc()) Monster: takes the path its side holds fewest of if it has none (its siblings in the tree;
# fewest_path()), and is owed its level - 1 skill points, less what it spent (auto_spec() spends them: its path's traits,
# cheapest first). A player's Monster picks and spends for itself. True if it picked one.
func take_path() -> bool:
	if not npc() or not role:
		return false
	var did := false
	for c in role.choices:
		if not c or not c.free:
			continue
		if picks(c).is_empty() and pick_cap(c) > 0:
			var mates: Array[Unit] = []
			for n in get_parent().get_children() if get_parent() else []:
				if n is Unit and n != self and n.faction == faction:
					mates.append(n)
			var name := fewest_path(mates)
			for t in c.tabs:
				if t and t.name == name and pick(c, t):
					did = true
		skill_points = maxi(skill_points, level - 1 - purchases.reduce(func(n: int, p: Array): return n + p[1], 0))
	return did


# An NPC: one with a bio, or a summoned Monster (path_auto), and not the player's own. It takes its trees and spends
# its skill points itself (take_flex(), take_path(), auto_spec()).
func npc() -> bool:
	return (bio != null or path_auto) and not player_unit


# Out of the player's hands: Disturbed, or acting on its own (uncontrolled).
func enforced() -> bool:
	return uncontrolled or disturbed()


# Whether it spends its own skill points as it levels: an NPC; any unit on Hard; a player's unit out of the player's
# hands (enforced()), refunded as that ends (refund_auto()).
func spec_due() -> bool:
	return hard or npc() or (player_unit and enforced())


func _spec_on_level() -> void:
	if not spec_due():
		return
	var n := purchases.size()
	auto_spec()
	if player_unit and not hard and not npc():
		auto_spent += purchases.size() - n




# The one routine a unit spends skill points by - an NPC as it levels or is readied, the skills screen's "Spec
# Automatically", Hard, a player's unit out of its hands - a purchase at a time on the best it can afford now
# (spec_options()): the highest score, ties the cheapest, then the first (its trees' order, raises before unlocks).
# Leftover points stay. Returns the points spent.
func auto_spec() -> int:
	var spent := 0
	while skill_points > 0:
		var best: Array = []
		for c in spec_options():
			if c[1] <= skill_points and (best.is_empty() or c[2] > best[2] or (c[2] == best[2] and c[1] < best[1])):
				best = c
		if best.is_empty() or not (raise(best[0]) if own_rank(best[0]) > 0 else unlock(best[0])):
			break
		spent += best[1]
	return spent


# What auto_spec() weighs: [skill, cost, score] for each skill it could raise (can_raise()) or unlock (options()).
# Score: PREFER_WEIGHT for each of its bio's preferences the skill meets (Skill.fits(): Bio.prefers), SPEC_WEIGHT for
# its spec's leaning (Bio.spec). Its class's skills (Role.offered()) are always on offer; others (general trees,
# species, knowledge) only where they meet a preference. `given` is options() already worked out (the Library's ideas make it in slices).
func spec_options(given := {}) -> Array:
	var pre: Array[StringName] = bio.prefers.duplicate() if bio else ([] as Array[StringName])
	for g in (bio.favours if bio else ([] as Array[StringName])):  # the gods it holds dear: their domains too
		var dom := God.tag_of(g)
		if dom and dom not in pre:
			pre.append(dom)
	var mode: StringName = bio.spec if bio else &""
	var home := role.offered() if role else ([] as Array[Skill])
	var thin := _thinnest() if mode == &"remedial" else ([] as Array[StringName])
	var all := []
	for x in _own():
		if can_raise(x.skill):
			all.append([x.skill, raise_cost(x.skill)])
	var opts: Dictionary = given if not given.is_empty() else options()
	for k in opts:
		for s: Skill in opts[k]:
			if not all.any(func(c: Array): return c[0] == s):
				all.append([s, 1])
	var out := []
	for c in all:
		var s: Skill = c[0]
		var score := 0
		for p in pre:
			if s.fits(p, self):
				score += AiTuning.current().prefer_weight
		if score == 0 and s not in home:
			continue
		var fresh := own_rank(s) == 0
		if (mode == &"exploratory" and fresh) or (mode == &"training" and not fresh) \
				or (mode == &"remedial" and _make_up(s).any(func(b: StringName): return b in thin)):
			score += AiTuning.current().spec_weight
		out.append([s, c[1], score])
	return out


# Where s counts in its make-up: the postures it serves (POSTURES), or passive.
func _make_up(s: Skill) -> Array[StringName]:
	var out: Array[StringName] = []
	if s.passive:
		out.append(&"passive")
	for p in POSTURES:
		if s.serves(p, self):
			out.append(p)
	return out


# The parts of its make-up its own skills hold fewest ranks in (postures and passive): what a remedial spec fills.
func _thinnest() -> Array[StringName]:
	var n := {&"offensive": 0, &"supportive": 0, &"defensive": 0, &"passive": 0}
	for x in _own():
		for b in _make_up(x.skill):
			n[b] += x.rank
	var low: int = n.values().min()
	var out: Array[StringName] = []
	for b in n:
		if n[b] == low:
			out.append(b)
	return out


# Undoes its newest purchase (purchases), as a level curse takes them back (unranked()) but for good: a raise takes its
# rank (and points) off, an unlock forgets the skill; the points come back. The points, 0 if it has made none.
func unspend() -> int:
	if purchases.is_empty():
		return 0
	var p: Array = purchases.pop_back()
	var s: Skill = p[0]
	var cost: int = p[1]
	skill_points += cost
	for x in _own():
		if x.skill != s:
			continue
		if x.rank <= 1 and x in learned:
			learned.erase(x)
			waived.erase(s)
			leaned.erase(s)
		else:
			var low := _lowered(s, x.rank, points_in(s), cost)
			x.rank = low[0]
			x.points = low[1]
		break
	sync_bar()
	_arrange()
	refit()
	return cost


# [rank, points] of a skill at rank and points once a purchase of cost is taken back (unspend(), to_dict()).
func _lowered(s: Skill, rank: int, points: int, cost: int) -> Array:
	var pts := maxi(points - cost, 0)
	var curved := affinity(s) != 0 and s.rank_cost == 0
	return [maxi(Unit.rank_for(pts, 0, s.max_rank), 1) if curved else maxi(rank - 1, 1), pts]


# The points auto_spec() spent for it while out of the player's hands (auto_spent), given back as the player has it
# again (Battle: its side's turn, the battle's end). Returns the points.
func refund_auto() -> int:
	var n := 0
	while auto_spent > 0:
		auto_spent -= 1
		n += unspend()
	return n


# Free choices it has yet to make (TreeChoice.free: a Monster's Path): picks owed, for the skills badge.
func free_due() -> int:
	var n := 0
	for c in role.choices if role else []:
		if c and c.free:
			n += maxi(pick_cap(c) - picks(c).size(), 0)
	return n


# A Monster-class unit (Roles/monster.tres) of a path - its Path choice's tree by name, "Sirens" -
# at a level, with skill points for the levels past the first, its path pre-selected (its traits come
# free as it's readied). Not in the tree yet; null for no such path. Thesis of Theseus's hook: level =
# the skill's rank.
static func monster(f: Faction, path: String, at := 1, nick := "") -> Unit:
	var r: Role = load(MONSTER)
	for c in r.choices:
		if c and c.free:
			for t in c.tabs:
				if t and t.name.to_lower() == path.to_lower():
					var u := Battle.from_role(f, r, nick if nick else r.name)
					u.level = clampi(at, 1, MAX_LEVEL)
					u.skill_points = u.level - 1
					u.path_auto = true
					u.picked.append(c.key(t))
					for k in r.outfit():  # in its class's kit (gambeson, dagger)
						u.set(k, r.outfit()[k])
					return u
	return null


# The Monster's paths (its free Path choice's trees: Starmen, Sirens, Skeletons), each with the skills a unit of
# it holds: the trees' opening skills, its traits (Floaty, Alluring, Undead). {name: Array[Skill]}, in order.
static func monster_paths() -> Dictionary:
	var out := {}
	var r: Role = load(MONSTER)
	for c in r.choices:
		if c and c.free:
			for t in c.tabs:
				if t:
					out[t.name] = openers(t)
	return out


# Spends a skill point on one of options(), learning it at rank I: onto the hotbar's first free slot
# that fits it, if it goes there; slots it grants join the bar. False if it can't. `given` is options() already worked out, if it is.
func unlock(s: Skill, given := {}) -> bool:
	if skill_points <= 0 or not (given if not given.is_empty() else options()).values().any(func(list: Array): return s in list):
		return false
	var gtier := tier(s)
	var via: Skill = _general_need(s, gtier)[1] if general_skills().has(s) and (not role or role.tier(s) < 0) else null
	if via:
		waived[s] = via
	_bare = true
	var needed := missing(s) != ""  # with nothing lent, still short of a prerequisite: a lent skill is what let it through
	_bare = false
	if needed:
		leaned.append(s)
	var x := Slot.new()
	x.skill = s
	learned.append(x)
	skill_points -= 1
	purchases.append([s, 1])
	sync_bar()  # onto the bar where it goes (auto_equip)
	_arrange()
	refit()  # a passive may change what's derived (Hardy)
	return true


# Skill points to raise s from its rank r to r + 1: 1 + r^2 (II costs 2, III 5, IV 10). Unlocking
# (r = 0) is the same rule: 1. A skill with its own rank_cost charges that for II, times its
# rank_growth each rank after (Clever Disguise: 4, 8, 16).
func raise_cost(s: Skill) -> int:
	var r := own_rank(s)
	if s.rank_cost > 0 and r > 0:
		return roundi(s.rank_cost * pow(s.rank_growth, r - 1))
	var a := affinity(s) if r > 0 else 0
	if a != 0:  # the points to its next rank on its Affinity's curve
		return Unit.worth(r + 1, a) - points_in(s)
	return 1 + r * r


# Whether s can go up a rank at all: it has it, and it's below the skill's cap.
func can_raise(s: Skill) -> bool:
	var r := own_rank(s)
	return r > 0 and not s.stub and (s.max_rank == 0 or r < s.max_rank)


# Spends raise_cost() to take s up a rank. False (nothing spent) if it can't, or lacks the points.
func raise(s: Skill) -> bool:
	if not can_raise(s) or skill_points < raise_cost(s):
		return false
	var cost := raise_cost(s)
	var into := points_in(s) + cost
	var curved := affinity(s) != 0 and s.rank_cost == 0
	purchases.append([s, cost])
	skill_points -= cost
	for x in _own():
		if x.skill == s:
			x.points = into
			x.rank = maxi(Unit.rank_for(into, 0, s.max_rank), 1) if curved else x.rank + 1  # its even-curve rank, for when the Affinity's gone
	_arrange()  # a slot-granting skill may grant more per rank
	refit()  # and a passive more of what's derived (Hardy)
	return true


# Sets the hotbar up as the unit is: one left empty (as scenes leave it) is filled - pillar skills in the
# last sure slots, then actives and toggles from the left, then always-on passives from the right, as
# far as its slots go (actives first: NPCs and monsters carry extra_slots for the rest). Not a setting:
# a unit comes ready, auto-equip or not.
func _fill_bar() -> void:
	begin_read()  # its effects and lends() found once for the fill, not per slot asked (w17); a bar change drops them (_held_fx(): _filling)
	_filling = true
	_fill()
	_filling = false
	end_read()


var _filling := false  # in _fill_bar()'s read stretch, which changes its bar: what the stretch holds goes with the bar it was found for


func _fill() -> void:
	var fresh := hotbar.is_empty()
	hotbar.resize(bar_size())
	altered()
	if slots.any(func(x: Slot): return x.skill.passive and x.on and slot_cost(x.skill) > 0):
		sync_bar()  # a unit with a passive on fills in auto-equip order first (w17: the order the w14 read side effect gave)
	_keys = _slot_keys()
	for x in slots:
		if slot_cost(x.skill) > 0:  # one that takes no slot is new when it does (a free lend now worn as its own: _sync_granted())
			_seen[x.skill] = true
	_seen_sig = _skill_sig()
	if not fresh:
		return
	var pinned := slot_count() - 1
	for x in slots:
		if x.skill.pillar() and slot_cost(x.skill) > 0 and pinned >= 0:  # pillar skills take the last sure slots
			hotbar[pinned] = x.skill
			altered()
			pinned -= 1
	for pass_ in 2:  # the slots its passives grant join as they go on
		for x in slots.filter(func(y: Slot): return not y.skill.pillar() and (not y.skill.passive or y.skill.toggle) and slot_cost(y.skill) > 0):
			if x.skill not in hotbar and link(x.skill) != &"optional":
				var i := free_slot(x.skill)
				if i >= 0:
					hotbar[i] = x.skill
					altered()
		for x in slots.filter(func(y: Slot): return not y.skill.pillar() and y.skill.passive and not y.skill.toggle and slot_cost(y.skill) > 0):
			if x.skill not in hotbar:
				var i := _auto_slot(x.skill)
				if i >= 0:
					hotbar[i] = x.skill
					altered()
					_arrange()
	for x in slots:  # a unit setting up elects to slot what its items lend optional if it has room left (one with a full bar doesn't)
		if link(x.skill) == &"optional" and x.skill not in hotbar:
			var i := free_slot(x.skill)
			if i >= 0:
				hotbar[i] = x.skill
				altered()
				_arrange()


# Re-sorts the hotbar after its slots change (a level, a slot-granting skill equipped or not): each skill
# keeps a slot of the kind it was in - sure slots in order, a granted one by its type and the skill (or
# items) granting it, and the clover slot's skill in the clover slot, or in a sure one when the clover
# slot turns plain. A skill left with no slot comes off the bar - a granting skill's slots go with it,
# skills and all, and so on till nothing more drops. Slots that appear auto-fill (auto_equip).
func _arrange() -> void:
	_bonus = [0, {}]  # ranks or items may have changed what bonus_slots() reads
	if hotbar.is_empty():
		return  # not set up yet: _fill_bar()
	var grew := false
	for guard in 8:
		var now := _slot_keys()
		if now == _keys and hotbar.size() == now.size():
			break
		grew = grew or now.size() > _keys.size()
		var queues := {}
		var spread := hotbar.duplicate()  # a skill taking several slots goes through the sort as that many copies, side by side
		for i in covered():
			spread[i] = hotbar[covered()[i]]
		for i in hotbar.size():
			queues.get_or_add(_key_name(_keys[i] if i < _keys.size() else &""), []).append(spread[i])
		var sure: Array = queues.get_or_add("", [])
		var more: int = now.count(&"") - sure.size() - (queues.get("clover", []).size() if &"clover" not in now else 0)
		if more > 0:  # new sure slots go in above the passives and pillars at the bottom, which stay there
			var at := sure.size()
			while at > 0 and (sure[at - 1] == null or (sure[at - 1].passive and not sure[at - 1].toggle) or sure[at - 1].pillar()):
				at -= 1
			for n in more:
				sure.insert(at, null)
		var out: Array[Skill] = []
		for k in now:
			var from: Array = queues.get(_key_name(k), [])
			if from.is_empty() and k is StringName and k == &"" and &"clover" not in now:
				from = queues.get("clover", [])
			out.append(from.pop_front() if not from.is_empty() else null)
		hotbar = _gather(out, now)
		altered()
		_keys = now
	if grew and auto_equip:
		auto_fill()
		_arrange()


# `out`, the hotbar as _arrange() sorted it with each skill that takes several slots in as many copies: those back to its
# first slot with nothing after it - or off the bar, any copy of it missing or parted from the rest by another kind of slot.
func _gather(out: Array[Skill], keys: Array) -> Array[Skill]:
	var i := 0
	while i < out.size():
		var s := out[i]
		if not s:
			i += 1
			continue
		var n := 1
		while i + n < out.size() and out[i + n] == s and _key_name(keys[i + n]) == _key_name(keys[i]):
			n += 1
		var c := s.slots_taken()
		for j in range(i + 1, i + n):
			out[j] = null
		if n != c:
			out[i] = null  # a copy of it was cut off: it has no room
		i += n
	return out


static func _key_name(k: Variant) -> String:
	if k is StringName:
		return String(k)
	return "%s@%s" % [k[0], k[1].get_instance_id() if k[1] is Object else k[1]]


# Passives (on) that stop working on ground with these tags (Oceanic on water).
func paused_on(ground_tags: Array[StringName]) -> Array[Skill]:
	var out: Array[Skill] = []
	for s in passives:
		if s.effects.any(func(e: Effect): return e.unless_on.any(func(t): return t in ground_tags)):
			out.append(s)
	return out


# Base value (core stats only) plus every effect on that stat whose tags match the query;
# "mul" effects then multiply the total (Stoneskin halves dexterity). As `viewer` sees it: timed
# effects it saw through (Hide, against an investigator who passed) don't count.
func stat(s: StringName, tags: Array[StringName] = [], viewer: Unit = null, of: Skill = null, base := 0.0) -> float:
	if s == &"unease":
		return unease  # Anxiety's number as a stat: an effect scales by it (per_stat = unease: Torment)
	var t: Array[StringName] = []
	var expanded := false  # the query's tags, expanded when the first effect that asks for tags turns up
	var sum: float = base  # what the stat stands at before its effects, where the asker works it out (defense(): its armor's)
	if s == &"size" and race:
		sum = race.size
	elif s in CORE:
		sum = get(s)
	if reading == 0 and not lends(s):
		return maxf(sum, Bio.granted(bio, s)) if bio and s in Bio.GRANT_STATS else sum  # nothing it carries touches s (lends(): cheaper than gathering every effect to find none)
	var factor := 1.0
	for pair in _stat_fx(s, viewer) if reading > 0 else _effects(viewer):
		var e: Effect = pair[0]
		if e.stat != s:
			continue
		if not e.tags.is_empty():
			if not expanded:
				t = Tags.expand(tags)
				expanded = true
			if not e.tags.any(func(x): return x in t):
				continue
		if not e.skills.is_empty() and of not in e.skills:
			continue
		if e.armored and not armored():
			continue
		if e.above_hp > 0 and hp <= e.above_hp * max_hp:
			continue
		if pair[1] < e.min_rank or (e.rested and rested_turns <= 0) or (e.first_use and (uses_turn > 0 or (of != null and of.passive))) or e.unless_on.any(func(x): return x in ground):
			continue
		if not e.only_on.is_empty() and not e.only_on.any(func(x): return x in ground):
			continue
		var amount: float = e.amount * (floori(stat(e.per_stat) / e.per) if e.per_stat else 1) * (pair[1] if e.per_rank else 1) * pair[2]
		if e.per_mod:
			amount *= mod(e.per_mod)
		if e.op == "mul":
			factor *= amount
		elif e.op == "scale":
			factor *= 1.0 + amount
		elif e.op == "divide":
			factor /= maxf(1.0 + amount, 0.01)
		else:
			sum += amount
	return maxf(sum * factor, Bio.granted(bio, s)) if bio and s in Bio.GRANT_STATS else sum * factor  # a temper's grant (Bio.GRANTS) is the least, never added


# The first tree it has picked of its class's choice named so (Prowess, School), or null.
func taken(choice: String) -> SkillTab:
	for c in role.choices if role else []:
		if c.name == choice:
			var mine := picks(c)
			return mine[0] if not mine.is_empty() else null
	return null


# Whether a tab of its class suits its god: no god slot holds it (TreeChoice.kinds), or its god offers
# it (God.pool: a Paladin's Prowess).
func suits(t: SkillTab) -> bool:
	var cs := role.choices_of(t) if role else ([] as Array[TreeChoice])
	if not cs.any(func(c: TreeChoice): return c.slot()) or cs.any(func(c: TreeChoice): return not c.slot()):
		return true
	var g := God.of(deity())
	return g != null and g.has(t)


# Its class's tabs (Role.trees()), less the trees of its choices it hasn't picked.
func class_trees() -> Array[SkillTab]:
	var out: Array[SkillTab] = []
	if not role:
		return out
	for t in role.trees():
		if not t.kind or open_tab(t):
			out.append(t)
	return out


# The god it prays to: its own, else the one its devotion names (a Cleric's tab), else its class's.
func deity() -> StringName:
	if god:
		return god
	var kept: Variant = held(&"deity")  # a planning stretch asks it for every skill and target it weighs (Battle.hit_tags()): found once
	if kept != null:
		return kept
	var out: StringName = &""
	for d in devotions():
		if d.god:
			out = d.god
			break
	if out == &"" and role and role.god:
		out = role.god
	if out == &"" and bio and not bio.favours.is_empty():
		out = bio.favours[0]
	hold(&"deity", out)
	return out


# Stacks of suspicion it has of t, a unit or a tile (Battle.suspect()).
func suspects(t: Variant) -> int:
	return suspicion.get(t, 0)


# How far what it shows is from the truth: what insightful units read of it (Perception.insight()),
# and a penalty to its own deceiving checks - a less believable lie. Each thing its persona puts
# forward at its rank costs by how far it is from what the unit is (Perception.lie(): nothing if
# true, half if near, 1 if the table can't say, 1.5 if far - a wolf in sheep's clothing): each vibe
# word (I); its stance (1) and a level it claims (II: within 1 of its own near, 4+ off far); each
# identity tag and the name it goes by (III: the worse of its two words). Plus 1 each for fronting
# its stats (Embellish, Brood) and extra_dissonance; the sum rounded up.
func dissonance() -> int:
	var p := roundi(stat(&"persona"))
	var n := float(int(stat(&"embellish") > 0) + int(stat(&"brood") > 0))
	var truths := true_words()
	if p >= 1:
		for w in shows_vibe:
			n += Perception.lie(w, truths)
	if p >= 2:
		n += float(stance in Battle.stances(p) and stance != "")
		if shows_level > 0:
			var off := absi(shows_level - level)
			n += Perception.LIE_TRUE if off == 0 else (Perception.LIE_NEAR if off <= 1 else (Perception.LIE_FAR if off >= 4 else Perception.LIE_DEFAULT))
	if p >= 3:
		for t in shows_tags:
			n += Perception.lie(t, truths)
		if alias != "":
			n += Array(alias.split(" ", false)).map(func(w: String): return Perception.lie(w, truths)).max()
	return extra_dissonance + ceili(n)


# What it truly is, as words a persona's claims are measured against (Perception.lie()), lowercase:
# its vibe, its bio's adjectives, what it looks like (Perception.kind_noun()), its tags and race,
# and its aura (ominous below 0, benevolent above).
func true_words() -> PackedStringArray:
	var out := PackedStringArray()
	for w in vibe.split(",", false):
		out.append(w.strip_edges().to_lower())
	if bio:
		for w in bio.adjectives:
			out.append(w.to_lower())
	out.append(Perception.kind_noun(self).to_lower())
	for t in tags:
		out.append(String(t).to_lower())
	if race:
		out.append(race.name.to_lower())
	if aura != 0:
		out.append(Perception.OMINOUS_WORD if aura < 0 else Perception.BENEVOLENT_WORD)
	return out


# Dissonance as it counts against its own rolls: cut by the rank of a skill carrying the look it puts
# forward (Alluring: a practised lie), but no lower than 0.
func dissonance_penalty() -> int:
	var practised := 0
	for x in slots:
		if x.skill.has_look() and equipped(x.skill):
			practised = maxi(practised, mods(x.skill).irank(x.rank, &"rank_impact"))
	return maxi(dissonance() - practised, 0)


# Conspire's rank while it's switched on, else 0: allies near it let its persona fool them.
func conspiring() -> int:
	return roundi(stat(&"conspire"))


# How its AI behaves (Bio.BEHAVIOURS): its bio's behaviour (a flippant one hurt enough this fight: aggressive); a craven unit's timid.
# A pet near a keeper trained to work with it (partner(): Field Training) coordinates, whatever its own.
func temper() -> StringName:
	if keeper and partner():
		return &"coordinated"
	if bio and bio.behaviour == &"flippant" and harmed >= Bio.param(bio, &"flippant", &"harm", Bio.tuning().flippant) * max_hp:
		return &"aggressive"  # punished for it: it presses now, for the rest of the fight
	if bio and bio.behaviour:
		return bio.behaviour
	if not directive.is_empty() and directive.lead != &"":
		return directive.lead  # a strategy lends the nature a unit has none of (Strategy.lead)
	return &"timid" if behaviour == &"craven" else &""


# Takes a book's tweak t ({kind, word}: Item.tweaks()) into its bio, as a copy of its own (Bio.tweaked(): a scene's bio is shared).
func tweak(t: Dictionary) -> void:
	bio = Bio.tweaked(bio, t)


# The tweak of those a book offers (Item.tweaks()) that it takes on its own, an AI's reading: the first its bio doesn't hold yet,
# a god it already serves excepted (no change). Empty: nothing it lacks.
func fancy(offered: Array[Dictionary]) -> Dictionary:
	for t: Dictionary in offered:
		if not Bio.holds(bio, t) and not (t.kind == &"favours" and deity() == t.word):
			return t
	return {}


# Whether it has temper t: its lead one (temper()) or one its bio adds (Bio.also: a Starman's vindictive, power hungry).
func tempered(t: StringName) -> bool:
	var m := temper()
	if t == &"loyal" and keeper != null and not devoted:
		return false  # a kept unit's loyalty is earned, not given (F187: Partners._devote())
	return m == t or (m != &"coordinated" and ((bio != null and t in bio.also) or (t == &"loyal" and devoted) or (not directive.is_empty() and t in directive.lent)))  # coordinating sets them all aside (a strategy adds tempers: Strategy.tempers)


# Its keeper while it coordinates with it: alive, on the map and within the keeper's coordinates tiles (Field Training's rank:
# Bio coordinated, AI._coordinate()). null: none, or stranded beyond them - on its own (its temper, or orders).
func partner() -> Unit:
	if keeper == null or not is_instance_valid(keeper) or not keeper.is_alive() or not keeper.is_inside_tree() or not is_inside_tree():
		return null
	var r := keeper.stat(&"coordinates")
	return keeper if r >= 1.0 and Command.tiles(cell, keeper.cell) <= r else null


static var FOLLOWING: Effect:
	get: return load("res://Effects/following_closely.tres")
var _heel_ap: AP  # the move AP Following Closely gave it this turn (heel()), what's left of it lost with it (unheel())


# Following its partner closely (AI._coordinate()): Following Closely for the turn, its coordinates (rank) more movement,
# and that much more dex (move) AP to walk it. Again the same turn: nothing more.
func heel() -> void:
	var p := partner()
	if p == null or FOLLOWING in timed:
		return
	var r := roundi(p.stat(&"coordinates"))
	afflict(FOLLOWING, 1, r)
	_heel_ap = AP.new(float(r), &"move")
	ap.append(_heel_ap)
	altered()


# After a walk (Battle.travel()): it, or the pet it keeps, apart from its partner now - Following Closely ends (unheel()).
func strays() -> void:
	for x: Unit in [self, pet if is_instance_valid(pet) else null]:
		if x and FOLLOWING in x.timed and x.partner() == null:
			x.unheel()


# Ordered (Command.order()) or separated from its partner: Following Closely ends, and the move AP it gave goes unspent.
func unheel() -> void:
	if FOLLOWING not in timed:
		return
	timed.erase(FOLLOWING)
	altered()
	if _heel_ap:
		_heel_ap.amount = 0.0
		_heel_ap = null
	altered()


# Its standing with side f (Bio.clout): to f's units its persona goes this much further, or its
# trickery, and doubting it is this much harder (Battle.doubt()).
func clout(f: Faction) -> int:
	return bio.clout.get(f, 0) if bio and f else 0


# Has Conspire, switched off: its allies see straight through its persona.
func candid() -> bool:
	return slots.any(func(x: Slot): return x.skill.passive and not x.on and equipped(x.skill) and x.skill.effects.any(func(e: Effect): return e.stat == "conspire"))


# Reads others well enough that only trickery fools it: a positive recon rank (wis mod + recon + insight).
func insightful() -> bool:
	return Perception.recon_rank(self) > 0


# d20-style modifier: 10-11 -> 0, 12-13 -> +1, 8-9 -> -1. With a skill's tags, stand-in
# passives may swap the stat (see scaling()).
func mod(s: StringName, tags: Array[StringName] = []) -> int:
	var m := floori((scaling(s, tags) - 10) / 2.0)
	if s == &"intelligence" and unease > 0.0:
		m -= Anxiety.dulled(self)  # anxious: it thinks less clearly
	if s in MENTAL and reduced():
		if helpless():
			return FURY_MOD  # Mindless Fury: its mental stats count as 1
		return mini(m, roundi(stat(&"drone")))  # Drone: capped at + its rank
	return m


# The stat value a skill with these tags scales on, after stand-in passives (Arcanist
# Perspective: int for wis/cha on magical skills). Below rank 5 the replaced stat must be at least
# (100% - 20% x rank) of the stand-in used, so the stand-in caps at replaced / (1 - 0.2 x rank).
# From rank 5 there's no cap, and each rank past 5 adds 20% of the replaced stat.
func scaling(s: StringName, tags: Array[StringName]) -> float:
	if role and s in role.swaps and &"magical" in tags:
		s = role.swaps[s]  # a Warlock's Hex: charisma for wisdom
	var base := stat(s)
	var best := base
	if tags.is_empty():
		return best  # (a stand-in answers only to the tags it names: none asked, none stands in)
	for x in on_passives:
		var p := x.skill
		if not (p.stand_in and s in p.replaces and p.tags.any(func(t): return t in tags)):
			continue
		var other := stat(p.stand_in)
		if x.rank < 5:
			best = maxf(best, minf(other, base / (1.0 - 0.2 * x.rank)))
		else:
			best = maxf(best, other + 0.2 * (x.rank - 5) * base)
	return best


func damage(d: int) -> void:
	if d > 0:
		_log_harm({hp = d})
		harmed += d
	hp -= maxi(d, 0)


# n of the HP just lost is Illusion Damage, for `rounds` (the longest of what it holds), from `by`'s blow. It never holds more than it is
# missing: a unit healed meanwhile has less of it.
func hold_illusory(n: int, rounds: int, by: Unit = null) -> void:
	n = mini(n, max_hp - maxi(hp, 0) - illusory)
	if n <= 0:
		return
	illusory += n
	illusory_turns = maxi(illusory_turns, rounds)
	if by != null and by != self:
		illusory_by = by


# Gets back up to n of its Illusion Damage as HP (resting aware of it, or it fading): returns how much.
func mend_illusory(n: int) -> int:
	n = mini(n, illusory)
	if n <= 0:
		return 0
	illusory -= n
	if illusory <= 0:
		illusory_turns = 0
		illusory_by = null
		illusory_aware = false
	heal(n, false)
	return n


# A tagged attack. Mitigation applies, then net luck (mine minus the attacker's) rounds what's
# left: up (against me) unless I'm luckier. Returns the damage taken.
func hit(raw: float, tags: Array[StringName], by: Unit = null, rounds := 0) -> int:
	var mine := tags + ([&"ally"] as Array[StringName]) if by and by.faction == faction else tags  # friendly fire is tagged ally: mitigate [ally] (Conspire)
	if by and by != self and guarding(by.cell):
		mine = mine + ([&"guard"] as Array[StringName])  # into its raised shield: mitigate [guard] (Shields Up!)
	if by and by != self and Faction.friends(by.faction, faction) and stat(&"heal_from", tags) > 0.0:
		var over := stat(&"mitigate", mine) - 1.0  # heal_from: a friend's blow it resists past 100% feeds it (Flamecharmed: fire)
		if over > 0.0:
			heal(roundi(raw * over))
	var net := luck - (by.luck if by else 0)
	var cut := mitigation(mine)
	var taken := Luck.settle(raw * (1.0 - cut), net, false)
	if by and by != self:
		last_hit_by = by
	var blow := {damage = taken, raw = raw, by = by, tags = tags, rounded = Luck.rounded(raw * (1.0 - cut), taken), illusory = 1.0 if &"illusory" in tags else 0.0, rounds = rounds if rounds > 0 else IllusionTuning.current().damage_rounds}  # rounded: how luck rounded it (its floater's face); illusory: the share that is Illusion Damage, rounds: how long
	taking_hit.emit(self, blow)  # its battle lets its passives have their say (Molothrus passes some on)
	taken = blow.damage
	took_hit.emit(self, blow)  # what lands, for whatever reacts to it (a blow cut to 0 shows nothing)
	damage(taken)
	if taken > 0 and blow.illusory > 0.0:
		hold_illusory(roundi(taken * clampf(blow.illusory, 0.0, 1.0)), blow.rounds, by)
		if blow.get("aware", false) and illusory > 0:
			illusory_aware = true
	var guarded := &"guard" in mine and folk_tree != null  # into its raised guard: the guard impact, tuned by how hard it lands (guard_hit)
	if taken > 0 or guarded:
		var show := func() -> void:
			if is_instance_valid(self) and is_alive():
				if not (guarded and guard_hit(raw, taken, by)):
					animate(&"hit")
		if by and by != self and is_instance_valid(by) and by.strikes_live():  # shown on the attacker's strike drawing
			by.on_strike(show)
		else:
			show.call()
	if by and by != self and taken > 0:
		by.wrongs[faction] = by.wrongs.get(faction, 0) + 1
		altered()
	return taken


# Its switched-on passives' behaviours, each with the passive's rank: [Behaviour, rank] (Behaviour's hooks).
func hooks() -> Array:
	var out := []
	for x in on_passives:
		for h in x.skill.behaviours:
			out.append([h, x.rank])
	return out


# The one place facing is recorded (docs/plans/w2-facing.md): it faces along v, the vector of its last move
# (start to finish, forced ones too) or of its last aim (from its tile to the target's), whichever came
# latest. A zero vector changes nothing.
func turn(v: Vector2i) -> void:
	if v != Vector2i.ZERO:
		facing = Vector2(v).normalized()


# Turns to face tile c (its own changes nothing).
func face(c: Vector2i) -> void:
	turn(c - cell)


# Which side of it tile c is on, by the cone test: &"front" (within 45 degrees of the way it faces),
# &"rear" (within 45 of the opposite) or &"flank" (the 90 degrees to either side). Front when it faces
# no way yet, or c is its own tile. Battle.hit_tags() tags an attack from the rear or flank with it.
func side_of(c: Vector2i) -> StringName:
	if facing == Vector2.ZERO or c == cell:
		return &"front"
	var a := absf(angle_difference(facing.angle(), Vector2(c - cell).angle()))
	if a <= PI / 4.0 + 0.0001:
		return &"front"
	return &"rear" if a >= 3.0 * PI / 4.0 - 0.0001 else &"flank"


# Shields Up! is on it (its shield up, and a timed mitigate [guard] still on it) and c's centre lies in its front cone - not while
# Jammed. A blow from there is tagged guard for its mitigation (hit()).
func guarding(c: Vector2i) -> bool:
	return guard and reacts() and c != cell and side_of(c) == &"front" and timed.keys().any(func(e: Effect): return e.stat == "mitigate" and &"guard" in e.tags)


# Fraction of a hit with these tags that's blocked (additive, capped at 100%).
func mitigation(tags: Array[StringName]) -> float:
	return minf(stat(&"mitigate", tags), 1.0)


# What an attack with these tags must roll to hit it: what its armor sets, plus defense effects -
# untagged ones always, tagged ones against attacks carrying that tag or a child of it (physical
# Defense counts against a pierce).
func defense(tags: Array[StringName] = []) -> int:
	if tags.is_empty() and reading > 0:  # what every read of it shows: once a stretch
		var kept: Variant = held(&"defense")
		if kept == null:
			kept = _defense(tags)
			hold(&"defense", kept)
		return kept
	return _defense(tags)


func _defense(tags: Array[StringName]) -> int:
	var base := armor_defense() + armor_mind(tags) + (hearts_used if trinket and trinket.spent_defense else 0)
	return roundi(stat(&"defense", tags, null, null, base)) - (REAR_EDGE if &"rear" in tags else 0)  # a mul defense effect scales the whole of it (Hollow Bones: half)


# Defence its armor's mind_stat adds against magical attacks alone (Robe: wis mod). Untagged queries
# (Defense shown at rest) count it too, so the sheet reflects it; a physical blow doesn't.
func armor_mind(tags: Array[StringName] = []) -> int:
	if not armor or not armor.mind_stat or armor_skills().is_empty():
		return 0
	return mod(armor.mind_stat) if tags.is_empty() or &"magical" in Tags.expand(tags) else 0


# The Defense it has on top against attacks carrying a particular tag: tag -> how much more (Hydera:
# magical +1). Tags it has none extra for are left out.
func tagged_defense() -> Dictionary:
	var out := {}
	if armor and armor.mind_stat and mod(armor.mind_stat) != 0 and not armor_skills().is_empty():
		out[&"magical"] = mod(armor.mind_stat)
	for pair in _effects():
		var e: Effect = pair[0]
		if e.stat == "defense":
			for t in e.tags:
				var extra := defense([t]) - defense()
				if extra:
					out[t] = extra
	return out


# Defense from armor alone: what the equipment skills its armor lends set (armor_skills(): Armor, by the armor's own
# fields - Behaviours/armor.gd), added up; with none working (no armor, or its skills suppressed) it is unarmored: dex mod + con mod.
func armor_defense() -> int:
	var sum := _set_by(armor)
	var set := sum != Behaviour.NO_ARMOR
	if not set:
		sum = 0
	for pair in plated_defense():  # the armor in its other slots adds its own, by each slot's rules
		sum += pair[1]
		set = true
	return (sum if set else mod(&"dexterity") + mod(&"constitution")) - dex_lost_by()


# The dex part of its armor it can't use: the dex_lost share (Lurch) of armor_dex() as it would stand, rounded down.
func dex_lost_by() -> int:
	if not lends(&"dex_lost"):
		return 0
	return floori(_armor_dex_whole() * clampf(stat(&"dex_lost"), 0.0, 1.0) + 0.0001)


# The part of its armor_defense() that is its dexterity: what armor_dex() of each equipment skill its worn armor lends adds
# (unarmored: its dex mod). Only a bonus counts (a penalty always bites). An attack that falls short by no more than this only
# missed by being nimble: Battle.dex_dodge() makes it move to earn that.
func armor_dex() -> int:
	return _armor_dex_whole() - dex_lost_by()


func _armor_dex_whole() -> int:
	var sum := 0
	var set := false
	var worn: Array[Item] = [armor]
	for pair in plates():
		worn.append(pair[1])
	for it in worn:
		for s in armor_skills(it):
			for b in s.behaviours:
				if b and b.armor(self, it.skill_rank(s), it) != Behaviour.NO_ARMOR:
					sum += b.armor_dex(self, it.skill_rank(s), it)
					set = true
	return maxi(sum if set else mod(&"dexterity"), 0)


# What the equipment skills item lends set its wearer's Defense to, added up (NO_ARMOR: none do).
func _set_by(item: Item) -> int:
	var sum := 0
	var set := false
	for s in armor_skills(item):
		for b in s.behaviours:
			var n: int = b.armor(self, item.skill_rank(s), item) if b else Behaviour.NO_ARMOR
			if n != Behaviour.NO_ARMOR:
				sum += n
				set = true
	return sum if set else Behaviour.NO_ARMOR


# The equipment skills (Skill.is_equipment()) its worn armor (or `item`) lends that work now: equipped() says (traits suppressed:
# none).
func armor_skills(item: Item = armor) -> Array[Skill]:
	var out: Array[Skill] = []
	if item:
		for s in item.skills:
			if s and s.is_equipment() and (equipped(s) or (item.link(s) == &"free" and not traits_suppressed())):  # armor in another slot (Plating) isn't in items(): its own link says it is free
				out.append(s)
	return out


# Damage its weapon adds to attacks scaling on s: an enchanted weapon's +1 a rank, on strength attacks.
func weapon_bonus(s: StringName) -> int:
	return (weapon.enchant + weapon_rank()) if wielding() and s == &"strength" else 0


# Pray, to Urlo: enchants up to n of its unenchanted, unhoned items, weapon first, then armor, then trinket: what
# an item becomes enchanted (Item.enchanted_as), else a copy of its own at +1 (Defense, damage; a trinket's, and
# any item's skills, a rank). Items with nothing to scale (Item.scales(): Heart Up) are skipped, and cost none of
# n. How many it enchanted.
func enchant(n: int) -> int:
	var done := 0
	for slot in [&"weapon", &"armor", &"trinket"]:
		var item: Item = get(slot)
		if done < n and item and not item.enchanted() and not item.honed() and item.scales():  # honed: already as good as it gets
			if item.enchanted_as:
				set(slot, item.enchanted_as)
			else:
				item = item.duplicate()
				item.enchant = 1
				set(slot, item)
			done += 1
	if done > 0:
		refit()  # a trinket's rank, a skill's
	return done


# Haluca on it: it sees everyone's tags scrambled. The effect's Applied, or null.
func scrambled() -> Applied:
	for e in timed:
		if e.stat == "scrambled":
			return timed[e]
	return null


# Coordinate on it, linking it with others: the effect's Applied (by: whoever cast it), or null.
func linked() -> Applied:
	for e in timed:
		if e.stat == "coordinate":
			return timed[e]
	return null


# It sees t's tags scrambled: it's under Haluca and hasn't seen t straight since.
func scrambles(t: Unit) -> bool:
	var a := scrambled()
	return a != null and t != self and t not in a.through


# What it adds to s's attack roll: its mod in the skill's stat (Skill.stat()), or in a stat its
# weapon lets it use instead.
func attack_mod(s: Skill) -> int:
	return mod(attack_stat(s), skill_tags(s))


# The stat s's attack roll reads: its own, or a weapon's (wielded()), or the best of those and any an
# attack_stat effect offers (checks: the stats; skills / tags: which attacks; Striking Features: cha,
# Striking Intellect: int, on Strikes) - whichever mod is highest.
func attack_stat(s: Skill) -> StringName:
	var tags := skill_tags(s)
	var best := wielded(s.stat(), tags)
	var t: Array[StringName] = []
	for pair in _stat_fx(&"attack_stat", null) if reading > 0 else _effects(null):
		var e: Effect = pair[0]
		if e.stat != "attack_stat" or pair[2] <= 0.0 or pair[1] < e.min_rank or (not e.skills.is_empty() and s not in e.skills):
			continue
		if not e.tags.is_empty():
			if t.is_empty():
				t = Tags.expand(tags)
			if not e.tags.any(func(x): return x in t):
				continue
		for x in e.checks:
			if mod(x, tags) > mod(best, tags):
				best = x
	return best


# The stat it really uses where one is asked for: for strength, a weapon may allow others, and it
# uses the best (a rapier: dexterity).
func wielded(s: StringName, tags: Array[StringName] = []) -> StringName:
	if s != &"strength" or not wielding():
		return s
	var best := s
	for x in weapon.attack_stats:
		if mod(x, tags) > mod(best, tags):
			best = x
	return best


# Its lives beyond the one it has: its own hearts, and its items' (Heart Up; Heart Up-Link: con mod;
# a Red Spinel Ring's once a battle, spent last: ring_lives()).
func lives() -> int:
	var n := hearts + ring_lives()
	for it in items():
		n += it.hearts + (maxi(mod(it.hearts_mod), 0) if it.hearts_mod else 0)
	return n


# The life its trinket gives once a battle (a Red Spinel Ring): 1, or 0.
func ring_lives() -> int:
	return 1 if trinket and trinket.revives > 0.0 else 0


# The average of its six core stats, as a mod: what a general check of the whole unit rolls with (its
# last stand: Battle.last_stand(); Level Down).
func average_mod() -> int:
	var sum := 0.0
	for s in CORE:
		sum += stat(s)
	return floori((sum / CORE.size() - 10) / 2.0)


# Starkind: its max HP is its max Power, and it wastes away off the star lattice (Battle._starkind()).
func starkind() -> int:
	return roundi(stat(&"starkind"))


func lives_left() -> int:
	return maxi(lives() - hearts_used, 0)


# Its weapon, unless a disarm status has its weapon slot disabled (Snatch): then null, and nothing the weapon does
# (effects, lent skills, tags, damage tag, attack stats, weapon bonus, weight) reaches it - it stays equipped, ready to
# work again as the status ends. Pure: read from its timed statuses alone, as traits_suppressed() is.
func wielding() -> Item:
	return null if disarmed() else weapon


# Whether a disarm status (Effects/disarmed.tres) is on it now.
func disarmed() -> bool:
	for e in timed:
		if e.stat == "disarm":
			return true
	return false


# What its wielded weapon's rank is raised by: its weapon_rank statuses, x their ranks - each counting only while
# whoever it was taken from (Applied.by) is still disarmed by it, so the loot goes when the disarm does (Snatch's
# Plunder). Read from its timed statuses alone: the weapon's effects are gathered with it.
func weapon_rank() -> int:
	var n := 0
	for e in timed:
		if e.stat == "weapon_rank" and (timed[e].by == null or timed[e].by.disarmed_by(self)):
			n += roundi(e.amount * (timed[e].rank if e.per_rank else 1))
	return n if weapon and not disarmed() else 0


# Whether a disarm status on it was put there by u.
func disarmed_by(u: Unit) -> bool:
	for e in timed:
		if e.stat == "disarm" and timed[e].by == u:
			return true
	return false


# How it leaves the map: the first item it wears that has a death effect, else its own, else its type's default
# (DeathFxTuning), else null - the plain fade (Overlay.fade()).
func death_fx() -> SpriteFXEffect:
	for it in items():
		if it.death_effect:
			return it.death_effect
	if death_effect:
		return death_effect
	return DeathFxTuning.current().of(self)


# What it has equipped: weapon, armor, trinket.
func items() -> Array[Item]:
	var out: Array[Item] = []
	for it in [wielding(), armor, trinket]:
		if it:
			out.append(it)
	return out


# Whether it can wear it: the slot is one it equips, and it meets the item's requirement (Heart
# Up-Link: a positive con mod).
func can_wear(it: Item) -> bool:
	return it != null and it.slot in ["weapon", "armor", "trinket"] and (not it.requires or mod(it.requires) > 0)


# Puts it on in its slot - or in `to`, one of the armor slots its skills give (plate_slots()) - returning what was there
# (null if nothing, or if it can't wear it: then nothing changes). Its max HP follows (refit()).
func equip(it: Item, to := "") -> Item:
	if not can_wear(it) or (to and to != it.slot and not (it.slot == "armor" and to in plate_slots())):
		return null
	var old: Item = get(to if to else it.slot)
	set(to if to else it.slot, it)
	refit()
	return old


# Its trinket's banner: its trim on dark cloth (not its side's colours: a banner mustn't give away a
# disguise); nothing for an untrimmed one.
func _draw_banner() -> void:
	var c := trinket.trim() if trinket else Color(0, 0, 0, 0)
	if c.a > 0.0:
		Item.draw_banner(banner, Vector2.ZERO, c, Color("#1d1a12"))


# Takes off what's in a slot, returning it.
func unequip(slot: String) -> Item:
	var old: Item = get(slot)
	set(slot, null)
	refit()
	return old


# The armor slots its skills give beyond the first (Behaviour.armor_slot()): a slot for each such skill it has learned,
# whether it works now or not (the armor in it stays worn).
func plate_skills() -> Array[Skill]:
	var out: Array[Skill] = []
	for x in _own():
		if x.rank > 0 and x.skill.behaviours.any(func(b: Behaviour): return b and b.armor_slot()):
			out.append(x.skill)
	return out


# Their slot names, as u.get() and u.set() take them (plate_slot()).
func plate_slots() -> Array[StringName]:
	var out: Array[StringName] = []
	for s in plate_skills():
		out.append(plate_slot(s))
	return out


# The slot the skill gives: PLATE + its file's name.
static func plate_slot(s: Skill) -> StringName:
	return StringName(PLATE + s.resource_path.get_file().get_basename())


# What a slot is called: an item slot's name, or the skill giving it (its slot's: "Power Armor").
func slot_label(slot: String) -> String:
	for s in plate_skills():
		if plate_slot(s) == slot:
			return s.name
	return slot.capitalize()


func _get(property: StringName) -> Variant:
	return plating.get(property) if String(property).begins_with(PLATE) else null


func _set(property: StringName, value: Variant) -> bool:
	if not String(property).begins_with(PLATE):
		return false
	if value == null:
		plating.erase(property)
	else:
		plating[property] = value
	_dress()
	return true


# The armor it wears in the slots its skills give that work now (Behaviour.slot_works()), with the skill giving each:
# [skill, item] pairs, in the order it learned them. None while nothing is worn in one (the usual: it reads nothing). A skill
# that has lapsed (learned through a waiver or a lent skill that no longer holds, lapsed()) works no slot: `passives` leaves it out.
func plates() -> Array:
	var out := []
	if plating.is_empty():
		return out
	for s in plate_skills():
		var it: Item = plating.get(plate_slot(s))
		if it and can_wear(it) and plate_works(s):
			out.append([s, it])
	return out


# Whether the slot its skill s gives works now: the skill does (equipped, on, not disabled, not lapsed: `passives`) and its
# own rules say so (Behaviour.slot_works(), as if `spent` Power had gone from it: see AI._plated()).
func plate_works(s: Skill, spent := 0) -> bool:
	return s in passives and s.behaviours.all(func(b: Behaviour): return not b or b.slot_works(self, own_rank(s), spent))


# The Defense `it` would confer in the slot skill s gives, by that slot's rules (Behaviour.slot_defense() applied to what the
# equipment skills it lends set): NO_ARMOR where it sets none. Worn or not, working or not.
func plate_defense(s: Skill, it: Item) -> int:
	var d := _set_by(it)
	if d == Behaviour.NO_ARMOR:
		return d
	for b in s.behaviours:
		if b:
			d = b.slot_defense(self, own_rank(s), d)
	return d


# The Defense each worn armor in those slots confers: [skill, Defense] pairs, for the armor that sets any (the slot's
# own rules - Behaviour.slot_defense() - applied). What Battle asks of a missed attack: which of them blocked it.
func plated_defense() -> Array:
	var out := []
	for pair in plates():
		var d := plate_defense(pair[0], pair[1])
		if d != Behaviour.NO_ARMOR:
			out.append([pair[0], d])
	return out


# How much of its Power it has, 0 to 1: its Energy, or the reserve it runs on in place of it (runs_on()), as if `spent` more
# had gone (the AI's reckoning of blocks to come: nothing is taken).
func power_share(spent := 0) -> float:
	var on: Variant = runs_on()
	if on is Reserve:
		return float(store(on) - spent) / maxi(pools().get(on, 0), 1)
	return float(energy - spent) / maxi(max_energy, 1)


# Takes n off its Power (power_share()): what an attack Power Armor blocks does.
func sap_power(n: int) -> void:
	var on: Variant = runs_on()
	if on is Reserve:
		set_store(on, store(on) - n)
	else:
		energy -= n


# The derived-stat pipeline's last step (docs/plan-composability.md, seam 5). Its stats are its base
# (respec_by() shifts it) under whatever effects are on it; from those, max HP: its authored base +
# what its level brings (level_hp()) + what items, passives and curses add (max_hp effects: Burning Blade, Humble's cut),
# less what Asphyxia takes (a share of base and level HP a stack), at least 1.
# Starkind, its base is its max Power and levels add nothing. Run whenever any of those change.
func refit() -> void:
	var authored := max_energy if starkind() > 0 else max_hp - _hp_bonus
	var grown := authored + (0 if starkind() > 0 else level_hp())
	var bonus := roundi(stat(&"max_hp")) - roundi(stat(&"asphyxia") * grown) - roundi(stat(&"hp_cut") * grown) - int(burnt.get(&"hp", 0))  # hp_cut: a share off base and level HP (Overtime)
	max_hp = maxi(grown + bonus, 1)
	_hp_bonus = max_hp - authored
	altered()
	if hp > max_hp + over_max:
		hp = max_hp + over_max
	_arrange()  # items can grant slots (the Burning Bag)
	_sync_granted()  # and skills


# The name of the item lending it s - "" if it has none, or learned s at a rank the item doesn't beat.
func lent_by(s: Skill) -> String:
	for x in slots:
		if x.skill == s:
			return x.from.name if x.from else ""
	return ""


# Its hotbar follows what its items lend (refit(), on every equip, unequip and enchantment): a skill newly lent
# is new (sync_bar(): it auto-equips), one no longer lent comes off the bar and is announced (lost_skills: Battle
# ends a channel on it) - lent again later, it's new again. Only the hotbar of a unit in the tree: one still
# being set up fills itself (_fill_bar()).
func _sync_granted() -> void:
	var now: Array[Skill] = []
	now.assign(granted().map(func(x: Slot): return x.skill))
	var lost: Array[Skill] = []
	lost.assign(_held.filter(func(s: Skill): return s not in now and own_rank(s) == 0))  # one it learned as well isn't lost
	for s in lost:
		_seen.erase(s)
		var i := hotbar.find(s)
		if i >= 0:
			hotbar[i] = null
			altered()
	var free := now.filter(func(s: Skill): return slot_cost(s) == 0)
	var freed := false  # one on the bar that an item now lends free gives its slot up (it still works: not lost)
	for s in free:
		var i := hotbar.find(s)
		if i >= 0:
			hotbar[i] = null
			altered()
			_seen.erase(s)
			freed = true
	if freed or not lost.is_empty():
		_arrange()
	if now != _held or free != _freed:
		_seen_sig = -1  # what it lends, or what of it needs no slot, changed
	_held = now
	_freed = free
	sync_bar()
	if not lost.is_empty():
		lost_skills.emit(self, lost)


# Whether it carries tag t, from what it is (its tags), what it wears, what it knows (Wildfire's
# bane: earth; a passive only while equipped, and a toggle only while on: Hollow Bones' flight), or the beast it's shaped into (Battle.FORMS' traits: a pike is aquatic).
func has_tag(t: StringName) -> bool:
	if t in tags or (role and t in role.tags) or (faction and t in faction.tags):
		return true
	for it: Item in [wielding(), armor, trinket]:
		if it and t in it.tags:
			return true
	var modded := emblems() or (SkillTweak.seen and not tweaks().is_empty())  # (something that adds tags to its skills)
	for x: Slot in slots:
		if x.rank > 0 and (t in x.skill.tags or (modded and t in skill_tags(x.skill))) and (not x.skill.passive or (x.on and equipped(x.skill))):
			return true  # (the tag asked before the bar: equipped() costs more than most slots are worth)
	if t in Temperament.NAMES and Temperament.has(self, t):
		return true  # a computed temperament (Temperament): its scores make it, nothing sets it
	return form != &"" and t in Battle.FORMS[form][2]


# The statuses on it that bear `tag` (Effect.bears: cc for those that impair its ability to act). A rule, a skill
# or a piece of gear that deals with a kind of status asks here; the AI asks of what it has read of a unit (bearing()).
func afflicted(tag: StringName) -> Array[Effect]:
	return Unit.bearing(timed.keys(), tag)


# How much it has going on: the distinct conditions on it (Effect.conditions(): statuses by label, Haste's two effects one),
# good and bad alike. The one count of a unit's complexity, for any rule that rewards or punishes it (Intricacy ??: Luun's).
func complexity() -> int:
	return Unit.complexity_of(timed.keys())


# That count over a list the asker has (a Read's effects).
static func complexity_of(effects: Array) -> int:
	var typed: Array[Effect] = []
	typed.assign(effects)
	return Effect.conditions(typed).size()


# Of those statuses, the ones that bear `tag` (afflicted(), over a list the asker has - a Read's effects).
static func bearing(effects: Array, tag: StringName) -> Array[Effect]:
	var out: Array[Effect] = []
	for e: Effect in effects:
		if tag in e.bears:
			out.append(e)
	return out


# Its shackles (a binding trinket) are locked: a Shackled effect is on it.
func shackled() -> bool:
	return timed.keys().any(func(e: Effect): return e.stat == "shackled")


# How heavy it is to move: its size, rounded up, + what its equipped items weigh (Item.heft(): armor
# by class, weapons medium unless light or heavy, anything with a weight of its own - Shackles).
func weight() -> int:
	var w := ceili(stat(&"size"))
	for it in items():
		w += it.heft()
	for pair in plates():  # and the armor in its other slots
		w += pair[1].heft()
	return w


# How hard it is to stop: how far it's moved this turn + its weight. Worked out when asked - glass's
# check is against it (Battle._teeter()): the further and heavier it came, the worse it screwed up.
func inertia() -> int:
	return steps + weight()


# Max HP its level brings on top of its base: (con mod x (1 + Hardy) + its class's vigor) a level. A
# unit without a class (hand-authored: a golem, a villager) has its usual scaling in its base already;
# only Hardy's extra con scaling adds to it.
func level_hp() -> int:
	var con := mod(&"constitution")
	var per := con * roundi(stat(&"hardy")) + (con + role.vigor_per_level() if role else 0)
	return per * lv()


# Shifts its base stats (Meditate): `changes` stat -> amount, points moved out of some core stats and
# into others - the decreases pay for the increases exactly (the amounts sum to 0), at most `limit`
# points moved (a point a rank a use), and no stat below 1. All or nothing: false (and no change)
# otherwise. `respec` keeps the running shift from birth. Everything derived follows (refit()).
func respec_by(changes: Dictionary, limit: int) -> bool:
	var total := 0
	var moved := 0
	for s in changes:
		assert(s in CORE, "%s isn't a core stat" % s)
		total += changes[s]
		moved += maxi(changes[s], 0)
		if get(s) + changes[s] < 1:
			return false
	if total != 0 or moved > limit or moved == 0:
		return false
	for s in changes:
		respec[s] = respec.get(s, 0) + changes[s]
		set(s, get(s) + changes[s])
	refit()
	return true


# Its six core stats as they are, unchanged by effects, added up: Starblade's measure of a target.
func base_total() -> int:
	return strength + dexterity + constitution + intelligence + wisdom + charisma


# Its Energy is Power (Powerful): it never comes back on its own - only what gives it back does
# (Starblade).
func powered() -> bool:
	return stat(&"powered") > 0.0


const POWER := &"power"  # the tag a Power skill carries, and the one a reserve built for them lists in Reserve.only (Starpower)


# The pool its Power is: its Energy if it's powered (powered()), else a reserve that pays only power skills; null: it has none.
func power_pool() -> Variant:
	if powered():
		return &"energy"
	for r: Reserve in pools():
		if POWER in r.only:
			return r
	return null


# Whether s, used now, is paid in Power: it needs Power (Starbuilding) and funding() settles on that pool. A unit that can't
# afford it, or would pay in Mana or plain Energy, doesn't.
func pays_power(s: Skill) -> bool:
	var pool: Variant = power_pool()
	var fund: Variant = funding(s) if pool != null else null
	return fund != null and typeof(fund) == typeof(pool) and fund == pool


# Energy damage (Smite): what gets through mitigation (and luck, as hit()) drains its Energy first;
# once that's gone, `carry` of the rest goes on to HP. Returns the HP taken.
func drain(raw: float, tags: Array[StringName], by: Unit, carry: float) -> int:
	var net := luck - (by.luck if by else 0)
	var taken := Luck.settle(raw * (1.0 - mitigation(tags)), net, false)
	var off := mini(maxi(energy, 0), taken)
	energy -= off
	var over := Luck.settle((taken - off) * carry, net, false)
	damage(over)
	return over


# Siphon damage (Energy Transfer): what gets through mitigation (and luck, as drain()) comes off its
# resources and never its HP - its Overcharge first, then what it currently spends (siphon_order()),
# spilling from one to the next. A powered unit loses POWER_SIPHON times as much. Returns what it lost.
func siphon(raw: float, tags: Array[StringName], by: Unit) -> int:
	var net := luck - (by.luck if by else 0)
	var left := Luck.settle(raw * (1.0 - mitigation(tags)) * (POWER_SIPHON if powered() else 1.0), net, false)
	var got := 0
	var off := mini(overcharge, left)
	overcharge -= off
	got += off
	left -= off
	for fund in siphon_order():
		if left <= 0:
			break
		if fund is Reserve:
			off = mini(maxi(store(fund), 0), left)
			set_store(fund, store(fund) - off)
		else:
			off = mini(maxi(energy, 0), left)
			energy -= off
		got += off
		left -= off
	return got


# What a siphon (or, `energy` only, a drain) could take off it at most: its Overcharge, its Energy, and the reserves it spends.
func siphonable(energy_only := false) -> int:
	var n := maxi(energy, 0) + (0 if energy_only else overcharge)
	if not energy_only:
		for r: Reserve in pools():
			if spends(r):
				n += maxi(store(r), 0)
	return n


# What a siphon takes from, after Overcharge: the fund it last paid from (Energy, or a reserve it still
# spends) if that holds any, then Energy, then its other reserves it spends, fullest first.
func siphon_order() -> Array:
	var all := pools()
	var rest := all.keys().filter(func(r: Reserve): return spends(r))
	rest.sort_custom(func(a: Reserve, b: Reserve): return store(a) > store(b))
	var out: Array = [&"energy"]
	out.append_array(rest)
	if paid_with != null and paid_with in out:
		out.erase(paid_with)
		out.push_front(paid_with)
	return out


# Energy an effect gives it (Starblade, an Energy Potion, starlight, Starsap, Energy Transfer) - every
# grant comes through here, not regen (recover()). A powered unit's Energy is its Power, so the grant
# arrives as Power (Powerful). Up to its max; returns what it got.
# heard: reported as a recovery (recovered: RecoveryEndurance); a caller that adds Overcharge too reports the two at once.
func grant_energy(n: int, heard := true) -> int:
	var was := energy
	energy += maxi(n, 0)
	grant_power(n)  # a reserve acting as Power (Starpower) is refilled by what refills Power: items, abilities, tiles
	if heard:
		note_recovery(&"energy", energy - was)
	var over := maxi(n, 0) - (energy - was) if was >= 0 else 0  # what didn't fit: a powered wearer's soaking trinket keeps its share (Power Star)
	if over > 0 and trinket and trinket.soaks > 0.0 and powered():
		trinket = trinket.soaked(rounded(over * trinket.soaks * trinket.ranked()), max_energy)
	return energy - was


# n points into every reserve that acts as Power (view().powered: Starpower), up to its max: what grant_energy() forwards, and the star lattice's extra (Battle._starlight()).
func grant_power(n: int) -> void:
	for r in pools():
		if view(r).powered:
			var was := store(r)
			set_store(r, was + maxi(n, 0))
			note_recovery(r, store(r) - was)


# Something gave back n of pool (&"hp", &"energy" - Overcharge counts - or a Reserve) by means other than
# regen: told to whoever listens (recovered: Battle's RecoveryEndurance). heal() and grant_energy() call it; a new
# way to restore something calls it too, and burnout reaches it without knowing.
func note_recovery(pool: Variant, n: int) -> void:
	if n > 0:
		recovered.emit(self, pool, n)


# Its Recovery Endurance as a battle starts, and as a resting turn at full refills it: con mod, not below 0.
func endurance_max() -> int:
	return maxi(mod(&"constitution"), 0)


# RecoveryEndurance takes n off the max of pool for good (burnt): HP through refit(), Energy off max_energy, a
# reserve through pools().
func burn(pool: Variant, n: int) -> void:
	if n <= 0:
		return
	burnt[pool] = burnt.get(pool, 0) + n
	if pool is StringName and pool == &"hp":
		refit()
	elif pool is StringName and pool == &"energy":
		max_energy = maxi(max_energy - n, 0)
		if starkind() > 0:
			refit()
	elif pool is Reserve:
		set_store(pool, store(pool))
		reserve_changed.emit(pool, store(pool), store(pool))


# Puts n points of Overcharge on it for `turns` of its turns, + `spare` that don't count (1 on its own
# side's turn, as Behaviour.Cast.put() gives). More while it lasts adds up, and the timer starts again.
# It decays to nothing over the turns that count (tick()).
func add_overcharge(n: int, turns: int, spare := 0) -> void:
	if n <= 0 or turns <= 0:
		return
	var a := Applied.new(turns + spare, 1)
	a.total = turns
	altered()
	timed[OVERCHARGE] = a
	overcharge += n


# Dead units stay dead. heard: told first (being_healed), so others' passives may take a cut (Molothrus). rounded: how luck
# rounded the amount (Luck.rounded(): -1 down, 1 up), for the HUD's number to wear (the heal dict it hears carries it).
func heal(h: int, heard := true, rounded := 0, tags: Array[StringName] = []) -> void:
	if not is_alive():
		return
	if heard and not tags.is_empty():
		h = roundi(h * (1.0 + maxf(stat(&"healed", tags), -1.0)))  # the heal's own tags (a Dark or Undead heal: Undead's boost)
	if heard:
		var got := {hp = h, rounded = rounded}
		being_healed.emit(self, got)
		h = got.hp
	var was := hp
	if heard and illusory > 0:  # the mind's wound is no healer's to mend: only what is missing besides it
		var room := maxi(max_hp - illusory - maxi(hp, 0), 0)
		if h > room:
			healed_short.emit(self, h - room)
			h = room
	hp += maxi(h, 0)
	if heard:
		note_recovery(&"hp", hp - was)


# Every reserve it has, by max: its own (reserves), those the trees it picked bring (SkillTab.reserves:
# a Druid's Astral), and those its passives give - each the holder's
# mod in the passive's reserve_mod, plus the reserve's base, x its rank, no less than 0 (Sweet Nothings:
# cha mod x rank; Stamina: (con mod + 2) x rank). A
# passive switched off or disabled keeps its reserve, but nothing is spent from it (spends()).
func pools() -> Dictionary[Reserve, int]:
	var kept: Variant = held(&"pools")  # a stretch asks it for every skill it prices (funding(), runs_on()): found once
	if kept != null:
		return kept.duplicate()
	var out: Dictionary[Reserve, int] = reserves.duplicate()
	for c in role.choices if role else []:
		if not c.all().any(func(t: SkillTab): return t and not t.reserves.is_empty()):
			continue  # no tree it could pick gives a reserve: its picks needn't be found (picks(): costly)
		for t in picks(c):
			for r in t.reserves:
				out[r] = out.get(r, 0) + t.reserves[r]
	for x in slots:
		var r := x.skill.reserve
		if r and x.skill.passive and equipped(x.skill):
			var m := mods(x.skill)  # its modifiers: the mod is stat impact, the rank rank impact
			out[r] = out.get(r, 0) + maxi((m.stat(mod(x.skill.reserve_mod), &"stat_impact") if x.skill.reserve_mod else 1) + r.base, 0) * m.irank(x.rank, &"rank_impact")
	for r in out:
		var more := int(stat(&"pool_max", [pool_id(r)] as Array[StringName])) if lends(&"pool_max") else 0
		out[r] = maxi(out[r] + more - int(burnt.get(r, 0)), 0)  # Starpower's rank; Recovery Endurance's loss
	hold(&"pools", out.duplicate())
	return out


func store(r: Reserve) -> int:
	return stores.get(r, 0)


# The reserve whose rules, name and colour `pool` (&"energy" or a Reserve) follows now (docs/plans/w22-starpower.md):
# the Reserves/ file an acts_as effect tagged [its id, that reserve's id] names (Starpower: its Mana acts as Starpower,
# a Power; Mana Resonance: its Energy acts as Mana), else the pool's own reserve (null for plain Energy).
# Anything reading what a reserve is - what it pays for, how it comes back, its name - asks here, not the Reserve.
func view(pool: Variant) -> Reserve:
	var own: Reserve = pool if pool is Reserve else null
	if not lends(&"acts_as"):
		return own
	var id := pool_id(pool)
	for pair in _effects():
		var e: Effect = pair[0]
		if e.stat == "acts_as" and e.tags.size() > 1 and e.tags[0] == id:
			return load("res://Reserves/%s.tres" % e.tags[1]) as Reserve
	return own


# AP a point that a cost paid from pool is, instead (Effect cost_ap: Mana Resonance's Energy); 0: paid in itself.
func cost_ap(pool: Variant) -> float:
	return maxf(stat(&"cost_ap", [pool_id(pool)] as Array[StringName]), 0.0) if lends(&"cost_ap") else 0.0


# What exhaustion's wear on a skill is multiplied by for its holder's passives (Effect wear: Mana Resonance, x(1 + 1 / rank)).
func wear_penalty() -> float:
	if not lends(&"wear"):
		return 1.0
	var out := 1.0
	for pair in _effects():
		var e: Effect = pair[0]
		if e.stat == "wear":
			out *= 1.0 + e.amount / maxf(pair[1], 1.0) * pair[2]
	return out


# What a keeper's grooming (Effect groom: Heavy-duty Grooming Kit, its rank) divides this kept unit's exhaustion wear by: 1 for none.
func groomed() -> float:
	if keeper == null or not is_instance_valid(keeper) or not keeper.lends(&"groom"):
		return 1.0
	return 1.0 / maxf(keeper.stat(&"groom"), 1.0)


# Its other half of a keeper and pet: the keeper that keeps it, or the pet it keeps; alive, else null.
func mate() -> Unit:
	var m: Unit = keeper if keeper != null else pet
	return m if is_instance_valid(m) and m.is_alive() and (m.pet == self or m.keeper == self) else null


# What it adds to Bond (a tag: gear and passives that carry it): the ranks of its worn items and its known skills tagged &"bond".
# A keeper and its pet's total (Partners.bond()) caps the pet's loyalty and adds to the pair's wisdom checks.
func bond_points() -> float:
	var n := 0.0
	for it in items():
		if &"bond" in it.tags:
			n += it.ranked()
	for x: Slot in slots:
		if x.rank > 0 and &"bond" in skill_tags(x.skill) and (not x.skill.passive or (x.on and equipped(x.skill))):
			n += x.rank
	return n + minf(float(get_meta(&"bond_earned", 0.0)), stat(&"respect"))  # what Mutual Respect earned (Partners), held while it is known


# Whether it spends from r now: unless the passive that gives it, or stands in for Energy with it
# (replacer(): Mana), is switched off (Sweet Nothings' toggle), disabled or not equipped.
func spends(r: Reserve) -> bool:
	for x in slots:
		if x.skill.reserve == r and x.skill.passive and (not x.on or x.skill in disabled or not equipped(x.skill)):
			return false
		if replacer(x.skill) == r and view(r).replaces and (not x.on or x.skill in disabled or not equipped(x.skill)):
			return false  # Mana switched off: mana it holds pays for nothing
	return true


# Points back into its reserves that come back a certain way (Reserve.on_kill: a foe it slew;
# Reserve.patron: its patron satisfied), up to their max.
# A primed status (prime()) adds one to each of its rank's gains of a patron's reserve it pays for.
func gain(how: StringName, n: int) -> void:
	for r in pools():
		if n > 0 and ((how == &"kill" and r.on_kill > 0) or (how == &"patron" and r.patron)):
			var more := r.on_kill if how == &"kill" else n
			if r.patron:
				for e in timed.keys():
					var a: Applied = timed[e]
					if e.stat == &"primed" and a.rank > 0 and (e.tags.is_empty() or e.tags.any(func(x): return x in r.only)):
						more += 1
						a.rank -= 1
						_unprimed(e)
			set_store(r, store(r) + more)


# Primes it: its next skill bearing one of `tags` (none: any) is used a rank higher (primed()), and its next
# `gains` gains of a patron reserve those tags pay for bring one more each (gain()). A status that lasts (Effects/primed.tres,
# one a tag set) until spent or an interruption (unprime()); priming again keeps the better of its gains.
func prime(tags: Array[StringName], gains: int) -> void:
	var e: Effect
	for x: Effect in timed:
		if x.stat == &"primed" and x.tags == tags:
			e = x
	if e == null:
		e = PRIMED.duplicate() as Effect
		e.tags = tags
	afflict(e, 0, gains).lasting = true


# Whether primed status e fits skill s: it names none of s's tags (its own, expanded) or one of them does.
func _primes(e: Effect, s: Skill) -> bool:
	return e.stat == &"primed" and (e.tags.is_empty() or e.tags.any(func(x): return x in Tags.expand(skill_tags(s))))


# The ranks its primed statuses add to its use of s.
func primed(s: Skill) -> int:
	var n := 0.0
	for e: Effect in timed:
		if _primes(e, s):
			n += e.amount * timed[e].scale
	return roundi(n)


# s is used: what primed it is spent (its boost is, scale 0; the gains it still brings stay), and a status with neither left ends.
func spend_primed(s: Skill) -> void:
	for e in timed.keys():
		if _primes(e, s):
			timed[e].scale = 0.0
			_unprimed(e)
			altered()


func _unprimed(e: Effect) -> void:
	var a: Applied = timed[e]
	if a.rank <= 0 and a.scale <= 0.0:
		timed.erase(e)
		altered()


# An interruption ends every primed status; whether any was.
func unprime() -> bool:
	var was := false
	for e in timed.keys():
		if e.stat == &"primed":
			timed.erase(e)
			altered()
			was = true
	return was


func set_store(r: Reserve, v: int) -> void:
	var was := store(r)
	v = _level_to(r, was, v)
	if v == was:
		return
	stores[r] = v
	changed()
	reserve_changed.emit(r, was, v)


# --- Negative Energy (docs/plans/w22-negative.md): one rule for Energy (Power) and every Reserve ---
# A pool is &"energy" or a Reserve. It may sit below 0 (debt) only where something allows it: a debt effect
# tagged with the pool (share of max it may owe: 1.0, down to -max) or a seal that bears the tag debt.
# Debt is paid before anything counts: every gain (regen, rest, grants, kills) first fills it, at
# efficiency 1 - 0.5 x (debt / max) (debt of all its max: half; half of it: 3/4).

const DEBT_TAG := &"debt"


static func pool_id(pool: Variant) -> StringName:
	return &"energy" if pool is StringName else StringName((pool as Reserve).name.to_lower().replace(" ", "_"))


# Its max before any seal: max_energy, or the reserve's (pools()).
func raw_max(pool: Variant) -> int:
	return max_energy if pool is StringName else pools().get(pool, 0)


func level_of(pool: Variant) -> int:
	return energy if pool is StringName else store(pool)


var _exact := false  # set_exact() is under way: a setting, not a gain


# Sets pool to v as a setting (a battle's start, a test's stage), not a gain: debt isn't paid at a loss.
func set_exact(pool: Variant, v: int) -> void:
	_exact = true
	gain_carry.erase(pool_id(pool))
	set_level(pool, v)
	_exact = false


func set_level(pool: Variant, v: int) -> void:
	if pool is StringName:
		energy = v
	else:
		set_store(pool, v)


# Whether a seal's source still holds: a Callable's answer, an Object valid (a Unit also alive), null always.
static func holds(source: Variant) -> bool:
	match typeof(source):
		TYPE_CALLABLE:
			return source.is_valid() and source.call()
		TYPE_OBJECT:
			return is_instance_valid(source) and (not source is Unit or source.is_alive())
	return true


# What is locked out of pool now: the seals still held, as points or a share of its raw max.
func locked(pool: Variant) -> int:
	if seals.is_empty():
		return 0
	var id := pool_id(pool)
	var most := raw_max(pool)
	var n := 0
	for x in seals:
		if x.pool == id and holds(x.source):
			n += x.points + ceili(x.share * most - 0.0001)
	return mini(n, most)


# What it can use of pool: its max less what is sealed.
func usable_max(pool: Variant) -> int:
	return maxi(raw_max(pool) - locked(pool), 0)


# The lowest pool may fall: 0, or -(its raw max x the share of it something lets it owe).
func debt_floor(pool: Variant) -> int:
	var id := pool_id(pool)
	var allow := stat(&"debt", [id] as Array[StringName]) if lends(&"debt") else 0.0
	for x in seals:
		if x.debt and x.pool == id and holds(x.source):
			allow = maxf(allow, 1.0)
	return -floori(raw_max(pool) * clampf(allow, 0.0, 1.0) + 0.0001)


# What pool's level becomes when something sets it from `was` to `v`: kept between its floor and its
# usable max, and a gain on a debt scaled by efficiency (a fraction carried to the next gain).
func _level_to(pool: Variant, was: int, v: int) -> int:
	if v > was and was < 0 and not _exact:
		var id := pool_id(pool)
		var eff := 1.0 - 0.5 * clampf(-was / float(maxi(raw_max(pool), 1)), 0.0, 1.0)
		var gain := float(v - was)
		var out := gain * eff  # filling the debt costs more than it pays...
		if out >= -was:
			out = -was + (gain - -was / eff)  # ...and what is left after it is whole
			gain_carry.erase(id)
		else:
			out += gain_carry.get(id, 0.0)
		var whole := floori(out + 0.0001)
		if was + whole < 0:
			gain_carry[id] = out - whole
		else:
			gain_carry.erase(id)
		v = was + whole
	var low := debt_floor(pool) if v < 0 else 0
	var top := raw_max(pool) if seals.is_empty() else usable_max(pool)
	return clampi(v, low, top)


# Locks n points (or, share > 0, that share of its max) of pool out of its usable max until source is gone
# (holds()). The points leave what it holds too: more than it holds, the rest is debt where debt allows
# (a seal bearing the tag debt, or a debt effect) and lost where it doesn't. Seals stack. Returns the seal.
func seal(pool: Variant, points: int, source: Variant = null, share := 0.0, debt := false) -> Seal:
	var x := Seal.new()
	x.pool = pool_id(pool)
	x.points = points
	x.share = share
	x.source = source
	x.debt = debt
	prune_seals()
	seals.append(x)
	var took := points + ceili(share * raw_max(pool) - 0.0001)
	set_level(pool, level_of(pool) - took)
	_changed(pool)
	return x


# Drops the seals whose source is gone, telling the bars their pools' usable max grew.
func prune_seals() -> void:
	var gone: Array[StringName] = []
	for x in seals.duplicate():
		if not holds(x.source):
			seals.erase(x)
			gone.append(x.pool)
	for id in gone:
		_changed(&"energy" if id == &"energy" else pools().keys().filter(func(r: Reserve): return pool_id(r) == id).front())


func _changed(pool: Variant) -> void:
	if pool is StringName:
		energy_changed.emit(energy, energy)
	elif pool != null:
		reserve_changed.emit(pool, store(pool), store(pool))


# What s costs it, at its rank (starter spells: cost x rank; Pricing.cost_for()), before any savings (cost_from()): more
# the more it has used it lately (Exhaustion.rate(); Exhaustion.raise() rounds it), and more again paid from a fund
# that burns (Burnout.on_cost(): an int skill paid in Mana).
# A cost_div effect (Manifest Starchitecture) divides it first, rounded down (a 1-point cost at /2 is free); what a skill
# seals is no part of its price.
func price(s: Skill, fund: Variant = null) -> int:
	var c := Pricing.cost_for(self, s)
	if lends(&"cost_div"):
		var div := skill_stat(&"cost_div", s)
		if div > 1.0:
			c = floori(c / div + 0.0001)
	return Exhaustion.raise(c, exhaustion.rate(s, Burnout.on_cost(s, fund)))  # priced, or hand-set under its modifiers


# What s costs it paid from fund: a reserve that pays whole costs takes its few points for any cost
# (Sweet Nothings: 1); otherwise price(), times the best cost_with factor of any reserve that
# payment counts as, where its passives open that reserve up to s's tier (Mana I: the starter spells
# at half cost). Rounded up.
func cost_from(s: Skill, fund: Variant, cut := 0.0) -> int:
	if fund is Reserve and fund.whole > 0:
		return fund.whole if price(s) > 0 or s.needs == fund else 0
	if cost_ap(fund) > 0.0:
		return 0  # paid in AP instead (ap_cost())
	var factor := 1.0
	for r in s.cost_with:
		if pays_as(s, fund, r) and opened(r) >= tier(s):
			factor = minf(factor, s.cost_with[r])
	return ceili(price(s, fund) * factor * (1.0 - cut) - 0.0001)


# The highest tier its passives open r's savings for (Mana II: tier 2); 0 if none do.
func opened(r: Reserve) -> int:
	var best := 0
	for x in on_passives:
		if x.skill.opens == r:
			best = maxi(best, mods(x.skill).irank(x.rank, &"rank_impact"))  # through its modifiers
	return best


# s's tier for it: from its class's tree (what it started with: 0), else from a general tree, else 1
# (species and lore skills) - at least the skill's own floor (Smite: 3).
func tier(s: Skill) -> int:
	var t := role.tier(s) if role else -1
	if t < 0:
		for g in general_tree_list():
			t = g.tier_of(s)
			if t >= 0:
				break
	return maxi(t if t >= 0 else 1, s.min_tier)


# The general trees it can learn from, on the far right of its skills screen: the base General tree,
# those its class gets (Role.general), and those a skill of its opens (Martialist, Thaumaturgist).
func general_trees() -> Array[SkillTab]:
	var out: Array[SkillTab] = []
	for g in general_tree_list():
		var k := g.key()
		if k == &"" or (role and k in role.general) or k in trees_granted or _opener(k) != null or (g.grant and _flex_key(g) in picked):
			out.append(g)
	return out


# Opens a general tree to it that its class doesn't (SkillTab.grant: Student, Journeyman): what an adventure's reward
# or a flex choice calls. False if it has it already or no general tree has that key.
func grant_tree(key: StringName) -> bool:
	if key in trees_granted or not general_tree_list().any(func(g: SkillTab): return g.grant == key):
		return false
	trees_granted.append(key)
	return true


# --- Flex trees
# General trees with a grant key (SkillTab.grant: Student, Journeyman, Scout) that aren't its class's own:
# backgrounds, professions, hobbies. Levelling its class offers one every Role.flex_every levels (most 10,
# a Rogue or Bard 5, an Adventurer 3), picked from a "Flex Tree" box on its class's own tab (flex_choice(),
# Unit.pick()), each meeting its base-stat floors (SkillTab.needs): FLEX_SLACK lower for a generalist,
# none for a jack (tags, has_tag(): its class's, or anything it carries). A jack is offered every flex tree.

# How many flex trees it may take up: one per Role.flex_every levels, plus flex_extra.
func flex_slots() -> int:
	var every := role.flex_every if role else 0
	return (level / every if every > 0 else 0) + flex_extra


# The flex trees on offer to it: its class's (Role.flex), or every one for a jack; never one it has natively.
func flex_options() -> Array[SkillTab]:
	var out: Array[SkillTab] = []
	var jack := has_tag(&"jack")
	for g in general_tree_list():
		if g.grant and not (role and g.grant in role.general) and g.grant not in trees_granted and (jack or (role and g.grant in role.flex)):
			out.append(g)
	return out


# The choice of flex trees (one per unit, rebuilt on each ask): picks up to flex_slots().
func flex_choice() -> TreeChoice:
	if not _flex:
		_flex = TreeChoice.new()
		_flex.name = FLEX
	_flex.tabs = flex_options()
	_flex.picks = flex_slots()
	return _flex


# Flex trees it may take up now and hasn't (0 with none on offer): the skills screen's badge.
func flex_due() -> int:
	if flex_options().is_empty():
		return 0
	return maxi(flex_slots() - picked.filter(func(k: String): return k.begins_with(FLEX + "/")).size(), 0)


# The level its next flex tree comes at (-1: none ever, or past MAX_LEVEL).
func flex_next() -> int:
	var every := role.flex_every if role else 0
	var at := (level / every + 1) * every if every > 0 else -1
	return at if at <= MAX_LEVEL else -1


# Flex tree t's prereqs for it, base stat -> floor: t's needs, FLEX_SLACK lower for a generalist, none for a
# jack. What a page that sells flex trees for base stats would price.
func flex_needs(t: SkillTab) -> Dictionary:
	if has_tag(&"jack"):
		return {}
	var slack := FLEX_SLACK if has_tag(&"generalist") else 0
	var out := {}
	for k in t.needs:
		out[k] = t.needs[k] - slack
	return out


# What of flex_needs() it falls short of ("Needs Dexterity 10"), "" if nothing. Its base stats, not effects.
func flex_missing(t: SkillTab) -> String:
	var need := flex_needs(t)
	for k in need:
		if roundi(get(k)) < need[k]:
			return "Needs %s %d" % [String(k).capitalize(), need[k]]
	return ""


# --- Inverted pages (a Jester's, Jovia's: SkillRoot.inverted)
# A tab holding an inverted root sells flex trees for base stats instead of waiting on levels: any flex
# tree it hasn't (not only its class's), its prereqs still asked unless it's a jack; FLEX_PRICE points of a
# stat its type takes (FLEX_PAY), for good, never below FLEX_FLOOR. Bought, it opens as a levelled one does.

# Whether a tab it has open holds an inverted page.
func inverted() -> bool:
	return class_trees().any(func(t: SkillTab): return t.roots.any(func(r: SkillRoot): return r and r.inverted))


# The flex trees an inverted page sells it: every general tree with a grant key its class hasn't natively.
func invert_options() -> Array[SkillTab]:
	var out: Array[SkillTab] = []
	for g in general_tree_list():
		if g.grant and not (role and g.grant in role.general) and g.grant not in trees_granted:
			out.append(g)
	return out


# The choice an inverted page's box draws (SkillGrid): its trees, each bought on its own (buy_flex()).
func invert_choice() -> TreeChoice:
	if not _inv:
		_inv = TreeChoice.new()
		_inv.name = INVERTED
	_inv.tabs = invert_options()
	_inv.picks = _inv.tabs.size()
	return _inv


# The base stats that could pay for flex tree t (FLEX_PAY by its type), whether or not they can now.
func flex_payers(t: SkillTab) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(FLEX_PAY.get(t.flex_type(), []))
	return out


# What stands between it and buying flex tree t with `stat` ("" for any that pays): "" if nothing.
func buy_missing(t: SkillTab, stat := &"") -> String:
	if _flex_key(t) in picked or (role and t.grant in role.general) or t.grant in trees_granted:
		return "Picked"
	if not inverted():
		return "Needs an inverted page"
	if t not in invert_options():
		return "Not on offer"
	var why := flex_missing(t)
	if why != "":
		return why
	var payers := flex_payers(t)
	if payers.is_empty():
		return "Nothing pays for it"
	if stat != &"" and stat not in payers:
		return "%s doesn't pay for a %s tree" % [String(stat).capitalize(), "caster" if t.flex_type() == &"magical" else String(t.flex_type())]
	for k in ([stat] if stat != &"" else payers):
		if roundi(get(k)) - FLEX_PRICE >= FLEX_FLOOR:
			return ""
	return "%s can't go below %d" % [String(stat).capitalize() if stat != &"" else "/".join(payers.map(func(k: StringName): return String(k).left(3).capitalize())), FLEX_FLOOR]


# Buys flex tree t with FLEX_PRICE points of base stat `stat`, for good: its tab opens as a levelled
# flex tree's does (picked "Flex Tree/<t>", flex_extra one more, both saved). False if it can't (buy_missing()).
func buy_flex(t: SkillTab, stat: StringName) -> bool:
	if stat == &"" or buy_missing(t, stat) != "":
		return false
	set(stat, roundi(get(stat)) - FLEX_PRICE)
	flex_extra += 1
	picked.append(_flex_key(t))
	refit()
	for r in t.reserves:
		set_store(r, 0 if r.empty else pools()[r])
	return true


# An NPC's (one with a bio) flex tree, as it is readied or levels, if it has none: the first on offer when a
# slot is due, else, on an inverted page (a Jester, a Jovia Warlock), the first tree some stat pays for,
# paid with the cheapest stat above FLEX_FLOOR (the lowest that can pay). An authored pick stands in for it.
# True if it took one.
func take_flex() -> bool:
	if not npc() or not role or picked.any(func(k: String): return k.begins_with(FLEX + "/")):
		return false
	var due := flex_options()
	if flex_due() > 0 and not due.is_empty():
		return pick(flex_choice(), due[0])
	for t in invert_options():
		var best := &""
		for k in flex_payers(t):
			if buy_missing(t, k) == "" and (best == &"" or get(k) < get(best)):
				best = k
		if best != &"":
			return buy_flex(t, best)
	return false


func _flex_key(g: SkillTab) -> String:
	return "%s/%s" % [FLEX, g.name]


func general_skills() -> Array[Skill]:
	var out: Array[Skill] = []
	for g in general_trees():
		for s in g.core + g.roots.reduce(func(all: Array, r: SkillRoot): return all + r.skills(), []):
			if s and s not in out:
				out.append(s)
	return out


# Its class's tree tabs, then its general trees (the skills screen).
func trees() -> Array[SkillTab]:
	var out := class_trees()
	out.append_array(general_trees())
	return out


# The skill it has learned that waives a general tree's needs (Skill.waives: general for the base
# tree, else the category), or null.
func _opener(category: StringName) -> Skill:
	var key := category if category else &"general"
	for x in slots:
		if x.skill.waives == key and x.rank > 0 and equipped(x.skill):
			return x.skill
	return null


# What stands between it and a general-tree skill s at tier t, "" if nothing, and the waiver that
# would carry it (null if its own needs are met). On the base tree: 3 skills learned of tier t or more.
# On a category tree (any it has that offers s): a class skill of that category (Role.category()) of
# tier t or more. A waiver (Generalist, Martialist, Thaumaturgist) opens its tree up to its rank in
# tier - one less where the class doesn't have the tree, but SPECIALIST_EDGE more for a class with the
# Specialist tree.
func _general_need(s: Skill, t: int) -> Array:
	var why := ""
	for g in general_trees():
		if not g.offers(s):
			continue
		var c := g.category
		if c == &"":
			var have := _counted().filter(func(x: Skill): return x != s and tier(x) >= t).size()
			if have >= 3:
				return ["", null]
			why = "Needs 3 T%d+ skills (%d so far)" % [t, have]
		else:
			var best := -1
			for x in _counted():
				if role and role.tier(x) >= 0 and role.category(x) == c:
					best = maxi(best, role.tier(x))
			if best >= t:
				return ["", null]
			why = "Needs a T%d+ %s class skill" % [t, "caster" if c == &"magical" else String(c)]
		var by := _opener(c)
		if by:
			var native := c == &"" or (role and c in role.general)
			var reach := base_rank(by) - (0 if native else 1)
			if not native and role and &"specialist" in role.general:
				reach += SPECIALIST_EDGE  # specialists branch out more easily
			if t <= reach:
				return ["", by]
	return [why, null]


# What the save keeps of leaned and waived (Save carries it as one dictionary, so a loaded unit still lapses): skill ids
# (Skills/<id>.tres). Empty for a unit that leans on nothing.
func lapses_out() -> Dictionary:
	var out := {}
	if not leaned.is_empty():
		out.leaned = leaned.map(_skill_id)
	if not waived.is_empty():
		var w := {}
		for s in waived:
			w[_skill_id(s)] = _skill_id(waived[s])
		out.waived = w
	return out


# Back from lapses_out() (or an old save with no such keys: nothing leans). Skills that are gone, or that this unit
# hasn't learned, are left out: a lapse only means something on a learned skill.
func lapses_in(d: Dictionary) -> void:
	leaned.clear()
	waived.clear()
	var l: Variant = d.get("leaned")
	for id in (l if l is Array else []):
		var s := _skill_by_id(id)
		if s and base_rank(s) > 0:
			leaned.append(s)
	var w: Variant = d.get("waived")
	for id in (w if w is Dictionary else {}):
		var s := _skill_by_id(id)
		var via := _skill_by_id(w[id])
		if s and via and base_rank(s) > 0:
			waived[s] = via


# What a persistent unit (a roster member: Game.roster) keeps between battles, as plain JSON: who it is (side, class,
# name), its level and XP, hearts, learned skills with their ranks and points, the purchases a level curse undoes,
# trees opened and picked, its equipped bar, what it wears (Save.item_out()) and lapses_out(). Unspent skill points
# aren't kept: they're its levels less what it has spent (from_dict()).
# Skills bought for it out of the player's hands (auto_spent: Disturbed) are written as not bought, as refund_auto()
# would leave it, so a save mid-fight doesn't keep them; the live unit is untouched.
func to_dict() -> Dictionary:
	var rows: Array = learned.filter(func(x: Slot): return x.skill).map(func(x: Slot): return {skill = _skill_id(x.skill), rank = x.rank, points = points_in(x.skill) if x.points < 0 else x.points, on = x.on})
	var bought: Array = purchases.map(func(p: Array): return [_skill_id(p[0]), p[1]])
	var gone: Array = []
	for _i in mini(auto_spent, bought.size()):
		var p: Array = bought.pop_back()
		for i in rows.size():
			if rows[i].skill != p[0]:
				continue
			if rows[i].rank <= 1:
				rows.remove_at(i)
				gone.append(p[0])
			else:
				var low := _lowered(_skill_by_id(p[0]), rows[i].rank, rows[i].points, p[1])
				rows[i].rank = low[0]
				rows[i].points = low[1]
			break
	var worn := {}
	for slot in ["weapon", "armor", "trinket"] + Array(plating.keys()):
		if get(slot):
			var it := Save.item_out(get(slot))
			if it:
				worn[str(slot)] = it
	var out := {faction = faction.resource_path if faction else "", role = role.resource_path if role else "", name = nick,
		level = level, xp = xp, hearts = hearts,
		learned = rows, purchases = bought,
		trees = trees_granted.map(func(k: StringName): return str(k)), picked = picked.duplicate(),
		bar = get_equipped().map(func(s: Skill): return _skill_id(s) if s and Content.save_id(&"skill", s) != "" and not _skill_id(s) in gone else ""),
		outfit = worn, pack = pack.map(Save.item_out).filter(func(d: Dictionary) -> bool: return not d.is_empty()), lapses = lapses_out(), flex_extra = flex_extra, bio = bio.kept() if bio else {}}
	if doll is UvDoll and UvDoll.own_look(doll as UvDoll):  # its look as built (the Tavern), pieces, body and colours: it comes back with it.
		out.figure = (doll as UvDoll).to_dict()  # Not a doll file its scene holds: that stays the scene's, so a change to the file shows (folk_wire_test)
	if not builds.is_empty():  # the lettered builds, the one it is in as it stands now
		out.builds = builds
		out.build = build
		out.builds = Builds.letters(out)
	return out


# Back from to_dict() onto a unit made from its class (Battle.from_role()), before it's in the tree. A missing key keeps
# the fresh unit's own (an old save's hero has no learned skills); a skill or item that's gone is left out.
func from_dict(d: Dictionary) -> void:
	player_unit = true  # a roster member: the player's own
	level = clampi(int(d.get("level", level)), 1, MAX_LEVEL)
	xp = maxi(int(d.get("xp", xp)), 0)
	hearts = maxi(int(d.get("hearts", hearts)), 0)
	_take_kit(d)
	var held: Variant = d.get("builds")
	if held is Array and not held.is_empty():
		builds = held.duplicate(true)
		build = clampi(int(d.get("build", 0)), 0, builds.size() - 1)
	flex_extra = maxi(int(d.get("flex_extra", 0)), 0)
	var made := UvDoll.from_dict(d.get("figure"))  # a look built in the Tavern
	if made and not (doll is UvDoll and not UvDoll.own_look(doll as UvDoll) and (doll as UvDoll).to_dict() == made.to_dict()):
		doll = made  # (an older save kept its scene's doll file as a look: that one stays the scene's own, not a frozen copy)
	var kept := Bio.from_kept(d.get("bio"))  # what its books changed (Bio.tweaked())
	if kept:
		bio = kept
	skill_points = maxi(level - 1 - purchases.reduce(func(n: int, p: Array): return n + p[1], 0), 0)
	var worn: Variant = d.get("outfit", {})
	for slot in (worn if worn is Dictionary else {}):
		var it := Save.item_in(worn[slot])
		if it and (it.slot == slot or (it.slot == "armor" and slot.begins_with(PLATE))):
			set(slot, it)
	var carried: Variant = d.get("pack")  # what it carries (a book, spare armor), kept for an NPC that joined too; no key: its own scene's
	if carried is Array:
		pack.assign(carried.map(Save.item_in).filter(func(it: Item) -> bool: return it != null))
	var lp: Variant = d.get("lapses", {})
	lapses_in(lp if lp is Dictionary else {})
	var bar: Variant = d.get("bar", [])
	if bar is Array and not bar.is_empty():
		var skills: Array = bar.map(_skill_by_id)
		ready.connect(func(): set_equipped(skills), CONNECT_ONE_SHOT)  # once its bar is set up


# A kit of skills (Builds.KEYS: a saved dict's or a build's) onto what the unit has: learned with ranks, purchases, trees and picks.
func _take_kit(d: Dictionary) -> void:
	for e in d.get("learned", []):
		var s := _skill_by_id(e.get("skill")) if e is Dictionary else null
		if s:
			var x := Slot.new()
			x.skill = s
			x.rank = maxi(int(e.get("rank", 1)), 1)
			x.points = int(e.get("points", -1))
			x.on = bool(e.get("on", true))
			learned.append(x)
	for p in d.get("purchases", []):
		if p is Array and p.size() == 2 and _skill_by_id(p[0]):
			purchases.append([_skill_by_id(p[0]), int(p[1])])
	for k in d.get("trees", []):
		trees_granted.append(StringName(str(k)))
	for k in d.get("picked", []):
		picked.append(str(k))


# Takes up lettered build k of `all` (Builds.letters()) in place, on the live unit (Battle.swap_build(), in preparation): its own skills
# out, the build's in, its bar set and its points what its level leaves. Nothing else of it changes.
func take_build(all: Array, k: int) -> void:
	builds = all.duplicate(true)
	build = k
	var b: Dictionary = builds[k]
	learned.clear()
	purchases.clear()
	trees_granted.clear()
	picked.clear()
	waived.clear()
	leaned.clear()
	_take_kit(b)
	skill_points = maxi(level - 1 - purchases.reduce(func(n: int, p: Array): return n + p[1], 0), 0)
	sync_bar()
	_arrange()
	set_equipped(Array(b.get("bar", [])).map(_skill_by_id))
	refit()


# Its id as a save names it (Content: "user:<id>" for the player's own).
static func _skill_id(s: Skill) -> String:
	return Content.id_of(s)


static func _skill_by_id(id: Variant) -> Skill:
	return Skill.by_id(id)


# A skill that stopped working: learned through a waiver whose waiver isn't working now (removed, disabled, or
# cursed down to nothing, or unequipped), or learned on a lent skill (leaned) whose prerequisites are no longer met
# now it is gone (missing(): counts() reads a lent skill only while it is lent and works). Dependents of a lapsed
# skill lapse too, the way down the tree.
func lapsed(s: Skill) -> bool:
	var by: Skill = waived.get(s)
	if by != null and (base_rank(by) == 0 or by in disabled or not equipped(by) or unranked().get(by, 0) >= base_rank(by)):
		return true
	if s not in leaned or _bare:
		return false
	var was := _judging
	_judging = true
	var gone := missing(s) != ""
	_judging = was
	return gone


# Whether x counts as a prerequisite: it has x (rank), and - if only an item lends it - it still works: lent, not
# disabled, and not a trait while traits are suppressed. A skill learned on a lent one (leaned) counts while it hasn't
# lapsed. With _bare (unlock() asking what it needed): nothing lent counts, nor anything learned on it.
func counts(x: Skill) -> bool:
	var own := 0  # (the slots' own ranks, not rank() or own_rank(): those read effects, which read lapsed())
	var lent := 0
	for list: Array[Slot] in [_role_slots, innate, learned]:
		for sl in list:
			if sl and sl.skill == x:
				own = maxi(own, sl.rank)
	for it in items():
		if x in it.skills:
			lent = maxi(lent, it.skill_rank(x))
	if maxi(own, lent) - unranked().get(x, 0) <= 0:
		return false
	if x in leaned:
		return not _bare and not lapsed(x)
	if own > 0:
		return true
	return not _bare and x not in disabled and not (slot_cost(x) == 0 and traits_suppressed())


# The skills that count as prerequisites (counts()): what it has learned, and what is lent and works.
func _counted() -> Array[Skill]:
	var out: Array[Skill] = []
	for x in slots:
		if x.skill not in out and counts(x.skill):
			out.append(x.skill)
	return out


# How many lent skills count toward s's tier (min_tier: skills learned first), beyond the `learned` ones.
func _lent_count(s: Skill) -> int:
	return granted().filter(func(x: Slot): return x.skill != s and own_rank(x.skill) == 0 and counts(x.skill)).size()


# The name a skill goes by for it: Strike takes the name of a low-tier upgrade it has learned
# (Decisive Strike; only while equipped, as it only works then), or its element's while imbued (Firestrike).
func skill_name(s: Skill) -> String:
	if not s.chains():
		return s.name
	if imbued > 0 and element:
		return String(element).capitalize() + "strike"
	for x in slots:
		if x.skill.renames and x.rank > 0 and equipped(x.skill):
			return x.skill.renames
	return s.name


# Whether it holds n points in fund (a Reserve or &"energy"); `buffered`, counting its Overcharge -
# which tops up Energy or a point-for-point reserve, not one that pays whole costs (Sweet Nothings) or
# one built to be spent to its last point (Focus: aims).
func covers(fund: Variant, n: int, buffered := false) -> bool:
	var have := store(fund) if fund is Reserve else energy
	return have + (overcharge if buffered and not (fund is Reserve and (fund.whole > 0 or fund.aims)) else 0) >= n


# Spends what it can of a cost of n from fund out of its Overcharge first (pay_for(), pay_strike());
# returns that much. Not on the reserves covers() leaves out: Focus still pays its own, to its last point.
func _spend_overcharge(fund: Variant, n: int) -> int:
	if fund is Reserve and (fund.whole > 0 or fund.aims):
		return 0
	var off := clampi(n, 0, overcharge)
	overcharge -= off
	return off


# What pays for a skill: the reserve it needs, if it needs one (and nothing else will do); else the
# reserve its cost profile prefers (Pricing.reserve_of(): "high mana"), if it can; else a
# reserve that makes it cheaper (Hex: mana, for AP; the starter spells: mana, for cost; a Warlock's
# dearer skills: a Sweet Nothing), then one dedicated to its tags or kinds (Skill.tagged(): mana for
# magical skills, stamina for martial, specialist, general and physical ones, so Energy is kept for the
# rest), then Energy, then any other reserve. Returns the Reserve, &"energy", or null if
# nothing can. Running on a reserve (runs_on()), its own Energy is empty, so a skill no reserve of its
# pays for needs Energy that came some other way (Energy Transfer, Overcharge); running on Stamina
# (Reserve.bars), no spell that costs anything can be paid at all. Overcharge doesn't change that order:
# only when nothing can pay without it does it look again counting Overcharge (covers()); whatever pays,
# Overcharge is spent first (pay_for()).
func funding(s: Skill, cut := 0.0) -> Variant:
	var on: Variant = runs_on()
	if on is Reserve and on.bars.any(func(t): return s.tagged(t)) and (price(s) > 0 or s.needs):
		return null  # running on Stamina: nothing pays for a spell
	var fund: Variant = _funding(s, false, cut)
	return fund if fund != null or overcharge <= 0 else _funding(s, true, cut)


func _funding(s: Skill, buffered: bool, cut: float) -> Variant:
	var allowed := pools().keys().filter(func(r: Reserve): return spends(r) and pays_view(s, view(r)))
	if s.needs and s.needs in pools():  # a unit without that reserve at all (a Cleric's Level Down) pays as usual
		return s.needs if s.needs in allowed and covers(s.needs, cost_from(s, s.needs, cut), buffered) else null
	var pref := Pricing.reserve_of(s)  # its cost profile prefers a reserve ("high mana"): that first
	if pref:
		for r: Reserve in allowed:
			if r.resource_path.get_file().get_basename() == pref and covers(r, cost_from(s, r, cut), buffered):
				return r
	if ranged(s):
		for r: Reserve in allowed:
			if r.aims and covers(r, cost_from(s, r, cut), buffered):
				return r  # Focus: first for a ranged attack, what it's built for
	for r: Reserve in allowed:
		if (s.ap_with.has(r) or cost_from(s, r) < price(s)) and covers(r, cost_from(s, r, cut), buffered):
			return r
	var dedicated := false
	for r: Reserve in allowed:
		if not view(r).only.is_empty() and r.whole == 0:
			dedicated = true
			if covers(r, cost_from(s, r, cut), buffered):
				return r
	# Energy: not for a Power skill unless it is Power; paid in AP (cost_ap) only where no reserve is for the skill
	if covers(&"energy", cost_from(s, &"energy", cut), buffered) and (powered() or not s.tagged(&"power")) \
			and not (dedicated and cost_ap(&"energy") > 0.0):
		return &"energy"
	for r: Reserve in allowed:
		if covers(r, cost_from(s, r, cut), buffered):
			return r  # Focus, for anything but a ranged attack: only once Energy can't
	return null


# Whether the reserve v (a view()) may pay for s: its tags suit it (Reserve.only), and a Power skill (tagged power) takes only Power.
func pays_view(s: Skill, v: Reserve) -> bool:
	return (v.only.is_empty() or v.only.any(func(t): return s.tagged(t))) and (v.powered or not s.tagged(&"power"))


# A ranged attack: one that rolls to hit a foe, reaching past the tiles beside it (Focus pays first for
# these, and sharpens one that spends the last of it).
func ranged(s: Skill) -> bool:
	return s.attacks() and s.span(self) > 1.5


# What its last payment adds to s's attack roll: its focus stat (Focus: its rank) when it paid for a
# ranged attack with an aims reserve and spent the last of it (Battle.cast()).
func focus_bonus(s: Skill) -> int:
	return roundi(stat(&"focus")) if paid_for == s and emptied and paid_with is Reserve and paid_with.aims and ranged(s) else 0


# What focus_bonus() would be if it used s now (Battle.hit_chance()'s forecast).
func focus_forecast(s: Skill) -> int:
	var fund: Variant = funding(s)
	return roundi(stat(&"focus")) if fund is Reserve and fund.aims and ranged(s) and store(fund) == cost_from(s, fund) else 0


# Tags its Energy counts as, from its passives (Working Knowledge: magical).
func energy_tags() -> Array[StringName]:
	var out: Array[StringName] = []
	for p in passives:
		for t in p.energy_as:
			if t not in out:
				out.append(t)
	return out


# Whether paying for s with fund counts as paying with reserve r, for r's bonuses: r itself, or Energy
# its passives let count as r for skills like s (Working Knowledge: Energy counts as Mana for Hex; Field
# Experience as Stamina for martial skills) - a general skill (Move) counting as any kind they name.
func pays_as(s: Skill, fund: Variant, r: Reserve) -> bool:
	if fund is Reserve:
		return fund == r
	if fund != &"energy":
		return false
	return energy_tags().any(func(t): return (s.tagged(t) or s.general()) and t in r.only)


# Whether its last payment for s counted as paying with r (pays_as()): a stamina skill paid with Stamina,
# or by an Adventurer's Energy standing in for it, does more (Behaviours/move.gd).
func paid_as(r: Reserve, s: Skill) -> bool:
	return paid_for == s and pays_as(s, paid_with, r)


# AP to use s paid from fund: its AP, times the best factor of any reserve that payment counts as,
# and more the more it has used it lately (Exhaustion.rate()).
func ap_cost(s: Skill, fund: Variant, cut := 0.0) -> float:
	var factor := 1.0
	for r in s.ap_with:
		if pays_as(s, fund, r):
			factor = minf(factor, s.ap_with[r])
	var extra := Pricing.cost_for(self, s) * cost_ap(fund)  # what its cost comes to in AP, where this pool's costs are AP (Mana Resonance)
	return (Pricing.ap_for(self, s) * factor + extra) * exhaustion.rate(s) * (1.0 - cut)  # priced, or hand-set under its modifiers


# Its actives it would aim at a foe itself (not a tile, nor used at once on whoever's nearest), those it
# can pay for now only if `affordable` - what the AI weighs to strike with.
func foe_actives(affordable := false) -> Array[Skill]:
	var out: Array[Skill] = []
	out.assign(actives.filter(func(x: Skill): return x.for_foes() and not x.on_tile() and not x.auto and (not affordable or can_afford(x))))
	return out


# `cut`: the share of its price a behaviour takes off before it's paid (Battle.rebate(), Poach's bloodied foe).
func can_afford(s: Skill, cut := 0.0) -> bool:
	return can_afford_after(s, 0.0, cut)


# Whether it could still pay for s after walking `steps` movement first (which takes the cheapest walking pools'
# AP, dex then the shared base: move_draw()).
# `margin`: the factor its estimate of s's AP cost is over the true one (Perception.skew()); 1 is exact.
func can_afford_after(s: Skill, steps: float, cut := 0.0, margin := 1.0) -> bool:
	var fund: Variant = funding(s, cut)
	if fund == null or steps > move_left() + 0.0001:
		return false
	var use := s.pays_with if s.pays_with else &"skill"  # Meditate: movement first
	var walk := 0.0  # of the AP that walk takes, what skill AP for `use` would have been
	if steps > 0.0:
		var draw := move_draw(steps)
		for k: StringName in draw:
			if k == use or k == &"":
				walk += draw[k]
	return ap_for(use) - walk >= ap_cost(s, fund, cut) * margin - 0.0001


# Pays a skill's AP and cost from its funding: one use of it (Exhaustion.used()). False (and nothing
# spent) if it can't.
func pay_for(s: Skill, cut := 0.0) -> bool:
	begin_read()  # the price worked out (its pools found once), before anything is paid
	var fund: Variant = funding(s, cut)
	var ap_due := ap_cost(s, fund, cut) if fund != null else 0.0
	var due := cost_from(s, fund, cut) if fund != null else 0
	end_read()
	if fund == null or not pay(ap_due, s.pays_with if s.pays_with else &"skill"):
		return false
	paid_ap = ap_due
	paid_cut = cut
	var cost := due - _spend_overcharge(fund, due)
	if fund is Reserve:
		set_store(fund, store(fund) - cost)
	else:
		energy -= cost
	emptied = fund is Reserve and store(fund) == 0
	var gain := exhaustion.used(s)
	paid_for = s
	paid_with = fund
	if dbno:
		dbno.acted += 1  # Downed: a skill use against its allowance (Enmity)
	_count_fury()
	var wear := Exhaustion.Wear.new()
	wear.skill = s
	wear.caster = self
	wear.gain = gain
	wear.uses = gain
	paid.emit(self, s, wear)
	return true


# A channeled skill's strike AP and cost for it: the skill's, at the rate its channel was paid at
# (Exhaustion.strike_rate(): channel and strike are one use), the cost rounded up.
func strike_ap(s: Skill) -> float:
	var ch: Variant = s.behaviour(&"channel")  # Behaviours/channel.gd
	return (ch.strike_ap if ch else 0.0) * exhaustion.strike_rate(s)


func strike_cost(s: Skill) -> int:
	var ch: Variant = s.behaviour(&"channel")
	return Exhaustion.raise(ch.strike_cost if ch else 0, exhaustion.strike_rate(s))


# Whether it could pay a channeled skill's strike now.
func can_strike(s: Skill) -> bool:
	return covers(&"energy", strike_cost(s), true) and ap_for(&"skill") >= strike_ap(s) - 0.0001


# Pays a channeled skill's strike (Metea): its strike AP, and its strike cost in Energy. False (and
# nothing spent) if it can't.
func pay_strike(s: Skill) -> bool:
	if not can_strike(s):
		return false
	pay(strike_ap(s), &"skill")
	energy -= strike_cost(s) - _spend_overcharge(&"energy", strike_cost(s))
	if dbno:
		dbno.acted += 1
	_count_fury()
	return true


# Start of this unit's faction turn: fresh AP and movement, and it can slip back into hiding.
func refresh() -> void:
	turns_taken += 1
	disciplined = 0
	if form:
		form_turns -= 1
		if form_turns <= 0:
			unshape()
	ap = _pools(false)
	altered()
	dock_ap(ap_penalty())  # what its stats take off its AP (Interdict) is a penalty like any other: Con AP first
	_ap_start.assign(ap.map(func(p: AP): return p.amount))
	_walk_ap.assign(ap.map(func(_p: AP): return 0.0))
	moved = 0.0
	steps = 0
	resting = false
	exposed = 0
	ambush_rolls = 0
	uses_turn = 0
	overdriven = false
	tally.clear()
	winded()


# Winded (the winded stat: Bludgeon, Sprint's debt): it loses that much AP (dock_ap()) - at once, if it has AP to lose, as its turn
# opens otherwise.
func winded() -> void:
	dock_ap(stat(&"winded"))


# How hard it worked this turn: &"rest" (idle(), holding no channel), &"light" (it only spent its
# dex move or wis skill AP, leaving the general pool whole - or it was idle holding a channel: keeping
# the channel is what it gets instead of rest's benefits) or &"busy". Walking while standing still
# (Meander) doesn't count.
func activity() -> StringName:
	if idle():
		return &"light" if channel else &"rest"
	var spent := _spent()
	var general := 0.0
	for i in spent.size():
		if ap[i].only == &"":
			general += spent[i]
	return &"light" if general < 0.0001 else &"busy"


# Whether this turn met rest's requirements: no AP spent and no tiles walked beyond standing still
# (Meander). A channel holds through a turn only if it did (Battle.end_turn()).
func idle() -> bool:
	var spent := 0.0
	for x in _spent():
		spent += x
	return spent < 0.0001 and (is_zero_approx(moved) or still())


# AP spent from each pool this turn, less what walking took while standing still (Meander).
func _spent() -> PackedFloat64Array:
	var walking := still()
	var out := PackedFloat64Array()
	for i in mini(ap.size(), _ap_start.size()):
		out.append(_ap_start[i] - ap[i].amount - (_walk_ap[i] if walking and i < _walk_ap.size() else 0.0))
	return out


# Whether it's still technically standing still this turn, `extra` tiles on: no tiles walked, or no
# more than its Meander rank (switched on).
func still(extra := 0) -> bool:
	return steps + extra <= maxi(meander(), rest_move())


# How many tiles a turn it can walk while standing still (Meander, while on).
func meander() -> int:
	return roundi(stat(&"meander"))


# How many tiles a turn it can walk and still count as resting (the rest_move stat); still() takes the larger of this and Meander.
func rest_move() -> int:
	return roundi(stat(&"rest_move"))


# Whether it could still rest this turn, which is what a `rest` skill asks: it has spent no AP and walked no further than still() allows.
func rest_eligible() -> bool:
	return idle()


# Whether skill s (a `rest` one) is tapped: it has done something this turn that rules resting out. A skill without the tag never is.
func rest_tapped(s: Skill) -> bool:
	return &"rest" in skill_tags(s) and not rest_eligible()


# Whether it is committed to resting (a rest skill used) and s, a skill that isn't a rest one, would break it.
func rest_blocks(s: Skill) -> bool:
	return (resting or panicked()) and &"rest" not in skill_tags(s)


# Whether it is having a panic attack (the `panicked` status Anxiety.judge() puts on it): rest-locked like a committed rest, for turns on end.
func panicked() -> bool:
	return stat(&"panicked") > 0.0


# How many tiles off it sees an ally's rolls, its own among them (Self-evaluation; Battle.evaluators()).
func evaluates() -> int:
	return roundi(stat(&"evaluates"))


# Whether stepping onto ground t, `extra` tiles into a walk, leaves it untouched: standing still
# (Meander) there, at a rank no lower than the ground's level.
func passes_by(t: Terrain, extra: int) -> bool:
	return wards(t.level, extra)


# Whether standing still (Meander), `extra` tiles into a walk, wards off a tile effect of this level: the
# ground's (passes_by()) or what a tile makes it pay for moving (per_tile; Battle.travel()). `began`: the
# tiles it had walked before this walk, when it's already been paid for (steps).
func wards(level: int, extra: int, began := -1) -> bool:
	return (steps if began < 0 else began) + extra <= meander() and level <= meander()


# Pays for walking n tiles that took `cost` movement (its AP: pay_move()), counting them towards
# still(). Once it's walked further than standing still allows, what lasts until it moves ends (Hide).
func walked(n: int, cost: float) -> void:
	var before := ap.map(func(p: AP): return p.amount)
	moved += cost
	pay_move(cost)  # a forced walk (fear) that its AP can't cover goes anyway, paying what it has
	for i in mini(ap.size(), _walk_ap.size()):
		_walk_ap[i] += before[i] - ap[i].amount
	steps += n
	if not still():
		for e in timed.keys():
			if timed[e].until_move:
				timed.erase(e)
				altered()


# Energy back as its side's turn ends, by activity() - but never Power (powered()). Resting: (con mod + wis mod) / 2 a turn,
# rounded down (up while lucky), at least 1; below 0, a point every (1 - that) turns rested
# instead (-2: one every 3). Light activity: half as fast. Busy: none. All x Vigil.rest_mult(rest_efficiency()) (Wary, Hypervigilance: half), and a
# resting turn heals Vigil.rest_hp() (con mod) of max HP too. Returns the Energy it got back.
# Its reserves come back too (_recover_reserves()).
func recover() -> int:
	var k := rounded((mod(&"constitution") + mod(&"wisdom")) / 2.0)
	var rate := (float(maxi(k, 1)) if k >= 0 else 1.0 / (1 - k)) * Vigil.rest_mult(rest_efficiency())
	var how := activity()
	if how == &"rest" and hp > 0 and hp < max_hp:
		hp_rest += Vigil.rest_hp(mod(&"constitution")) * max_hp * Vigil.rest_mult(rest_efficiency())
		var back := floori(hp_rest + 0.0001)
		hp_rest -= back
		hp = mini(hp + back, max_hp)
	if how == &"rest" and full_resource():
		endurance = maxi(endurance, endurance_max())  # RE comes back only resting at full
	_recover_reserves(how, rate)
	if powered() or runs_on() is Reserve:
		return 0  # running on Mana or Stamina: its own Energy doesn't come back
	match how:
		&"rest":
			rest += rate
		&"light":
			rest += rate / 2.0
		_:
			return 0
	if energy >= usable_max(&"energy"):
		rest = 0.0
		return 0
	var whole := floori(rest + 0.0001)
	rest -= whole
	var was := energy
	energy += whole
	return energy - was


# Whether what it runs on is full: its Energy (Power), or the reserve standing in for it (runs_on()).
func full_resource() -> bool:
	var on: Variant = runs_on()
	if on is Reserve:
		return store(on) >= usable_max(on)
	return energy >= usable_max(&"energy")


# Reserves that come back at turn's end, by activity `how`: one with_energy (Stamina, Mana) at Energy's
# rate (light activity half), plus its rest_rank x the rank of the passive giving or opening it on a
# resting turn (Stamina 2 x rank), and its steady share of that on any other turn (Mana: half) - while
# it spends from it (switched off, nothing) - whether or not
# Energy is full or Power; one that builds (Focus) its share of its max, rounded up, only on a resting
# turn (a channeler isn't resting: activity()).
func _recover_reserves(how: StringName, rate: float) -> void:
	var all := pools()
	for r in all:
		var v := view(r)
		if v.with_energy:
			var bonus := v.rest_rank * giver_rank(r) * (1.0 if how == &"rest" else v.steady)
			if not spends(r) or store(r) >= usable_max(r) or (how == &"busy" and bonus <= 0.0):
				reserve_rest[r] = 0.0
				continue
			var got: float = reserve_rest.get(r, 0.0) + {&"rest": rate, &"light": rate / 2.0}.get(how, 0.0) + bonus
			var whole := floori(got + 0.0001)
			reserve_rest[r] = got - whole
			set_store(r, store(r) + whole)
		if v.builds > 0.0 and how == &"rest":
			set_store(r, store(r) + ceili(v.builds * all[r] - 0.0001))


# The highest rank of its passives giving or opening reserve r (Stamina's rank, Mana's), 0 if none.
func giver_rank(r: Reserve) -> int:
	var best := 0
	for x in slots:
		if (x.skill.reserve == r or x.skill.opens == r) and x.skill.passive and equipped(x.skill):
			best = maxi(best, mods(x.skill).irank(x.rank, &"rank_impact"))  # as its modifiers read it, as pools() does
	return best


# What refresh() hands out: every pool together.
func full_ap() -> float:
	return _pools().reduce(func(sum: float, p: AP): return sum + (p.amount if _spendable(p) else 0.0), 0.0)


# General, then dex (moving only), then wis (skills only); negative mods cut the general pool. Heavy
# armor drags the dex and wis pools (armor_drag()); move_ap and skill_ap add to them (Aethendine,
# Ignauldron, Invigorating Bracing).
# Haste: ap adds that fraction to the general and wis pools, dex_ap to the dex pool.
func _pools(penalised := true) -> Array[AP]:
	var dex := mod(&"dexterity")
	var wis := mod(&"wisdom")
	var more := 1.0 + stat(&"ap")
	var opening := stat(&"opening_ap") if turns_taken <= 1 else 0.0  # a Dagger, on its first turn
	var moving := maxf(maxi(dex, 0) * (1.0 + stat(&"dex_ap")) - armor_drag(&"move") + stat(&"move_ap") + _pet_ap(), 0.0)
	var casting := maxf(maxi(wis, 0) * more - armor_drag(&"skill") + stat(&"skill_ap"), 0.0)
	var out: Array[AP] = [AP.new(maxf((BASE_AP + mini(dex, 0) + mini(wis, 0)) * (more + opening) + maxf(stat(&"base_ap"), 0.0), 0.0)),
			AP.new(moving, &"move"), AP.new(casting, &"skill")]
	var con := stat(&"con_ap")
	if con > 0.0:
		var t := ApTuning.current()
		out.append(AP.new(con * (t.con_flat + t.con_per_mod * maxi(mod(&"constitution"), 0)), AP.CON))
	if penalised:  # what refresh() would dock (its own Con AP only: allies' Load Bearing isn't looked for here)
		var lost := ap_penalty()
		for p in out:
			if p.only == AP.CON:
				var took := minf(lost, p.amount)
				p.amount -= took
				lost -= took
		out[0].amount = maxf(out[0].amount - lost, 0.0)
	return out


# The dex AP its keeper's pet_ap gives it (Friendship Disc): on its first turn, and as a turn opens after it landed an attack on a foe the turn before.
func _pet_ap() -> float:
	if keeper == null or not is_instance_valid(keeper) or not keeper.lends(&"pet_ap") or not (turns_taken <= 1 or landed_turn == turns_taken - 1):
		return 0.0
	return maxf(keeper.stat(&"pet_ap"), 0.0)


# What its stats take off its general AP each turn (a base_ap below 0: Interdict), docked as its turn opens (refresh()).
func ap_penalty() -> float:
	return maxf(-stat(&"base_ap"), 0.0)


# THE AP penalty path: everything that takes AP off a unit by an effect, not by its spending it (Winded, Sprint's debt, Interdict's
# base_ap) comes off through here. Its own Con AP takes it first, then others' (the docking signal: Load Bearing), and what's
# left is the loss, from its general AP. Returns that loss.
func dock_ap(n: float) -> float:
	if n <= 0.0:
		return 0.0
	var d := {left = n - absorb_ap(n)}
	if d.left > 0.0:
		docking.emit(self, d)
	var lost := minf(maxf(d.left, 0.0), ap_for(&""))
	pay(lost, &"")
	return lost


# Its Con AP takes up to n of a penalty, and goes down by it: returns what it took.
func absorb_ap(n: float) -> float:
	var took := 0.0
	for p in ap:
		if p.only == AP.CON:
			var t := minf(p.amount, n - took)
			p.amount -= t
			took += t
	altered()
	return took


# Whether AP pool p can pay for anything it's asked (Con AP can't, but for walking with Endurance Runner: it is kept to take penalties).
func _spendable(p: AP) -> bool:
	return p.only != AP.CON or _walks(p)


# Whether pool p may pay for walking: it has a price (MoveTuning.efficiency), and a pool beyond dex and base AP is one a stat opens (movement_ap, by its tags).
func _walks(p: AP) -> bool:
	return MoveTuning.current().efficiency.has(p.only) and (p.only in [&"", &"move"] or stat(&"movement_ap", [p.only] as Array[StringName]) > 0.0)


# What armor takes off its dex (pool &"move") or wis (&"skill") AP each turn: heavy armor its rank less
# its con mod (dex) or str mod (wis) - a negative mod makes it worse - medium armor half that; never
# below 0. None from armor that eases that pool (Item.eases) on a wearer with that mod at SUFFICIENT
# or more. Light armor takes nothing. What it wears in the slots its skills give (plates()) drags the same, each
# worked out alone and all added up.
func armor_drag(pool: StringName) -> float:
	var sum := _drag_of(armor, pool)
	for pair in plates():  # armor in its other slots drags in full, on top: harder to overcome
		sum += _drag_of(pair[1], pool)
	return sum


func _drag_of(item: Item, pool: StringName) -> float:
	if not item or item.weight_class() not in [&"heavy", &"medium"]:
		return 0.0
	var m := mod(&"constitution" if pool == &"move" else &"strength")
	if item.eases == (&"dexterity" if pool == &"move" else &"wisdom") and m >= SUFFICIENT:
		return 0.0
	return maxf((item.ranked() - m) / (2.0 if item.weight_class() == &"medium" else 1.0), 0.0)


# Wearing armor to some effect: armor that sets Defense, whose requirement it meets. Bracing passives
# work only then (check_bonus(); Effect.armored).
func armored() -> bool:
	return armor != null and armor.sets_defense() and can_wear(armor)


# What it adds to a check in stat s, as `kind` (offensive or defensive): its mod (stand-ins by `tags`)
# plus what its bracing gives (check_bonus()). The usual bonus of one side of a Check.
func check_mod(s: StringName, kind: StringName, tags: Array[StringName] = []) -> int:
	return mod(s, tags) + check_bonus(s, kind, tags)


# What its bracing passives add to a check in stat s (offensive or defensive; mental: int, wis, cha):
# each that matches its armor's weight, stat and kind adds its armor's rank (x the passive's share),
# up to the passive's rank (Agility, Balanced, Vanguard, Combat, Meditative, Invigorating Bracing).
# Plain check effects (Turtle Tactics) add theirs, armor or not.
# A check effect with per_mod adds its holder's mod in that stat instead (never below 0, up to the passive's rank): one stat
# adds to checks of another, the one hook (Journeyman's Physical Intelligence and Muscle Memory).
# A `check` effect with tags counts only for checks carrying one (the check tag seam: a check that
# taps carries `taps`, an execute's carries `execute`, so one effect can help with every such check).
func check_bonus(s: StringName, kind: StringName, tags: Array[StringName] = []) -> int:
	var w := armor.weight_class() if armored() else &""
	var total := Partners.bonded(self) if s == &"wisdom" and kind == &"defensive" else 0  # a pet and its keeper steady each other (Bond)
	var t := Tags.expand(tags) if not tags.is_empty() else ([] as Array[StringName])
	for pair in _effects():
		var e: Effect = pair[0]
		if e.stat == "frail":  # rungs harder against effects carrying its tags, on its defensive checks, whatever the stat
			if kind == &"defensive" and e.tags.any(func(x): return x in t):
				total -= roundi(e.amount * (pair[1] if e.per_rank else 1) * pair[2] * CheckTuning.rung())
			continue
		if e.stat not in ["brace", "check"] or (e.kind and e.kind != kind):
			continue
		if e.stat == "check" and not e.tags.is_empty() and not e.tags.any(func(x): return x in t):
			continue
		if not (s in e.checks or (&"mental" in e.checks and s in MENTAL) or (e.stat == "check" and e.checks.is_empty()) or e.checks.any(func(w): return Hybrid.covers(w, s))):
			continue
		if e.stat == "check" and e.per_mod:  # one stat's mod adds to another's checks, up to the rank (Physical Intelligence: int to str; Muscle Memory: wis to str)
			total += roundi(e.amount * clampi(mod(e.per_mod, tags), 0, pair[1]) * pair[2])
		elif e.stat == "check":
			total += roundi(e.amount * (pair[1] if e.per_rank else 1) * pair[2])
		elif armored() and (e.tags.is_empty() or w in e.tags):
			total += mini(floori(armor.ranked() * e.amount), pair[1])
	return total


# Its best defensive bracing over its stats: what a last stand, which goes by every stat at once, takes.
func best_defensive_bonus() -> int:
	var best := 0
	for s in [&"strength", &"dexterity", &"constitution", &"intelligence", &"wisdom", &"charisma"]:
		best = maxi(best, check_bonus(s, &"defensive"))
	return best


# Gives back `share` of its last payment for s (pay_for()): the AP to its general pool, the cost to what
# paid it. A refund, not a recovery: no RE spent (Poach's and Slam Jam's discounts). Returns the cost back.
func refund(s: Skill, share: float) -> int:
	if share <= 0.0 or paid_for != s:
		return 0
	var fund: Variant = paid_with
	if not ap.is_empty():
		ap[0].amount += paid_ap * share
		altered()
	var n := floori(cost_from(s, fund, paid_cut) * share + 0.0001)
	if fund is Reserve:
		set_store(fund, store(fund) + n)
	else:
		energy += n
	return n


# Bloodied: half its HP or less, as an execute measures it (execute_share(): whole while hale). Poach.
func bloodied() -> bool:
	return execute_share() <= 0.5


# Gets n AP back into its general pool, up to what that pool started the turn with (Renew).
# Returns what it got.
# `pool` names another (&"move": its dex AP, &"skill": its wis AP; the regain stat's dex or wis tag; Charge!).
func regain(n: float, pool := &"") -> float:
	var i := ap.find_custom(func(p: AP): return p.only == pool)
	if n <= 0.0 or i < 0 or i >= _ap_start.size():
		return 0.0
	var got := clampf(_ap_start[i] - ap[i].amount, 0.0, n)
	ap[i].amount += got
	altered()
	return got


func ap_left() -> float:
	return ap.reduce(func(sum: float, p: AP): return sum + (p.amount if _spendable(p) else 0.0), 0.0)


# Its AP by what pays: {&"skill": [left, started with], &"": [...] (the general pool), &"move": [...]} - the unit card's segmented
# bar. Pools it gained mid-turn (stride()) start with what they hold.
func ap_split() -> Dictionary:
	var out := {&"skill": [0.0, 0.0], &"": [0.0, 0.0], &"move": [0.0, 0.0]}
	for i in ap.size():
		var pair: Array = out.get_or_add(ap[i].only, [0.0, 0.0])
		pair[0] += ap[i].amount
		pair[1] += _ap_start[i] if i < _ap_start.size() else ap[i].amount
	return out


# The share of its turn's AP it has left: 1 as its turn starts (or with none to spend), 0 spent.
func ap_share() -> float:
	var start := 0.0
	for i in _ap_start.size():
		if i >= ap.size() or _spendable(ap[i]):
			start += _ap_start[i]
	return clampf(ap_left() / start, 0.0, 1.0) if start > 0.0001 else 1.0


# Gains n tiles of movement this turn: the dex AP that walks n plain tiles (Move).
func stride(n: float) -> void:
	var price := move_price(AP.new(0.0, &"move"))
	if price < INF:
		ap.append(AP.new(n * price, &"move"))
		altered()


# --- Walking is paid in AP only (MoveTuning): move_left() is the one count of the tiles its pools buy, for the walk, the AI and the HUD.

# How fast it walks against the norm: its pace (the movement stat: Haste, Soaked, Floaty) over MoveTuning.pace_norm. Each step's AP is divided by it.
func move_rate() -> float:
	return maxf(stat(&"movement"), 0.0) / MoveTuning.current().pace_norm


# AP a point of movement costs from pool p: its efficiency (MoveTuning.efficiency) over move_rate(); INF where it can't pay (wis AP, or no pace).
func move_price(p: AP, rate := -1.0) -> float:
	var e: float = MoveTuning.current().efficiency.get(p.only, -1.0)
	if rate < 0.0:
		rate = move_rate()
	return INF if e < 0.0 or rate < 0.0001 or not _walks(p) else e / rate


# The pools of `list` that can pay for walking, the cheapest first (dex AP, then the shared base).
func move_pools(list: Array[AP] = ap) -> Array[AP]:
	var fx := MoveTuning.current().efficiency
	var keyed := []
	for i in list.size():
		if _walks(list[i]):
			keyed.append([fx[list[i].only], i])
	keyed.sort()
	var out: Array[AP] = []
	for k in keyed:
		out.append(list[k[1]])
	return out


# Movement points `list`'s pools buy: each pool's AP over what a point costs from it (the order they pay in makes no difference to the sum).
func tiles_for(list: Array[AP]) -> float:
	var fx := MoveTuning.current().efficiency
	var rate := move_rate()
	var sum := 0.0
	if rate < 0.0001:
		return sum
	for p in list:
		var e: float = fx.get(p.only, -1.0)
		if e >= 0.0 and p.amount > 0.0 and _walks(p):
			sum += p.amount * rate / e
	return sum


# The movement points its dex AP still buys: the cheap ones. Past them a step draws on the shared AP at its dearer rate (MoveTuning.efficiency),
# which the HUD shows as a darker walk line and darker reachable tiles (HUD.dearer()).
func cheap_moves() -> float:
	var dex: Array[AP] = []
	for p in ap:
		if p.only == &"move":
			dex.append(p)
	return tiles_for(dex)


# What it can still walk this turn, in movement points (a plain tile is 1): what its AP buys.
func move_left() -> float:
	return tiles_for(ap)


# What a turn's fresh pools would buy it (walk_range() of a unit that hasn't walked or acted): how far a planner reckons another unit walks.
func walk_range() -> float:
	var kept: Variant = held(&"walk_range")
	if kept == null:
		kept = tiles_for(_pools())
		hold(&"walk_range", kept)
	return kept


# What a turn's base AP buys at pace `pace` (a read of a foe's movement stat): the tiles a planner guesses it walks.
static func pace_range(pace: float) -> float:
	var t := MoveTuning.current()
	return BASE_AP / t.efficiency.get(&"", 1.0) * maxf(pace, 0.0) / t.pace_norm


# Whether, after paying `cost` AP for `use` and gaining n tiles of movement (a stretch: Move), it could walk `gap` movement points and
# then pay `blow` AP for `blow_use`: its pools tried on a copy, as the real ones would pay (AI._stretch()).
func can_stretch(use: StringName, cost: float, n: float, gap: float, blow: float, blow_use: StringName) -> bool:
	var real := ap
	var copy: Array[AP] = []
	for p in real:
		copy.append(AP.new(p.amount, p.only))
	ap = copy
	altered()
	var fits := pay(cost, use)
	if fits:
		stride(n)
		fits = gap <= move_left() + 0.0001
		if fits:
			pay_move(gap)
			fits = ap_for(blow_use) >= blow - 0.0001
	ap = real
	altered()
	return fits


# The AP that walking `mp` movement points takes from each kind of pool (AP.only -> AP), cheapest first; short where its pools run out.
func move_draw(mp: float) -> Dictionary:
	var out := {}
	var rate := move_rate()
	for p in move_pools():
		var price := move_price(p, rate)
		if mp <= 0.0 or price == INF:
			continue
		var take := minf(p.amount, mp * price)
		out[p.only] = out.get(p.only, 0.0) + take
		mp -= take / price
	return out


# Pays AP for walking `mp` movement points: the cheapest pools first, as far as they go.
func pay_move(mp: float) -> void:
	var rate := move_rate()
	for p in move_pools():
		var price := move_price(p, rate)
		if mp <= 0.0 or price == INF:
			continue
		var take := minf(p.amount, mp * price)
		p.amount -= take
		mp -= take / price
	altered()


# AP available for a use (&"move" or &"skill").
func ap_for(use: StringName) -> float:
	var sum := 0.0
	for p in ap:
		if p.only == use or p.only == &"":
			sum += p.amount
	return sum


# Pays AP for a use, draining pools reserved for it before general ones.
func pay(n: float, use: StringName) -> bool:
	if n > ap_for(use) + 0.0001:
		return false
	for p in ap.filter(func(x: AP): return x.only == use) + ap.filter(func(x: AP): return x.only == &""):
		var take := minf(p.amount, n)
		p.amount -= take
		n -= take
	altered()
	return true


# Puts an effect on this unit for some of its faction's turns. Re-applying refreshes the timer
# (keeping the higher rank) rather than stacking.
# Forgotten (Effects/forgotten.tres, Brain Drain): the stat is on it, so it has lost its memories (the tag).
func forgotten() -> bool:
	return stat(&"forgotten") > 0.0


# Say so once as it loses its memories or gets them back: `forgetting` (afflict() and tick() call it).
func sync_forgotten() -> void:
	var now := forgotten()
	if now != _forgot:
		_forgot = now
		forgetting.emit(self, now)


func afflict(e: Effect, turns: int, at_rank := 1, source: Variant = null) -> Applied:
	changed()
	if e.stat == "seal":  # a lock on a pool, held by `source` (seal()): not a timed effect, so each seal stacks
		var id: StringName = e.tags.filter(func(t): return t != DEBT_TAG).front() if e.tags.any(func(t): return t != DEBT_TAG) else &"energy"
		var pool: Variant = &"energy" if id == &"energy" else (power_pool() if id == POWER else pools().keys().filter(func(r: Reserve): return pool_id(r) == id).front())  # power: whichever pool its Power is (power_pool())
		if pool != null:
			var n := e.amount * (at_rank if e.per_rank else 1)
			seal(pool, 0 if e.op == "mul" else roundi(n), source, n if e.op == "mul" else 0.0, DEBT_TAG in e.tags)
		return Applied.new(0, at_rank)
	if e.stat == "regain":  # instant: AP back to the pool it's tagged with, and nothing stays on
		regain(e.amount * (at_rank if e.per_rank else 1), {&"dex": &"move", &"wis": &"skill"}.get(e.tags[0] if not e.tags.is_empty() else &"", &""))
		return Applied.new(0, at_rank)
	_felt(e, at_rank, turns, e not in timed)  # a folk figure cheers a buff, winces at a debuff (FolkReact): looks only
	if e.helps() < 0:
		_log_harm({effect = e, turns = turns, rank = at_rank})
	var r := maxi(at_rank, timed[e].rank) if e in timed else at_rank
	timed[e] = Applied.new(turns, r)
	altered()
	if e.stat == "forgotten":
		sync_forgotten()
	if e.stat in ["level", "disarm"]:
		_arrange()  # its slots follow (a disarmed weapon's granted slots are gone)
	if e.stat in ["level", "disarm", "constitution", "hardy"]:
		refit()  # and its max HP
	_ability_check()  # stunned, winded ...: its arms' will (FolkArms)
	return timed[e]


# Switches s off for some of its turns (Brainfog); a pillar skill takes every pillar skill with it.
# A curse's (Brainfog) slots quiver; others only dim. `by`: who disables it, if anyone. Its listeners
# have their say first (disabling: Coyote Scepter lengthens it); while it postpones (the postpone stat:
# Coyote Charm) the disabling is held, not counting down, and lands as that ends (release()).
func disable(s: Skill, turns: int, curse := false, by: Unit = null, src: Skill = null) -> void:
	if (slot_cost(s) == 0 and tome_of(s) == null) or s.tagged(&"core"):
		return  # what it is can't be switched off (Starkind; a Core skill: Marching Orders); only traits_suppressed() does. A tome's skill can (disable_order())
	var d := {skills = pillars() if s.pillar() else [s] as Array[Skill], turns = turns, curse = curse, by = by}
	disabling.emit(self, d)
	for x: Skill in d.skills:
		if postponing():
			var was: Array = postponed.get(x, [0, false])
			postponed[x] = [maxi(was[0], d.turns), was[1] or d.curse]
			continue
		disabled[x] = maxi(disabled.get(x, 0), d.turns)
		altered()
		if src:
			disabled_by[x] = src
		if d.curse:
			cursed[x] = true
	sync_alt_bar()


# It holds disablings off for now (the postpone stat: Coyote Charm): they and its curse debuffs wait.
func postponing() -> bool:
	return Unit.postponing_in(timed.keys())


# Whether those statuses (a Read's effects, as afflicted() reads them) hold disablings off.
static func postponing_in(effects: Array) -> bool:
	return effects.any(func(e: Effect): return e.stat == "postpone")


# What it postponed lands, once nothing postpones it any longer (tick(), Battle._strip()): each disabling for
# its full turns.
func release() -> void:
	if postponing():
		return
	for x in postponed:
		disabled[x] = maxi(disabled.get(x, 0), postponed[x][0])
		altered()
		if postponed[x][1]:
			cursed[x] = true
	postponed.clear()


# Its pillar skills: those its build stands on (Powerful), easiest to disable - one goes, all go.
func pillars() -> Array[Skill]:
	var out: Array[Skill] = []
	for x in slots:
		if x.skill.pillar():
			out.append(x.skill)
	return out


# Its skills in the slots a disabling skill reaches, right to left, a slot at a time (each an
# Array[Skill]): its pillar skills first, as one - they sit in its last sure slots; Foundations (a kind
# of pillar: Generalist) sit rank / 2 slots further in, unless plain pillars go first and take them along - then
# what's on its hotbar from the last slot back (always-on passives fill it from the bottom). Rule (F189: "anything that imposes a
# condition as a punishment has high priority over anything elective unless very specific: pillar skills get disabled first"): pillars,
# then the always-on passives (what the build imposes), then the elective, right to left, with a Skill Tome's skills at the ends it sits at. Skills it hasn't
# equipped don't work, so aren't reached; skills already disabled are skipped.
func disable_order() -> Array[Array]:
	var out: Array[Array] = []
	var seen := {}
	var group := func(list: Array[Skill]) -> void:
		var fresh: Array[Skill] = []
		for s in list:
			if s and (slot_cost(s) > 0 or tome_of(s) != null) and not s.tagged(&"core") and s not in seen and s not in disabled and s not in postponed and rank(s) > 0:
				seen[s] = true
				fresh.append(s)
		if not fresh.is_empty():
			out.append(fresh)
	var foundations_only := pillars().all(func(x: Skill): return x.foundation())
	if not foundations_only:
		group.call(pillars())  # Foundations go with plain pillars
	else:
		for x in pillars():
			seen[x] = true  # placed below, not among the passives
	var rest: Array[Skill] = []
	for i in range(hotbar.size() - 1, -1, -1):
		rest.append(hotbar[i])
	var imposed := rest.filter(func(s: Skill): return s and s.passive and not s.toggle)  # a condition on the build, not a choice: before the elective
	var elective := rest.filter(func(s: Skill): return not (s and s.passive and not s.toggle))
	var tomes: Array[Skill] = []  # a Skill Tome's skills sit past the bar: a weapon's as its leftmost (last reached), a trinket's as its rightmost (first)
	tomes.assign(traits().filter(func(s: Skill): return tome_of(s) != null))
	for s in imposed:
		group.call([s] as Array[Skill])
	for s in tomes.filter(func(x: Skill): return tome_place(x) == 0):
		group.call([s] as Array[Skill])  # (a tome's always-on passive)
	for s in tomes.filter(func(x: Skill): return tome_place(x) > 0):
		group.call([s] as Array[Skill])
	for s in elective:
		group.call([s] as Array[Skill])
	for s in tomes.filter(func(x: Skill): return tome_place(x) < 0):
		group.call([s] as Array[Skill])
	var deep: Array[Skill] = []
	if foundations_only:
		deep.assign(pillars().filter(func(x: Skill): return x not in disabled and rank(x) > 0))
	if not deep.is_empty():  # rank / 2 slots in from the right: harder to reach
		out.insert(mini(deep.map(func(x: Skill): return base_rank(x)).max() / 2, out.size()), deep)
	return out


# What a slot of disable_order() adds to the check against disabling it: its skill's rank, or for
# the pillar skills (one slot), their median rank; each with its modifiers' check shift (Density's
# makes a dense skill easier to overcome, Diluted's harder: Modifiers.check).
func slot_weight(group: Array) -> int:
	var ranks := group.map(func(s: Skill): return rank(s) + mods(s).check)
	ranks.sort()
	var n := ranks.size()
	if n == 0:
		return 0
	return ranks[n / 2] if n % 2 else roundi((ranks[n / 2 - 1] + ranks[n / 2]) / 2.0)


# End of this unit's faction turn: timed effects count down, and so do disabled skills. One that fades loses a rank instead
# of ending, a turn at a time; one lasting until it moves (with no turns set), or until something
# ends it (lasting), doesn't count down; nor, while it postpones (Coyote Charm), its curse debuffs. The
# postponing over, what it held lands (release()).
func tick() -> void:
	var holding := postponing()
	var changed := false  # something ended or fell a rank: the bar and the stats are refitted (below), else they stand as they were
	for s in disabled.keys():
		disabled[s] -= 1
		if disabled[s] <= 0:
			disabled.erase(s)
			altered()
			disabled_by.erase(s)
			cursed.erase(s)
			changed = true
	prune_seals()
	if illusory > 0:
		illusory_turns -= 1
		if illusory_turns <= 0:
			mend_illusory(illusory)  # a mind's wound fades whole
			changed = true
	var oc: Applied = timed.get(OVERCHARGE)
	if oc and oc.turns <= oc.total:  # Overcharge: what's left / turns left, rounded up - none on a turn that doesn't count
		overcharge -= ceili(overcharge / float(maxi(oc.turns, 1)))
	for e in timed.keys():
		var a := timed[e]
		if a.lasting or (a.until_move and a.turns == 0) or (holding and &"curse" in e.bears and e.helps() < 0):
			continue
		a.turns -= 1
		if a.turns > 0:
			continue
		changed = true
		if a.fades and a.rank > 1:
			a.rank -= 1
			a.turns = 1
			altered()
		else:
			timed.erase(e)
			altered()
	if OVERCHARGE not in timed:
		overcharge = 0
	sync_forgotten()
	changed = changed or not postponed.is_empty()
	release()
	sync_alt_bar()
	if changed:
		_arrange()  # a level effect may have ended
		refit()  # or Asphyxia fallen a stack


# On the field: standing, or Downed (down but not out, at 0 HP or below).
func is_alive() -> bool:
	return hp > 0 or dbno != null or deferred > 0 or staying


# How whole an execute takes it to be: HP left / max HP - or 1, full, while something makes it hale
# (Intervention's Bless). Every execute reads this (Battle.executed(), Battle.last_stand(), Luun's Smite).
func execute_share() -> float:
	return 1.0 if stat(&"hale") > 0.0 else float(hp) / maxi(max_hp, 1)


# The tags a moment of its own state lends what's asked of it: downed while Downed - an effect tagged
# downed counts only then (Bless's regen; Unit.stat()'s tag filter).
func state_tags() -> Array[StringName]:
	var out: Array[StringName] = []
	if dbno:
		out.append(&"downed")
	return out


# Under something that takes away all its actions: a helpless effect (Stunned), sleep, or Downed
# without the will to fight on (Tenacity; Downed.acts). The source; whether it stops it is stopped().
func helpless() -> bool:
	begin_read()  # a few stats of one unit: its effects found once (nothing changes meanwhile)
	var out := stat(&"helpless") > 0.0 or asleep() or (dbno != null and not dbno.rule.acts)
	end_read()
	return out


# Helpless with nothing letting it act: a permit (the mindless stat: Mindless Fury) lets it take that
# many skill uses a turn anyway; spent, it's stopped too. It can't act, move or take orders.
func stopped() -> bool:
	begin_read()
	var out: bool = helpless() and tally.get(FURY, 0) >= roundi(stat(&"mindless"))
	end_read()
	return out


# Disturbed (Effects/disturbed.tres, Disturbance; a trait may hold it with no end): it can't be commanded or
# issue commands, and takes its turn on its own, by its behaviour, on whichever side it is. Read from the
# disturbed stat, so any status, property or item may lend it (Command.could_order(), Command.idle(), HUD.autopilot()).
func disturbed() -> bool:
	return stat(&"disturbed") > 0.0


# Wary (Effects/wary.tres, the Wary check: Battle._wary_check(); Paranoia): alert to a hidden presence, it can't be
# ambushed (Battle.ambushes()) and rests half as well (recover()). Read from the wary stat: any status, property or item may lend it.
func wary() -> bool:
	return stat(&"wary") > 0.0


# The Rest Efficiency stat (a user's name), Wary's price (Vigil.tuning().wary_rest) in it: how well it recovers resting (recover()).
func rest_efficiency() -> float:
	return stat(&"rest_efficiency") + (Vigil.tuning().wary_rest if wary() else 0.0)


# At or above `at` hypervigilance (Vigil.PROOF, HOSTILE, DISTRUST): its perks are parameters, not a switch.
func vigilant(at: float) -> bool:
	return stat(&"hypervigilance") >= at


# Restless Dead ??: undead and Disturbed, from any source of either. It attacks the nearest living unit it sees
# (AI._restless(), Read.dead_eye), its own side first on ties; losing Disturbed lays it to rest (Scripts/Undead.gd).
func restless() -> bool:
	if reading > 0:
		return disturbed() and has_tag(&"undead")  # (in a stretch the stat is held: a lookup, the tag a search of its bar)
	return has_tag(&"undead") and disturbed()  # (the tag first: far fewer are undead than the stat's effects cost to find)


# Whether it still has its reactions: it can dodge (Battle.evade()), guard behind a shield (guarding())
# and obstruct (Battle.obstruction()). Lost to Jam (the jammed stat) and to being stopped(): helpless,
# it does none of these. Watching isn't one of them: a helpless unit still sees (Battle._watch()).
func reacts() -> bool:
	begin_read()
	var out := stat(&"jammed") <= 0.0 and not stopped()
	end_read()
	return out


# Tapped, as far as the unit itself can tell: out of AP, or stopped(). Never stored or cleansed: it
# lifts the moment its cause does (Stunned healed or cleansed, AP back). Command.tapped() adds the
# leader's caps; that's the one the HUD and orders read.
func tapped() -> bool:
	return ap_left() <= 0.001 or stopped()


# Acting in a reduced capacity: where it would be tapped, a permit lets it act - helpless under
# Mindless Fury (its mental stats count as 1), or ordered past the caps as a Drone (its mental mods
# capped at + its Drone rank). mod() applies the cost; the HUD drains it to half colour.
func reduced() -> bool:
	return overdriven or (helpless() and not stopped())


func _count_fury() -> void:
	if helpless():
		tally[FURY] = tally.get(FURY, 0) + 1  # a skill use under Mindless Fury


func asleep() -> bool:
	return stat(&"sleep") > 0.0


func wake() -> void:
	for e in timed.keys():
		if e.stat == "sleep":
			timed.erase(e)
			altered()
	if doll is UvDoll and sprite:
		FolkFx.stop(sprite)  # its sleepy emote ends


# [effect, rank, strength] for every passive (that's on), timed effect, effect of the ground it stands
# on, and effect of its items. A timed effect the unit's own passives already give doesn't count twice (Stonegift on a
# Stoneskin golem), nor does one `viewer` saw through.
# What it carries that bears stat s as [effect, rank, strength]: passives, statuses, ground, items (the effects stat() sums,
# for a rule that reads each one's own tags: Battle._prime()).
func effects_of(s: StringName) -> Array:
	return _effects().filter(func(p): return p[0].stat == s)


func _effects(viewer: Unit = null) -> Array:
	if reading > 0:
		return _held_fx(viewer).all
	return _gather_effects(viewer)


# While a read is under way, or any other stretch that changes no one's effects (begin_read()/end_read(): reading > 0),
# what _effects() found for each viewer (null: none), kept for the stretch's length with its effects listed by stat
# (_stat_fx()): a read changes no one's effects, and asks for the same few units' stats dozens of times. It holds only
# while the unit stands where it was (a planning step on another tile, Battle.standing(), has other ground's effects),
# and it is dropped as the outermost stretch begins (_epoch), so nothing carries from one to the next.
var _fx := {}  # viewer -> {all: [effect, rank, strength]..., by: {stat: the same, of that stat}, vals: {what held() keeps}}
var _fx_epoch := -1
var _fx_at: Variant
var _fx_ground: Terrain
var _fx_steady: Variant
var _fx_bar := 0  # hotbar.hash() `_fx` was found for, checked only while _filling
var _fx_old := {}  # the stretch's cache for the bar before that (a window of two: _held_fx()), and its hash
var _fx_old_bar := 0
static var reading := 0
static var _epoch := 0
static var verify_fx := false  # tests: a carried cache is checked against a fresh find, and fx_stale counts the ones that differ (_carry_fx())
static var fx_stale := 0
var _fx_keep: Variant  # _fx_key() as `_fx` and `_lend` were found: a later stretch whose key is the same keeps them (_carry_fx()) rather than finding them again
var _key_epoch := -1  # the stretch _key_kept was worked out in
var _key_kept: Array


# Everything its effects are found from that is not itself an effect (_gather_effects(), _on_passives(), lends()): the entries' ranks and switches
# (Slot.version), the bar, level and points, what it wears, its timed effects as they stand, its base stats. Where it stands is checked apart
# (_held_fx()). The same key as last time means the same effects. Worked out once a stretch.
func _fx_key() -> Array:
	if _key_epoch == _epoch and not _filling:
		return _key_kept
	var k := [Slot.version, hotbar.hash(), level, skill_points, extra_slots, purchases.hash(), disabled.hash(), leaned.size(), waived.hash(), learned.hash(), innate.hash(), _role_slots.hash(), plating.hash(), respec.hash(), bio, form, strength, dexterity, constitution, intelligence, wisdom, charisma, weapon_rank(), armor, trinket, wielding()]
	for it in [wielding(), armor, trinket]:
		k.append(it.ranked() if it else 0)
	for e in timed:
		var a: Applied = timed[e]
		k.append_array([e, a.rank, a.strength(e), a.known_to.size()])
	_key_kept = k
	_key_epoch = _epoch
	return k


# A stretch with the key the cache was found at: the effects it holds stand; the values worked out from them and the rest of the unit go.
func _carry_fx() -> void:
	_fx_old = {}
	var anyone: Variant = _fx.get(null)
	for v in _fx.keys():
		if v != null and not is_instance_valid(v):  # (a viewer that has left the fight)
			_fx.erase(v)
			continue
		var h: Dictionary = _fx[v]
		if v != null and is_same(h, anyone):
			continue  # (a viewer that saw through nothing shares anyone's: carried with it)
		var ps: Variant = h.vals.get(&"on_passives")
		h.vals = {&"on_passives": ps} if ps != null else {}
	if verify_fx:
		_verify_fx()


# (Tests) The carried cache against what a fresh find gives.
func _verify_fx() -> void:
	var was := reading
	reading = 0  # (uncached: _effects() gathers, on_passives asks)
	for v in _fx:
		var h: Dictionary = _fx[v]
		var ps: Array[Slot] = _on_passives()
		var fresh := _gather_effects(v, ps)
		if fresh != h.all or (v == null and ps != h.vals[&"on_passives"]):
			fx_stale += 1
			print("STALE effects of %s (viewer %s): %d held, %d fresh [%s]" % [name, v.name if v else "-", h.all.size(), fresh.size(), " < ".join(get_stack().slice(1, 9).map(func(f): return "%s:%d" % [f.function, f.line]))])
	reading = was


# What was worked out about it this stretch (held()) goes, its effects stand: a change that touches only what is held on it and on
# the planners' reads of it (suspicion: Battle._doubt_changed()), where Unit.changed() would have every unit's found again. In a
# stretch a change ends (a turn's, an action's) only, as changed().
func forget() -> void:
	if reading > 0 and reading <= _turn_level and _fx_epoch == _epoch:
		_carry_fx()
		if verify_fx:
			_fx_stamp = _stamp()


# (Tests, verify) What a unit's held values are worked out from, as it stands; in a cast's stretch (hold_action()), a cache found again
# with the stamp moved is a change that called neither changed() nor altered(): counted in fx_stale.
func _stamp() -> Array:
	var ke := _key_epoch
	var kk := _key_kept
	_key_epoch = -2
	var k := _fx_key()
	_key_epoch = ke
	_key_kept = kk
	return [hp, max_hp, energy, overcharge, stores.hash(), k, suspicion.hash(), assumed.hash(), ap.map(func(p: AP): return p.amount), unease, rested_turns, uses_turn, dbno != null, ambush_rolls, memories.size(), wrongs.hash(), ground.hash(), resting]


var _fx_stamp: Array  # (verify) _stamp() as the held values were begun


func _verify_stamp() -> void:
	var now := _stamp()
	if now == _fx_stamp:
		return
	fx_stale += 1
	if fx_stale <= 60:
		var diff := []
		for i in now.size():
			if now[i] != _fx_stamp[i]:
				diff.append(i)
				if i == 5:
					for j in now[5].size():
						if j >= _fx_stamp[5].size() or now[5][j] != _fx_stamp[5][j]:
							diff.append("k%d" % j)
		var st := get_stack()
		var tests := st.filter(func(f): return String(f.source).ends_with("_test.gd")).map(func(f): return "%s" % f.function)
		print("STALE held of %s: stamp fields %s changed without changed() at %s [%s]" % [name, diff, " < ".join(st.slice(2, 12).map(func(f): return "%s:%d" % [f.function, f.line])), ",".join(tests)])
	_fx_stamp = now


func _held_fx(viewer: Unit) -> Dictionary:
	var moved: bool = _fx_at != cell or _fx_ground != footing or _fx_steady != steadied
	if _fx_epoch != _epoch or moved:
		var same_ground: bool = _fx_ground == footing and (_fx_steady != null and _fx_steady == _fx_at) == (steadied != null and steadied == cell)  # (moved onto the same ground, held alike: the same ground effects; wt16-castp95)
		if same_ground and _fx_keep != null and not _filling and _fx_keep == _fx_key():  # nothing it is made of changed since, its ground's effects the same: its effects stand, what was worked out from the rest (held values, where it stands among them) goes
			_carry_fx()
		else:
			_fx = {}
			_fx_old = {}
			_fx_keep = null if _filling else _fx_key()
		_fx_bar = hotbar.hash()
		_fx_epoch = _epoch
		_fx_at = cell
		_fx_ground = footing
		_fx_steady = steadied
		if verify_fx:
			_fx_stamp = _stamp()
	elif verify_fx and reading > 0 and reading == _action_level and not _filling:
		_verify_stamp()
	elif _filling:  # the bar changes as it fills: keep what was found for the last two states of it (F25), so a state it comes back to is not found again
		var bar := hotbar.hash()
		if bar != _fx_bar:
			var back: bool = bar == _fx_old_bar and not _fx_old.is_empty()
			var left := _fx
			_fx = _fx_old if back else {}
			_fx_old = left
			_fx_old_bar = _fx_bar
			_fx_bar = bar
			_fx_keep = null
			if verify_fx:
				_fx_stamp = _stamp()  # (the bar's window keeps what was found for each state of it)
	var held: Variant = _fx.get(viewer)
	if held == null:
		var saw := false  # something here that viewer saw through (the list leaves it out)
		if viewer != null:
			for e: Effect in timed:
				if viewer in timed[e].known_to:
					saw = true
					break
		if viewer != null and not saw:
			held = _held_fx(null)  # nothing it saw through: the list is the same as anyone's
		else:
			var ps: Array[Slot] = _on_passives() if viewer == null else _held_fx(null).vals[&"on_passives"]
			held = {all = _gather_effects(viewer, ps), by = {}, vals = {&"on_passives": ps} if viewer == null else {}}
		_fx[viewer] = held
	return held


# Whether anything it carries lends stat s (an effect of that stat on any skill it has, on or off, equipped or not, a status, its ground,
# an item, a property): false means stat(s) is only its base (0 for a stat that isn't a core one), whatever else holds. Cheaper than
# the effects held for the stretch, which a stat asks for whole; kept for the stretch while it stands where it did (_fx_epoch's key).
var _lend := {}
var _lend_epoch := -1
var _lend_keep: Variant  # _fx_key() as `_lend` was found
var _lend_at: Variant
var _lend_ground: Terrain
var _lend_steady: Variant


func lends(s: StringName) -> bool:
	if reading == 0:
		return _lends_any(s)
	var moved: bool = _lend_at != cell or _lend_ground != footing or _lend_steady != steadied
	if _lend_epoch != _epoch or moved:
		if moved or _filling or _lend_keep == null or _lend_keep != _fx_key():  # (the key is the same: what it lends is as it was)
			_lend.clear()
			_lend_keep = null if _filling else _fx_key()
		elif verify_fx:
			for k in _lend:
				if _lend[k] != _lends_any(k):
					fx_stale += 1
					print("STALE lends(%s) of %s" % [k, name])
		_lend_epoch = _epoch
		_lend_at = cell
		_lend_ground = footing
		_lend_steady = steadied
	if s not in _lend:
		_lend[s] = _lends_any(s)
	return _lend[s]


func _lends_any(s: StringName) -> bool:
	for list: Array[Slot] in [_role_slots, innate, learned, granted()]:  # (slots, without sorting out the best of each skill)
		for x in list:
			if x and x.skill:
				for e: Effect in x.skill.effects:
					if e.stat == s:
						return true
	for e: Effect in timed:
		if e.stat == s:
			return true
	if footing:
		for e: Effect in footing.effects:
			if e.stat == s:
				return true
	for it: Item in items():
		for e: Effect in it.effects:
			if e.stat == s:
				return true
	if bio:
		for p in bio.properties:
			for e: Effect in p.effects:
				if e.stat == s:
					return true
	return false


# Each core stat as it stands (CORE order): what a read shows (Read.stats); a copy, the read may change it. Held in a stretch.
func core_stats() -> Dictionary:
	var kept: Variant = held(&"core")
	if kept == null:
		kept = {}
		for s in CORE:
			kept[s] = stat(s)
		hold(&"core", kept)
	return kept.duplicate()


# A value a planner works out about this unit once for the stretch (begin_read()), kept with its effects: asked again
# in the stretch it comes back; null outside one, or where none was kept. It goes where the effects go (the unit standing
# elsewhere, or a new stretch). The keys: a stat's name (stat()), anything else that is its own.
func held(key: Variant) -> Variant:
	return _held_fx(null).vals.get(key) if reading > 0 else null


func hold(key: Variant, value: Variant) -> void:
	if reading > 0:
		_held_fx(null).vals[key] = value


# What _effects() holds for s alone, in the order it holds them (the same sum comes out); in a stretch only.
func _stat_fx(s: StringName, viewer: Unit) -> Array:
	var held := _held_fx(viewer)
	var by: Dictionary = held.by
	if s not in by:
		var some := []
		for pair in held.all:
			if StringName(pair[0].stat) == s:
				some.append(pair)
		by[s] = some
	return by[s]


# Begins a stretch in which nothing's effects change (a read, or a planning loop of reads: suspicious(), the AI's
# weighing of its options before it acts). Nest freely; end each with end_read(). Anything that changes a unit's
# passives, timed effects or items must not happen inside one.
static func begin_read() -> void:
	if reading == 0:
		_epoch += 1
	reading += 1


# Every unit's held effects and readings are found afresh (a battle restored to a snapshot: Snapshot.restore()).
static func invalidate() -> void:
	_epoch += 1
	Slot.version += 1


static func end_read() -> void:
	reading = maxi(reading - 1, 0)


# A change made while a stretch is open around it (AI._act() holds one for a unit's whole turn, its planning between
# changes): the stretch is put by for the change's length - reading 0, as outside any, so each part of it finds afresh as
# ever - and taken up again after it (resume()), with everything found afresh (a new epoch). Battle's actions put it by
# themselves (Journal.open()); the AI's own few changes outside them (AI._change()) and the frames a paced turn lets by
# (Pace.breathe()) too. Returns what resume() takes. (w15-aiturn: one stretch a turn, not ~140, halved a busy turn.)
static func suspend() -> Vector3i:
	var was := Vector3i(reading, _turn_level, _action_level)
	reading = 0
	_turn_level = 0
	_action_level = 0
	return was


static func resume(was: Vector3i) -> void:
	if was.x > 0:
		reading = was.x
		_turn_level = was.y
		_action_level = was.z
		_epoch += 1


# A turn's stretch (AI._act()): begin_read() with its level noted, so a change made at that level (changed()) is known for one.
static func hold_turn() -> int:
	var was := _turn_level
	begin_read()
	_turn_level = reading
	return was


static func release_turn(was: int) -> void:
	_turn_level = was
	end_read()


static var _turn_level := 0  # the `reading` a turn's stretch holds at (hold_turn()); 0: none


# An action's own stretch (Journal.HELD: a cast), a turn's stretch in all but one thing: what happens in it really happens (planning() is false
# at its level), where a turn's level is still the AI weighing. Each change in it ends what was found before (changed()). Returns what release_action() takes.
static func hold_action() -> Vector2i:
	var was := Vector2i(_turn_level, _action_level)
	begin_read()
	_turn_level = reading
	_action_level = reading
	return was


static func release_action(was: Vector2i) -> void:
	_turn_level = was.x
	_action_level = was.y
	end_read()


static var _action_level := 0  # the `reading` an action's stretch holds at (hold_action()); 0: none


# Whether what is asked now is only weighed (a read, a forecast, the AI's planning: a stretch open past an action's own), not done: a check
# passed or a use begun then wakes no passive (Battle._passed(), Battle._begin_use()).
static func planning() -> bool:
	return reading > _action_level


# Something a read reads changed (a unit's suspicion, HP, Energy, a slot, where one stands): inside a turn's stretch and no stretch
# of its own, what was found before it goes, as the next stretch would have found afresh without the turn's (a change inside a
# planning stretch is the planner's own, as ever: Battle.standing()). A safety net under suspend(): a "pure" step that changes
# something anyway (a foresee that rolls the song's check: Battle.lured()) is caught here.
static func changed() -> void:
	if reading > 0 and reading <= _turn_level:
		_epoch += 1


# A change only a cast's own stretch (hold_action()) has to hear of: AP, a status off, the bar, Downed, uses... (wt16-castp95 hooked them
# where a cast makes them, found by verify). Inside a cast it ends what was found, as changed() does; at a turn's level (the AI weighing,
# a pretend payment in Unit.can_stretch()) and in a planning stretch it is nothing, as it was before casts were stretches.
static func altered() -> void:
	if reading > 0 and reading == _action_level:
		_epoch += 1


func _gather_effects(viewer: Unit, passives: Variant = null) -> Array:
	var out := []
	var own := {}
	var modded := emblems()
	for x: Slot in (passives if passives != null else _on_passives()):
		var m := mods(x.skill) if modded else Modifiers.NONE
		for e in x.skill.effects:
			out.append([e, x.rank, 1.0] if m.empty() else m.effect(e, x.rank))  # its modifiers (Modifiers.effect())
			own[e] = true
	for e in timed:
		if e not in own and not (viewer and viewer in timed[e].known_to):
			out.append([e, timed[e].rank, timed[e].strength(e)])
	if footing and not (steadied != null and steadied == cell):
		for e in footing.effects:
			out.append([e, 1, 1.0])
	for it in items():
		for e in it.effects:
			out.append([e, it.ranked() + (weapon_rank() if it == weapon else 0), 1.0])
	if bio:
		for p in bio.properties:
			for e in p.effects:
				out.append([e, 1, 1.0])
	return out


# The reserve shown first above Energy: the one it runs on (runs_on(): Mana, Stamina), else the one it
# spends from with the largest pool (Icor: mana); null if none.
func main_reserve() -> Reserve:
	var all := held_reserves()
	return all[0] if not all.is_empty() else null


# The reserves it holds to pay with, as its bars show them: the one it runs on first, then every other
# it spends from (spends(): Mana switched off holds none), largest pool first (a Ranger on Stamina: then
# Focus).
func held_reserves() -> Array[Reserve]:
	var all := pools()
	var out: Array[Reserve] = []
	out.assign(all.keys().filter(spends))
	var on: Reserve = runs_on() if runs_on() is Reserve else null
	out.sort_custom(func(a: Reserve, b: Reserve): return a == on or (b != on and all[a] > all[b]))
	return out


# Whether it holds Energy to pay with, as its bars show it: always, unless it runs on a reserve - then
# only Energy that came some other way (`now`: how much it has, or seems to).
func holds_energy(now: int) -> bool:
	return runs_on() is StringName or now > 0


# Puts forward the look its skills carry (Alluring), on top of its own: a stance if it has none, and
# their vibe words, tags and name pools.
func _take_looks() -> void:
	for x in slots:
		var s := x.skill
		if not s.has_look() or not equipped(s):
			continue
		if stance == "":
			stance = s.stance
		for w in s.shows_vibe:
			if w not in shows_vibe:
				shows_vibe.append(w)
		for t in s.shows_tags:
			if t not in shows_tags:
				shows_tags.append(t)
		for w in s.shows_adjectives:
			if w not in shows_adjectives:
				shows_adjectives.append(w)
		shows_nouns.merge(s.shows_nouns)
		for k in s.shows_skills + ([] if s.passive else [s]):  # a look-carrying skill it casts presents as itself (Sing: "Sing"), whatever else it lists
			if k not in shows_skills:
				shows_skills.append(k)


# The name its persona goes by: an adjective and a noun from its pools, at random ("Serene
# Songstress"), or the one word if a pool is empty. Nouns bring their stand-in sprite.
func _pick_alias() -> void:
	var adjective: String = shows_adjectives.pick_random() if not shows_adjectives.is_empty() else ""
	var noun: String = shows_nouns.keys().pick_random() if not shows_nouns.is_empty() else ""
	set_alias(adjective, noun)


# Goes by this name from its pools (Personify), its noun bringing its stand-in sprite.
func set_alias(adjective: String, noun: String) -> void:
	alias = (adjective + " " + noun).strip_edges()
	alias_face = shows_nouns.get(noun, "")
	alias_noun = noun


func _show_look() -> void:
	if not sprite.animation_finished.is_connected(animate):
		sprite.animation_finished.connect(animate)  # a one-shot (a blow, a strike) over: back to waiting
	if not look and not doll:
		return
	var made := look.resource_path.get_basename() + ".tres" if look else ""  # its poses, made into frames by Util/anim.py
	if doll:
		DollLook.watch(sprite)  # a folk figure's frames composed as they play
	var frames: SpriteFrames = DollLook.frames(self, [sprite.animation]) if doll else load(made) if look.resource_path and ResourceLoader.exists(made) else null
	if not frames:
		frames = SpriteFrames.new()
		frames.add_frame(&"default", look)
	sprite.sprite_frames = frames
	_live_tree()
	if frames.resource_path and not sprite.animation_looped.is_connected(_pace):
		sprite.animation_looped.connect(_pace)  # its pace kept up as it fares (a lone base image: no need)
	animate()


# Its doll dressed anew, as what it wears changed: the same animation plays on, from the start of the new frames.
func _dress() -> void:
	if not doll or not is_node_ready() or not sprite.sprite_frames:
		return
	var was := sprite.animation
	DollLook.watch(sprite)
	sprite.sprite_frames = DollLook.frames(self, [was])  # what it plays composed now, the rest as they play (a wound shows at once)
	_live_tree()
	animate(was if sprite.sprite_frames.has_animation(was) else &"waiting")


const LIVE_SETTING := FolkRuntime.SETTING  # project setting: every folk unit on the live tree (default on; off: baked frames, the fallback)
var folk_tree: FolkTree  # its live part tree while live_tree() is on (a child of its sprite, which it follows frame for frame)
var _tree_sig := ""


# Whether its folk figure draws as a live part tree (its export, or the project setting for every unit).
func live_tree() -> bool:
	return live_folk or FolkRuntime.live()


# Its folk figure as a FolkTree following its sprite (the sprite plays on, every animation rule its own, its baked pixels hidden): the
# same pixels as the baked frames (folk_wire_test), drawn as one block among the units (FolkTree.isolated). Built anew as its look changes
# (what it wears, a wound, a soaking); gone, and the baked frames back, when the switch is off or the doll isn't folk.
func _live_tree() -> void:
	if not sprite:
		return
	var d: Paperdoll = DollLook.dressed(self) if live_tree() and doll is UvDoll else null
	var f: Dictionary = (d as UvDoll).spec() if d else {}
	if not d or not UvFolk.is_folk(f):
		if folk_tree:
			folk_tree.queue_free()
			folk_tree = null
			_tree_sig = ""
			sprite.self_modulate.a = 1.0
			if FolkRuntime.is_clock(sprite.sprite_frames):  # it played a timing track: its frames baked now (the fallback)
				_dress()
		return
	var sig := (d as UvDoll).signature()
	if not folk_tree:
		folk_tree = FolkTree.new()
		folk_tree.name = &"FolkTree"
		folk_tree.isolated = true
		sprite.add_child(folk_tree)
		sprite.move_child(folk_tree, 0)  # under its banner and any live effect
	_held_class = (d as UvDoll).held_class()
	if sig != _tree_sig:
		_tree_sig = sig
		folk_tree.build(f)
		folk_tree.injury = injury.duplicate()  # (kept over a new look)
		folk_tree.follow(sprite, UvFolk.tables(folk_tree.fig, (d as UvDoll).held_class()), UvDoll.PAD)
	sprite.self_modulate.a = 0.0  # the sprite plays the timing track (FolkRuntime.clock) and hosts FolkFx; the tree draws it


# Plays the animation for `state` (ANIMS) at the pace its moods set: a one-shot (attacking, hit,
# investigating) runs once, then it waits again. Returns the animation it chose. `blow` is what Battle
# passes with an attack as it resolves (crit, chance, skill): one that earns it plays flourished (DollLook.flourish: <name>!).
func animate(state := &"waiting", blow := {}) -> StringName:
	if not sprite:
		return &""  # not in a scene yet (a unit built in code)
	if sprite.has_meta(&"then"):  # a lead-in (or lead-out) was playing: once it is over, what it led to plays
		var then: StringName = sprite.get_meta(&"then")
		sprite.remove_meta(&"then")
		if state == &"waiting" and blow.is_empty() and not sprite.is_playing() and sprite.sprite_frames.has_animation(then):
			sprite.play(then)
			return then
	if knelt and state == &"waiting" and blow.is_empty() and sprite.sprite_frames.has_animation(&"knelt"):
		if sprite.animation != &"knelt" and not (sprite.is_playing() and String(sprite.animation).get_slice("@", 0) in ["guard_break", "parried"]):
			sprite.play(&"knelt")  # held on its knees until it rises
		return sprite.animation
	var frames := sprite.sprite_frames
	var want := DollLook.state(self, state)  # how it fares at rest (downed, dazed); an action of its own (a roar) plays as itself
	var named: StringName = ANIMS.get(want, want)
	named = FolkCombat.combo(_combo, named, Time.get_ticks_msec(), FolkRate.tempo_of(folk_tree.fig, String(named)) if folk_tree else 1.0)  # a second attack soon after: its follow-up (docs/folk/combat.md); its window as slow as the tempo
	if DollLook.flourish(blow):
		named = StringName(String(named) + "!")
	var anim := DollLook.resolve(frames, named)  # one its frames lack: the declared fallback chain (anims.json fallbacks)
	if anim == &"":
		return sprite.animation
	_pace()
	if want != state and sprite.animation in [anim, StringName(String(anim) + ".idle")]:
		var over := not sprite.is_playing() or sprite.frame == frames.get_frame_count(anim) - 1
		if sprite.animation == anim and over and frames.has_animation(String(anim) + ".idle"):
			sprite.play(StringName(String(anim) + ".idle"))  # a collapse played once: its last frame held in a slow idle (downed)
		return sprite.animation  # a held state (a collapse that played once) isn't restarted as each one-shot ends
	if anim != sprite.animation or not sprite.is_playing() or not frames.get_animation_loop(anim):
		var lead := UvFolk.lead(frames, sprite.animation, anim)  # a folk figure steps into a walk and settles out of it (walk_in, walk_out)
		if lead != &"":
			sprite.set_meta(&"then", anim)
			sprite.play(lead)
			if not blow.is_empty():
				_strike_in(anim, anim_length(lead))
			return anim
		sprite.play(anim)
		if frames.get_animation_loop(anim) and frames.get_frame_count(anim) > 2:
			sprite.frame = posmod(hash(name), frames.get_frame_count(anim))  # a loop (twitchy) starts at the unit's own frame: duplicates don't jitter as one
	if not blow.is_empty():
		_strike_in(anim)
	return anim


# ---- the guard impact (docs/folk/impact.md) ----
# A blow into its raised guard plays the guard impact tuned by how hard it lands: impact and stagger from the blow before the guard as a
# share of its max HP and the size between them (FolkImpact.levels), from its walk when it is moving (the walk's drawing it is on).
# Returns whether it played one (only a folk unit on the live tree does).
func guard_hit(raw: float, taken: int, by: Unit = null) -> bool:
	if folk_tree == null or sprite == null or not FolkRuntime.is_clock(sprite.sprite_frames):
		return false
	var share := raw / maxf(1.0, float(max_hp))
	var lv := FolkImpact.levels(share, taken, (by.size - size) if by and is_instance_valid(by) else 0)
	var moving := String(sprite.animation).begins_with("walk") and sprite.is_playing()
	if share >= float(FolkBreak.C().get("break_share", 0.5)):  # a blow past what a guard holds: the guard breaks, a forced kneel (rise())
		return _knocked_down("guard_break@move,%d" % sprite.frame if moving else "guard_break")
	var n := FolkImpact.name_of(lv.x, lv.y, "move" if moving else "stand", sprite.frame if moving else 0)
	FolkImpact.ensure(sprite.sprite_frames, folk_tree.host_tables, folk_tree.fig, n)
	sprite.play(StringName(n))
	return true


# ---- guard break, parried, the forced kneel and the get-up (docs/folk/impact.md "Guard break and parried") ----
var knelt := false  # forced to its knees (a broken guard, a parried attack): it kneels until its side's turn comes round (rise())


# Its attack turned aside: the weapon arm thrown back, a stumble, a forced kneel. Nothing in the rules parries yet; a parry skill calls it.
func parried() -> bool:
	return _knocked_down("parried")


func _knocked_down(n: String) -> bool:
	if folk_tree == null or sprite == null or not FolkRuntime.is_clock(sprite.sprite_frames):
		return false
	for x: String in [n, "knelt", "get_up"]:
		FolkImpact.ensure(sprite.sprite_frames, folk_tree.host_tables, folk_tree.fig, x)
	knelt = true
	sprite.set_meta(&"then", &"knelt")  # once the fall is over, the kneel held (animate())
	sprite.play(StringName(n))
	return true


# Up off its knees (its side's turn begins: Battle): the get-up, then whatever it does next.
func rise() -> void:
	if not knelt:
		return
	knelt = false
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(&"get_up"):
		sprite.set_meta(&"then", &"waiting")
		sprite.play(&"get_up")


# ---- its blows land on its strike drawing (docs/folk/runtime.md "Tempo") ----
# A folk unit on the live tree plays its attack after the battle has worked the blow out, and the attack takes a while (its wind-up, at
# the tempo): what its target shows of the blow (the wince, the red flash, its hurt animation) waits for the drawing where the blow lands
# (FolkRate.hit_key: the strike's contact; a cast's release), not for the battle's sums, which are done at once.
const STRIKE_WAIT := 0.3  # seconds a target's reaction waits, at most, for an attack that never comes to show the blow
var _on_strike: Array = []  # reactions to its blows waiting for its strike drawing
var _strike_gen := 0
var _held_class: StringName = &""


# Whether its blows wait for its strike drawing: a folk figure on the live tree, in a scene.
func strikes_live() -> bool:
	return folk_tree != null and sprite != null and is_inside_tree()


# A reaction to one of its blows, shown on its strike drawing (or after STRIKE_WAIT if it plays none). Asked while its action already
# plays (the reaction worked out after the action began): on the strike drawing still to come, or at once if that has shown.
func on_strike(react: Callable) -> void:
	_on_strike.append(react)
	if _on_strike.size() == 1:
		var now := Time.get_ticks_msec()
		if now < _strike_due:
			get_tree().create_timer(float(_strike_due - now) / 1000.0).timeout.connect(_struck.bind(_strike_gen))
		elif now < _strike_end:
			_struck(_strike_gen)
		else:
			get_tree().create_timer(STRIKE_WAIT).timeout.connect(_struck.bind(_strike_gen))


# Shows react on cause's release or strike drawing when cause is a folk unit on the live tree acting now (its blow, its cast: on_strike),
# else at once. Every look one unit's action brings on another (a wince, a hit, a cheer at a buff, relief at a heal or a cleanse) goes
# through here, so it starts on the drawing the action lands on (docs/folk/magic.md "Action and reaction").
func react_to(by: Variant, react: Callable) -> void:
	if by is Unit and is_instance_valid(by) and (by as Unit).strikes_live() and is_inside_tree():
		(by as Unit).on_strike(react)
	else:
		react.call()


var cause: Unit = null  # the unit whose action is landing on it now (Battle._apply sets it round a cast's steps): its reactions wait for that action's release (react_to)
var _strike_due := 0  # msec when its playing action's strike or release drawing shows (_strike_in)
var _strike_end := 0  # msec when that action's animation ends


# Shows what waits for its strike in t seconds (now if its animation has no strike drawing).
func _strike_in(anim: StringName, before := 0.0) -> void:
	var t := hit_time(anim) if folk_tree else -1.0
	if t >= 0.0:  # kept for reactions asked after the action began (on_strike)
		_strike_due = Time.get_ticks_msec() + roundi((before + t) * 1000.0)
		_strike_end = Time.get_ticks_msec() + roundi((before + anim_length(anim)) * 1000.0)
	else:
		_strike_due = 0
		_strike_end = 0
	if _on_strike.is_empty():
		return
	if t < 0.0 or not is_inside_tree():
		_struck(_strike_gen)
		return
	_strike_gen += 1
	get_tree().create_timer(before + t).timeout.connect(_struck.bind(_strike_gen))


func _struck(gen: int) -> void:
	if gen != _strike_gen or _on_strike.is_empty():
		return
	_strike_gen += 1
	var r := _on_strike.duplicate()
	_on_strike.clear()
	for c: Callable in r:
		if c.is_valid():
			c.call()


# How long an animation its sprite plays lasts (seconds: the timing track's frames at its speed, the tempo and its pace in).
func anim_length(anim: StringName) -> float:
	var f := sprite.sprite_frames if sprite else null
	if not f or not f.has_animation(anim):
		return 0.0
	var s := 0.0
	for i in f.get_frame_count(anim):
		s += f.get_frame_duration(anim, i)
	return s / maxf(f.get_animation_speed(anim) * absf(sprite.speed_scale), 0.01)


# When in an animation its blow lands (seconds from its start; FolkRate.hit_key on its live tree's table, timed as its timing track
# plays it), or -1 for one without a strike drawing.
func hit_time(anim: StringName) -> float:
	var f := sprite.sprite_frames if sprite else null
	if not folk_tree or not f or not f.has_animation(anim):
		return -1.0
	var subs: Array = (folk_tree.host_tables.get(String(anim), {}) as Dictionary).get("frames", [])
	var k := FolkRate.hit_key(subs, {} if FolkRate.phased(subs) else UvFolk.played(UvFolk.style_of(folk_tree.fig), UvFolk.weapon_set(folk_tree.fig, _held_class)))
	if k < 0 or k >= f.get_frame_count(anim):
		return -1.0
	var s := 0.0
	for i in k:
		s += f.get_frame_duration(anim, i)
	return s / maxf(f.get_animation_speed(anim) * absf(sprite.speed_scale), 0.01)


var _combo := {}  # FolkCombat.combo: when it last attacked and how many in a row


func _pace() -> void:
	sprite.speed_scale = anim_pace()
	_ability_check()


var _ability_sig := ""  # its ability states as last dressed (DollLook.ability_states)


# Its figure dressed anew when its ability states change (very weak, exhausted, stunned ...: how much will its arms have; FolkArms).
func _ability_check() -> void:
	if not doll is UvDoll or not is_node_ready() or not live_tree() or not sprite or not sprite.sprite_frames:
		return
	var sig := ",".join(PackedStringArray(Array(DollLook.ability_states(self)).map(func(m: StringName) -> String: return String(m))))
	if sig != _ability_sig:
		_ability_sig = sig
		_dress.call_deferred()


# A live effect laid over whatever its sprite plays (folk figures: Assets/rigs/folk.json effects): spike (it jerks up, eyes shut),
# hit_left or hit_right (struck from that side of the screen: it winces away), flinch. Others (a hook for traps, cutscenes) may call it.
# strength: how strongly (FolkFx.scaled: 1 as written; FolkReact.strength() weighs a blow or a buff).
func wince(kind: StringName, strength := 1.0) -> void:
	if doll is UvDoll and sprite and is_node_ready():
		FolkFx.play(sprite, DollLook.dressed(self), String(kind), strength)


# An emote (folk.json emotes: spooked, sleepy, relief, cheer, headache, fear, reeling, gratitude, scorch) at impact k, 0 to 1
# (FolkReact.impact: how much what brought it on means to this unit).
func emote(kind: StringName, k := 0.5) -> void:
	wince(kind, FolkReact.strength(k))


# The sprite flashes red, deeper and longer the harder the blow (k: FolkReact.impact of its damage against its max HP).
func flash_hit(k: float) -> void:
	if not sprite or not sprite.material is ShaderMaterial or not is_inside_tree():
		return
	var m := sprite.material as ShaderMaterial
	if _flash_tw:
		_flash_tw.kill()
	m.set_shader_parameter(&"flash_color", FolkReact.FLASH_COLOR)
	m.set_shader_parameter(&"flash", FolkReact.flash_depth(k))
	_flash_tw = create_tween()
	_flash_tw.tween_method(func(v: float): m.set_shader_parameter(&"flash", v), FolkReact.flash_depth(k), 0.0, FolkReact.flash_time(k)).set_ease(Tween.EASE_IN)


var _flash_tw: Tween


# Debuffs taken off it (cleansed, from Battle.cleanse): it closes its eyes, breathes out, rolls its shoulders and straightens (relief), more the more
# ranks came off.
func _felt_relief(_u: Unit, ranks: int) -> void:
	if ranks > 0:
		react_to(cause, func() -> void: emote(&"relief", clampf(0.35 + 0.15 * ranks, 0.0, 1.0)))


# An effect put on it (afflict()): a new buff cheers, as strongly as it changes the unit; a new debuff frightens, shakes or aches it.
func _felt(e: Effect, rank: int, turns: int, fresh: bool) -> void:
	if not fresh or turns <= 0 or not doll is UvDoll or not is_node_ready():
		return
	react_to(cause, func() -> void: emote(FolkReact.effect_emote(e), FolkReact.effect_impact(self, e, rank)))  # on the caster's release


# HP back (recovered): relief, or gratitude for a big heal from someone else; the lower it was, the more it means.
func _felt_heal(_u: Unit, pool: Variant, n: int) -> void:
	if pool is StringName and pool == &"hp" and n > 0 and not injury.is_empty():
		_injured(injury, hp, true)  # healing washes the blood off and the face cleaner
	if pool is StringName and pool == &"hp" and n > 0 and doll is UvDoll and is_node_ready():
		var k := FolkReact.impact(n, max_hp) * (1.5 - 0.5 * clampf(float(hp) / maxf(max_hp, 1.0), 0.0, 1.0))
		var thanks := healed_by != null and healed_by != self
		react_to(healed_by if healed_by != null else cause, func() -> void: emote(FolkReact.heal_emote(k, thanks), clampf(k, 0.0, 1.0)))  # on the healer's release


# A pose change kept on a folk figure at run time over whatever it plays (any folk pose keys: gaze, tilt, gaze_add, hair, lean...),
# until release_pose(). Winces still play over it.
func hold_pose(change: Dictionary) -> void:
	if doll is UvDoll and sprite and is_node_ready():
		FolkFx.hold(sprite, DollLook.dressed(self), change)


func release_pose() -> void:
	hold_pose({})


# Material tags laid on its doll for a while at run time (docs/folk/materials.md): key (a slot, part or colour material) -> {tag: seconds
# left}. DollLook.dressed() puts them on; they wear off (age_materials), and its frames are dressed anew as they come and go.
var material_fx := {}


# A part bleeds for a while: blood beads run down it and drip off (a folk figure's "bleeding" tag on that slot, part or material).
func wound(part: StringName = &"skin", seconds := 8.0) -> void:
	_tag_for(String(part), {"bleeding": seconds})


# Stepped in a puddle (or waded): that slot soaked, then damp as it dries, then dry again.
func wet(slot: StringName = &"boots", seconds := 20.0) -> void:
	_tag_for(String(slot), {"soaked": seconds * 0.6, "damp": seconds})  # both at once: dressed anew once


# Its live material tags as a doll takes them: key -> [tag].
# Its buffs' ranks (the helpful timed effects on it), all of them, or only those whose name holds `named` (lowercase): what a reactive
# trim glows by (docs/folk/materials.md "Reactive trim"; Jackson, 2027-01-02: "max trim brightness at 4 buff ranks of any buff effect").
func buff_ranks(named := "") -> int:
	var n := 0
	for e: Effect in timed:
		if e.helps() > 0 and (named == "" or String(e.name).to_lower().contains(named)):
			n += maxi(1, timed[e].rank)
	return n


# The charge its reactive trim shows (material tag charge=N and charge@<buff>=N for each buff named by a reactive tag): DollLook.dressed.
func charge_tags() -> Array:
	var out: Array = []
	var total := buff_ranks()
	if total <= 0:
		return out
	out.append("charge=%d" % total)
	for nm: String in _reactive_names():
		out.append("charge@%s=%d" % [nm, buff_ranks(nm)])
	return out


var _charge_sig := ""
var _reactive_cache: Variant = null  # the buff names its doll's reactive tags name ("" for any), or [] when it has none


func _reactive_names() -> Array:
	if _reactive_cache == null:
		var names: Array = []
		if doll is UvDoll:
			var f: Dictionary = (doll as UvDoll).spec()
			for t: String in FolkMaterials.reactive_tags(f):
				var nm := t.get_slice("@", 1) if t.contains("@") else ""
				if not names.has(nm):
					names.append(nm)
		_reactive_cache = names
	return (_reactive_cache as Array).filter(func(x: String) -> bool: return x != "")


# A reactive trim redrawn when its buffs' ranks change (checked each frame, cheap: nothing unless its doll has a reactive tag).
func _recharge() -> void:
	if _reactive_cache == null:
		_reactive_names()
	if (_reactive_cache as Array).is_empty():
		return
	var sig := ",".join(charge_tags())
	if sig != _charge_sig:
		_charge_sig = sig
		_dress()


func live_tags() -> Dictionary:
	var out := {}
	var ks: Array = material_fx.keys()
	ks.sort()
	for k: String in ks:
		var ts: Array = (material_fx[k] as Dictionary).keys()
		ts.sort()
		if not ts.is_empty():
			out[k] = ts
	return out


# Time passes for its live tags: each wears off when its seconds run out (a clock calls it once a second while there are any).
func age_materials(dt: float) -> void:
	var was := live_tags()
	for k: String in material_fx.keys():
		var tags: Dictionary = material_fx[k]
		for t: String in tags.keys():
			tags[t] = float(tags[t]) - dt
			if float(tags[t]) <= 0.0:
				tags.erase(t)
		if tags.is_empty():
			material_fx.erase(k)
	if live_tags() != was:
		_dress()
	var clock: Timer = get_node_or_null(^"MaterialClock")
	if clock and material_fx.is_empty():
		clock.stop()


# Lays tags (tag -> seconds) on key for that long (or as long as they already had), dressing its frames anew once if that changed them.
func _tag_for(key: String, add: Dictionary) -> void:
	var was := live_tags()
	var tags: Dictionary = material_fx.get(key, {})
	for tag: String in add:
		if float(add[tag]) > 0.0:
			tags[tag] = maxf(float(tags.get(tag, 0.0)), float(add[tag]))
	if tags.is_empty():
		return
	material_fx[key] = tags
	if live_tags() != was:
		_dress()
	if is_inside_tree():
		var clock: Timer = get_node_or_null(^"MaterialClock")
		if not clock:
			clock = Timer.new()
			clock.name = &"MaterialClock"
			clock.wait_time = 1.0
			clock.timeout.connect(age_materials.bind(1.0))
			add_child(clock)
		if clock.is_stopped():
			clock.start()


# Its eyes (and, with turn_head, its head) toward a point: 16 ways, mirrored as its sprite is.
func look_toward(at: Vector2, turn_head := false) -> void:
	var d := at - global_position
	if d.length() < 1.0:
		release_pose()
		return
	if sprite and sprite.flip_h:
		d.x = -d.x
	var dir := posmod(roundi(rad_to_deg(atan2(-d.y, d.x)) / 22.5), 16)
	hold_pose({"gaze": dir, "tilt": dir} if turn_head else {"gaze": dir})


func _winced(_u: Unit, blow: Dictionary) -> void:
	if float(blow.get("damage", 0)) <= 0.0:
		return
	var by0: Variant = blow.get("by")
	if not blow.get("struck", false) and by0 is Unit and is_instance_valid(by0) and by0 != self and (by0 as Unit).strikes_live():
		var b2 := blow.duplicate()  # shown on the attacker's strike drawing (on_strike)
		b2["struck"] = true
		b2["hp_after"] = hp - float(blow["damage"])
		(by0 as Unit).on_strike(func() -> void:
			if is_instance_valid(self):
				_winced(_u, b2))
		return
	var k := FolkReact.impact(float(blow["damage"]), max_hp)  # how hard the blow is for it: the flash's depth, the wince's strength
	flash_hit(k)
	_injured(FolkFaces.blow_injury(injury, blow.get("tags", []), k), float(blow.get("hp_after", hp - float(blow["damage"]))))
	var s := FolkReact.strength(k)
	if float(blow.get("damage", 0)) >= max_hp * 0.25 and doll is UvDoll:
		wound(&"skin", 6.0)  # a heavy blow (a quarter of its health or more) draws blood for a while
	if &"trap" in blow.get("tags", []):
		wince(&"spike", s)  # something underfoot
		return
	var special := FolkReact.blow_emote(blow.get("tags", []), k)  # a burn, a heavy blunt blow
	if special != &"":
		wince(special, s)
		return
	var by: Variant = blow.get("by")
	if by is Unit and is_instance_valid(by) and by != self:
		var dx: float = (by as Unit).global_position.x - global_position.x
		if absf(dx) < 1.0:
			wince(&"flinch", s)
		else:  # the effects are posed facing right (a flipped sprite mirrors them): from behind it reels forward, from the front back
			wince(&"hit_back" if (dx < 0.0) != sprite.flip_h else &"hit_front", s)


# Its injuries as its folk figure shows them (folk_faces.gd): blood from physical blows (FolkFaces.blow_injury), a bloody nose from blunt
# ones, a bloody mouth from heavy ones, and its face dirtier the more of its health is gone. Healed to three quarters, the blood goes.
var injury := {}


func _injured(keys: Dictionary, now_hp: float, healed := false) -> void:
	var out := keys.duplicate()
	if healed and now_hp * 4.0 >= max_hp * 3.0:
		for b: String in ["blood", "blood_nose", "blood_mouth"]:
			out.erase(b)
	var d := FolkFaces.dirt_level(now_hp, max_hp)
	if d > 0:
		out["dirt"] = d
	else:
		out.erase("dirt")
	injury = out
	if folk_tree:
		folk_tree.injure(injury)


# Its animations' speed: ANIM_PACE of each of its moods, multiplied.
func anim_pace() -> float:
	var x := 1.0
	for m in moods():
		x *= AnimTuning.current().pace.get(m, 1.0)
	return x


# How it fares, as its animations show it: wounded (under half its HP, or a status bearing wound),
# slowed or hasted (a status lowering or raising a PACED stat), frightened (a fear status). A rule may ask too.
func moods() -> Array[StringName]:
	var out: Array[StringName] = []
	if hp * 2 < max_hp or afflicted(&"wound"):
		out.append(&"wounded")
	for e: Effect in timed:
		var m := &""
		if e.stat == "fear":
			m = &"frightened"
		elif e.stat in PACED and e.op != "scale":
			var up := e.amount > 0.0 if e.op == "add" else e.amount > 1.0 if e.op == "mul" else e.amount < 1.0
			m = &"hasted" if up else &"slowed"
		if m and m not in out:
			out.append(m)
	return out


# Bars sit just above the sprite's head as one block: HP on top and, peeking out 2px under it, each
# lesser pool - the main reserve (if any), then Energy (fading back when there's a reserve). Their
# side trims the block (_show_side()).
func _layout_bars() -> void:
	_colour_pools()
	hp_bar.add_theme_stylebox_override("fill", _flat(HP_COLOR))
	hp_bar.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.5)))
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.set_border_width_all(1)
	trim.add_theme_stylebox_override("panel", box)


# Colours the Energy and reserve bars for what it holds now (held_reserves()): it can change mid-battle
# (a switch of what it runs on).
func _colour_pools() -> void:
	var held := held_reserves()
	var main: Reserve = held[0] if held.size() > 0 else null
	energy_bar.add_theme_stylebox_override("fill", _flat(POWER_COLOR if powered() else ENERGY_COLOR))
	energy_bar.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.5)))
	energy_bar.modulate.a = 0.45 if main else 1.0
	if main:
		reserve_bar.add_theme_stylebox_override("fill", _flat(view(main).color))
		reserve_bar.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.5)))
	if held.size() > 1:  # a second reserve it holds (a Ranger's Focus beside its Stamina): a bar of its own
		if not second_bar:
			second_bar = reserve_bar.duplicate()  # (keeps its visibility_layer)
			second_bar.name = &"SecondReserveBar"
			reserve_bar.add_sibling(second_bar)
		second_bar.add_theme_stylebox_override("fill", _flat(view(held[1]).color))
		second_bar.add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.5)))
	for i in range(2, held.size()):  # and one more sliver for each further reserve
		if more_bars.size() < i - 1:
			var bar: ProgressBar = reserve_bar.duplicate()
			bar.name = "ReserveBar%d" % (i + 1)
			reserve_bar.add_sibling(bar)
			more_bars.append(bar)
		more_bars[i - 2].add_theme_stylebox_override("fill", _flat(view(held[i]).color))
		more_bars[i - 2].add_theme_stylebox_override("background", _flat(Color(0, 0, 0, 0.5)))


# High contrast: the faction trim around the bars is two pixels thick, not one.
func _heavy_trim(on: bool) -> void:
	var box := trim.get_theme_stylebox("panel") as StyleBoxFlat if trim else null
	var w := 2 if on else 1
	if box and box.border_width_left != w:
		box.set_border_width_all(w)
		_stack()


# Stacks the visible bars from the bottom up, with the trim one pixel (two, in high contrast) out around them.
func _stack() -> void:
	var bottom := -sprite.sprite_frames.get_frame_texture(&"default", 0).get_height() / 2.0 - 2.0
	var y := bottom
	var stack := [[energy_bar, 2.0]]
	for bar in more_bars:
		stack.append([bar, 1.0])
	stack.append_array([[second_bar, 2.0], [reserve_bar, 2.0], [hp_bar, 4.0]])
	for pair in stack:
		var bar: ProgressBar = pair[0]
		if bar and bar.visible:
			bar.size = Vector2(BAR_WIDTH, pair[1])
			bar.position = Vector2(-BAR_WIDTH / 2.0, y - pair[1])
			y -= pair[1]
	trim.visible = y < bottom
	var out := float((trim.get_theme_stylebox("panel") as StyleBoxFlat).border_width_left) if trim.has_theme_stylebox_override("panel") else 1.0
	trim.position = Vector2(-BAR_WIDTH / 2.0 - out, y - out)
	trim.size = Vector2(BAR_WIDTH + 2.0 * out, bottom - y + 2.0 * out)


# How the player's side sees it (the HUD calls this; until then it's drawn as it is). Not located:
# not drawn at all. Located with its side unknown: in its own colours, but with no side colours and no bars -
# or, when it hides or stands in concealment, a black shape (Read.silhouette()). A trick it suspects in
# plain view shows as if unaffiliated - its own colours, a neutral glow - until seen through (Read.mark()).
# Otherwise it wears the side it shows as - its own, or one a persona claims - with bars for
# whatever of HP, energy and reserves can be made out. A persona posing as someone shows that
# name's stand-in sprite instead of its own. null: as it is.
# How saturated its sprite is (1 full colour .. 0 greyscale): the HUD drains it on the player's units
# as their AP runs low, and all the way once they can't be commanded this turn (HUD.command_sat()).
func set_saturation(v: float) -> void:
	_sat = v
	if sprite and sprite.material:
		sprite.material.set_shader_parameter(&"saturation", v * (DOWN_SAT if dbno else 1.0))


var _sat := 1.0  # the saturation the HUD last asked for (set_saturation())


# Downed (down but not out): the sprite lies over on its side, lowered a little, and drains of colour;
# standing again, upright. Every observer sees it: it's what the unit looks like, not what's known of it.
func _lie() -> void:
	var down := dbno != null
	var posed := String(animate()).begins_with("downed.")  # downed, or up again (DollLook.state): a figure with a drawn downed pose kneels
	sprite.rotation = DOWN_TILT * (1.0 if (cell.x + cell.y) % 2 == 0 else -1.0) if down and not posed else 0.0  # which way, by its cell
	sprite.position.y = 3.0 if down and not posed else 0.0
	set_saturation(_sat)


# How strongly it glows: at one of the four strengths (`level`, an Intensity: brighter and larger
# the stronger), or its plain glow (-1: the HUD has nothing to say of it). Stronger again in high
# `contrast`.
func set_glow(level: int, contrast := false) -> void:
	_heavy_trim(contrast)
	if glow.visible:
		var mult := INTENSITY[level] if level >= 0 else 1.0
		glow.modulate.a = clampf(GLOW * mult * (CONTRAST_GLOW if contrast else 1.0), 0.0, 1.0)
		glow.scale = Vector2.ONE * (INTENSITY_SIZE[level] if level >= 0 else 1.0)


const HALO_FX := preload("res://addons/sprite_fx/effects/halo.tres")  # (Sprite FX, kept generic: the halo's colour and strength are set on its material)
var halo: Sprite2D  # the Resolve halo behind it (set_halo()), made when first needed


# The colour of its Resolve halo (the user, 2026-12-11, F250: a unit's or a god's divinity colour, by default holy yellow / gold): its bio's, else its god's, else the gold.
func halo_tint() -> Color:
	if bio and bio.divinity.a > 0.0:
		return bio.divinity
	var g := God.of(deity())
	if g and g.tint.a > 0.0:
		return g.tint
	return AnxietyTuning.current().halo_gold


# Shows Resolve as a radiant halo of `stacks` strength (0: none) in `tint`, played by Sprite FX on a plain sprite behind the unit.
func set_halo(stacks: int, tint: Color) -> void:
	if stacks <= 0:
		if halo:
			halo.visible = false
		return
	if halo == null:
		halo = Sprite2D.new()
		halo.name = &"Halo"
		halo.texture = GradientTexture2D.new()
		(halo.texture as GradientTexture2D).width = 48
		(halo.texture as GradientTexture2D).height = 48
		(halo.texture as GradientTexture2D).gradient = Gradient.new()
		(halo.texture as GradientTexture2D).gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE])
		add_child(halo)
		move_child(halo, 0)
		HALO_FX.play(halo)
	halo.visible = true
	var t := AnxietyTuning.current()
	var mat := halo.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter(&"tint", tint)
		mat.set_shader_parameter(&"strength", minf(t.halo_base + t.halo_per_stack * (stacks - 1), t.halo_most))


# Sets one of the glow shader's parameters (Scenes/UI/unit_glow.gdshader): the one way anything reaches it.
func glow_param(name: StringName, value: Variant) -> void:
	if glow and glow.material:
		(glow.material as ShaderMaterial).set_shader_parameter(name, value)


# A level up: the glow flashes to FLASH times its strength and settles back.
func _on_leveled_up(_u: Unit) -> void:
	if not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_method(func(v: float): glow_param(&"flash", v), FLASH, 1.0, FLASH_TIME).set_ease(Tween.EASE_OUT)


# How large a glow of this level is against `reference` (the average level of the viewer's side): 1 at it,
# REACH_PER_LEVEL more or less per level, within REACH_MAX.
static func level_reach(lvl: int, reference: float) -> float:
	return 1.0 + clampf((lvl - reference) * REACH_PER_LEVEL, -REACH_MAX, REACH_MAX)


# Sizes the glow by `r` (level_reach()); 1, the plain size.
func see_reach(r: float) -> void:
	glow_param(&"reach", r)


# How much a unit takes in (docs/plans/w28-info-table.md): the mean of its int, wis and cha, or with `lead` that
# one stat (what the read leans on: int to understand, wis to perceive), plus its `information` effects (Effect
# stat; Brainfog, Numbed take from it; Brainfog, tagged so, no lower than emote-reading). Never below 0. Read against Difficulty.ability() levels.
func information(lead: StringName = &"") -> float:
	var base := stat(lead) if lead != &"" else (stat(&"intelligence") + stat(&"wisdom") + stat(&"charisma")) / 3.0
	var level := maxf(0.0, base + stat(&"information"))
	var fog := stat(&"information", [&"brainfog"]) - stat(&"information")  # Brainfog's: it can't take it below emote-reading
	return level if fog >= 0.0 else maxf(level + fog, minf(level, float(Difficulty.ability_at(Perception.EMOTE_LEVEL))))


# Whether it is an aficionado of t (F189): a working skill tagged `aficionado` whose effects name a tag t carries (the skill's
# subject: Demon Aficionado's are tagged demon). It reads what t has - skills and stats - once it sees t at all (Perception.unit()),
# and its size-up (recon) and investigation checks on t go up by the same effects (Perception.sizing(), Battle.doubt()).
func familiar_with(t: Unit) -> bool:
	var q := Tags.expand(t.tags)
	for x in on_passives:
		if &"aficionado" in skill_tags(x.skill) and x.skill.effects.any(func(e: Effect): return e.tags.any(func(g: StringName): return g in q)):
			return true
	return false


# Whether a viewer reads which way a unit faces: wisdom at HEADING_SIGHT.
static func reads_heading(viewer: Unit) -> bool:
	return viewer != null and viewer.stat(&"wisdom") >= Difficulty.stat_at(HEADING_SIGHT)


# Leans the glow toward the way it faces for a viewer who reads it (heading_seen), evenly otherwise.
# Its sprite is drawn facing right and mirrored whole (body, weapon, handedness) once it faces past the neutral x (docs/sprite-components.md
# section 11, "flip, don't draw twice"); straight up or down keeps the side it had.
func _flip() -> void:
	if sprite and absf(facing.x) > 0.01:
		sprite.flip_h = facing.x < 0


# Its sprite turned toward dx (a step of a walk on screen: Overlay.walk), whatever it ends up facing.
func face_x(dx: int) -> void:
	if sprite and dx != 0:
		sprite.flip_h = dx < 0


func _show_heading() -> void:
	glow_param(&"heading", facing.normalized() * HEADING if heading_seen else Vector2.ZERO)


func see_heading(on: bool) -> void:
	if heading_seen != on:
		heading_seen = on
		_show_heading()


func appear(r: Read, own_pale := 0, own_unsure := false) -> void:
	shown = r
	_pale = r.pale if r else own_pale  # the recoverable segment of its bar, and the "?" on its HP, as this viewer reads it (Perception.pale(), hp_unsure())
	_unsure = r.unsure if r else own_unsure
	visible = r == null or r.located()
	var doubt := r != null and r.mark() == Read.Mark.DOUBT  # a trick it suspects: as if unaffiliated
	if r == null:
		_show_side(faction, false, false)
	else:
		_show_side(null if doubt else r.faction, r.faction == null or doubt, r.silhouette())
	_show_face(r.face if r else "")
	_show_bars()


# Text in place of its sprite (";)"), until the nouns personas claim have sprites; "": its own.
func _show_face(text: String) -> void:
	sprite.visible = text == ""
	if text and not _face:
		_face = Label.new()
		var tex := sprite.sprite_frames.get_frame_texture(&"default", 0)
		_face.size = tex.get_size() if tex else Vector2(16, 16)
		_face.position = -_face.size / 2.0
		_face.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_face.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_face.add_theme_font_size_override(&"font_size", 10)
		_face.add_theme_constant_override(&"outline_size", 3)
		_face.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.add_sibling(_face)
	if _face:
		_face.visible = text != ""
		_face.text = text


# Back as a snapshot had it (Snapshot.restore(), whose setters stay quiet): its bars and pose redrawn from what it holds.
func restored() -> void:
	if is_node_ready():
		_show_bars()
		if is_alive():
			animate()


func _show_bars() -> void:
	begin_read()  # (it changes nothing: its reserves and stats found once)
	_show_bars_now()
	end_read()


func _show_bars_now() -> void:
	var r := shown
	var held := held_reserves()
	var main: Reserve = held[0] if held.size() > 0 else null
	var seen := r == null or r.energy != null  # what can be made out of its energy and reserves
	_colour_pools()
	hp_bar.visible = r == null or r.hp != null
	energy_bar.visible = seen and holds_energy(r.energy if r and r.energy != null else energy)
	reserve_bar.visible = main != null and seen
	if second_bar:
		second_bar.visible = held.size() > 1 and seen
		if second_bar.visible:
			second_bar.max_value = maxi(pools()[held[1]], 1)
			second_bar.value = r.stores.get(held[1], 0) if r else store(held[1])
			_debt_back(second_bar, r.stores.get(held[1], 0) if r else store(held[1]))
			_lock_mark(second_bar, held[1])
	for i in more_bars.size():
		var more := more_bars[i]
		more.visible = held.size() > i + 2 and seen
		if more.visible:
			more.max_value = maxi(pools()[held[i + 2]], 1)
			more.value = r.stores.get(held[i + 2], 0) if r else store(held[i + 2])
			_debt_back(more, r.stores.get(held[i + 2], 0) if r else store(held[i + 2]))
			_lock_mark(more, held[i + 2])
	hp_bar.max_value = r.max_hp if r and r.hp != null else max_hp
	hp_bar.value = r.hp if r and r.hp != null else hp
	_show_pale()
	energy_bar.max_value = maxi(max_energy, 1)
	energy_bar.value = r.energy if r and r.energy != null else energy
	_debt_back(energy_bar, r.energy if r and r.energy != null else energy)
	_lock_mark(energy_bar, &"energy")
	if main:
		reserve_bar.max_value = maxi(pools()[main], 1)
		reserve_bar.value = r.stores.get(main, 0) if r else store(main)
		_debt_back(reserve_bar, r.stores.get(main, 0) if r else store(main))
		_lock_mark(reserve_bar, main)
	_stack()


# The pale, recoverable segment of Illusion Damage past the filled part of the HP bar (meta `pale`: its share of the bar, drawn by _draw_pale()), and a
# "?" after it while the HP is a guess (Perception.hp_unsure()).
func _show_pale() -> void:
	hp_bar.set_meta(&"pale", _pale / float(maxi(hp_bar.max_value, 1)) if hp_bar.visible else 0.0)
	var cb := _draw_pale.bind(hp_bar)
	if not hp_bar.draw.is_connected(cb):
		hp_bar.draw.connect(cb)
	hp_bar.queue_redraw()
	var mark: Label = hp_bar.get_node_or_null("Unsure")
	if _unsure and mark == null:
		mark = Label.new()
		mark.name = "Unsure"
		mark.text = IllusionTuning.current().unsure_mark
		mark.add_theme_font_size_override(&"font_size", 8)
		mark.add_theme_constant_override(&"outline_size", 3)
		mark.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.position = Vector2(hp_bar.size.x + 1.0, -6.0)
		hp_bar.add_child(mark)
	if mark:
		mark.visible = _unsure
		mark.position.x = hp_bar.size.x + 1.0


func _draw_pale(bar: ProgressBar) -> void:
	var share := float(bar.get_meta(&"pale", 0.0))
	if share <= 0.0:
		return
	var from := bar.size.x * (bar.value / maxf(bar.max_value, 1.0))
	var w := minf(bar.size.x * share, bar.size.x - from)
	if w > 0.0:
		bar.draw_rect(Rect2(from, 0.0, w, bar.size.y), IllusionTuning.current().pale_color)


# A bar of a pool in debt (Negative Energy) is empty, with a red back (_colour_pools() restores the usual one as it
# is shown again); the HUD's row says what is owed.
func _debt_back(bar: ProgressBar, level: float) -> void:
	if level < 0.0:
		bar.add_theme_stylebox_override("background", _flat(Color(0.55, 0.05, 0.05, 0.75)))


# A sealed pool (Unit.locked) marks the locked end of its bar: meta `lock` is that share of the bar, drawn
# dim and hatched over the bar's right end (_draw_lock()).
func _lock_mark(bar: ProgressBar, pool: Variant) -> void:
	bar.set_meta(&"lock", locked(pool) / float(maxi(raw_max(pool), 1)))
	var cb := _draw_lock.bind(bar)
	if not bar.draw.is_connected(cb):
		bar.draw.connect(cb)
	bar.queue_redraw()


func _draw_lock(bar: ProgressBar) -> void:
	var w := bar.size.x * float(bar.get_meta(&"lock", 0.0))
	if w <= 0.0:
		return
	var r := Rect2(bar.size.x - w, 0, w, bar.size.y)
	bar.draw_rect(r, Color(0, 0, 0, 0.7))
	for x in range(int(r.position.x), int(bar.size.x), 3):  # hatched
		bar.draw_line(Vector2(x, r.size.y), Vector2(x + 1, 0), Color(1, 1, 1, 0.3), 1.0)


func _show_faction() -> void:
	_show_side(faction, false, false)


# Stand-in art: a faint glow of the side's primary behind the sprite; the bars get its primary,
# darkened, as trim and its secondary behind HP. One whose side can't be told (shape) glows neutral grey;
# `dark`, it's painted black as well: a silhouette, what might be a monster in the brush.
func _show_side(f: Faction, shape: bool, dark: bool) -> void:
	sprite.modulate = SHAPE if dark else Color.WHITE
	glow.visible = shape or f != null
	if glow.visible:
		glow.modulate = Color(SHAPE_EDGE if shape else f.primary, GLOW)
		glow.scale = Vector2.ONE
	var edge := f.primary if f else SHAPE_EDGE  # no side to tell: neutral trim, so a lie's colours don't linger
	hp_bar.add_theme_stylebox_override("background", _flat(f.secondary if f else SHAPE_EDGE.darkened(0.5)))
	(trim.get_theme_stylebox("panel") as StyleBoxFlat).border_color = edge.darkened(TRIM_DARKEN)


# A mark that pops over it and fades within about a second (MARK_TIME): what the player's side has
# just come to think of it ("?" suspected, "!" seen through: HUD._show_units()). The latest is mark.
func pop_mark(text: String, colour: Color) -> void:
	if mark and is_instance_valid(mark):
		mark.queue_free()
	mark = Label.new()
	mark.text = text
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_theme_font_size_override(&"font_size", 16)
	mark.add_theme_color_override(&"font_color", colour)
	mark.add_theme_constant_override(&"outline_size", 4)
	mark.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.z_index = 10
	mark.size = Vector2(16, 18)
	mark.pivot_offset = mark.size / 2.0
	mark.position = Vector2(-8, -39)  # above its bars
	add_child(mark)
	mark.scale = Vector2.ONE * 0.4
	var tw := mark.create_tween()
	tw.tween_property(mark, ^"scale", Vector2.ONE * 1.25, MARK_TIME * 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(mark, ^"scale", Vector2.ONE, MARK_TIME * 0.1)
	tw.tween_interval(MARK_TIME * 0.35)
	tw.tween_property(mark, ^"modulate:a", 0.0, MARK_TIME * 0.4)
	tw.tween_callback(mark.queue_free)


func _flat(c: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = c
	return box
