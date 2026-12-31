class_name AiTuning
extends Resource

# Bounds on the AI's planning work (Tuning/ai.tres): edit it in the Inspector, or live in the Remote scene tree, no recompile. Guesses until
# tuned in play (w40-ai-perf; w30: parametize everything). A cap here trades a little coordination for a turn that stays inside its frame budget.
@export var claim_allies := 4  # the allies a retreat that ties (AI._retreat()) leaves their tiles to: the nearest this many that could end on one of its tiles (AI._claimed(); each runs a retreat of its own, ~0.2 s on an M3)
@export var siphon_power_hp := 0.5  # HP a point of Power is worth to the AI weighing a Power Siphon (Battle._owe_wound; F50)
@export var ordered := 4.0  # how much more a compliant unit wants the target its leader is after (AI._orders(); F71): under a grudge's HUNT, over a few tiles' walk
@export var reserve_worth := 0.25  # HP a point of Energy or reserve a hit takes off its target is worth to the AI scoring a strike (AI.score(), _reserve_worth(); F239): less than a point of HP, it only drains the foe's casting
@export var reserve_unread := 0.5  # the share of its max Energy a target whose Energy the striker cannot make out (Read.energy) is taken to hold, bounding what a siphon could take of it (F239)
@export var hungry_gain := 0.5  # the share of its damage a hungry unit takes a draining skill to give back, in HP-worth (AI._hungry(); F71)
@export var grouped := 4.0  # how much more a group member wants its group's target (AI._grouped(); F110)
@export var dust_wait := 3  # rounds it will wait for Stardust to mend rather than lay a startile over it (AI._span(); F92)
@export var foresight_cap := 4  # the most turns ahead foresight looks (AI.horizon(); F62)
@export var margin := 0.3  # the share its projected damage may be off by, at int mod 0 (AI.margin(); F62)
@export var margin_int := 0.1  # less a point of int mod
@export var margin_min := 0.05
@export var margin_max := 0.6
@export var unknown := 0.3  # more, at the share of foes whose blows it can only guess (F62)
@export var plea := 2.0  # how much more a healer wants to give what an ally asked for (AI.want(), _answer(); F63)
@export var order := 2.0  # more again when the one asking is its skilled leader and its orders reach it (F63)
@export var prefer_weight := 10  # score for each bio preference a skill meets (Unit.auto_spec(); F64)
@export var spec_weight := 5  # score for its spec's leaning: a new skill, a rank, its thinnest make-up (Unit.auto_spec(); F64)

@export var leader_ms := 200  # a leader's planning budget in wall-clock ms (F222: "200ms OK for now per leader"): past it its optional lookahead (claims, a command) is skipped. 0: none
@export var unit_ms := 50  # any other unit's (a unit turn's target is 200 ms on the target device, ~50 on an M3). 0: none
@export var command_worth := 6.0  # what a unit commanded is worth the order's weight to its caster, in the HP a blow takes (AI._command()): it casts when the sum beats the skill's AP and cost
@export var command_hurt := 0.5  # a commanded unit below this share of its HP counts as one to support: a defensive order is for them, an aggressive one for the rest
@export var calm_reach := 4  # tiles: on a calm turn (no foe in sight) a radiating skill (Doom) is still planned when a foe its side last made out stands within this many tiles of it (AI._radiate()), and a self-only one (Dread) readies it regardless. 0: only a foe in sight triggers either

@export var turn_blows := 2.0  # a foe's turn, to a cc that takes it (AI._afflicting()): this many of its best blows (AI._blow()), at most what the unit has left (F289 card w79-ai-unused; a guess: ~9 AP over a 3-4 AP strike)
@export var debuff_worth := 0.15  # what each harmful effect a hostile skill lays takes off a foe's turn (AI._debuff()), a turn it lasts, up to debuff_turns: in the turn's worth (turn_blows). A guess
@export var debuff_turns := 3  # the most turns of a debuff AI._debuff() counts
@export var area_odds := 0.75  # the share of an area blow it reckons lands (AI._area(): an aim's check, a dodge, a foe that steps out): a guess
@export var friendly_fire := 1.0  # what an ally's (or its own) HP in an area blow costs, per HP a foe's is worth (AI._area())
@export var heal_fit := 0.5  # how much of a heal's pull goes by how much of the loss it mends (AI._heal(): a big heal on a big wound beats a small one; 0: the first that mends at all)

@export var debuff_role := 0.5  # how much more a debuff is worth on a foe it reads to heal, and again on one it reads to cast (AI._role(); w80-ai-zones): a guess
@export var pray_worth := 3.0  # HP each thing a prayer would act on now is worth (AI._radiate(), Battle.pray_worth(); w80-ai-zones): a guess
@export var forget_seen := 2.0  # HP a turn, to the AI laying a forgetting (Brain Drain: Battle.forget_worth()), of each ally the foe makes out only by what it noticed on its own, hidden from it again (?906): a guess
@export var forget_sighting := 2.0  # HP a turn of each ally whose last known place the foe's whole side would lose, none of it making the ally out now: it hunts blind (?906): a guess
@export var zone_turns := 3 # the most turns of a laid zone it counts on a unit standing in it (AI._lay(); w80-ai-zones)
@export var zone_lane := 0.5  # the share of a turn in a zone it counts for a foe whose approach lane (its line to the caster's side) crosses it (AI._lay())
@export var zone_foes := 3  # the nearest foes whose approach lanes AI._lay() aims along: its candidate tiles (cost: a footprint for each lane tile in reach)

@export_group("Disposition")  # how a unit's character bends what it chooses (Disposition; the user, 2026-12-28): guesses until tuned
@export var composed_mods := 4.0  # int + wis mods that make a unit fully composed (Disposition.composure())
@export var composed_unease := 3.0  # unease that takes its composure away entirely
@export var composed_damp := 0.75  # the share of its temper's lean a fully composed unit sets aside (it plays to win)
@export var composed := 0.75  # composure at which a unit is never daunted by a hopeless fight (Disposition.daunted())
@export var hopeless := 1.0  # a fight is hopeless when the blows a unit expects where it would stand meet this share of its HP (Disposition.hopeless())
@export var hopeless_hp := 0.5  # ...and only once it is down to this share of its max HP: a hale unit fights on
@export var hopeless_allies := 3  # tiles: allies this near count against the foes that could reach it (a hopeless fight is one it is outnumbered in)
@export var daunted_blows := 0.4  # a daunted unit weighs a plain blow (one that hinders nothing) this much as usual
@export var daunted_support := 1.0  # ...and a support or escape skill this much more
@export var fall_back_tiles := 12  # the tiles a daunted unit weighs backing off to: the furthest from its foes in its reach (AI._retreat() cap; every tile was ~80 ms an M3 turn)

static var _current: AiTuning


static func current() -> AiTuning:
	if _current == null:
		_current = load("res://Tuning/ai.tres")
	return _current
