class_name Reserve
extends Resource

# An energy type beyond the default Energy (mana, stamina, sweet nothings...). One dedicated to tags
# (only) is spent before Energy on the skills it can pay for (Unit.funding()).
@export var name := ""
@export var color := Color.WHITE
@export var abbr := ""  # its two-letter label on the HUD rows; empty: the first two letters of its name (Starpower: SP, as Stamina is ST)
@export var only: Array[StringName] = []  # skill tags and kinds it can pay for (Skill.tagged(): mana magical; stamina martial, specialist, general); empty: any
@export var whole := 0  # pays a skill's whole cost, whatever it is, with this many points (Sweet Nothings: 1); 0: point for point
@export var on_kill := 0  # points back each time its holder slays a foe (Sweet Nothings: 1)
@export var patron := false  # comes back as its holder satisfies its patron (Analysis Dialysis; Unit.gain())
@export var base := 0  # given by a passive: points a rank beyond the holder's mod in its reserve_mod (Stamina: con mod + 2 a rank; Unit.pools())
@export var with_energy := false  # comes back as Energy does (Unit.recover(): its rate by activity), plus rest_rank x the rank of the passive giving or opening it on a resting turn (Stamina, Mana) - only while it spends from it (Unit.spends())
@export var empty := false  # starts each battle empty rather than full (Focus)
@export var builds := 0.0  # share of its max back (rounded up) on each turn its holder rests - only resting, so not holding a channel (Focus: 0.5)
@export var aims := false  # pays first for a ranged attack (Unit.ranged()), and for anything else only once Energy can't (Unit.funding()); spending the last of it on one adds the holder's focus stat to the roll (Focus)
@export var replaces := false  # stands in for Energy while the toggle passive giving or opening it is on (Mana, Stamina): its holder runs on it, its own Energy emptied and not coming back (Unit.runs_on()); switching to or from it is channeled (Unit.toggle())
@export var bars: Array[StringName] = []  # while its holder runs on it, nothing pays for skills of these kinds that cost anything (Stamina: magical)
@export var rest_rank := 1.0  # with_energy: the resting bonus, x the rank of the passive giving or opening it (Stamina: 2)
@export var burns := 1.0  # Burnout: exhaustion's wear on an int skill's cost paid from it, multiplied by this too (Mana: 1.5; Burnout.on_cost())
@export var steady := 0.0  # with_energy: the share of that resting bonus it gets on a turn its holder doesn't rest (Mana: 0.5)
@export var powered := false  # acts as Power (a view: Unit.view()): refilled by whatever refills Power (Unit.grant_energy() forwards to it) and by the star lattice's whole boost (Battle._starlight()); and it alone pays a skill tagged power (Starpower). Whether it also regenerates is its own with_energy (Starpower: like Mana)


# Its HUD label: abbr, else its name's first two letters, upper case.
func short() -> String:
	return abbr if abbr else name.left(2).to_upper()
