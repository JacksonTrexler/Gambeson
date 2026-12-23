extends Behaviour

# On a hit, binds its `item` (Judgement: Shackles) onto the foe at its rank impact, weight that rank, in place of its trinket -
# stowed till they come off (Battle.unshackle()). Its skill's Shackled effect is the lock; this lands just before it, so the lock
# finds the item on. Was Skill.binds and Battle._bind() (docs/plans/w82-cast-b.md).

@export var item: Item  # what it binds on (binding: Item.binding)


func foresees() -> bool:
	return false


func moments(p: CastPlan) -> Array[StringName]:
	return [&"opens"] if p.foe and item else []


func act(p: CastPlan, _moment: StringName) -> void:
	var t := p.target
	var it: Item = item.duplicate()
	it.rank = p.ri
	it.weight = p.ri
	if t.trinket and not t.trinket.binding:
		t.stowed = t.trinket
	t.trinket = it
	t.refit()
	p.battle.bound.emit(p.caster, t, it)


func impact() -> StringName:
	return &"impactful"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "binds")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("shackling it")
	p.key(&"cc")


func describe_as(c: Cast) -> String:
	var ri := c.impact_rank()
	if not item:
		return "On a hit: its binding item, weight {r:%d}, takes the place of its trinket" % ri
	return "On a hit: %s, weight {r:%d}, take the place of its trinket. Taking them off once unlocked takes {r:%d} AP; locked, they're lockpicked (%s, DC {r:%d}) or pried apart (%s, DC {r:%d})" \
			% [item.name, ri, ri, Glossary.term(Difficulty.word(item.picks)), Difficulty.dc(item.picks, ri), Glossary.term(Difficulty.word(item.prised)), Difficulty.dc(item.prised, ri)]
