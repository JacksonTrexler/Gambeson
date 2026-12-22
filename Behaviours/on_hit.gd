extends Behaviour

# A passive's rider on landed uses (review-cast-composition.md finding 6's `on_hit`; docs/plans/w85-cast-b4b.md). Was venomous_sting.gd.
# A use of any skill carrying the `needs` tag that lands on a foe also puts `status` on it, at the passive's rank impact for as many
# turns, once per use however many hits landed. Read through the generic `striking` hook at the use's end, by tag, not skill id, so
# whatever joins the tag (a tweak's adds: Unit.skill_tags()) joins in.
# - says: its describe line, "$tag", "$r" (rank impact) and "$pct" (the status's amount x rank, as a percentage) filled in; empty, a line
#   from its parts. term: its name in the skill's rank channel. gist: its part of the skill's gist.

@export var needs := &""
@export var status: Effect
@export var says := ""
@export var term := "turns"
@export var gist := ""


func striking(b: Battle, holder: Unit, rank: int, v: Volley) -> void:
	if status == null or v.stage != &"end" or v.landed <= 0 or needs not in v.tags or not v.target.is_alive() or v.target == holder:
		return
	var r := holder_rank(holder, rank)
	v.target.afflict(status, r + (1 if v.target.faction == b.turn else 0), r)


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", term)
	t.impact = &"tame"


func describe_as(c: Cast) -> String:
	return _say(c.impact_rank())


func _say(r: int) -> String:
	if says == "":
		return "A use of a {x:%s} skill that lands also puts %s on the foe, for {t:%d turns}" % [needs, status.name if status else "nothing", r]
	return says.replace("$tag", String(needs)).replace("$pct", str(roundi((status.amount if status else 0.0) * r * 100.0))).replace("$r", str(r))


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	if gist:
		p.add(gist)
