class_name Judgement
extends RefCounted

# What a viewer makes of another unit's stats, by how well it judges (the user, 2026-12-08: "stats are judged in a hexagon chart with STR
# DEX CON INT WIS CHA points, physical top mental bottom"; "with middling wis units may only be able to evaluate certain stats"; "units
# that can't evaluate at a stat level at all, only the triad specialist caster martial affinity triangle shows"; "negative wis ... an
# adjective or two (smart, dumb, strong, weak)"; "dismal wis ... one general adjective (scary, annoyance, friend, liability)").
# The viewer's wisdom (Unit.information(&"wisdom")) is read against StatScale's words by JudgementTuning's cut-offs, so the ladder is the
# reference table's: FULL the whole hexagon, SOME its own best stat and the neighbours, TRIAD only the triangle, WORDS adjectives, GENERAL one.
# Read.judged carries one (Perception.unit()); the unit card draws it (StatHexagon). The same tuning decides what a poor charisma passes on
# (shares()) and how a Sycophant's report skews a stat (Perception.report()).

const FULL := &"full"
const SOME := &"some"
const TRIAD := &"triad"
const WORDS := &"words"
const GENERAL := &"general"
const TIERS: Array[StringName] = [FULL, SOME, TRIAD, WORDS, GENERAL]

# The triad (the user's words): what a unit leans to. Each is a skill category tag its kit carries (the caster's is the magical tree's).
const AFFINITIES := {&"specialist": &"specialist", &"caster": &"magical", &"martial": &"martial"}
# The words for a stat that stands out: [low, high] (the user's words, no ??).
const ADJECTIVES := {&"strength": ["weak", "strong"], &"intelligence": ["dumb", "smart"]}
# The one general word: a foe [no stronger than the viewer, stronger], an ally [a liability, a friend].
const GENERAL_WORDS := {&"foe": ["annoyance", "scary"], &"ally": ["liability", "friend"]}

var tier: StringName = FULL
var stats := {}  # the stats made out, stat -> the score as judged (FULL: all six; SOME: a few)
var triad := {}  # TRIAD: affinity -> its share of 1
var words: Array[String] = []  # WORDS: one or two; GENERAL: one
var shifts := {}  # stat -> how far what is on it moves that stat from its base (Hue.shift()), for the stats made out: the hexagon's boosted or cursed part


# How well o judges `stat` in another unit: its wisdom (Unit.information(&"wisdom")) plus what its own stat lends (Insight.bonus(): the user,
# 2026-12-08, "stats themselves make up for poor wis at a 2:1 ratio for evaluation abilities"; Trained Eye makes the first mods 1:1).
static func ability(o: Unit, stat: StringName) -> float:
	return o.information(&"wisdom") + Insight.bonus(o, stat)


# The tier a viewer's wisdom reaches (or, with `score`, that score instead): the first of JudgementTuning's cut-offs (level words) it meets,
# else GENERAL.
static func tier_for(o: Unit, score := -1.0) -> StringName:
	var wis := o.information(&"wisdom") if score < 0.0 else score
	var t := JudgementTuning.current()
	for pair: Array in [[FULL, t.full], [SOME, t.some], [TRIAD, t.triad], [WORDS, t.words]]:
		if StatScale.able(wis, pair[1]):
			return pair[0]
	return GENERAL


# Whether o judges a target's `stat` (its tier by ability(o, stat)): exactly at FULL, at SOME only a stat in `near` (near_best(): the stats
# nearest its own best); below that not at all.
static func judges(o: Unit, stat: StringName, near: Array[StringName]) -> bool:
	var t := tier_for(o, ability(o, stat))
	return t == FULL or (t == SOME and stat in near)


# What o makes of t's stats `seen` (Read.stats: as they seem to it, a front and all), as o's wisdom lets it, each stat by o's own ability in it
# (w36: a middling wisdom with a good stat still judges that stat; a TRIAD or lower reader that judges any stat reads the hexagon at SOME).
# r: o's read of t.
static func of(o: Unit, t: Unit, seen: Dictionary, r: Read = null) -> Judgement:
	var j := Judgement.new()
	j.tier = tier_for(o)
	var near := near_best(o)
	var made: Array[StringName] = []
	if j.tier != FULL:
		for s: StringName in StatScale.RING:
			if s in seen and judges(o, s, near):
				made.append(s)
		if not made.is_empty() and TIERS.find(j.tier) > TIERS.find(SOME):
			j.tier = SOME
	match j.tier:
		FULL:
			for s: StringName in StatScale.RING:
				if s in seen:
					j.stats[s] = seen[s]
		SOME:
			for s: StringName in made:
				j.stats[s] = roundi(Perception.judge(o, float(seen[s]), false, &"wisdom", ability(o, s)))  # a middling reader sees them short (F121's linear underestimate), less so by its own stat
		TRIAD:
			j.triad = affinity(t, seen)
		WORDS:
			j.words = adjectives(seen)
		GENERAL:
			j.words = [general(o, t, seen, r)]
	j.shifts = shifts_of(t, j.stats)
	return j


# As plain data for the unit card (a dictionary compares by value, so the card is not rebuilt for the same judgement read again).
func card() -> Dictionary:
	return {tier = tier, stats = stats, triad = triad, words = words, shifts = shifts}


# A unit's own judgement of itself: it knows its stats whole.
static func own(u: Unit) -> Judgement:
	var j := Judgement.new()
	j.tier = FULL
	for s: StringName in StatScale.RING:
		j.stats[s] = u.stat(s)
	j.shifts = shifts_of(u, j.stats)
	return j


# How far what is on t moves each stat in `made` (those made out) from its base: a boost or curse a reader sees as part of reading the score
# (*the reading of the user's "when a stat is boosted ... boosted stats pulsate / boost portion of graph should be unique"*). Unmoved stats left out.
static func shifts_of(t: Unit, made: Dictionary) -> Dictionary:
	var out := {}
	for s: StringName in made:
		var d := Hue.shift(t, s)
		if d != 0.0:
			out[s] = d
	return out


# The stats of o a middling reader judges: its own best stat and `some_span` neighbours each side on the hexagon's ring (STR DEX CON INT WIS CHA).
static func near_best(o: Unit) -> Array[StringName]:
	var best := 0
	for i in StatScale.RING.size():
		if o.stat(StatScale.RING[i]) > o.stat(StatScale.RING[best]):
			best = i
	var out: Array[StringName] = []
	var n := StatScale.RING.size()
	for d in range(-JudgementTuning.current().some_span, JudgementTuning.current().some_span + 1):
		out.append(StatScale.RING[posmod(best + d, n)])
	return out


# t's lean among the triad: the share of its kit's skills (and its class's general trees) in each category, else from its stats
# (martial: str or con, specialist: dex or cha, caster: int or wis, the higher of each). Sums to 1.
static func affinity(t: Unit, seen: Dictionary) -> Dictionary:
	var w := {}
	for a: StringName in AFFINITIES:
		w[a] = 0.0
	for s: Skill in t.kit:
		var st := t.skill_tags(s)
		for a: StringName in AFFINITIES:
			if AFFINITIES[a] in st:
				w[a] += 1.0
	if t.role:
		for a: StringName in AFFINITIES:
			if AFFINITIES[a] in t.role.general:
				w[a] += 1.0
	if w.values().all(func(x: float): return x == 0.0):
		w[&"martial"] = maxf(seen.get(&"strength", 10), seen.get(&"constitution", 10))
		w[&"specialist"] = maxf(seen.get(&"dexterity", 10), seen.get(&"charisma", 10))
		w[&"caster"] = maxf(seen.get(&"intelligence", 10), seen.get(&"wisdom", 10))
	var sum := 0.0
	for x: float in w.values():
		sum += x
	for a in w:
		w[a] = w[a] / sum if sum > 0.0 else 1.0 / w.size()
	return w


# One or two words for a unit's stats: the stats of ADJECTIVES that stand furthest from 10, each worded if `word_gap` away, the first always.
static func adjectives(seen: Dictionary) -> Array[String]:
	var devs := []
	for s: StringName in ADJECTIVES:
		devs.append([s, float(seen.get(s, 10)) - 10.0])
	devs.sort_custom(func(a: Array, b: Array): return absf(a[1]) > absf(b[1]))
	var out: Array[String] = []
	for d: Array in devs:
		if out.is_empty() or absf(d[1]) >= JudgementTuning.current().word_gap:
			out.append(ADJECTIVES[d[0]][1 if d[1] >= 0.0 else 0])
	return out


# The one word a dismal reader has: a foe is scary if it is the stronger (the mean of its stats, against o's own), else an annoyance; an ally
# a friend unless it is under `liability_below` of o's strength, a liability. Which side by r (Read.attitude()), a stranger as a foe.
static func general(o: Unit, t: Unit, seen: Dictionary, r: Read = null) -> String:
	var theirs := _mean(seen) if not seen.is_empty() else _mean(t.core_stats())
	var mine := _mean(o.core_stats())
	if r != null and r.attitude(o) == &"ally":
		return GENERAL_WORDS[&"ally"][1 if theirs >= mine * JudgementTuning.current().liability_below else 0]
	return GENERAL_WORDS[&"foe"][1 if theirs > mine else 0]


static func _mean(d: Dictionary) -> float:
	var sum := 0.0
	for s: StringName in StatScale.RING:
		sum += float(d.get(s, 10))
	return sum / StatScale.RING.size()


# How many levels below the sharing bar u's charisma stands (StatScale ranks under JudgementTuning.share_at): 0 shares all, `share_drop` x this
# is what each thing it passes on loses; -1 is nothing at all (its charisma at or below share_none). The one reading of "poor charisma shares a
# lower level of insights" for Memories (detail), Battle.read (a partner's recon) and Scout's reports.
static func shares(u: Unit) -> int:
	var t := JudgementTuning.current()
	var cha := StatScale.level(u.information(&"charisma"))
	if StatScale.rank(cha) <= StatScale.rank(t.share_none):
		return -1
	return maxi(StatScale.rank(t.share_at) - StatScale.rank(cha), 0)
