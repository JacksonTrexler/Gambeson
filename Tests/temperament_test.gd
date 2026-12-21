extends Test

# Computed temperaments (Scripts/Temperament.gd, Tuning/temperament.tres; docs/plans/w75-temperament.md): psychopathic and anxious come of cha and wis, as tags;
# each changes one number in the system that already owns it.

func ready() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})


func _mind(u: Unit, cha: int, wis: int) -> void:
	u.charisma = cha
	u.wisdom = wis
	u.refresh()


func test_thresholds() -> void:
	ready()
	var u := v(1)
	# [cha, wis, tags]: the ladder's high is 14, its low 8, both ends inclusive
	for row in [[14, 8, [&"psychopathic"]], [13, 8, []], [14, 9, []], [18, 2, [&"psychopathic"]], [8, 14, [&"anxious"]], [9, 14, []], [8, 13, []], [10, 10, []], [14, 14, []], [8, 8, []]]:
		_mind(u, row[0], row[1])
		var got: Array = Temperament.NAMES.filter(func(t: StringName) -> bool: return u.has_tag(t))
		ok(got == row[2], "cha %d wis %d: %s (got %s)" % [row[0], row[1], row[2], got])
	_mind(u, 14, 8)
	u.afflict(effect("wisdom", 4), 3)  # a score that moves moves the temperament (nothing cached past it)
	ok(not u.has_tag(&"psychopathic"), "a wisdom boost ends it")


func test_anxious_gains_unease_faster() -> void:
	ready()
	var u := v(1)
	_mind(u, 10, 10)
	var plain := Anxiety.eased(u, 1.0, b.bonds)
	_mind(u, 6, 16)
	var anxious := Anxiety.eased(u, 1.0, b.bonds)
	ok(anxious > plain and is_equal_approx(anxious, TemperamentTuning.current().unease_x), "an anxious unit gains more unease (%s vs %s)" % [anxious, plain])
	b.bonds.set_bond(u, v(3), Bonds.STEP * 2)
	v(3).faction = u.faction  # an ally
	var slack := Anxiety.eased(u, 1.0, b.bonds)
	ok(slack < anxious and slack >= plain, "a bonded ally beside it gives it slack (%s)" % slack)
	b.bonds.set_bond(u, v(3), Bonds.STEP * 9)
	ok(is_equal_approx(Anxiety.eased(u, 1.0, b.bonds), 1.0), "enough slack leaves it no worse than anyone")


func test_psychopath_weighs_anti_social_more() -> void:
	ready()
	var u := v(1)
	_mind(u, 10, 10)
	var plain := [Social.weigh(u, &"vindictive", 4.0), Social.weigh(u, &"helpful", 4.0)]
	_mind(u, 18, 4)
	var ratio: float = Social.weigh(u, &"vindictive", 4.0) / (4.0 * clampf(1.0 - SocialTuning.current().anti_per_mod * Social.eq(u), SocialTuning.current().least, SocialTuning.current().most))
	ok(is_equal_approx(ratio, TemperamentTuning.current().anti_social_x), "its anti-social weight is anti_social_x times what its mind gives (x%s)" % ratio)
	ok(Social.weigh(u, &"vindictive", 4.0) > plain[0], "psychopathic: more vindictive than a middling mind")
	ok(is_equal_approx(Social.factor(u, &"stoic"), 1.0), "an untagged temper is left alone")


func test_psychopath_trusted_by_the_dim() -> void:
	ready()
	var liar := v(1)
	var viewer := v(3)
	_mind(liar, 10, 10)
	_mind(viewer, 10, 4)
	var plain := Perception.trickery(liar, Read.new(), viewer, b)
	_mind(liar, 18, 4)
	var dim := Perception.trickery(liar, Read.new(), viewer, b)
	_mind(viewer, 10, 18)
	var wise := Perception.trickery(liar, Read.new(), viewer, b)
	ok(dim > plain and wise < dim, "a psychopath's tale lands harder on the dim than the wise (%s, %s)" % [dim, wise])


func test_stat_meanings_in_help() -> void:
	var page := Guide.source(&"character")
	for s in StatScale.RING:
		ok(s in StatScale.MEANING and page.contains(StatScale.MEANING[s]), "%s's one-liner is on the character page" % s)
	ok(not StatScale.MEANING[&"wisdom"].contains("wherwithal"), "wherewithal, spelled out")
