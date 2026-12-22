class_name Effect
extends Resource

# Changes a unit stat. Any stat Unit.stat() knows works; the dropdown just guards typos
# (and stores names, not numbers, so reordering it can't corrupt saved skills).
# Perception stats take a kind as their tag: concealment/nullify [dark], trickery [sound], recon [trap].
# command / party: added to how far the leader's orders reach and how big its party can be.
# regen / poison: that fraction of max HP healed / lost as the unit's side starts a turn.
# bleed: HP lost as the unit's side ends a turn: `dice` + the mod in `dice_mod` of whoever put it
# on, at least 1 (Snare's Bleeding: 1d4 + the setter's dex mod).
# grappled: held - it must break free to move, and drowns while submerged each turn it ends held
# (Drown; Battle._break_free(), Battle._grip()).
# sleep: above 0, the unit can't act (Battle wakes it when an ally ends the turn beside it).
# ap / dex_ap: that fraction more AP each turn - the general and wis pools / the dex pool (Haste).
# relay: per point of strength mod, that share off the size penalty for moving through units - its
# own moves, and allies' through it - which can turn it into a boost (Battle.pass_cost()).
# trap_word: word of the traps it lays carries (1 + this) times as far, and allies it doesn't reach
# still get a vibe of them (Hazard Expert; Battle.lay()).
# defense: added to the Defense its armor sets; tagged, only against attacks carrying the tag or a
# child of it (physical: slash, pierce, blunt) - see Unit.defense().
# slots: hotbar slots a passive grants, typed by its first tag (magical, martial, specialist: they
# only hold skills carrying it) or untyped with none - see Unit.granted_slots().
# meander: tiles a turn it can walk while still standing still, passing by ground no stronger than
# that (Meander; Unit.still()).
# evaluates: tiles off it sees the rolls of allies using active skills, its own too (Self-evaluation;
# Battle.evaluators()).
# embellish: stats, highest first, that seem 20% higher to those it fools (Embellish;
# Perception.embellish()).
# brood: its stats seem 25% lower a point to those it fools; from 5, allies within (brood - 4) tiles
# seem 10% x (brood - 4) lower (Brood; Perception._seem()).
# conspire: toward allies within (conspire + cha mod) tiles (Perception.conspires_with()) its trick rank gains the conspire (a front
# or trickery to lie with, Perception.lies(), still needed), and each gives it (conspire - 1) trickery (Conspire; Perception._trick_sum()).
# ally_mitigate: the share of damage from allies blocked, on top of mitigate (Conspire).
# eyes_forward: ending its turn on a move, it looks this + wis mod tiles ahead, this to either side
# (Eyes Forward; Battle._look_ahead()).
# keen_eyes: its checks on things not beside it lose only distance / (this + 1) (Special Eyes;
# Battle.distance_penalty()).
# scrambled: it sees everyone's tags scrambled; investigating an ally may set that one straight (Haluca;
# Perception.unit(), Battle.inspect()).
# ire: that many ranks of its concealment and trickery defeated, against everyone (Ramut's Ire,
# a rank a stalled turn; Perception).
# coordinate: linked with the others the same Coordinate linked, it makes out what the best of them do,
# up to its rank in levels better (Battle.read()).
# max_hp: added to max HP (Burning Blade: str mod; Unit.refit()).
# powered: its Energy is Power, which never comes back on its own; what grants Energy grants it Power
# (Powerful; Unit.powered(), Unit.grant_energy()).
# pulse: as its side's turn starts, once every (its side's lives left, at least 1) turns, it heals
# allies within PULSE_REACH tiles (1d4 + 5% of their max HP) x this (Regeneration Pulse; Battle._pulse()).
# damage: that fraction more damage dealt with skills (wauaw; Battle.cast()).
# unmask_gain / uncover_gain: Sweet Nothings back for unmasking a foe it took for friendly or neutral /
# for each level of concealment it takes off a hiding foe (Analysis Dialysis; Battle._dialysis()).
# level: added to its level - a buff, or a curse (Unit.lv()): slots and armor follow; slots a curse
# takes stay on the bar, sealed.
# Skill attributes (Unit.skill_stat()): asked with a skill's tags (and damage, for one that deals any:
# Skill.query()), and only for the skills in `skills` when it lists some.
# range: added to the skill's range (Staff: magical, +rank; Broadsword: damage, +0.5 a rank).
# rank: added to the skill's rank, where it has it (Broadsword: Strike, +rank).
# opening_ap: that fraction more general AP on its first turn of a battle (Dagger: 20% a rank).
# sap: as its side's turn ends, it drains this much Energy (Power) a rank from units of other sides
# within its sap reach, HP once their Energy is gone, while some starpower source isn't full
# (Starsap; Battle._sap()).
# starkind: its max HP is its max Power; off the star lattice it loses (1 - 0.2 x rank) of its max HP
# as its side's turn ends (Starkind; Battle._starkind()).
# sickness: as its side's turn starts, it loses that fraction of its max HP - or is cleansed of it,
# starting the turn at full HP (Resurrection Sickness; Battle._mend()).
# reforming: stacks toward reforming as a Starman (Battle._starkind()).
# breathless: its curses (skills tagged curse that land, or deal damage) give their target a stack of
# Asphyxia, each 1% x this of its max HP gone (Breathtaking; Battle._choke()).
# asphyxia: that share of max HP gone a stack (Unit.refit()); stacks start falling after (1 + the
# Breathtaking rank) of its turns.
# brace: armor ranks added to checks (Unit.check_bonus()): its tags are the armor weights it works with
# (none: any), `checks` the stats (mental: int, wis, cha), `kind` offensive or defensive (none: both);
# the armor's rank x this, up to the skill's rank (the Bracing passives).
# move_ap / skill_ap: that much more dex (moving) / wis (skill) AP each turn (Aethendine, Ignauldron,
# Invigorating Bracing).
# Strike (chain skills; Battle._chain()):
# decisive: after a critical, its remaining hits always land; damage by the higher of dex and str mod.
# single: one attack only (Brutal Strike). brutal: its first hit adds its weapon's rank + this.
# steady: its first this hits take no penalty, and a miss among them doesn't end it (Strike Out).
# featured: its first this hits add its cha mod, up to this (Striking Features).
# recording: its first this hits try to curse the target's leftmost skill a rank down (Record Striker).
# restrike: landing 12 hits in one use, it strikes again at once, this - 1 hits more (Strike!).
# elemental: its Strikes carry its element, the first hit + its highest mental mod (Elemental Mastery).
# humble: that much max HP cut (Humble; Unit.refit()).
# shackled: the shackles bound on it (Item.binding) are locked while this lasts - a debuff, so cleansing
# unlocks them (Behaviours/bind.gd, Battle.unshackle()).
# affinity: tagged offensive, supportive or defensive - shifts the cost curve of skills serving that
# posture, and so the ranks their points buy, at once (Offender +1, Unsupportive and Indefensible -1;
# Unit.affinity(), Unit.worth()).
# self_known: levels it knows itself at (Self-reflection, Meditate): how far a Meditation lets it shift
# its stats (Battle.respec()).
# abandon: its trees' defensive and supportive prerequisites can be skipped (Reckless Abandon; Unit.missing()).
# hardy: con mod counts (1 + this) times in the max HP each level brings (Hardy; Unit.level_hp()).
# flamecharmed: from rank V, allies' fire heals it for 25% x (this - 4) of what they deal (Flamecharmed;
# Unit.hit()).
# cinders: rank of its rightmost hotbar slots burn: using a skill in one burns it (Cindering;
# Unit.burning_slots()).
# irradiate: an offensive light-damage skill's roll beating Defense deals the overage as more light
# damage, up to this + cha mod (Irradiate; Battle.cast()).
# check: added to its checks of `kind` (offensive, defensive; none: both), in the stats in `checks`
# (none: any) - armor or not (Turtle Tactics: +2 a rank defensive, -1 a rank offensive; Unit.check_bonus()).
# base_ap: that much more general AP each turn, never below 0 (Interdict: less the caster's str mod).
# guard: the share of damage it blocks from sources in the 90 degree cone it faces (Shields Up!;
# Unit.guard, Unit.hit()).
# obstruct: enemies entering a tile next to it pay the larger of half its size penalty and half its con
# mod / 10 more movement, + 25% a point of this (Obstruct; Battle.obstruction()).
# lovely: its love skills used on an adjacent ally also heal it this share of its max HP (Lovely Caster;
# Battle._lovely()).
# impassioned: added to a skill's primary mod used on an adjacent unit (Impassioned Fighter;
# Battle.passion()).
# regen_hp: HP healed as the unit's side starts a turn, on top of regen (Rejuvinate's cha mod).
# strategy / tactics: a leader commands that many more allies a turn / gives each that many more orders,
# on top of what its charisma allows (Strategist, a Strategy Guide / Tactician, a Tactician's Playbook;
# Command.ally_cap(), Command.order_cap()).
# command_mod: added to its cha mod wherever Command reads it - reach, party size, slots, both caps -
# and nowhere else (Grand Design; Command.rank_of()).
# stamina: the holder's exhaustion counts are divided by 1 + this (Stamina: 1 a rank;
# Exhaustion.of())
# jammed: above 0, it has lost its reactions: it can't dodge (Battle.evade()), guard
# (Unit.guarding()) or obstruct (Battle.obstruction()) - Jam; a helpless unit has lost them too (Unit.reacts())
# focus: added to a ranged attack's roll when paying for it spends the last of its holder's Focus
# (Unit.focus_bonus(); Skills/focus.tres, 1 a rank)
# overcharge: marks the Overcharge status: its holder's buffer, Unit.overcharge points, spent
# before any of its own on a cost and decaying to nothing as the status runs out
# (Unit.add_overcharge(), Unit.tick())
# helpless: above 0, it can't act, move or take orders - tapped - unless something lets it act
# anyway (mindless; Unit.helpless(), Unit.stopped()). Stunned
# mindless: helpless, it still takes this many skill uses a turn in a reduced capacity, its mental
# stats counting as 1 (Mindless Fury: its rank; Unit.stopped(), Unit.reduced())
# drone: ordered past its leader's command caps, it still takes orders, in a reduced capacity, its
# mental mods capped at + this (Drone: its rank; Command.tapped(), Unit.overdriven)
# hale: above 0, executes against it go by its full HP, not what it has left
# (Unit.execute_share(); Intervention's Bless)
# defer: on its last life, a death is put off this many of its side's rounds (once a battle), what
# harmed it in the last that many rounds replayed as each ends; then a check against an execute at
# this rank (Borrowed Time; Unit.defer(), Battle._borrowed())
# tow: a grip with it drags the unit it holds along its holder's next move, up to this many tiles
# the same way, and ends as its holder's turn ends (Battle.travel(), Battle.end_turn(); Hitch)
# winded: AP it loses at once if acting, else as its next turn opens (Unit.refresh(); Bludgeon)
# foresight: hazard estimates more a turn it can make on top of its int mod (HUD.foresight(): the
# Battle UI's will-consume forecast of known traps and fire)
# per_tile: HP lost for each tile it walks while this lasts (x rank when per_rank; its tags are
# the damage's, none: environmental), unless it is standing still: Meander of at least the
# effect's rank (its level) passes by the first Meander-rank tiles of a turn (Battle.travel(),
# Unit.wards())
# regain: AP back to a pool the moment it is put on, up to what that pool started the turn with:
# its tag names the pool (dex: dex AP, wis: wis AP; none: the general pool). Never lasts
# (Unit.afflict(), Unit.regain(); Warcry's Charge!)
# shove / fear / entrance: forced moves, as it is put on (Battle.drive(); amount tiles, x rank with per_rank,
# x its strength), driving its holder straight away from whoever put it on (shove, fear) or drawing it
# toward them (entrance) - a grapple on either side ends. Shove is a force on the unit: no movement spent, it doesn't turn. Fear and
# entrance are the unit moving itself: it faces where it goes and pays the tiles in movement and AP. Shove is instant
# (nothing stays on, and one that hits a unit or the edge hurts: Battle.displace()); fear and entrance last
# their turns, and move it again as each of its own turns starts (Battle._frighten()). The tags of the same
# names ride on the move and on any damage it does.
# unshape: forced out of any shape, form or mist as it is put on (Battle.unshape(), via drive()):
# neutralized as &"unshaped"; nothing stays on the unit
# crit_range: faces below a natural 20 its attack rolls also land in crit range, never below 2
# (Battle.attack_check(); Backstab: rank; Discipline's points add beside it)
# glancing: its attacks (of its tags: Glancing Strike's, strike) roll at disadvantage, and one whose
# better d20 would have hit glances instead of missing (Battle.attack_check(); Glancing Strike)
# opening_rolls: + this to each of its first this attack rolls in each skill use (a Strike's many hits,
# its restrikes; Unit.rolls_made, Battle.use_of(); Battle.attack_check(); Glancing Strike: rank)
# no_traits: above 0, its traits (skills tagged trait) are suppressed: they stop working as if
# unequipped, then come back (Unit.traits_suppressed(), Unit.equipped()); read from its timed
# statuses only, never its passives. Unused by any skill yet
# attack_stat: its attacks (of its tags and skills, if it names any) may use the stat in checks
# for their attack mod where it is higher (Unit.attack_stat(); Striking Features, Striking
# Intellect)
# bonus_slots: sure hotbar slots a skill on the bar converts into bonus slots of its tag's type
# (Cram: caster bonus slots), per rank: a skill there works only while it carries the type and no
# pillar skill on the bar is disabled; wear on it is x rank (Unit.bonus_slots())
# postpone: above 0, skills disabled on it wait: each disabling is held, not counting down, and
# its curse debuffs (statuses bearing curse) don't count down either, until no postpone is left on
# it - then the disablings land for their full turns (Coyote Charm; Unit.disable(), Unit.tick())
# overcome: a debuff to be overcome first: cleansing takes its ranks before any other's, and a
# heal (Battle.mend()) only wears max(its power, 1) of its ranks away, doing nothing else, until
# it is gone (Curse of the Coyote; Battle._strip(), Battle.mend())
# prep_use: preparation uses of the kind its tag names (survey, evaluate, inquire): how many times
# in preparation it may spend that use on a target (Prep.total(); Battle.prepare())
# disturbed: above 0, it is Disturbed: it can't be commanded or issue commands, and takes its turn
# under the AI by its own behaviour (Unit.disturbed(); Command.could_order(), Command.idle();
# Disturbance)
# betrayal: that fraction more damage dealt with skills to a target that trusts it
# (Battle._trusts(): it reads the holder as an ally or can't make out its side). Siren's Rake:
# 1.0, double; Battle.cast().
# detective: recon it keeps on what it sees through by its own look (a stack of suspicion it
# earns: Battle.suspect(); Detective)
# fusillade: attack rolls after its first ambush that ambush too, seen or not (Battle.ambushes():
# Ambush Fusillade)
# power_siphon: as its side's turn ends, it loses this share of its max HP and gains this share of its
# max Power (Energy if not powered), each at least 1 (Power Siphon: a generator's
# circuit; Battle._siphon()). Standing on a source (generator, startile, starpane) it gains only; beside
# one it is put on only by a failed medium Constitution check, the source's rank a penalty (end_turn())
# healed: share more HP a heal tagged like its tags gives it, x rank (Undead: dark and undead
# heals +5% a rank; Unit.heal())
# seal: locks points of a pool out of its holder's usable max until its source is gone: its tag
# names the pool (energy, mana...), the tag debt lets it drive the pool into debt; amount points,
# or with op mul that share of the pool's max (x rank with per_rank). Not timed: each one stacks
# (Unit.afflict(), Unit.seal(); Starnest, startiles)
# debt: tagged with a pool (energy, mana...): the share of its max that pool may be owed below 0,
# 1.0 down to -max (Negative Energy; Unit.debt_floor()). Debt is paid before gains count, and they
# come at 1 - half the debt's share of max
# acts_as: tags [pool, reserve]: its pool (energy or a reserve id) follows another reserve's
# rules, name and colour (Mana Resonance: energy as mana; Starpower: mana as starpower, a
# Reserves/ file; Unit.view())
# pool_max: added to the max of the pool its tags name (a reserve id; Unit.pools(): Starpower
# +rank)
# cost_ap: a cost paid from the pool its tags name (energy or a reserve id) is AP instead, this
# many AP a point (Mana Resonance; Unit.cost_from(), ap_cost())
# wear: exhaustion's wear on its skills is x(1 + this / the skill's rank) (Mana Resonance;
# Unit.wear_penalty())
# alt_bar: tagged with a skill tag: while it counts (its toggle on), its holder's hotbar is a
# second bar for that tag - its pillars and always-on passives stay, the rest holds only skills
# bearing the tag, set up as it likes and kept between switches (Manifest Starchitecture: power;
# Unit.show_bar())
# cost_div: a skill attribute: the cost (not AP, not a seal) of skills of its tags is divided by
# this, when above 1 (Manifest Starchitecture: its rank, on power skills; Unit.price())
# disarm: above 0, its weapon slot is disabled: Unit.wielding() is null, so the weapon lends no
# effects, skills, tags, damage tag, stat or weapon bonus, and weighs nothing (Unit.items()); read
# from its timed statuses (Snatch; Effects/disarmed.tres)
# weapon_rank: added to its wielded weapon's rank, per rank of the status: scales the weapon's
# per_rank effects and Brutal Strike, and adds that much damage to its weapon's strength attacks
# like an enchantment (Unit.weapon_rank(); Snatch's Plunder)
# coordinates: tiles within which a unit it keeps (its pet) coordinates with it, its own temper
# set aside (Unit.partner(), Bio coordinated: Field Training)
# wary: above 0, it is Wary: it can't be ambushed (Battle.ambushes()) and rests half as well
# (Unit.recover()); Effects/wary.tres, the Wary check (Battle._wary_check())
# hypervigilance: above 0, it makes Wary checks whatever its wisdom, and any unit hidden from it
# counts, neutrals and allies too: false positives (Battle._wary_check(); Hypervigilance)
# forgotten: its memories are lost while on it (Unit.forgotten(), Battle._on_forgetting())
# information: points added to (or, below 0, taken from) a unit's information level: the mean of
# its int, wis and cha, or the stat a read leads with (Unit.information()); Brainfog and Numbed
# lower it
# rest_efficiency: above 0 it recovers faster while resting, below 0 slower: Energy, reserves and
# HP a resting turn scale by Vigil.tuning().rest_rung to the power of it (Unit.recover(); Hypervigilance
# -1, Wary -1)
# cost_efficiency: rungs of Skill Cost Efficiency: below 0 a skill costs more AP and reserve, each
# rung Pricing.TABLE rung of its price more, per rank (Surge; Pricing.ap_at(), cost_at())
# exhaust: a use of a skill counts as this many uses toward its exhaustion, 1 or less: as one
# (Surge: x its rank; Exhaustion.used())
# boon: rank added to a beneficial skill used on its holder, tagged like its tags (Dark Form: dark
# support; Battle.cast_of())
# dex_lost: share of the dex part of its armor (Unit.armor_dex()) that stops counting while it
# lasts, 1: all of it (Lurch's Lurched; Unit.armor_defense())
# frail: rungs harder, a rank, its defensive checks and saves are against effects carrying one of
# its tags, each rung CheckTuning.rung_dc less (Dark Form: light; Unit.check_bonus())
# placate: tiles around it (its rank - 1) where a foe it fools pays more movement to walk, its
# lure (Illusion: Blinthe's Beautiful Boy; Battle.lure_cost())
# rest_move: tiles it may walk in a turn and still count as resting (Unit.still(): a rest-tagged skill stays
# usable, Hide holds); the most of this and Meander
# trained_eye: mods of a stat's overage over wis that count 1:1, not 2:1, when it judges by that
# stat instead (Insight.bonus(); Trained Eye)
# con_ap: Con AP: a pool of AP that is spent on nothing but taking AP penalties in its holder's
# place (and, with movement_ap, walking), its size this x (1 + half its con mod, 0 up)
# (Constitution AP; Unit._pools(), Unit.dock_ap())
# movement_ap: its tags name the AP pools (AP.only: con) that may pay for walking, at
# MoveTuning.efficiency's price (Endurance Runner; Unit._walks())
# hp_doubt: how crudely others read this unit's HP, and a ? on it: a brave face, a front
# (Perception.hp_doubt())
# groom: a kept unit's exhaustion wear is divided by its keeper's total of this, at least 1
# (Heavy-duty Grooming Kit: its rank; Unit.groomed())
# pet_ap: dex AP its kept unit gets on its first turn, and as a turn opens after it landed an
# attack on a foe the turn before (Friendship Disc; Unit._pools())
# resolve: stacks of Resolve a unit carries (Effects/resolve.tres, Resolve): pro-social weights
# grow and service wear eases with each (Social.weigh(), Battle._settle_wear())
# resolute: ranks of Resolute: it is never organically anxious (Anxiety), and up to this many
# times a battle what would stack unease stacks Resolve instead (Resolve.convert())
# leader: ranks of Leader Among Men: allies within this many tiles share the Resolve it gains,
# each up to this minus its distance (Resolve.gain())
# respect: ranks of Mutual Respect: a keeper and its pet are not stressed by each other's hurts
# (Anxiety.on_hit()), and earn up to this much Bond by following their planner's pick together
# (Partners)
# panicked: above 0, it is having a panic attack: rest-locked (Unit.rest_blocks, Battle travel)
# until its unease falls to the lower of its wis and con mods (Anxiety.judge)
# values: what its tagged reads are worth to this unit, HP a point, replacing the default
# (Valuation.price(): Torment prices unease up, Resolute at 0)
# transmit: tiles within which it shares all it makes out with its side (Battle.synergized():
# Transmit)
# prime: a passive: as its side's turn ends with it having waited (rested) through it, primes the
# status Primed on it, for the tags this effect carries (none: any skill): its next skill bearing
# one is used a rank higher, and its next amount x rank gains of a reserve those tags pay for
# (Reserve.only; patron: Sweet Nothings) bring one more each (Chant; Battle._prime(),
# Unit.prime()).
# primed: the status Primed (Effects/primed.tres, put on by Unit.prime()): an Effect's tags say
# which skills it lifts a rank; the first use of one spends that (Unit.spend_primed()), and its
# rank is the gains of a patron reserve it still brings one more (Unit.gain()); ended by being
# interrupted (Unit.unprime()).
# recall: ranks of Recall, tagged place (Surveyor: tiles/locales) or force (Spy: units/squads):
# slots (and detail) added to what it can remember (Memories.place_slots(), force_slots(),
# detail()).
# foreboding: a share added to the harm a unit believes its next action or stay will do it
# (CertainDeath.bias(): false skulls; Dread)
# tether_ease: weight off the tether of every summon its holder brings in (Tether.ease(): a
# quality item, a summoner's passive)
# death_sight: tiles its death sight reaches: allies (itself too) within it read their deaths
# sharper, the more the nearer (CertainDeath.sight(); Grave Sight)
# fret: unease it takes as each of its side's turns begins, after it calms, no check
# (Anxiety._on_turn(), Anxiety.unsettle(): Resolute and Cool still apply; Phantom Pain ??)
@export_enum("luck", "mitigate", "initiative", "reach", "movement", "move_cost", "size",
		"strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma",
		"recon", "concealment", "trickery", "nullify", "trap_power", "persona",
		"command", "party", "regen", "poison", "sleep", "ap", "dex_ap", "relay", "trap_word",
		"defense", "slots", "meander", "evaluates", "embellish", "brood", "conspire", "ally_mitigate", "ire",
		"bleed", "grappled", "eyes_forward", "keen_eyes", "scrambled", "damage", "unmask_gain", "uncover_gain", "coordinate", "max_hp", "powered", "pulse",
		"level", "range", "rank", "opening_ap", "sap", "starkind", "sickness", "reforming", "synergy",
		"check", "base_ap", "guard", "obstruct", "lovely", "impassioned", "regen_hp", "mist",
		"breathless", "asphyxia", "irradiate", "humble", "flamecharmed", "cinders", "brace", "move_ap", "skill_ap",
		"decisive", "single", "brutal", "steady", "featured", "recording", "restrike", "elemental", "hardy", "shackled", "affinity", "abandon", "self_known",
		"discipline", "natural_talent", "strategy", "tactics", "command_mod", "stamina", "jammed", "focus", "overcharge", "helpless", "mindless", "drone", "hale", "defer", "tow", "winded", "foresight", "per_tile", "regain", "shove", "fear", "entrance", "unshape", "crit_range", "glancing", "opening_rolls", "no_traits", "attack_stat", "bonus_slots", "postpone", "overcome", "prep_use", "disturbed", "betrayal", "detective", "fusillade", "power_siphon", "healed", "seal", "debt", "acts_as", "pool_max", "cost_ap", "wear", "alt_bar", "cost_div", "disarm", "weapon_rank", "coordinates", "wary", "hypervigilance", "forgotten", "information", "rest_efficiency", "cost_efficiency", "exhaust", "boon", "dex_lost", "frail", "placate", "rest_move", "trained_eye", "con_ap", "movement_ap", "hp_doubt", "groom", "pet_ap", "resolve", "resolute", "leader", "respect", "panicked", "values", "transmit", "prime", "primed", "recall", "foreboding", "tether_ease", "death_sight", "fret") var stat := "luck"
# mul: multiplies the stat after everything is added; scale: multiplies it by 1 + amount (x rank with per_rank:
# Floaty's jumps, x(rank + 1)); divide: divides it by 1 + amount (x rank: Floaty's movement, /(rank + 1))
@export_enum("add", "mul", "scale", "divide") var op := "add"
@export var amount := 1.0
@export var tags: Array[StringName] = []  # only counts for queries carrying one of these (or a child of one); empty: always
@export var bears: Array[StringName] = []  # tags the status itself bears, as a skill's tags (cc: it impairs the unit's ability to act): what rules and gear that deal with a kind of status read (Unit.afflicted()). Not `tags`, which filters what its stat counts on
@export var skills: Array[Skill] = []
@export var checks: Array[StringName] = []  # brace: the stats of the checks it adds to (mental: int, wis, cha)
@export var kind := &""  # brace: offensive or defensive checks only; empty: both
@export var armored := false  # only while its holder wears armor to some effect (Unit.armored(): Invigorating Bracing's AP)  # a skill attribute (range, rank): only for these skills; empty: any the tags allow
@export var per_stat := &""  # optional scaling: amount x floor(stat / per), e.g. charisma / 10
@export var per := 10
@export var per_mod := &""  # optional scaling: amount x the holder's mod in this stat (Mage Armor: intelligence). On a `check` effect: its mod in this stat, from 0 up to the skill's rank (set per_rank, so rank modifiers move the cap), added to the checks it names (Unit.check_bonus())
@export var per_rank := false  # amount x the skill's rank (Hex III: luck -3)
@export var min_rank := 0  # only from this rank of the skill up (Wary V: traps hit enemies harder)
@export var above_hp := 0.0  # only while hp is above this fraction of max (Stoneskin: 0.85)
@export var first_use := false  # only before its holder has used a skill this turn (Unit.uses_turn: Surge)
@export var rested := false  # only while its holder rested through its last turn (Unit.rested_turns: Conductor's command limits and range)
@export var unless_on: Array[StringName] = []  # off while the unit stands on ground with these tags (Oceanic: water, wet)
@export var only_on: Array[StringName] = []  # only while the unit stands on ground with one of these tags (Seaborn: water); empty: anywhere. Unit.stat() reads it
@export var name := ""  # a condition it's part of ("Haste": ap and dex_ap), shown as one; empty: its stat
@export var turns := 0  # put on a unit: lasts this many of its turns (0: as the skill or ground says)
@export var wound := false  # tagged wound: a heal of at least its rank clears it (Battle.mend())
@export var dice := Vector2i.ZERO  # bleed: rolled each turn...
@export var dice_mod := &""  # ...plus the mod in this of whoever put it on (Snare: dexterity)
@export var by_mod := &""  # put on a unit: its amount x the mod (at least 0) in this of whoever put it on, fixed as it's put on (Interdict: str mod AP off; Rejuvinate: + cha mod HP; Battle.cast())
@export var ease := 1  # how easy it is to remove: cleansing or dispelling takes this many of its ranks for each spent (Level Down 2, Level Up 4; Battle._strip())
@export var arc := false  # put on a unit: its amount is a step, climbing a step a turn to the middle of its turns, then back down (wauaw: 10%, 20%, 30%, 20%, 10%)


const TITLES := {"mitigate": "Damage taken", "move_cost": "Move cost", "trap_power": "Trap power",
		"regen": "Heal", "poison": "Poison", "ap": "AP", "dex_ap": "Dex AP", "trap_word": "Trap word",
		"slots": "Skill slots", "prep_use": "Preparation", "rest_move": "Walking while resting", "evaluates": "Self-evaluation", "ally_mitigate": "Friendly fire taken",
		"eyes_forward": "Eyes forward", "keen_eyes": "Keen eyes", "scrambled": "Scrambled", "damage": "Damage dealt", "betrayal": "Damage to the trusting",
		"unmask_gain": "Unmasking", "uncover_gain": "Uncovering", "max_hp": "Max HP", "powered": "Power", "pulse": "Regeneration Pulse",
		"range": "Skill range", "rank": "Skill rank", "opening_ap": "Opening AP", "brace": "Bracing",
		"move_ap": "Dex AP", "skill_ap": "Skill AP", "sap": "Starsap",
		"sickness": "Resurrection Sickness", "hardy": "Hardy", "shackled": "Shackled", "affinity": "Affinity", "abandon": "Reckless", "self_known": "Self-knowledge",
		"discipline": "Discipline", "natural_talent": "Natural Talent",
		"check": "Checks", "base_ap": "AP", "guard": "Shields Up", "obstruct": "Obstruct", "placate": "Placate", "lovely": "Lovely Caster",
		"impassioned": "Impassioned", "regen_hp": "Heal", "mist": "Mist",
		"strategy": "Allies commanded a turn", "tactics": "Orders per ally a turn", "command_mod": "Cha mod when commanding",
		"mindless": "Mindless Fury actions", "drone": "Drone", "hale": "Hale ??", "defer": "Borrowed Time",
		"per_tile": "Damage per tile walked", "regain": "Regain ??", "fear": "Fear", "shove": "Shove", "entrance": "Entrance", "unshape": "Unshape ??",
		"crit_range": "Crit range ??", "glancing": "Glancing ??", "opening_rolls": "Opening attacks ??", "no_traits": "Traits suppressed ??", "attack_stat": "Attack stat ??",
		"postpone": "Disablings postponed ??", "overcome": "To be overcome ??", "seal": "Seal", "debt": "Debt",
		"acts_as": "Acts as ??", "pool_max": "Max ??", "cost_ap": "Paid in AP ??", "wear": "Wear ??", "alt_bar": "Second hotbar ??", "cost_div": "Cost divided ??", "disarm": "Disarmed", "weapon_rank": "Weapon rank ??", "wary": "Wary", "hypervigilance": "Hypervigilance", "rest_efficiency": "Rest Efficiency", "cost_efficiency": "Skill Cost Efficiency", "exhaust": "Exhaustion weight ??", "boon": "Boon ??", "dex_lost": "Dex armor lost ??", "frail": "Frail ??"}
static var _MOD := RegEx.create_from_string("\\b(str|dex|con|int|wis|cha) mod\\b")
static var _NUM := RegEx.create_from_string("[+-]?\\d+(\\.\\d+)?%?")
const ENDLESS := 999.0  # a command bonus this big has no limit (Quartz Ring)
const HARMFUL := ["move_cost", "per_tile", "poison", "sleep", "ire", "bleed", "grappled", "scrambled", "sickness", "asphyxia", "humble", "cinders", "shackled", "jammed", "helpless", "fear", "entrance", "shove", "no_traits", "overcome", "disturbed", "disarm", "dex_lost", "frail", "winded"]  # more of these is worse for whoever has them


# "Luck: -3", "Damage taken: -40% (physical), above 85% HP", "Heal: 10% each turn", at a skill rank.
func describe(rank := 1) -> String:
	return Glossary.plain(markup(rank))


# describe() in Glossary markup.
func markup(rank := 1) -> String:
	var id := StringName(name.to_lower())
	if name and id in Glossary.TERMS and name != title():  # a status with a term of its own (Numbed) wears it
		return "%s (%s: %s)" % [Glossary.term(id, name), linked_title(), marked(rank)]
	return "%s: %s" % [linked_title(), marked(rank)]


# value() in Glossary markup: the mods it names are its holder's own (offense), a number growing with
# rank is gold, and conditions with a term go by it (Held, Asleep).
func marked(rank := 1) -> String:
	var v := value(rank)
	if stat == "grappled":
		v = Glossary.term(&"held", "held")
	elif stat == "sleep":
		v = Glossary.term(&"asleep", "can't act")
	elif stat == "jammed":
		v = Glossary.term(&"jammed", "no reactions")
	elif stat == "helpless":
		v = Glossary.term(&"helpless", "helpless")
	elif stat == "hale":
		v = "%s go by its full HP" % Glossary.term(&"execute", "executes")
	elif stat == "postpone":
		v = "skills %s on it wait, not counting down, and so do its curses, until this ends" % Glossary.term(&"disabled", "disabled")
	elif stat == "overcome":
		v = "cleansing takes it before anything else, and a heal only wears it away"
	elif stat == "defer":
		var n := roundi(amount * (rank if per_rank else 1))
		v = "on its last life, death put off %d round%s (once a battle) - what harmed it in the last %d replayed in order as each ends - then a %s against an %s at rank %d" % [
				n, Prep.s(n), n, Glossary.term(&"check", "check"), Glossary.term(&"execute", "execute"), n]
	v = _MOD.sub(v, "{o:$1 mod}", true)
	if per_rank:
		v = _NUM.sub(v, "{r:$0}")
	return v


func title() -> String:
	return TITLES.get(stat, stat.capitalize())


# Stats whose title links to their Glossary term (the stat's own id, bar these): a tooltip reaches its definition.
const TITLE_TERMS := {"information": &"information", "rest_efficiency": &"rest_efficiency", "cost_efficiency": &"cost_efficiency",
		"exhaust": &"exhaust", "boon": &"boon", "dex_lost": &"dex_lost", "frail": &"frail", "forgotten": &"memories"}


# title() as a Glossary link when its stat has a term (TITLE_TERMS), else plain.
func linked_title() -> String:
	return Glossary.term(TITLE_TERMS[stat], title()) if stat in TITLE_TERMS else title()


# What it's shown under: the condition it's part of, or its stat.
func label() -> String:
	return name if name else title()


# "Poison: 5% each turn", "Haste: AP +10%, Dex AP +20%" - a condition's effects as one line (in
# Glossary markup, marked_up).
static func summarize(group: Array[Effect], marked_up := false) -> String:
	var parts := group.map(func(e: Effect):
		var v := e.marked() if marked_up else e.value()
		return v if e.title() == e.label() else "%s %s" % [e.linked_title() if marked_up else e.title(), v])
	return "%s: %s" % [group[0].label(), ", ".join(parts)]


# Effects by label() in order of first appearance, each group a condition.
static func conditions(effects: Array[Effect]) -> Array[Array]:
	var out: Array[Array] = []
	var at := {}
	for e in effects:
		if e.label() not in at:
			at[e.label()] = out.size()
			out.append([] as Array[Effect])
		out[at[e.label()]].append(e)
	return out


# +1 if it helps whoever has it, -1 if it hurts them.
func helps() -> int:
	var up := amount > 1.0 if op == "mul" else (amount < 0.0 if op == "divide" else amount > 0.0)
	return (1 if up else -1) * (-1 if stat in HARMFUL else 1)


func value(rank := 1) -> String:
	var x := amount * (rank if per_rank else 1)
	var text: String
	if stat == "seal":
		text = "%s locked out of its usable max%s until what holds it is gone" % [("%s%% of the max" % Skill.num(x * 100.0)) if op == "mul" else Skill.num(x), ", and may take it into debt" if &"debt" in tags else ""]
	elif stat == "debt":
		text = "may owe up to %s%% of its max below 0; debt is paid before gains count, at an efficiency of 1 less half the debt's share of max" % Skill.num(x * 100.0)
	elif stat == "acts_as" and tags.size() > 1:
		text = "its %s acts as %s%s" % [tags[0], tags[1], " (Power: refilled by what refills Power, the star lattice most, and by itself as Mana is; pays only Power skills)" if tags[1] == &"starpower" else ""]
	elif stat == "pool_max":
		text = "+%s max %s" % [Skill.num(x), ", ".join(tags)]
	elif stat == "cost_ap":
		text = "a cost paid in %s is %s AP a point instead" % [", ".join(tags), Skill.num(x)]
	elif stat == "alt_bar":
		text = "its hotbar becomes a second bar of %s skills, set up as it likes (pillars and always-on passives stay); switching back is free" % ", ".join(tags)
	elif stat == "cost_div":
		text = "%s skills cost /%s (not their AP, nor what they seal)" % [", ".join(tags), Skill.num(x)]
	elif stat == "wear":
		text = "exhaustion wears it x(1 + %s / rank) as much" % Skill.num(amount)
	elif op == "mul":
		text = "x" + Skill.num(x)
	elif op == "scale":
		text = "x" + Skill.num(1.0 + x)
	elif op == "divide":
		text = "/" + Skill.num(1.0 + x)
	elif stat == "mitigate":
		text = _signed(-x * 100.0) + "%"
	elif stat in ["regen", "poison"]:
		text = "%s%% each turn" % Skill.num(x * 100.0)
	elif stat == "per_tile":
		text = "%s damage for each tile it walks (Meander at least the effect's rank passes by the first tiles)" % Skill.num(x)
	elif stat == "regain":
		text = "%s AP back at once" % Skill.num(x)
	elif stat in ["shove", "fear", "entrance"]:
		return "%s %s tile%s %s it%s" % ["driven" if stat == "shove" else "walks", Skill.num(x), Prep.s(x), "toward whoever put it on" if stat == "entrance" else "straight away from whoever put it on", ", no movement spent; it hurts if it hits something" if stat == "shove" else ", spending its movement, and again as each of its turns starts while it lasts"]
	elif stat == "sleep":
		text = "can't act till an ally ends the turn beside it"
	elif stat == "jammed":
		text = "no reactions: it can't dodge, guard or obstruct"
	elif stat == "disturbed":
		text = "%s: it can't be commanded or give commands, and acts on its own by its behaviour" % Glossary.term(&"disturbed", "disturbed")
	elif stat == "attack_stat":
		text = "%s attacks may use %s for the attack mod if it is higher" % ["its" if skills.is_empty() else ", ".join(skills.map(func(k): return k.name + "s")), ", ".join(checks.map(func(k): return String(k).left(3) + " mod"))] if not checks.is_empty() else "attacks use a stat of its choice"
	elif stat == "no_traits":
		text = "its traits are suppressed: they do nothing while it lasts"
	elif stat == "wary":
		text = "%s: it can't be ambushed, and rests half as well" % Glossary.term(&"wary", "Wary")
	elif stat == "hypervigilance":
		text = "makes %s checks at any wisdom, and every unit hidden from it counts, neutral or friend (false positives); it can't be ambushed, takes every other side for a foe and trusts no one, allies included" % Glossary.term(&"wary", "Wary")
	elif stat == "disarm":
		text = "disarmed: its weapon slot is disabled, so its weapon does nothing while it lasts"
	elif stat == "weapon_rank":
		text = "%s to its weapon's rank, and to its damage on strength attacks" % _signed(x)
	elif stat == "helpless":
		text = "helpless: it can't act, move or take orders"
	elif stat == "bleed":
		text = "%dd%d%s HP as each of its turns ends" % [dice.x, dice.y, " + %s mod" % String(dice_mod).left(3) if dice_mod else ""] if dice != Vector2i.ZERO else "%s HP as each of its turns ends" % Skill.num(x)
	elif stat == "grappled":
		text = "held: must break free to move; drowning while submerged hurts it each turn it ends held"
	elif stat == "ire":
		text = "%s rank%s of its concealment and trickery defeated, against everyone" % [Skill.num(x), Prep.s(x)]
	elif stat == "damage" and per_rank:
		text = _signed(x * 100.0) + "%" + (" (%s%% per rank)" % _signed(amount * 100.0) if rank > 1 else " per rank")  # (the user's words for Sally: "+20% damage per rank"; the total at rank > 1 is what Unit.stat() sums)
	elif stat in ["ap", "dex_ap", "damage", "betrayal"]:
		text = _signed(x * 100.0) + "%"
	elif stat == "check":
		text = "%s to %s%schecks" % [_signed(x), (String(kind) + " ") if kind else "", (" or ".join(checks.map(func(c): return String(c).left(3))) + " ") if not checks.is_empty() else ""]
	elif stat == "base_ap":
		text = "%s each turn" % _signed(x)
	elif stat == "guard":
		return "blocks %d%% of damage from sources in the 90 degree cone it faces" % roundi(x * 100.0)
	elif stat == "placate":
		return "foes it fools pay %s more movement to enter a tile within %s tiles of it (rank - 1)" % [Skill.num(IllusionTuning.current().lure_cost), Skill.num(maxf(x - IllusionTuning.current().lure_reach_offset, 0.0))]
	elif stat == "obstruct":
		return "foes entering a tile next to it pay the larger of half its size penalty and half its con mod / 10 more movement, +%d%%" % roundi(25.0 * x)
	elif stat == "lovely":
		return "its {x:love} skills used on an adjacent ally also heal it %d%% of its max HP" % roundi(x * 100.0)
	elif stat == "impassioned":
		return "+%s to a skill's primary mod used on an adjacent unit" % Skill.num(x)
	elif stat == "regen_hp":
		text = "%s HP each turn" % Skill.num(x)
	elif stat == "unshape":
		return "forced out of any shape, form or mist; nothing stays on"
	elif stat == "mist":
		return "a mist: it can't attack, only Coalesce into another unit's tile"
	elif stat in ["unmask_gain", "uncover_gain"]:
		return "%s Sweet Nothing%s for %s" % [Skill.num(x), Prep.s(x),
				"unmasking a foe it took for friendly or neutral" if stat == "unmask_gain" else "each level of concealment it takes off a hiding foe"]
	elif stat == "detective":
		return "+%s recon, for the battle, on whatever it sees through by its own {k:investigate|look}" % Skill.num(x)
	elif stat == "eyes_forward":
		return "ending its turn on a move, inspects every tile %s + wis mod tiles ahead and %s to either side" % [Skill.num(x), Skill.num(x)]
	elif stat == "scrambled":
		return "sees everyone's tags scrambled, until it investigates an ally"
	elif stat == "command" and x >= ENDLESS:
		return "no limit"
	elif stat == "brace":
		var on := " or ".join(checks.map(func(c): return "mental" if c == &"mental" else String(c).left(3)))
		return "%s equipped %sarmor rank%s to %s%s checks, up to rank" % ["half the" if amount < 1.0 else "+", "%s " % " or ".join(tags) if not tags.is_empty() else "",
				"" if amount < 1.0 else "s", (String(kind) + " ") if kind else "", on]
	elif stat in ["decisive", "single", "brutal", "steady", "featured", "recording", "restrike", "elemental"]:
		return {"decisive": "after a critical, the rest of Strike's hits land; damage by the higher of dex and str mod",
				"single": "Strike is a single attack",
				"brutal": "Strike's first hit adds its weapon's rank + %s" % Skill.num(x),
				"steady": "Strike's first %s hits take no penalty, and a miss among them doesn't end it" % Skill.num(x),
				"featured": "Strike's first %s hits add cha mod, up to %s" % [Skill.num(x), Skill.num(x)],
				"recording": "Strike's first %s hits try to curse the target's leftmost skill a rank down (its wis against your highest mental mod)" % Skill.num(x),
				"restrike": "landing 12 Strike hits in one use strikes again at once%s, up to three times; 36 in a row is a Perfect: %d HP healed" % [", with %s more" % Skill.num(x - 1.0) if x > 1.0 else "", Battle.PERFECT_HEAL],
				"elemental": "Strike carries your element; its first hit adds your highest mental mod"}[stat]
	elif stat == "crit_range":
		return "attacks are {k:critical} on a natural %s and up; one there that would miss is a {k:glance} instead" % maxi(20 - roundi(x), 2)
	elif stat == "glancing":
		return "its attacks are made at {k:disadvantage}; one that its better die would land is a {k:glance} instead of a miss"
	elif stat == "opening_rolls":
		return "+%s to hit on each of its first %s attacks each time it uses a skill" % [Skill.num(x), Skill.num(x)]
	elif stat == "humble":
		return "%s max HP cut" % Skill.num(x)
	elif stat == "abandon":
		return "may skip defensive and supportive skills on its trees"
	elif stat == "discipline":
		return "an attack burns all the AP you have left into points: AP ^ (%s / %s), so 4 AP is %s points. Each point +%d to hit, +%d%% damage a point of its stat mod, and crits a face lower; with Focus, half the points come back to it" % [Skill.num(x), Skill.num(x + 1.0), Skill.num(snappedf(Battle.discipline_curve(4.0, x), 0.1)), Battle.DISCIPLINE_HIT, roundi(Battle.DISCIPLINE_DAMAGE * 100.0)]
	elif stat == "natural_talent":
		return "Nature magic up to tier %s is easier to learn: Affinity +1" % Skill.num(x)
	elif stat == "shackled":
		return "its shackles are locked"
	elif stat == "hardy":
		return "con mod counts %s times over in the max HP each level brings" % Skill.num(1.0 + x)
	elif stat == "flamecharmed":
		return "allies' fire heals it for %d%% of what they deal" % maxi(roundi(25.0 * (x - 4.0)), 0) if x > 4.0 else "allies' fire heals it, from rank V"
	elif stat == "cinders":
		return "its %s rightmost skill slot%s burn: using a skill in one burns it" % [Skill.num(x), Prep.s(x)]
	elif stat == "prime":
		return "waiting a turn out: its next %sskill is used a rank higher, and its next %s gain%s of a reserve those pay for bring one more" % [", ".join(tags) + " " if not tags.is_empty() else "", Skill.num(x), Prep.s(x)]
	elif stat == "primed":
		return "its next %sskill is used a rank higher" % (", ".join(tags) + " " if not tags.is_empty() else "")
	elif stat == "breathless":
		return "its curses that land give a stack of Asphyxia: %s%% of max HP gone a stack, falling a stack a turn after %s turns" % [Skill.num(x), Skill.num(1.0 + x)]
	elif stat == "asphyxia":
		return "%s%% of max HP gone" % Skill.num(x * 100.0)
	elif stat == "irradiate":
		return "an offensive light attack beating Defense deals the overage as light damage too, up to %s + cha mod" % Skill.num(x)
	elif stat == "sap":
		return "drains %s Energy (or Power) a turn from other sides' units beside it, HP once theirs is gone, while starpower isn't full" % Skill.num(x)
	elif stat == "starkind":
		return "its max HP is its max Power; off the star lattice it loses %d%% of its max HP each turn" % roundi(maxf(1.0 - 0.2 * x, 0.0) * 100.0)
	elif stat == "sickness":
		return "loses %d%% of max HP as each of its turns starts; gone if one starts at full HP" % roundi(x * 100.0)
	elif stat == "reforming":
		return "%s stack%s toward reforming" % [Skill.num(x), Prep.s(x)]
	elif stat == "powered":
		return "its Energy is Power: it never comes back on its own, and what grants Energy grants Power"
	elif stat == "overcharge":
		return "an extra buffer of Energy, spent first"
	elif stat == "pulse":
		return "every (its side's lives left) turns, heals allies within %d tiles (1d4 + 5%% of their max HP) x %s" % [Battle.PULSE_REACH, Skill.num(x)]
	elif stat == "coordinate":
		return "linked: makes out what the best of the others linked do, up to %s level%s better" % [Skill.num(x), Prep.s(x)]
	elif stat == "stamina":
		return "its exhaustion counts / %s" % Skill.num(x + 1.0)
	elif stat == "keen_eyes":
		return "its checks on things not beside it lose only tiles away / %s" % Skill.num(x + 1.0)
	elif stat == "trap_word":
		text = "word of traps it sets carries x%s as far; allies out of earshot get a vibe of them" % Skill.num(1.0 + x)
	elif stat == "relay":
		text = "%s%% per strength mod off moving through units, for itself and allies through it (can become a boost)" % Skill.num(x * 100.0)
	elif stat == "coordinates":
		return "its pet within %s tile%s sets its own temper aside to coordinate: goes for whom it strikes, else follows closely, right after it - Following Closely, %s more movement and the dex AP to walk it, lost once ordered or apart" % [Skill.num(x), Prep.s(x), Skill.num(x)]
	elif stat == "death_sight":
		return "allies within %s tile%s, itself too, read their deaths truer: fewer false skulls, less pull from Dread, the nearer the more" % [Skill.num(x), Prep.s(x)]
	elif stat == "fret":
		return "takes %s {k:unease} as each of its turns begins, no check" % Skill.num(x)
	elif stat == "foreboding":
		return "believes its harm %s%% worse: a skull may show where it would survive" % Skill.num(x * 100.0)
	elif stat == "evaluates":
		return "sees the rolls of allies using active skills within %s tile%s, its own too" % [Skill.num(x), Prep.s(x)]
	elif stat == "resolve":
		return "%s stack%s of Resolve: order and pro-social weights grow, and skills used in service of an order or an ally cost less exhaustion" % [Skill.num(x), Prep.s(x)]
	elif stat == "panicked":
		return "having a panic attack: it rests, may not walk or use a skill that is not a rest one, until its unease falls to the lower of its wis and con mods"
	elif stat == "values":
		return "values %s at %s HP a point in its planning (negative: a cost)" % [", ".join(tags.map(func(t): return String(t))) if not tags.is_empty() else "what it names", Skill.num(x)]
	elif stat == "resolute":
		return "never anxious from what would unsettle it: up to %s time%s a battle that stacks Resolve instead" % [Skill.num(x), Prep.s(x)]
	elif stat == "leader":
		return "allies within %s tile%s share the Resolve it gains, each up to %s less its distance" % [Skill.num(x), Prep.s(x), Skill.num(x)]
	elif stat == "respect":
		return "its pet (or keeper) is not anxious when it is hurt, nor it when they are; both taking their preferred action earns up to %s Bond" % Skill.num(x)
	elif stat == "rest_move":
		return "walks up to %s tile%s a turn and still rests (rest skills stay open)" % [Skill.num(x), Prep.s(x)]
	elif stat == "prep_use" and not tags.is_empty() and tags[0] in Prep.USES:
		var u: Dictionary = Prep.USES[tags[0]]
		var got: Array[String] = []
		if u.intel:
			got.append("intel")
		if u.suspicion:
			got.append("suspicion")
		if u.get("tell", false):
			got.append("word of what it recalls, on a won charisma check")
		return "%s %s in preparation: %s on %s%s" % [_signed(x), u.label, " and ".join(got), Prep.plural(u.noun, 2), ", at advantage" if u.edge > 0 else ""]
	elif stat == "slots":
		return "%s %s" % [_signed(x), Skill.CATEGORIES.get(tags[0], String(tags[0])) if not tags.is_empty() else "untyped"]
	elif stat == "bonus_slots":
		var cat: String = Skill.CATEGORIES.get(tags[0], String(tags[0])).to_lower() if not tags.is_empty() else "any"
		return "%s of its slots, from the right, become %s bonus slots: a skill there works only if %s and while no pillar skill is disabled; its wear x rank" % [Skill.num(x), cat, cat]
	else:
		text = _signed(x)
	if per_stat:
		text += " per %d %s" % [per, per_stat]
	if per_mod and stat == "check":
		text = "+%s mod to %s checks, up to its rank" % [String(per_mod).left(3), " or ".join(checks.map(func(c): return String(c).left(3)))]
	elif per_mod:
		text += " per %s mod" % String(per_mod).left(3)
	if by_mod:
		text += " x the caster's %s mod" % String(by_mod).left(3)
	if not tags.is_empty() or not skills.is_empty():
		text += " (%s)" % ", ".join(skills.map(func(x: Skill): return x.name) + tags.map(func(t): return String(t)))
	if above_hp > 0.0:
		text += ", above %d%% HP" % roundi(above_hp * 100.0)
	if min_rank > 0:
		text += ", from rank %s" % Skill.roman(min_rank)
	if not unless_on.is_empty():
		text += ", except on %s" % " or ".join(unless_on)
	if not only_on.is_empty():
		text += ", only on %s" % " or ".join(only_on)
	if rested:
		text += ", if it rested last turn"
	if first_use:
		text += ", on its first skill of a turn"
	if wound:
		text += "; a wound, healed away"
	if ease > 1:
		text += "; easily removed (x%d)" % ease
	if arc:
		text += " a step, climbing a step a turn to the middle of its turns, then back down"
	return text


static func _signed(x: float) -> String:
	return ("+" if x > 0 else "") + Skill.num(x)
