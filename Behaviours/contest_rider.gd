extends Behaviour

# A contest a landed blow carries, each part data: d20 + the caster's `mine` check mod + rank impact (+ Density's check shift)
# against d20 + the better of the foe's `theirs` check mods; won, the foe gets `status`. One component for the caster-vs-foe
# riders (docs/plans/w87-cast-b-rest.md). Was hitch.gd; snatch.gd extends it (its weapon gate, the plunder and its answer).
# - save: the foe rolls a save (what helps saves helps it); off, a plain contest.
# - ties: the caster wins ties (off: the foe does).
# - turns: the status's turns (0: rank impact); lasting: it stays until something ends it (a grip, as its turn ends).
# - share: the share of a foe's turn the status takes: what the AI counts (Behaviour.foresee() `afflicts`).
# - key: the cast's bag key set to whether it won (c.bag).
# - note: the AI's forecast note ("Holds it"), its odds after it.
# - says: its describe line, "$rank" and "$s" (plural of rank) filled in, "$contest" the Glossary's contest term ("": composed).
# - term: what rank impact adds (SkillTerms); gist: its part of its skill's gist.

@export var mine := &"strength"
@export var theirs: Array[StringName] = [&"strength"]
@export var save := false
@export var ties := true
@export var status: Effect
@export var turns := 0
@export var lasting := false
@export var share := 0.5
@export var key := &"contested"
@export var note := ""
@export var says := ""
@export var term := "contest"
@export var gist := ""


func apply(c: Cast) -> void:
	if not c.foe or not c.target.is_alive() or not tried(c):
		return
	var b := c.battle
	var vs := b.check(c.caster, mine, c.target, against(), opts(c))
	b.contested.emit(c.caster, c.target, vs.mine.total, vs.theirs.total)
	c.bag[key] = vs.won
	if not vs.won:
		return
	var n := turns if turns > 0 else c.impact_rank()
	if status:
		var a := c.put(status, n)
		if lasting:
			a.lasting = true
	won(c)


# Whether there is something to contest on c's target (snatch.gd: a weapon in its hand).
func tried(_c: Cast) -> bool:
	return true


# What winning brings past the status (snatch.gd: the plunder).
func won(_c: Cast) -> void:
	pass


# What the foe rolls: its one stat, or the better of several.
func against() -> Variant:
	return theirs[0] if theirs.size() == 1 else theirs


# The contest's helper options (apply() rolls them, foresee() weighs them): + rank, the caster's tags on its side and the
# skill's on the foe's.
func opts(c: Cast) -> Dictionary:
	var o := {bonus = c.impact_rank() + c.check_shift(), tags = c.tags, their_tags = c.stags()}
	if save:
		o.kind = Check.Kind.SAVE
	if not ties:
		o.ties = false
	return o


# The chance (0-1) its contest is won on c's target (Battle.odds(), the roll apply() makes).
func odds_of(c: Cast) -> float:
	return Battle.odds(c.caster, mine, c.target, against(), opts(c))


# What a hit would bring: the status lands as often as the contest is won.
func foresee(c: Cast) -> Dictionary:
	if not c.foe or not tried(c):
		return {}
	var p := odds_of(c)
	return {notes = ["%s (%d%%)" % [note, roundi(p * 100.0)]] as Array[String], riders = 0.0, afflicts = p * share}


# Its terms: + rank on its contest (a check), an impactful effect.
func terms(t: SkillTerms) -> void:
	t.check = true
	t.hit_per_rank += 1.0
	t.add(&"rank_impact", term)
	t.impact = &"impactful"


func describe_as(c: Cast) -> String:
	var n := c.impact_rank()
	if says == "":  # composed from its parts
		var t := turns if turns > 0 else n
		return "A hit: a %s, %s + {r:%d} vs the foe's %s. Won, it is %s for {t:%d turn%s}" % [Glossary.term(&"contest"), Glossary.mod(mine),
				n, " or ".join(theirs.map(func(x: StringName) -> String: return Glossary.mod(x, true))), status.describe(n) if status else "nothing worse", t, Prep.s(t)]
	return says.format({contest = Glossary.term(&"contest"), rank = n, s = Prep.s(n)}, "$_")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	if gist:
		p.add(gist)
