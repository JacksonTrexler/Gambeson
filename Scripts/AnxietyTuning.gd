class_name AnxietyTuning
extends Resource

# How anxious a unit gets and what it costs (Anxiety, Wellbeing; Tuning/anxiety.tres): edit in the Inspector or live in the Remote tree. The user,
# F184: a behaviour modifier; failing a cha-wis-wellbeing check when a blow or a support spell does nothing makes a unit anxious; the checks get harder
# the more it makes and especially the more it fails; it restricts prediction depth and intelligence and lowers the weight of good behaviours; a sound
# mind keeps its composure a good while. Every number is a guess until tuned in play (F185: parametize everything).
@export_group("Trigger")
@export var wide_margin := 5  # an attack that missed by this many or more (a defense it couldn't hope to beat) unsettles its attacker; an immune foe (a hit that did nothing) always does
@export var heal_fails := true  # a support spell that restores nothing to a wounded ally unsettles its caster
@export var partner_hit := 0.3  # a keeper or pet that takes this share of its max HP in one blow tests the other's composure (Anxiety.on_hit(); the user, 2026-12-10: partners get anxious when their partner takes high damage; 0: never). Mutual Respect spares them
@export_group("The check (cha, wis and wellbeing)")
@export var difficulty := &"standard"  # the Difficulty rung of the first check; three members ease it
@export var per_check := 0.5  # the check's rank grows this much for each check the unit has had to make
@export var per_unease := 1.0  # ...and this much for each point of unease it carries (failures count most)
@export var members: Array[StringName] = [&"charisma", &"wisdom"]  # the stats whose mods make its composure; wellbeing is the third member
@export_enum("mean", "weakest") var mode := "mean"  # how the members' mods combine (Hybrid.combine)
@export_group("Unease")
@export var gain := 1.0  # unease a failed check adds
@export var cool_gain := 0.3  # the share of unease gain a Cool unit sheds at rank 1 (steps.cool_anxiety: half again as much per rank above; Anxiety.eased)
@export var cap := 8.0  # the most it can carry (the emote's top intensity)
@export var calm := 0.5  # unease lost as each of its side's turns begins
@export_group("Panic (the rest-lock, Anxiety.judge)")
@export var panic_floor := 1.0  # a unit panics above the higher of its wis and con mods, but never below this much unease (a dull unit would otherwise panic at the first twinge)
@export var panic_calm := 1.0  # extra unease a panicked unit sheds as its side's turn begins (it is resting), on top of calm
@export var dread_gain := 1.0  # unease Dread stirs in its caster each cast, no check (Behaviours/dread.gd: glaring works it up)
@export var panic_worth := -4.0  # what a unit counts its own panic attack (the rest-lock) worth, in HP, as a one-off, unless a skill of its own values it otherwise (Valuation; Dread's foresee, Catharsis)
@export_group("What it costs")
@export var int_per_unease := 0.5  # points off its intelligence mod for each point of unease (floored: Unit.mod); depth follows from it
@export var int_cap := 4  # ...at most this many
@export var depth_per_unease := 0.25  # plies of foe replies it stops weighing for each point of unease, on top of the intelligence it loses (Anticipation.depth)
@export var good_per_unease := 0.1  # the share a good behaviour's weight shrinks for each point of unease (Anxiety.damp)
@export var good_floor := 0.0  # ...never below this share of it
@export var craven_hp_per_unease := 0.05  # share of max HP a craven (timid) unit's own-skin HP line (SwarmTuning.craven_hp_share) rises by for each point of unease: it frets for itself sooner (Anxiety.craven_hp; F238)
@export var fear_reach_per_unease := 0.1  # share its craven reach (the tiles it backs away from the aggressive within) grows by for each point of unease (Anxiety.fear_reach; F238)
@export_group("Wellbeing (a unit's own sense of how it is doing)")
@export var hp_weight := 4.0  # the mod a unit at full felt HP is better off by than at none
@export var hp_ok := 0.5  # the felt HP share that adds nothing and takes nothing
@export var tired_weight := 0.5  # the mod each point of exhaustion (Exhaustion.total) takes
@export var debuff_weight := 1.0  # the mod each rank of debuff on it takes
@export var well_cap := 5  # wellbeing's mod, held within plus or minus this
@export_group("Doom (an evil spell: Behaviours/doom.gd)")
@export var doom_difficulty := &"unfair"  # the Difficulty rung of the save each unit near it makes ("very difficult")
@export var doom_check: StringName = &"wisdom"  # the save's stat, or a hybrid word (Hybrid: vibe, mindfulness)
@export var doom_worth := 1.0  # what the AI counts a point of unease worth, in HP (a foe's a gain, its own side's a cost: the default of Valuation.price(), which Torment, Catharsis and Resolute re-price for their holder)
@export_group("Resolve (the mirror of unease: Resolve.gd)")
@export var resolve_cap := 8  # the most stacks of Resolve a unit holds
@export var pro_per_stack := 0.1  # the share a pro-social weight (order, helpful, loyal...) grows by for each stack (Resolve.boost)
@export var pro_most := 2.0  # ...at most x this
@export var ease_per_stack := 0.1  # the share of its wear a skill used in service of an order or a pro-social target sheds per stack (Resolve.easing)
@export var ease_most := 0.5  # ...at most this share
@export var halo_base := 0.8  # the halo's strength (shader `strength`) at one stack of Resolve (Unit.set_halo())
@export var halo_per_stack := 0.15  # ...plus this for each further stack
@export var halo_most := 1.6  # ...at most
@export var halo_gold := Color(1.0, 0.85, 0.3)  # the colour of a unit's halo when neither it nor its god names one (holy yellow / gold)
@export_group("Show")
@export var jitter := 1.0  # pixels a unit shakes by, per point of unease (HUD emote)
@export var squiggles := 2  # radial squiggles at the first point of unease, one more for each further point
@export var squiggle_cap := 8


static var _current: AnxietyTuning


static func current() -> AnxietyTuning:
	if _current == null:
		_current = load("res://Tuning/anxiety.tres")
	return _current
