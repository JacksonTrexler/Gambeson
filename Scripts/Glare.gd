class_name Glare
extends RefCounted

# Glare (the user, 2026-12-21 and 12-22; docs/plans/w79-death-skills.md): a delivery any skill tagged `glare` carries (a modifier's tag too).
# It never rolls against armor to hit. Battle._cast() asks resolve() in place of the attack roll and the skill's own check:
#   1. a dex dodge at a very hard rung, tried only if the target noticed the caster casting (Perception.noticed()) and can react;
#   2. a very hard mental save (wis, or the `against` of a SkillCheck the skill declares: the per-skill knob);
#   3. failing it, a con check at a flat DC (glare_impact_dc: hard at every rank; rank grows the stacks) whose wide blurry margin (Check.blur(), glare_blur)
#      is the share that builds up: high variance, a clean pass uncommon.
# Armor Dampens step 3 (the user, 12-22): armor above its DC lowers it by a share of the gap, blurred by the target's own spread
# (Prediction.blur(), a die fixed per look; at most dampen_most), so sturdy armor helps and still usually falls a little short. The dodge and save rungs at the caster's rank
# impact; every number in RiskTuning ("Glare"). The share scales the cast's strength (its effects' scale; a behaviour reads c.strength).

const TAG := &"glare"


# Whether caster's skill is a glare (its own tags or a modifier's).
static func carries(caster: Unit, skill: Skill) -> bool:
	return TAG in caster.skill_tags(skill)


# The mental save's stat for skill.
static func save_stat(skill: Skill) -> StringName:
	return skill.check.theirs(skill) if skill.check else RiskTuning.current().glare_save_stat


# Whether t may try to dodge caster's glare: it noticed the cast, and it can react (not Jammed or stopped).
static func may_dodge(caster: Unit, skill: Skill, t: Unit) -> bool:
	return Perception.noticed(t, caster, skill) and t.reacts()


# The armor that Dampens: t's armor Defense, less its dex part (dampen_sturdy_only of it).
static func armor(t: Unit) -> int:
	return t.armor_defense() - roundi(maxi(t.armor_dex(), 0) * RiskTuning.current().dampen_sturdy_only)


# The impact check's DC (flat: ri unused, kept for a rank-scaled glare later), Dampened by t's armor: {dc, cut}. Pure (a die fixed by caster, t, skill and t's round).
static func impact(caster: Unit, skill: Skill, t: Unit, ri: int) -> Dictionary:
	var tune := RiskTuning.current()
	var dc := tune.glare_impact_dc
	var gap := armor(t) - dc
	if gap <= 0:
		return {dc = dc, cut = 0}
	var cut := mini(floori(gap * Prediction.blur(t, tune.dampen_share, [caster.name, t.name, skill.name, t.rounds, "dampen"]) + 0.0001), tune.dampen_most)
	return {dc = dc - cut, cut = cut}


# The share that builds up when the impact check came out `margin` (total - its Dampened DC): blurry over a band glare_blur of the flat DC wide.
static func share(margin: int) -> float:
	var t := RiskTuning.current()
	return Check.blur(margin, t.glare_impact_dc, t.glare_blur)


static func _opts(tags: Array, save := true) -> Dictionary:
	return {role = &"defensive", kind = Check.Kind.SAVE if save else Check.Kind.CHECK, tags = tags}


# Rolls caster's glare skill on t at rank impact ri: {share (0-1: how much builds up; 0 nothing lands), dodged, saved, dc, cut}.
static func resolve(b: Battle, caster: Unit, skill: Skill, t: Unit, ri: int, tags: Array) -> Dictionary:
	var tune := RiskTuning.current()
	var out := {share = 0.0, dodged = false, saved = false, dc = 0, cut = 0}
	if may_dodge(caster, skill, t):
		var ddc := Difficulty.dc(tune.glare_dodge, ri)
		var d := b.check(t, &"dexterity", null, ddc, _opts(tags, false))
		b.evaded.emit(t, d.mine.total, ddc, 0.0 if d.won else 1.0)
		if d.won:
			out.dodged = true
			return out
	var sdc := Difficulty.dc(tune.glare_save, ri)
	var s := b.check(t, save_stat(skill), null, sdc, _opts(tags))
	b.contested.emit(caster, t, sdc, s.mine.total)
	if s.won:
		out.saved = true
		return out
	var imp := impact(caster, skill, t, ri)
	var c := b.check(t, &"constitution", null, imp.dc, _opts(tags))
	out.share = share(c.mine.total - imp.dc)
	out.dc = imp.dc
	out.cut = imp.cut
	return out


# Its odds, unrolled (the forecast's hit chance, the AI): [the chance it gets past the dodge and the save, the share expected to build up then, the
# chance any builds then].
static func odds(caster: Unit, skill: Skill, t: Unit, ri: int) -> Array[float]:
	var tune := RiskTuning.current()
	var tags := caster.skill_tags(skill)
	var dodge := Battle.odds(t, &"dexterity", null, Difficulty.dc(tune.glare_dodge, ri), _opts(tags, false)) if may_dodge(caster, skill, t) else 0.0
	var save := Battle.odds(t, save_stat(skill), null, Difficulty.dc(tune.glare_save, ri), _opts(tags))
	var imp := impact(caster, skill, t, ri)
	var share := 0.0
	var builds := 0.0  # the chance something builds (not a clean pass)
	for pair in Check.totals(Battle.sides(t, &"constitution", null, imp.dc, _opts(tags))[0]):
		var got := Glare.share(int(pair[0]) - imp.dc)
		share += got * float(pair[1])
		builds += float(pair[1]) if got > 0.0 else 0.0
	return [(1.0 - dodge) * (1.0 - save), share, builds]
