class_name WordsTuning
extends Resource

# The words a gist is made of (Gist; Tuning/words.tres: edit in the Inspector): numbers to qualitative words, each
# relative to a baseline per stat, and the verbs, ranges, targets and phrases a skill's one line reads by (the user,
# 2026-12-17: "a reference table that maps numbers to qualitative words"). First guesses, parametrized: tune in play.
# Status tooltips read the same phrases (Gist.effect()), so a debuff says "taking damage over time" wherever it shows.

# How much, as a ratio of a change to its stat's baseline (baselines): below cuts[i] it reads degrees[i]; past the
# last cut, the last word.
@export var cuts: PackedFloat32Array = [0.75, 1.75, 3.5]
@export var degrees: PackedStringArray = ["slightly", "somewhat", "greatly", "hugely"]

# What a typical rank-I change of a stat is (it reads "somewhat"): a flat stat 1 (luck, defense, checks), a share
# stat its usual share. Missing: default_baseline, or for a share (|amount| < 1) default_share.
@export var baselines: Dictionary[StringName, float] = {
	&"mitigate": 0.2, &"damage": 0.1, &"ap": 0.1, &"dex_ap": 0.25, &"regen": 0.05, &"poison": 0.05, &"guard": 0.1,
	&"brace": 1.0, &"persona": 1.0, &"max_hp": 0.1, &"healed": 0.05, &"asphyxia": 0.02, &"sickness": 0.1,
	&"strength": 2.0, &"dexterity": 2.0, &"constitution": 2.0, &"intelligence": 2.0, &"wisdom": 2.0, &"charisma": 2.0,
	&"values": 2.0, &"sap": 2.0, &"unmask_gain": 2.0, &"lovely": 0.1, &"ally_mitigate": 0.3, &"relay": 0.1,
}
@export var default_baseline := 1.0
@export var default_share := 0.1
@export var mul_baseline := 0.25  # a mul's |amount - 1|
@export var scale_baseline := 0.5  # a scale's or divide's amount

# What a stat is called in a phrase ("greatly improving <noun>"); missing: its Effect.title(), lower case. <tags>
# is replaced by the effect's tags (a patron, an element: "somewhat improving Luun skill rank"), or dropped.
@export var nouns: Dictionary[StringName, String] = {
	&"mitigate": "<tags> damage resistance", &"damage": "<tags> damage dealt", &"defense": "<tags> defense", &"luck": "luck",
	&"check": "<tags> checks", &"movement": "movement", &"move_cost": "move cost", &"slots": "skill slots",
	&"concealment": "<tags> concealment", &"trickery": "<tags> trickery", &"recon": "<tags> recon", &"recall": "<tags> recall ??", &"nullify": "<tags> nullification",
	&"persona": "persona", &"brace": "bracing", &"ap": "AP", &"dex_ap": "dex AP", &"base_ap": "AP", &"skill_ap": "skill AP",
	&"rank": "<tags> skill rank", &"range": "<tags> skill range", &"cost_efficiency": "<tags> skill costs", &"initiative": "initiative",
	&"max_hp": "max HP", &"level": "level", &"information": "information", &"command": "command reach", &"party": "party size",
	&"strategy": "allies commanded", &"tactics": "orders given", &"trap_power": "trap power", &"stamina": "stamina",
	&"crit_range": "critical range", &"affinity": "<tags> affinity", &"guard": "shielding", &"ally_mitigate": "friendly fire taken",
	&"attack_stat": "attack stat", &"weapon_rank": "weapon rank", &"focus": "focus", &"fusillade": "volley size", &"resolve": "resolve",
	&"strength": "strength", &"dexterity": "dexterity", &"constitution": "constitution", &"intelligence": "intelligence",
	&"wisdom": "wisdom", &"charisma": "charisma",
	&"bonus_slots": "<tags> slots", &"pool_max": "<tags> max", &"prep_use": "preparation",
}

# A stat that is a condition more than a number: its phrase, whatever the amount (status tooltips too).
@export var phrases: Dictionary[StringName, String] = {
	&"poison": "taking damage over time", &"bleed": "bleeding each turn", &"regen": "healing over time", &"regen_hp": "healing over time",
	&"pulse": "healing in pulses", &"sleep": "putting it to sleep", &"grappled": "holding it in place", &"fear": "frightening it away",
	&"jammed": "preventing reactions", &"disarm": "disarming it", &"helpless": "leaving it helpless", &"scrambled": "scrambling its senses",
	&"shackled": "shackling it", &"asphyxia": "choking it", &"breathless": "choking cursed foes", &"sickness": "weakening it with sickness",
	&"entrance": "entrancing it", &"shove": "shoving it", &"no_traits": "suppressing traits", &"panicked": "panicking it",
	&"winded": "winding it", &"frail": "making it frail", &"dex_lost": "stripping its footwork", &"seal": "sealing its reserves",
	&"healed": "preventing healing", &"humble": "humbling it", &"cinders": "leaving cinders", &"irradiate": "irradiating foes",
	&"mist": "turning to mist", &"hale": "warding off executions", &"defer": "putting off death", &"postpone": "postponing curses",
	&"overcome": "binding it in a lasting hex", &"disturbed": "disturbing the ground", &"forgotten": "fogging memory", &"fret": "unnerving it",
	&"hp_doubt": "clouding its health", &"wary": "keeping watch", &"hypervigilance": "keeping close watch",
	&"self_known": "deepening self-knowledge", &"natural_talent": "sharpening a natural talent", &"discipline": "steadying discipline",
	&"overcharge": "overcharging", &"reforming": "reforming the body", &"drone": "driving a drone", &"tow": "towing",
	&"per_tile": "hurting it as it walks", &"betrayal": "punishing the trusting", &"flamecharmed": "healing from allies' fire",
	&"conspire": "conspiring", &"coordinate": "pooling sight", &"coordinates": "coordinating", &"mindless": "flying into mindless fury",
	&"primed": "priming a skill", &"prime": "priming skills", &"acts_as": "turning one pool into another",
	&"decisive": "upgrading Strike", &"brutal": "upgrading Strike", &"steady": "upgrading Strike", &"featured": "upgrading Strike",
	&"recording": "upgrading Strike", &"restrike": "upgrading Strike", &"elemental": "upgrading Strike", &"single": "upgrading Strike",
	&"death_sight": "reading nearby allies' deaths truly", &"foreboding": "foreboding death",
}

# The verb a skill leads with: the first of these keys it has (Gist.keys(): its tags, and what it does - damage,
# heal, debuff, buff, summon, trap, move...), else fallback_verb (a weak gist).
@export var verbs: Array = [
	[&"summon", "Summons"], [&"trap", "Traps"], [&"execute", "Condemns"], [&"curse", "Curses"], [&"heal", "Heals"], [&"fear", "Frightens"],
	[&"magic_damage", "Blasts"], [&"damage", "Strikes"], [&"move", "Moves"], [&"cc", "Hinders"], [&"debuff", "Weakens"],
	[&"shield", "Shields"], [&"conceal", "Shrouds"], [&"reveal", "Reveals"], [&"buff", "Bolsters"], [&"mark", "Marks"],
]
@export var fallback_verb := "Affects"
@export var passive_verb := "Empowers"  # a passive with nothing to say ("Empowers itself."); one whose effects hurt its holder reads hurt_verb
@export var hurt_verb := "Burdens"

# A passive reads as what happens (the user, F285: "when a thing happens, this happens. for always on passives it's
# just: then: thing happens"): its phrases turned finite ("greatly improving" -> "Greatly increases ..."), after
# when_frame where a behaviour names its trigger (Gist.Parts.when).
@export var when_frame := "When %s, it %s."
# Participles finite() can't work out by rule (doubled consonants, -le, -ate, -y, -es are by rule): the user's
# "Greatly increases physical attack power" sets improving.
@export var finite_words := {
	"improving": "increases", "raising": "raises", "reducing": "reduces", "making": "makes", "taking": "takes", "giving": "gives",
	"hiding": "hides", "shaking": "shakes", "striking": "strikes", "trading": "trades", "using": "uses", "evading": "evades",
	"restoring": "restores", "reshaping": "reshapes", "rousing": "rouses", "cleansing": "cleanses", "lunging": "lunges",
	"arriving": "arrives", "driving": "drives", "moving": "moves", "convincing": "convinces", "wearing": "wears",
	"choking": "chokes", "upgrading": "upgrades", "conspiring": "conspires", "priming": "primes",
}

# Range, in tiles at rank I with a typical mod (typical_mod; a stat's score: typical_score): below cuts it reads the word.
@export var range_cuts: PackedFloat32Array = [1.5, 3.5, 6.5]
@export var range_words: PackedStringArray = ["adjacent", "nearby", "distant", "far-off"]
@export var typical_mod := 1.0
@export var typical_score := 12.0

# What a skill is used on (Skill.target()) as a noun.
@export var targets: Dictionary[StringName, String] = {
	&"foe": "enemy", &"ally": "ally", &"ally_or_foe": "unit", &"self": "itself", &"nearest": "units", &"area": "area", &"tile": "tile",
}

# Damage per hit at rank I (average dice + power + a typical mod) against damage_baseline, read by damage_degrees.
@export var damage_baseline := 5.0
@export var damage_degrees: PackedStringArray = ["minor", "solid", "heavy", "massive"]

# How many phrases a gist joins at most ("dealing heavy fire damage and disabling skills").
@export var max_phrases := 2

static var _current: WordsTuning


static func current() -> WordsTuning:
	if _current == null:
		_current = load("res://Tuning/words.tres")
	return _current
