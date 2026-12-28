extends Behaviour

# Pet: its caster calls the beast its ground suits (kind_for(): a Dog on tall grass, else Battle.form_for() among PETS, by the tile alone, no
# biome asked) to its side, beside it: a unit of that kind at its rank (level), its keeper's (Unit.keeper,
# Unit.pet) - it takes orders only from its keeper, and anyone else orders it through the keeper
# (Command.via()), by the keeper's wisdom (Command.stat_for(): a beast). Recast with the pet out, it's
# dismissed: off the map, its state kept (Battle.stow()). Recast with one dismissed, that one comes back
# beside it, anywhere, no suited ground needed. A fallen pet is gone: the next cast calls a new one.
# Its arrival spends its AP for the turn. Its rank (the level) is rank impact.

const PETS := {
	&"rabbit": preload("res://Scenes/rabbit.tscn"), &"squirrel": preload("res://Scenes/squirrel.tscn"),
	&"mole": preload("res://Scenes/mole.tscn"), &"wisp": preload("res://Scenes/wisp.tscn"),
	&"pike": preload("res://Scenes/pike.tscn"), &"dog": preload("res://Scenes/dog.tscn"), &"wolf": preload("res://Scenes/ranger_wolf.tscn"),
}
# Ground the pets that aren't Beastshape forms thrive on (tile tags), checked in order before Battle.FORMS, so tall grass calls a
# Dog where plain grass calls a Rabbit and rough ground a Wolf (a packmate: Pack Hunt calls it in) where bare stone a Mole.
const KENNELS := {&"dog": [&"tall"], &"wolf": [&"rough"]}


# The pet kind this caster's ground calls (a PETS key), or &"" for none.
static func kind_for(b: Battle, u: Unit) -> StringName:
	for k: StringName in KENNELS:
		if KENNELS[k].any(func(t: StringName): return t in u.ground):
			return k
	var f := b.form_for(u, PETS.keys())
	return &"" if f.is_empty() else f[0]


# Its pet, alive, on the map or dismissed; null for none.
static func pet_of(u: Unit) -> Unit:
	return u.pet if is_instance_valid(u.pet) and u.pet.is_alive() else null


static func out(u: Unit) -> bool:
	var p := pet_of(u)
	return p != null and p.is_inside_tree()


# One out (to dismiss) or dismissed (to call back), or ground some pet thrives on.
func fits(b: Battle, caster: Unit, _target: Unit) -> bool:
	return pet_of(caster) != null or kind_for(b, caster) != &""


func unfit() -> String:
	return "No beast thrives here"


func whole(_c: Cast) -> bool:
	return true


func bodies(c: Cast) -> int:
	return 0 if out(c.caster) else 1


func apply(c: Cast) -> void:
	var u := c.caster
	var p := pet_of(u)
	if p and p.is_inside_tree():
		c.battle.stow(p)
		return
	if p == null:
		var f := kind_for(c.battle, u)
		if f == &"":
			return
		p = (PETS[f] as PackedScene).instantiate()
		p.level = c.impact_rank()
		p.keeper = u
	if c.battle.bring(p, u.faction, u.cell) == null:
		u.pet = null  # no room anywhere: bring() freed it
		return
	u.pet = p
	Tether.bind(c, p)  # the shared summon rule: a bonded companion carries no tether
	for x in p.ap:  # arrived this turn: nothing left to spend
		x.amount = 0.0
	Unit.altered()


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "pet")
	if t.impact == &"":
		t.impact = &"impactful"


func describe(rank: int) -> String:
	return "Calls the beast its ground suits to its side, at rank {r:%d}: a Pet that takes orders only from it (others order it through its keeper), by its keeper's wisdom. Used with it out, it's dismissed, kept as it was; used then, it comes back anywhere" % rank


func describe_as(c: Cast) -> String:
	return describe(c.impact_rank())


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.key(&"summon")
	p.target = "beast"
	p.add("suited to the ground")
