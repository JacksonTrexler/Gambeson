class_name Perception

# Works out what one unit knows about another unit or a tile (see Read for the tiers).
# Concealment comes in kinds, each blocking a sense. Per kind it's the most any source lays on
# (the target itself, or the tile when reading a tile, plus zones like Darkstone), less the
# observer's nullify for that kind (Darkvision); the kinds then add up. Recon minus that is net.

# Concealment kinds: the sense each blocks, and what it hints at [shape at -2, vibe at -3].
# Unknown kinds read as plain.
const KINDS := {
	&"": {sense = &"sight", hints = ["movement?", "a sense of being watched"]},
	&"dark": {sense = &"sight", hints = ["a shape in the dark?", "a chill in the shadows"]},
	&"light": {sense = &"sight", hints = ["optical disturbance?", "a glare that hurts to look at"]},
	&"sound": {sense = &"hearing", hints = ["muffled steps?", "a silence that feels deliberate"]},
	&"fog": {sense = &"sight", hints = ["a shape in the mist?", "damp, cloying air"]},
}
const MIRROR := 20  # the Defense a lie flips about: a point under it reads as a point over (Read.defense)
const BENEVOLENT := "Serene, warm"
const TRAPS_SET := "traps were set here"
const OMINOUS := "Menacing, cold"
const TRAITS := {&"strength": "Strong", &"dexterity": "Nimble", &"constitution": "Tough",
		&"intelligence": "Smart", &"wisdom": "Wise", &"charisma": "Charming"}  # what a low-wisdom ally calls one by a stat that stands out
const IMPOSING := 14.0  # its six core stats seem to average this or more: "Imposing"
const INSIGNIFICANT := 8.0  # ...this or less: "Insignificant"
const EVEN := 4.0  # the gap from its best stat to its worst, at most: "Average"
const CHARMING := 16.0  # charisma that seems this high or more stands out: "Charming"
const NERVOUS := 7.0  # ...or this low or less: "Nervous"
const STAT_WORDS := {&"strength": "strong", &"dexterity": "nimble", &"constitution": "hardy",
		&"intelligence": "clever", &"wisdom": "wise", &"charisma": "charming"}  # what an embellished stat claims
# How far a lie is (lie()): the natures ?? of the words a persona can claim and a unit can be -
# its vibe words, bio adjectives, appearance (kind_noun()), tags, race, aura (OMINOUS_WORD,
# BENEVOLENT_WORD). Two words sharing a nature are near; two with OPPOSED natures far; any other
# pair, or a word not listed, the default. Natures (all ??): gentle, fell, fair, foul, bright, dead,
# holy, unholy, hot, cold, wet, folk, beast, made, small, big, calm. First guesses.
const NATURES := {
	"harmless": [&"gentle"], "safe": [&"gentle"], "serene": [&"gentle", &"calm"], "calm": [&"calm"],
	"gentle": [&"gentle"], "kind": [&"gentle"], "warm": [&"gentle", &"hot"], "benevolent": [&"gentle"],
	"beautiful": [&"fair"], "precious": [&"fair"], "noble": [&"fair"], "fey": [&"fair"],
	"radiant": [&"bright", &"fair"], "glittering": [&"bright"], "shining": [&"bright"], "gleaming": [&"bright"],
	"glimmering": [&"bright"], "flickering": [&"bright"], "astral": [&"bright"],
	"hungry": [&"fell"], "menacing": [&"fell"], "fierce": [&"fell"], "malevolent": [&"fell"], "dangerous": [&"fell"],
	"ominous": [&"fell"], "monster": [&"fell", &"beast"], "demon": [&"fell", &"unholy"], "abyssal": [&"unholy"],
	"smouldering": [&"fell", &"hot"], "crackling": [&"hot"], "brute": [&"fell", &"big"],
	"reeking": [&"foul"], "repulsive": [&"foul"], "horrific": [&"foul", &"fell"], "rotting": [&"foul", &"dead"],
	"murky": [&"foul", &"wet"], "briny": [&"wet"], "aquatic": [&"wet"], "siren": [&"wet", &"fell"], "undine": [&"wet"],
	"cold": [&"cold"], "unyielding": [&"made"], "golem": [&"made", &"big"], "construct": [&"made"], "humming": [&"made"],
	"undead": [&"dead", &"unholy"], "hollow": [&"dead"], "shade": [&"dead"],
	"holy": [&"holy"], "divine": [&"holy"],
	"human": [&"folk"], "everyman": [&"folk"], "tradefolk": [&"folk"], "earthy": [&"folk"], "halfling": [&"folk", &"small"],
	"knight": [&"folk", &"fell"], "soldier": [&"folk", &"fell"], "caster": [&"folk"], "scout": [&"folk"],
	"beast": [&"beast"],
}
const OPPOSED := [[&"gentle", &"fell"], [&"fair", &"foul"], [&"holy", &"unholy"], [&"holy", &"dead"], [&"bright", &"dead"],
		[&"hot", &"cold"], [&"folk", &"beast"], [&"folk", &"made"], [&"small", &"big"]]
const OMINOUS_WORD := "ominous"  # what an aura below 0 makes a unit, for lie()
const BENEVOLENT_WORD := "benevolent"  # ...above 0
# What a claimed word costs, by how far it is from the nearest truth (lie()): one it is, near, a word
# the table can't place, far. First guesses.
const LIE_TRUE := 0.0
const LIE_NEAR := 0.5
const LIE_DEFAULT := 1.0
const LIE_FAR := 1.5


# The tags o's recon is asked with when it sizes t up: t's own, and `evaluate`, which what adds to the way
# a reader makes out a unit (Evaluator) carries.
static func sizing(t: Unit) -> Array[StringName]:
	var q := t.tags.duplicate()
	q.append(&"evaluate")
	return q


# How well o sees through things: its wis mod + its recon (by the kind asked: `tags`) + insight (Read the Room). Every gate wisdom
# had on perception reads it (w76-consolidate). Kept per read stretch (Unit.hold()).
static func recon_rank(o: Unit, tags: Array[StringName] = []) -> float:
	var key := [&"recon_rank", tags]
	var kept: Variant = o.held(key)
	if kept == null:
		kept = o.mod(&"wisdom") + o.stat(&"recon", tags) + o.stat(&"insight")
		o.hold(key, kept)
	return kept


# The recon o brings to a contest with concealment and trickery (the read's net): its recon stat, plus (PerceptionTuning.wis_in_net)
# wisdom and insight, from the rank, never under 0 (low wisdom is already punished by _dim() and Judgement).
static func net_recon(o: Unit, tags: Array[StringName] = []) -> float:
	return maxf(recon_rank(o, tags), 0.0) if PerceptionTuning.current().wis_in_net else o.stat(&"recon", tags)


# The tags a look at t, to see through it, is asked with: `inquire` (what adds to checks overcoming trickery: Inquisitor) and t's own
# (an aficionado of what t is looks harder, Unit.familiar_with()).
static func inquiry(t: Unit) -> Array[StringName]:
	var q: Array[StringName] = [&"inquire"]
	q.append_array(t.tags)
	return q


# What o makes out of a unit beyond its side's sight (Battle.unseen()): nothing at all, as unit() ends it (_range()).
static func nothing() -> Read:
	var r := Read.new()
	r.net = -4
	r.seen = false
	return r


# What o makes of a unit it can only just place, in sight but past half its side's range, nothing hiding it
# (Battle._plain()): unit() as it ends for net -2, without the concealment, trickery and persona work.
static func vague(o: Unit, t: Unit) -> Read:
	var r := Read.new()
	r.net = -2
	r.concealed = true  # sight too far to tell how it looks
	r.doubted = o.suspects(t) + o.suspects(t.cell) > 0
	r.cell = t.cell
	r.hint = _kind(&"").hints[0]
	r.aura = t.aura
	return r


# What `o` knows about unit `t`. Persona advertises; with enough trickery it lies, and to other
# factions whatever it doesn't cover gets twisted (more of it, more consistently, the higher the
# trickery). Without trickery it still fools allies that aren't insightful (fronts_to()), and allies
# near its Conspire let it fool them; with Conspire switched off, none of its allies are fooled.
# Allies of low wisdom make out less of each other than recon would show (_dim()). extra: recon
# others share with it (Coordinate: Battle.read()).
static func unit(b: Battle, o: Unit, t: Unit, extra := 0.0) -> Read:
	var r := Read.new()
	var recon := net_recon(o, sizing(t)) + extra
	var left := _left(o, _levels(b, t.cell, t, true, o))
	_sense(r, left, recon, o.luck - t.luck)
	r.concealed = o != t and left.values().any(func(x): return x > 0)
	r.doubted = o != t and o.suspects(t) + o.suspects(t.cell) > 0
	_range(b, o, t, r)
	_place(r, o, t, _main(left))
	if r.cell == null and o != t and b.pinged(o.faction).has(t) and b.pinged(o.faction)[t] == t.cell:
		r.cell = t.cell  # pinged where it still stands (Clairvoyance): where it is, and nothing more
		r.concealed = true
	var by_rank := PerceptionTuning.current().rank_deceives
	var trick := trick_rank(t, o, b, r) if by_rank else trickery(t, r, o, b)
	var lie_recon := recon_rank(o, sizing(t)) + extra if by_rank else recon  # (rank_deceives: the whole rank, as it stands)
	var tricked := (lies(t) if by_rank else trick > 0) and trick >= lie_recon
	var candid := o.faction == t.faction and t.candid()
	r.deceived = o != t and not candid and (tricked or (not by_rank and (fronts_to(o, t) or conspires_with(o, t))))
	if r.doubted and not candid:  # would it fool o but for o's suspicion?
		var bare := trick_rank(t, o, b, r, false) if by_rank else trickery(t, r, o, b, false)
		r.trick = ((lies(t) if by_rank else bare > 0) and bare >= lie_recon) or (not by_rank and (fronts_to(o, t, false) or conspires_with(o, t)))
	if r.deceived and tricked and trick > 0 and o.faction != t.faction:
		r.twist = 1.0 if lie_recon <= 0 else clampf(trick / (2.0 * lie_recon), 0.0, 1.0)
	if r.net <= -4:
		return r
	r.aura = t.aura
	var p := roundi(t.stat(&"persona"))
	if p > 0 and o != t and Faction.friends(o.faction, t.faction):
		p += t.clout(o.faction)  # standing with the side: its persona goes further with them
	var fronted := o != t and p >= 2 and r.net < 0 and r.net >= -1 and IllusionTuning.current().front_unsure  # its HP is read only because its persona advertises it (a front that half works)
	var shown := func(tier: int, persona_tier: int) -> bool:
		return r.net >= tier or (p >= persona_tier and r.net >= -1)
	if shown.call(0, 99):
		r.name = Illusion.named(b, o, t, t.nick if t.nick else String(t.name), r.deceived)
		r.defense = t.defense()
	if shown.call(0, 2):
		r.faction = t.faction
		r.hp = t.hp
		r.max_hp = t.max_hp
		if o != t:
			var step := judged_step(o, t.max_hp) + doubt_step(t)  # poor wis and cha: HP only roughly (F121); the HUD and the AI both read it here
			var known := illusory_known(b, o, t)
			r.hp = judged(t.hp + (0 if known else t.illusory), step)  # Illusion Damage it can't tell is one reads as health still there
			r.max_hp = judged(t.max_hp, step)
			r.pale = t.illusory if known else 0
		r.unsure = hp_unsure(b, o, t, fronted)
		r.energy = t.energy
		r.stores = t.stores.duplicate()
	elif o != t and o.assumed.has(t):  # it vanished before o's eyes: o takes it for what it seemed (a lie still fools it: _lie())
		r.faction = o.assumed[t]
		r.assumed = true
	if shown.call(0, 1):
		r.healthy = (t.hp + (0 if o == t or illusory_known(b, o, t) else t.illusory)) * 2 > t.max_hp
	if shown.call(1, 1):
		r.vibe = t.vibe
		var best: Variant = t.held(&"strengths")  # [best, worst]: the same for every reader of t in a stretch
		if best == null:
			var vals := {}
			for s: StringName in Unit.CORE.slice(0, 6):
				vals[s] = t.stat(s)
			var order: Array = vals.keys()
			order.sort_custom(func(x, y): return vals[x] > vals[y])
			best = [order[0], order[-1]]
			t.hold(&"strengths", best)
		r.strengths = [best[0]]
		r.weaknesses = [best[1]]
	if shown.call(1, 3):
		r.tags = t.tags.duplicate()
		for x in [t.race, t.role]:
			if x:
				r.tags.append(StringName(x.name))
		if t.bio:
			r.properties = t.bio.properties.duplicate()
	if shown.call(1, 99):
		r.stats = t.core_stats()
		r.affected = not t.timed.is_empty()
	if shown.call(2, 2):
		r.role = t.role
	if shown.call(2, 2):
		r.level = t.lv()
	if shown.call(3, 2):
		r.skills = t.kit
	elif o != t and r.net >= 0 and o.familiar_with(t):  # an aficionado of what t is knows its kit and stats on sight (Unit.familiar_with())
		r.skills = t.kit
		if r.stats.is_empty():
			r.stats = t.core_stats()
	if o != t and o.faction == t.faction and r.net >= 0:
		r.kit = t.kit
	if shown.call(3, 99):
		r.effects.assign(t.timed.keys())
		if o != t and r.effects.size() > 0:
			r.effects = r.effects.slice(0, roundi(r.effects.size() * clampf(judge(o, 1.0), 0.0, 1.0)))  # it makes out only so many of them (they still read as "something's on it")
		r.suspects = t.suspicion.duplicate()
	if r.deceived:
		_lie(b, o, t, r, p)
	var f := _seem(b, o, t, r)
	if o != t and o.faction == t.faction:
		_dim(o, t, r, p, f)
	if o != t and not r.stats.is_empty():
		r.judged = Judgement.of(o, t, r.stats, r)  # what o makes of those stats, by its wisdom (Judgement)
	if r.net >= 0 and o != t and o.insightful():
		r.insight = insight(t, r)
	if r.net >= 2 and o != t and o.insightful():
		r.intention = t.intention
		r.strategy = t.strategy.duplicate()
	if r.looks == "" and r.role == null and r.net >= -1 and r.seen and o != t:
		r.looks = looks(t, r.deceived)  # its class lost on it, it goes by how it looks
	if r.net >= 2 and o != t and o.insightful():
		r.temper = t.temper()
		if t.bio:
			r.also.assign(t.bio.also)
	if o.scrambles(t) and not r.tags.is_empty():
		r.tags = scramble(o, t, r.tags.size())
	return skew_read(o, t, r)  # its habits of misjudging (Modest... Insolent, Arrogant, Bleeding heart): the one hook


# A Sycophant's report (Bio sycophant; the user, 2026-12-08: "They will report allies and themselves as more capable than they are, and
# enemies as less capable than they are. (leader wis check to correct)"): `r` is what `liar` makes out of unit `t` (itself or another),
# as it tells `reader`: the one skew hook (skew_read(), `told`) with the liar's say on the reader's side: t's stats seem more to a friend of
# the reader (the Sycophant's own side), less to a foe. The reader's wisdom check (sees_through()) hands back the truth. Skews the read it
# is given (a fresh one) and returns it.
static func report(b: Battle, liar: Unit, reader: Unit, t: Unit, r: Read) -> Read:
	if reader == liar or sees_through(b, reader, liar, t):
		return r
	return skew_read(liar, t, r, reader, true)


# --- estimation skews (w37; the user, 2026-12-08: Modest, Insolent, Arrogant, Bleeding heart) ---
# One hook for every habit of misjudging: a temper's modifier (TemperTuning.modifiers, Bio.modifier(): rank-scaled, summed over the tempers
# a bio holds) on a kind of estimate about a unit, by how that unit stands to the one judging, read as a factor (1 + the modifier).
# what: power (its stats), defense (the Defense it seems to have), wounds (how hurt it seems: its HP read as hp / factor), cost (the AP an
# action of its own seems to take). relation: SELF, ALLY, FOE. `told`: the skew of what it tells others rather than what it believes
# (Sycophant). The table is data: a temper joins by a row of modifiers, no code. Every estimate the AI or the forecast makes of a unit
# goes through skew_read() (its Read), judge() (a read dodge), Prediction.read() (a forecast's range) or skewed() (a number), never a
# per-temper branch.
const SELF := &"self"
const ALLY := &"ally"
const FOE := &"foe"


# How t stands to `to` (default who, the one judging): itself, an ally (a friend of its side), or a foe.
static func relation(who: Unit, t: Unit, to: Unit = null) -> StringName:
	var from := to if to else who
	if t == from:
		return SELF
	return ALLY if Faction.friends(from.faction, t.faction) else FOE


# The factor `who` skews an estimate of `what` about a unit standing as `rel` to the one judging: 1 for the honest.
static func skew(who: Unit, what: StringName, rel: StringName, told := false) -> float:
	if who == null or who.bio == null:
		return 1.0
	var key := StringName(("told_" if told else "") + what + "_" + rel)
	return maxf(1.0 + Bio.modifier(who.bio, key, who), 0.0)


# ...of `what` about t, as `who` judges it (to: whose side the relation is read from, for a tale told to another).
static func skewed(who: Unit, t: Unit, what: StringName, told := false, to: Unit = null) -> float:
	return skew(who, what, relation(who, t, to), told)


# `who`'s habit of misjudging applied to what it makes out of t (`r`, a fresh Read: skews it in place and returns it): its stats (the judged
# hexagon too) by power, its Defense, its HP by wounds. Called for what `who` believes (Perception.unit()) and, with `told`, for the
# tale it tells `to` (report()).
static func skew_read(who: Unit, t: Unit, r: Read, to: Unit = null, told := false) -> Read:
	if who.bio == null or t == null:
		return r
	var rel := relation(who, t, to)
	var power := skew(who, &"power", rel, told)
	if power != 1.0:
		for s: StringName in r.stats:
			if s in StatScale.RING:
				r.stats[s] = maxf(roundf(r.stats[s] * power), 1.0)
		if r.judged != null:
			for s: StringName in r.judged.stats:
				r.judged.stats[s] = maxf(roundf(r.judged.stats[s] * power), 1.0)
	var armor := skew(who, &"defense", rel, told)
	if armor != 1.0 and r.defense != null:
		r.defense = maxi(roundi(r.defense * armor), 0)
	var wounds := skew(who, &"wounds", rel, told)
	if wounds != 1.0 and r.hp != null:
		r.hp = maxi(roundi(r.hp / maxf(wounds, 0.01)), 1 if r.hp > 0 else 0)
		if r.healthy != null:
			r.healthy = r.hp * 2 > r.max_hp
	return r


# Whether reader catches liar's tale of t: a wisdom check at JudgementTuning.sycophant_dc, its chance (Battle.odds) against a number fixed for
# the pair and the turn (the HUD and the AI read every frame: a roll would move the rng), so a reader keeps seeing through, or not, all turn.
static func sees_through(b: Battle, reader: Unit, liar: Unit, what: Variant) -> bool:
	return Battle.luck([reader.name, liar.name, what.name if what is Unit else what, b.turns_begun]) < Battle.odds(reader, &"wisdom", null, Difficulty.dc(JudgementTuning.current().sycophant_dc))


# Tags o sees on t under Haluca: n of them, drawn from what units can be, the same each time it looks.
static func scramble(o: Unit, t: Unit, n: int) -> Array[StringName]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([String(o.name), String(t.name), o.scrambled().since])  # names, not instance ids: those change with what was allocated before
	var pool: Array = PersonaPanel.TAGS.duplicate()
	var out: Array[StringName] = []
	for i in mini(n, pool.size()):
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


# Puts on a front: advertises with persona, or makes its stats seem other than they are.
static func fronts(t: Unit) -> bool:
	return t.stat(&"persona") > 0 or t.stat(&"embellish") > 0 or t.stat(&"brood") > 0


# Fronting fools an ally that isn't insightful, trickery or not - and anyone of wis mod -3 or less -
# unless it's grown suspicious of t (`doubt` false: as if it hadn't).
static func fronts_to(o: Unit, t: Unit, doubt := true) -> bool:
	return fronts(t) and not o.insightful() and (o.faction == t.faction or recon_rank(o) <= -3) and (not doubt or o.suspects(t) == 0)


# t's Conspire is on and o is an ally within its rank + cha mod tiles: o lets t's persona fool it.
static func conspires_with(o: Unit, t: Unit) -> bool:
	var k := t.conspiring()
	return k > 0 and o != t and o.faction == t.faction and o.is_alive() and Command.tiles(o.cell, t.cell) <= k + t.mod(&"charisma")


# Whether `caster`, using `skill`, gives itself away to o: it presents a kit (Unit.shows_skills: Sing, a Songstress) and uses a skill outside it,
# which isn't Subtle (the tag: it doesn't tip off the tricked), where o is a foe it fools that sees it do it. Battle._tip_off() grows suspicion.
static func tips_off(b: Battle, o: Unit, caster: Unit, skill: Skill) -> bool:
	if caster.shows_skills.is_empty() or skill in caster.shows_skills or skill.hostile or &"subtle" in skill.tags or Faction.friends(o.faction, caster.faction):
		return false
	var r := b.read(o, caster)
	return r.deceived and r.seen


# Whether a's presentation fools o, at a glance (no sense doubling its trickery): Brood's reach.
static func fools(b: Battle, o: Unit, a: Unit) -> bool:
	if o == a or (o.faction == a.faction and a.candid()):
		return false
	if PerceptionTuning.current().rank_deceives:
		return lies(a) and trick_rank(a, o, b) >= recon_rank(o, sizing(a))
	var trick := trickery(a, Read.new(), o, b)
	return (trick > 0 and trick >= net_recon(o, sizing(a))) or fronts_to(o, a) or conspires_with(o, a)


const UNFRONTED := {&"strength": 1.0, &"dexterity": 1.0, &"constitution": 1.0, &"intelligence": 1.0, &"wisdom": 1.0, &"charisma": 1.0}  # _seem()'s factors when nothing fronts or broods (Unit.CORE's first six); never changed


# How t's stats seem to o (Read.stats): its own fronts if it fools o (Embellish up, Brood 25% down a
# rank), less the Brood of allies around it that fool o (rank 5+: 10% x (rank - 4), within rank - 4
# tiles; the strongest counts). Brood can't take a stat below 1. Returns each core stat's factor.
static func _seem(b: Battle, o: Unit, t: Unit, r: Read) -> Dictionary:
	var up := embellish(t) if r.deceived else {}
	var down := 0.25 * t.stat(&"brood") if r.deceived else 0.0
	var aura := 0.0
	# only t's own side broods over it, asked first so no stat is read for every foe (a big fight made 30 of these a read), and only a unit that lends brood at
	# all (no effect of it anywhere: its stat is 0, and asking would find the effects of all of its side, a read at a time); each one's own reach is its rank - 4
	for a: Unit in b.units_in(t.cell, func(a: Unit) -> float: return a.stat(&"brood") - 4, func(a: Unit) -> bool: return a != t and a.faction == t.faction and a.lends(&"brood")):
		var k := a.stat(&"brood") - 4
		if k > 0 and fools(b, o, a):
			aura = maxf(aura, 0.1 * k)
	if up.is_empty() and down == 0.0 and aura == 0.0:
		return UNFRONTED  # no stat seems other than it is
	var out := {}
	for s: StringName in Unit.CORE.slice(0, 6):
		out[s] = up.get(s, 1.0) * maxf(1.0 - down - aura, 0.0)
		if s in r.stats and out[s] != 1.0:
			r.stats[s] = maxf(roundf(r.stats[s] * out[s]), 1.0)
	return out


# Allies read each other as well as their wisdom lets them, less a negative cha mod of t's (it's hard to
# read: it communicates poorly); at 0 or more, as recon shows.
# -1 to -3: no details beyond what t's persona advertises (Persona II: HP and level; I: vibe; III:
# identity), only healthy or bloodied, and a word or two for it as it seems (traits()). -4 or
# less: only its side, and what it looks like (its persona's noun from rank 3, else its kind's).
static func _dim(o: Unit, t: Unit, r: Read, p: int, f: Dictionary) -> void:
	var w := recon_rank(o) + mini(t.mod(&"charisma"), 0)
	if w >= 0:
		return
	if p < 2:
		r.hp = null
		r.max_hp = null
		r.energy = null
		r.stores = {}
		r.role = null
		r.skills = []
		r.kit = []  # an unperceptive ally misses what it can do altogether
	if p < 1:
		r.vibe = ""
		r.strengths = []
		r.weaknesses = []
	if p < 3:
		r.tags = []
	r.stats = {}
	if p < 2:
		r.level = null
	r.effects = []
	r.suspects = {}
	r.affected = null
	if r.net >= 0:
		r.traits.assign(traits(t, f))
	if w <= -4:
		r.name = ""
		r.face = ""
		r.traits.clear()
		if p < 1:
			r.healthy = null
		r.looks = t.alias_noun if p >= 3 and t.alias_noun else looks(t)


# The limited judgment a low-wisdom ally makes of t, from its stats as they seem (factors f):
# "Imposing" (strong all round), "Insignificant" (weak all round), "Average" (even, unremarkable),
# or a word for its best stat ("Strong"); then "Charming" or "Nervous" if its charisma stands out.
static func traits(t: Unit, f: Dictionary) -> Array[String]:
	var seems := {}
	for s: StringName in Unit.CORE.slice(0, 6):
		seems[s] = t.stat(s) * f.get(s, 1.0)
	var vals: Array = seems.values()
	var mean: float = vals.reduce(func(a, x): return a + x, 0.0) / vals.size()
	var best: StringName = Unit.CORE[0]
	for s in seems:
		if s != &"charisma" and seems[s] > seems[best]:
			best = s
	var out: Array[String] = []
	if mean >= IMPOSING:
		out.append("Imposing")
	elif mean <= INSIGNIFICANT:
		out.append("Insignificant")
	elif vals.max() - vals.min() <= EVEN:
		out.append("Average")
	else:
		out.append(TRAITS[best])
	if seems[&"charisma"] >= CHARMING:
		out.append("Charming")
	elif seems[&"charisma"] <= NERVOUS:
		out.append("Nervous")
	return out


# What t looks like, to one that can't make out its class: its bio's adjectives before its kind's noun
# ("Injured Soldier"). Fooled by a persona with a name (rank 3), the name it goes by ("Precious Lady").
static func looks(t: Unit, deceived := false) -> String:
	if deceived and t.alias:
		return t.alias
	var words: PackedStringArray = t.bio.adjectives if t.bio else PackedStringArray()
	return " ".join(words + PackedStringArray([kind_noun(t)]))


# What a unit of t's kind looks like, at a glance: its bio's appearance (a Knight), else its class's
# noun (casters "Caster", martial classes "Soldier", specialists "Tradefolk", Adventurers "Everyman"),
# "Beast" for monsters, else "Everyman".
static func kind_noun(t: Unit) -> String:
	if t.bio and t.bio.appearance:
		return t.bio.appearance  # its bio says how it looks: a Knight
	if t.role:
		return t.role.noun if t.role.noun else t.role.name
	return "Beast" if &"monster" in t.tags else "Everyman"


# What claiming this word costs a unit that truly is these words (lowercase; Unit.true_words()):
# nothing if it is one of them; near if it shares a nature with any; far if its natures are opposed to
# any's; else (or for a word NATURES doesn't list) the default.
static func lie(claim: String, truths: PackedStringArray) -> float:
	var w := claim.to_lower()
	if w in truths:
		return LIE_TRUE
	var mine: Array = NATURES.get(w, [])
	if mine.is_empty():
		return LIE_DEFAULT
	var theirs := []
	for t in truths:
		theirs.append_array(NATURES.get(t, []))
	if mine.any(func(n): return n in theirs):
		return LIE_NEAR
	for pair in OPPOSED:
		if (pair[0] in mine and pair[1] in theirs) or (pair[1] in mine and pair[0] in theirs):
			return LIE_FAR
	return LIE_DEFAULT


# How true t's presentation is, as an insightful observer reads it (Read.insight). Fooled, it seems
# to make no attempt; otherwise its dissonance says how much shows. 1: that it's pretending. 2+:
# what it pretends to be: its persona's adjectives, the stats it inflates (Embellish) or "weak"
# (Brood), and the noun of the name it goes by.
static func insight(t: Unit, r: Read) -> String:
	var who := r.name if r.name else "It"
	var d := 0 if r.deceived else t.dissonance()
	var puffed := embellish(t)
	var brooding := t.stat(&"brood") > 0
	var words: PackedStringArray = []
	for w in t.shows_adjectives:
		words.append(w.to_lower())
	for s in puffed:
		words.append(STAT_WORDS[s])
	if brooding:
		words.append("weak")
	var noun: String = t.alias_noun if t.alias_noun else (t.shows_nouns.keys()[0] if not t.shows_nouns.is_empty() else "")
	if d <= 0:
		return "%s is as they appear; they make no attempt to appear otherwise." % who
	if d == 1 or (words.is_empty() and not noun):
		if not puffed.is_empty():
			return "%s is trying to look strong." % who
		if brooding:
			return "%s is trying to look weak." % who
		if t.stance or t.alias:
			return "%s is pretending to be something they aren't." % who
		return "%s is pretending to have something they lack." % who
	var parts: PackedStringArray = []
	if words:
		parts.append(", ".join(words.slice(0, -1)) + " or " + words[-1] if words.size() > 1 else words[0])
	if noun:
		parts.append(noun.to_lower() + "-like")
	return "%s isn't as %s as they would have others believe." % [who, ", or ".join(parts)]


# How much Embellish makes each stat seem (x1.2, x1.4...), to those t fools: its rank of
# stats, highest first, +20% each; past the sixth it loops back to the highest.
static func embellish(t: Unit) -> Dictionary:
	var n := roundi(t.stat(&"embellish"))
	if n <= 0:
		return {}  # nothing puffed: no need to rank its stats
	var order := Unit.CORE.slice(0, 6)
	order.sort_custom(func(x, y): return t.stat(x) > t.stat(y) or (t.stat(x) == t.stat(y) and Unit.CORE.find(x) < Unit.CORE.find(y)))
	var out := {}
	for i in n:
		var s: StringName = order[i % order.size()]
		out[s] = out.get(s, 1.0) + 0.2
	return out


# What `o` knows about the tile at `c`. A trap looks like what it imitates until recon reaches it -
# or o was told of it (a laid trap's setter, and the allies it told) - unless a zone (darkness) hides
# the ground altogether. Allies of a setter with trap_word who weren't told get a vibe of it.
static func tile(b: Battle, o: Unit, c: Vector2i, extra := 0.0) -> Read:
	var r := Read.new()
	if b.obscured(c):  # under leaves: only the leaves can be made out, till someone stands there
		var top: Terrain = b.top_layer(c).terrain
		r.cell = c
		r.net = -1
		r.obscured = true
		r.name = top.name
		r.tags.assign(top.tags)
		return r
	var ter := b.terrain(c)
	var snare: Battle.Snare = b.snares.get(c)
	var hidden := b.hidden(c) and not (snare and o in snare.known)
	var left := _left(o, _levels(b, c, null, hidden, o))
	_sense(r, left, net_recon(o, ter.tags) + extra, o.luck)
	r.cell = c
	var worth := Mirage.worth(b, o, c, ter)  # (an illusion it sees through is no bad ground)
	if r.net > -4:
		r.aura = worth
	if r.net >= 0:
		r.name = ter.name
		r.cost = ter.enter + ter.drag if ter.drag > 0.0 else ter.enter
		r.exit = ter.exit
		r.trap = ter.is_trap()
		r.tags.assign(ter.tags.filter(func(t): return t not in [&"beneficial", &"detrimental"]))  # those: worth, at 1
		r.effects.assign(ter.effects)
		r.afflicts.assign(ter.afflicts)
		r.at_end.assign(ter.at_end)
	if r.net >= 1:
		r.worth = worth
	for m: Battle.Mark in b.marks_at(c):  # what's been laid on it: told of, plainly there, or read through its concealment
		if m.told(o) or r.net >= 0:
			r.marks.append(m)
	var shrouded := b.zones.any(func(z): return c in z.levels and not z.allied)
	if hidden and r.net < 0 and not shrouded:
		r.name = ter.looks_like
		r.hint = {-2: ter.shape, -3: ter.vibe}.get(r.net, "")
		if snare and snare.word and o.faction == snare.faction:
			r.hint = TRAPS_SET
	elif r.net in [-2, -3]:
		r.hint = _kind(_main(left)).hints[-2 - r.net]
	return r


# What defeats t's concealment and trickery (the one count both read: exposure, Ramut's Ire, the suspicion `viewer` has of t, a trick it
# has learned of (Memories) and illusion dissonance); `doubt` false: as if viewer had no suspicion or lesson. PerceptionTuning.one_defeat off,
# each reader keeps its old subset: reader &"cover" (_levels()) takes exposure, ire (rounded) and suspicion; &"trick" (trickery()) ire,
# suspicion, dissonance and memories.
static func defeated(t: Unit, viewer: Unit = null, b: Battle = null, doubt := true, reader := &"") -> float:
	var all := PerceptionTuning.current().one_defeat or reader == &""
	var cover := reader == &"cover"
	var out := float(t.exposed) if all or cover else 0.0
	var ire := t.stat(&"ire")
	out += roundi(ire) if cover else ire
	if viewer and doubt:
		out += viewer.suspects(t)
	if (all or not cover) and b and t.illusion:
		out += t.illusion.dissonance(b, t) * IllusionTuning.current().dissonance_ease  # it does what its kind couldn't (Illusion.dissonance())
	if (all or not cover) and viewer and doubt and Memories.familiar(viewer, t):
		out += Memories.tuning().defeated  # a trick it has learned of (Memories)
	return out


# Whether t has something to lie with: a front (persona, Embellish, Brood) or any trickery, of either sense.
static func lies(t: Unit, viewer: Unit = null) -> bool:
	return fronts(t) or t.stat(&"trickery", [], viewer) > 0 or t.stat(&"trickery", [&"sound"], viewer) > 0 or t.stat(&"trickery", [&"sight"], viewer) > 0


# Trickery, doubled per its kind: sound when heard but not seen, sight when unheard. Against
# `viewer`, without what it saw through (Clever Disguise, investigated), less a rank for each stack of
# suspicion it has of t and one for a trick it remembers (Memories) (`doubt` false: as if it had none). With a battle, Conspire adds (rank - 1) for each ally it fools. Ramut's Ire
# takes off its ranks, against everyone.
static func trickery(t: Unit, r: Read, viewer: Unit = null, b: Battle = null, doubt := true) -> float:
	return maxf(_trick_sum(t, r, viewer, b, doubt), 0.0)


static func _trick_sum(t: Unit, r: Read, viewer: Unit, b: Battle, doubt: bool) -> float:
	var plain := t.stat(&"trickery", [], viewer)
	var sound := t.stat(&"trickery", [&"sound"], viewer) - plain
	var sight := t.stat(&"trickery", [&"sight"], viewer) - plain
	if b and t.conspiring() > 1:
		plain += (t.conspiring() - 1) * b.units.values().filter(func(a: Unit): return conspires_with(a, t)).size()
	if viewer and not Faction.friends(viewer.faction, t.faction):
		plain += t.clout(viewer.faction)  # standing with the viewer's side lends its lies weight
	if viewer and t.has_tag(&"psychopathic"):  # a charming liar reads as trustworthy to the dim, less to the wise (Temperament)
		var tt := TemperamentTuning.current()
		plain += clampf(-viewer.mod(&"wisdom") * tt.trust_per_wis_mod, -tt.trust_cap, tt.trust_cap)
	return plain + sound * (2.0 if r.heard and not r.seen else 1.0) + sight * (2.0 if not r.heard else 1.0) - defeated(t, viewer, b, doubt, &"trick")


# How convincingly t lies to `viewer` (w76-consolidate): its trickery (_trick_sum(): doubled per kind, Conspire's share, the viewer's
# side's clout, the psychopathic term, less what defeated() counts) + its charisma mod (PerceptionTuning.cha_in_trick) + clout with an ally
# viewer + Conspire's rank toward an ally within its reach (conspires_with()). 0 unless it has something to lie with (lies()), toward
# itself, or toward allies while its Conspire is switched off (Unit.candid()). `r`: what the viewer senses (the doubling), default both.
# Held per read stretch. doubt false: as if the viewer had no suspicion or lesson (Battle.doubt()).
static func trick_rank(t: Unit, viewer: Unit = null, b: Battle = null, r: Read = null, doubt := true) -> float:
	var sense := r if r else Read.new()
	var key := [&"trick_rank", viewer, b != null, doubt, sense.heard and not sense.seen, not sense.heard]
	var kept: Variant = t.held(key)
	if kept != null:
		return kept
	var out := 0.0
	if viewer != t and lies(t, viewer) and not (viewer and viewer.faction == t.faction and t.candid()):
		out = _trick_sum(t, sense, viewer, b, doubt)
		if viewer and Faction.friends(viewer.faction, t.faction):
			out += t.clout(viewer.faction)  # (_trick_sum() lends foes' clout)
			if conspires_with(viewer, t):
				out += t.conspiring()
		if PerceptionTuning.current().cha_in_trick:
			out += t.mod(&"charisma")
		out = maxf(out, 0.0)
	t.hold(key, out)
	return out


# Seen, heard and net from the concealment left.
static func _sense(r: Read, left: Dictionary, recon: float, net_luck: int) -> void:
	r.seen = left.keys().all(func(k): return _kind(k).sense != &"sight" or left[k] == 0)
	r.heard = left.keys().all(func(k): return _kind(k).sense != &"hearing" or left[k] == 0)
	r.net = Luck.settle(recon - left.values().reduce(func(a, x): return a + x, 0), net_luck, true, false)


# Where sight is limited (Battle.sight): beyond every perception range on o's side it doesn't perceive t
# at all; beyond half of them all, it makes out where t is but not how it looks (Battle.in_range()).
# Its own side it always knows.
static func _range(b: Battle, o: Unit, t: Unit, r: Read) -> void:
	if not b.sight or o == t or Faction.friends(o.faction, t.faction):
		return
	match b.in_range(o, t):
		0:
			r.net = mini(r.net, -4)
			r.seen = false
		1:
			r.net = mini(r.net, -2)
			r.concealed = true  # too far to tell how it looks


static func _kind(k: StringName) -> Dictionary:
	return KINDS.get(k, KINDS[&""])


# How much concealment a unit has where it stands, before anyone's nullify (exposure taken off).
static func cover(b: Battle, t: Unit) -> int:
	Unit.begin_read()  # one read of t's effects for the concealment of every kind
	var out: int = _levels(b, t.cell, t).values().reduce(func(sum, x): return sum + x, 0)
	Unit.end_read()
	return out


# Concealment levels at a cell by kind: zones over it, plus the unit's own (less what `viewer` saw
# through: Hide; none against its allies) or the tile's hidden trap (unless `trap` is false: the
# observer knows). A unit loses levels, deepest kinds first, to exposure, Ramut's Ire, and each stack
# of suspicion `viewer` has of it or its tile; a trap, to each `viewer` has of its tile.
static func _levels(b: Battle, c: Vector2i, t: Unit = null, trap := true, viewer: Unit = null) -> Dictionary:
	var lv := {}
	for z in b.zones:
		if c in z.levels and (not z.allied or (t and t.faction == z.faction and not (viewer and viewer.faction == t.faction))):  # allied darkness (Luun) hides only its side, from the rest
			lv[z.kind] = maxi(lv.get(z.kind, 0), z.levels[c])
	if t and not (viewer and viewer.faction == t.faction):  # its allies know where it hides
		var plain := t.stat(&"concealment", [], viewer)
		for k in KINDS:
			var own := roundi(plain if k == &"" else t.stat(&"concealment", [k], viewer) - plain)
			lv[k] = maxi(lv.get(k, 0), own)
		for i in roundi(defeated(t, viewer, b, true, &"cover")) + (viewer.suspects(c) if viewer else 0):
			var deepest := _main(lv)
			if lv.get(deepest, 0) <= 0:
				break
			lv[deepest] -= 1
	elif trap and b.hidden(c):
		var ter := b.terrain(c)
		lv[ter.kind] = maxi(lv.get(ter.kind, 0), ter.concealment - (viewer.suspects(c) if viewer else 0))
	if t == null and viewer:
		for m: Battle.Mark in b.marks_at(c):  # a mark hidden from it hides the tile's what's-there as a trap does
			if not m.told(viewer):
				lv[&""] = maxi(lv.get(&"", 0), m.concealment - viewer.suspects(c))
	return lv


static func _left(o: Unit, lv: Dictionary) -> Dictionary:
	var out := {}
	for k in lv:
		out[k] = maxi(lv[k] - roundi(o.stat(&"nullify", [k])), 0)
	return out


static func _main(left: Dictionary) -> StringName:
	var best := &""
	for k in left:
		if left[k] > left.get(best, 0):
			best = k
	return best


# Where it is: exact from -2 up; at -3 a 3x3 area of suspicion that contains it, shifted per
# observer so its middle doesn't give the cell away. Hints by the kind hiding it most.
static func _place(r: Read, o: Unit, t: Unit, kind: StringName) -> void:
	if r.net >= -2:
		r.cell = t.cell
	if r.net == -3:
		var mid := t.cell + Vector2i(int(_chance(o, t, &"x") * 3) - 1, int(_chance(o, t, &"y") * 3) - 1)
		for x in range(mid.x - 1, mid.x + 2):
			for y in range(mid.y - 1, mid.y + 2):
				r.area.append(Vector2i(x, y))
	if r.net in [-2, -3]:
		r.hint = _kind(kind).hints[-2 - r.net]


# Persona's presentation where its rank covers it (and only as far as its honest advertising would
# reach); elsewhere each shown field flips with chance `twist`, fixed per observer, target and field.
# Its stance (Friendly from rank 2, the rest from 3) sets the side it seems to be on: an enemy's for
# Enemy and Aggressive, or a Traitor to its own; o's for Friendly, or a Traitor to o's side. Allies
# in on it through Conspire don't turn on it: they defect together.
static func _lie(b: Battle, o: Unit, t: Unit, r: Read, p: int) -> void:
	var faked := {}
	var reach := r.net >= -1
	if reach and r.faction and t.stance and p >= (2 if t.stance == "Friendly" else 3):
		r.stance = StringName(t.stance.to_lower())
		var hostile := r.stance in [&"enemy", &"aggressive"] or (r.stance == &"traitor" and o.faction == t.faction)
		if hostile and conspires_with(o, t):
			r.stance = &"friendly"
			hostile = false
		if hostile:
			r.faction = _other(b, o.faction)
		elif r.stance != &"passive":
			r.faction = o.faction
		faked[&"faction"] = true
	if reach and p >= 1 and not t.shows_vibe.is_empty():
		r.vibe = ", ".join(t.shows_vibe)
		r.aura = 2
		faked[&"vibe"] = true
	if reach and p >= 3 and not (t.shows_tags.is_empty() and t.alias.is_empty()):
		r.tags = t.shows_tags.duplicate()
		r.name = t.alias  # its real name would give it away ("Radiant Lady"; none: "Something")
		r.face = t.alias_face
	if reach and p >= 2 and r.net < 3:
		r.skills.assign(t.shows_skills)  # so would its real skills: it passes for casting only what it shows (a support caster's Heal)
		r.kit.assign(t.shows_skills)
	if reach and p >= 2 and t.shows_level > 0:
		r.level = t.shows_level
		faked[&"level"] = true
	var flips := func(field: StringName) -> bool:
		return field not in faked and _chance(o, t, field) < r.twist
	if r.faction and flips.call(&"faction"):
		r.faction = o.faction
	if r.hp != null and flips.call(&"hp"):
		r.hp = maxi(r.max_hp - r.hp, 1)
		r.energy = t.max_energy - t.energy
	if r.defense != null and flips.call(&"defense"):  # mirrored about MIRROR: plate reads as bare cloth (the AI and the HUD both read r.defense)
		r.defense = maxi(MIRROR - r.defense, 0)
	if r.healthy != null and flips.call(&"healthy"):
		r.healthy = not r.healthy
	if not r.strengths.is_empty() and flips.call(&"strengths"):
		var s := r.strengths
		r.strengths = r.weaknesses
		r.weaknesses = s
	if r.aura != null and r.aura != 0 and flips.call(&"vibe"):
		r.aura = -r.aura
		if r.vibe:
			r.vibe = BENEVOLENT if r.aura > 0 else OMINOUS


# A side other than f in the battle (to pin a stance's enemy on); null if there's none.
static func _other(b: Battle, f: Faction) -> Faction:
	for x in b.order:
		if x != f:
			return x
	return null


static func _chance(o: Unit, t: Unit, field: StringName) -> float:
	return Battle.luck([o.name, t.name, field])


# Understanding a skill against perceiving what it did (docs/plans/w25-perceive.md). One with int at
# UNDERSTAND (cha for a skill tagged cha: a song, a word) follows a skill used before it: the HUD names
# it. One that doesn't but has the wis to PERCEIVE (a dog) still tells a unit was hurt, and roughly how
# (emote()): the skill's name is lost on it. Levels of Difficulty.ABILITY (8 and 12), read off the unit's
# information (Unit.information(): int, wis or cha to lead, less what clouds it: Brainfog, Numbed).
const UNDERSTAND := &"middling"
const PERCEIVE := &"serviceable"
const CATCH := &"medium"  # the check difficulty (a ladder word) of catching a failed try (Battle._caught())
const EMOTE_LEVEL := PERCEIVE  # the level that still reads emotes (what Brainfog can't lower information below)
# How a unit judges the weight of a skill on others (judge()): at JUDGE_FULL its information (the mean of int, wis
# and cha) sees a hit whole; below it a share of it, linear to nothing. First guess.
const JUDGE_FULL := &"serviceable"
# What a perceiver makes of a status it sees put on a unit, by the first tag (skill's or the status's
# stat) found here, in this order: the user's words (sick, cursed, upset). One table, any tag may join.
const EMOTES := [
	[&"curse", "cursed"], [&"malevolent", "cursed"],
	[&"rotting", "sick"], [&"asphyxia", "sick"], [&"wound", "sick"], [&"poison", "sick"],
	[&"fear", "upset"], [&"enraptured", "upset"], [&"cc", "upset"], [&"detrimental", "upset"],
]


# Whether o follows `skill` as it is used (the minutiae, its name): int at UNDERSTAND, or cha there for
# a cha skill. A unit always knows its own.
static func understands(o: Unit, caster: Unit, skill: Skill) -> bool:
	if o == caster:
		return true
	var lead := o.information(&"intelligence")
	if &"cha" in skill.tags:
		lead = maxf(lead, o.information(&"charisma"))
	return Difficulty.able(lead, UNDERSTAND)


# The minutiae - a skill's or a status's numbers - against its gist (the user, 2026-12-17: "the minutia are a privilege of
# tacticians and strategists": int to understand them, wis to perceive them on others, cha to communicate them, or training).
# What viewer o needs, each at DETAIL (Unit.information(): its stat plus `information` uplift, less what clouds it):
#   its own (holder o, or no holder: the skills screen): int;
#   an ally's: its int and the ally's cha (the ally tells it);
#   a foe's: its int and its wis.
# Training (trained(): a working skill tagged `trained` - Tactician, Strategist - or a positive `information` effect) stands
# in for one stat it is short of. The one gate every HUD surface asks (Skill.tip(), HUD.effect_icons()); no viewer: all of it.
const DETAIL := &"high"


static func details(o: Unit, holder: Unit = null) -> bool:
	if o == null:
		return true
	var need: Array[float] = [o.information(&"intelligence")]
	if holder != null and holder != o:
		need.append(holder.information(&"charisma") if Faction.friends(o.faction, holder.faction) else o.information(&"wisdom"))
	var short := need.filter(func(x: float): return not Difficulty.able(x, DETAIL)).size()
	return short == 0 or (short == 1 and trained(o))


# Whether o is trained in reading the minutiae (details()): it knows a working skill tagged `trained`, or something lifts
# its information. One generic rule: any later skill or item joins by the tag or the stat.
static func trained(o: Unit) -> bool:
	return o.has_tag(&"trained") or o.stat(&"information") > 0.0


# Whether o's senses catch what a skill did to a unit (hurt, sick, cursed, upset): wis at PERCEIVE.
static func perceives(o: Unit) -> bool:
	return Difficulty.able(o.information(&"wisdom"), PERCEIVE)


# How much its own condition is clouded to u: the information it is short (Numbed, Brainfog: a negative `information`
# effect), 0 when clear. The HUD reads its own HP and ailments through it (felt()).
static func blur_of(u: Unit) -> int:
	return maxi(0, -roundi(u.stat(&"information")))


# Whether o knows that t's Illusion Damage (Unit.illusory) is only that: t itself once it has seen through it (Unit.illusory_aware: Lunaire passed
# by a Blur save), the side of whoever dealt it, anyone who sees through the source (an illusion or a front that no longer fools it), or
# anyone who has grown suspicious of it enough (IllusionTuning.aware_stacks). Unaware, it looks like ordinary harm to t and like no harm to others.
static func illusory_known(b: Battle, o: Unit, t: Unit) -> bool:
	if t.illusory <= 0:
		return false
	if o == t and t.illusory_aware:
		return true
	var src := t.illusory_by
	if src == null or not is_instance_valid(src) or not src.is_alive():
		return false
	if o != t and Faction.friends(o.faction, src.faction):
		return true
	if o.suspects(src) >= IllusionTuning.current().aware_stacks:
		return true
	var tricky := &"illusion" in src.tags or trickery(src, Read.new(), null, b) > 0.0
	return tricky and not fools(b, o, src)


# How coarsely others read t's HP for a brave face it wears (the hp_doubt stat, IllusionTuning.unsure_step a point).
static func doubt_step(t: Unit) -> int:
	return maxi(roundi(t.stat(&"hp_doubt")), 0) * IllusionTuning.current().unsure_step


# The one state many sources set: o can only guess t's HP. Numbness (o is t, Numbed: blur_of()), a brave face (others reading t: hp_doubt),
# a partial Persona front (unit(): net -1, persona at its HP tier: the front half works), and Illusion Damage o has grown suspicious of but is not yet sure is only that (a healer whose heal fell short). It shows as a "?" and,
# where a source rounds it, a cruder number (felt(), judged()).
static func hp_unsure(b: Battle, o: Unit, t: Unit, fronted := false) -> bool:
	if fronted:
		return true  # Brave Face from a partial Persona front: o reads the HP the front gives it, not what its own senses make out (unit())
	if o == t and blur_of(t) > 0:
		return true
	if o != t and doubt_step(t) > 0:
		return true
	return t.illusory > 0 and t.illusory_by != null and not illusory_known(b, o, t) and o.suspects(t.illusory_by) > 0


# HP segment o sees of t's Illusion Damage (the recoverable pale part of its bar), and the HP text o reads: n, with the mark after it when unsure.
static func pale(b: Battle, o: Unit, t: Unit) -> int:
	return t.illusory if illusory_known(b, o, t) else 0


static func marked(n: Variant, unsure: bool) -> String:
	return "%s%s" % [n, IllusionTuning.current().unsure_mark if unsure else ""]


# A number about u's own self (its HP) as u makes it out: rounded to the nearest multiple of 1 + blur_of(u), so the
# more it is numbed the cruder its sense of it; never 0 while the truth is above 0. Exact when clear.
static func felt(u: Unit, n: int) -> int:
	var step := 1 + blur_of(u)
	if step == 1 or n <= 0:
		return n
	return maxi(step if n > 0 else 0, roundi(float(n) / step) * step)


# How heavy o judges a hit of `amount` on another unit: all of it at JUDGE_FULL information, less below
# (poor wis and cha: it can't take in the full gravity of a skill), by the share of that score it has. It
# never reads a unit's own hit differently: pass o's own through unchanged (judge(o, a, true)).
# `lead`: the one stat its information reads by (Judgement: a stat's worth by its wisdom), else the mean of int, wis and cha.
# `ability`: that score instead of its information (Judgement.ability(): its own stat lifts its wisdom).
# `of`: the unit it is judging, when it is one (a dodge it reads): its power seems as o's habit of misjudging has it (skew_read()'s power).
static func judge(o: Unit, amount: float, own := false, lead := &"", ability := -1.0, of: Unit = null) -> float:
	var k := skewed(o, of, &"power") if of != null else 1.0
	if own:
		return amount * k
	return amount * k * clampf((o.information(lead) if ability < 0.0 else ability) / float(Difficulty.ability_at(JUDGE_FULL)), 0.0, 1.0)


# The step o reads another unit's HP in (F121): 1 (exact) at full judgement, up to a quarter of `max_hp` at none: the less it judges,
# the coarser (quartiles of its health). judged() rounds a number to it.
static func judged_step(o: Unit, max_hp: int) -> int:
	return 1 + roundi(pow(1.0 - clampf(judge(o, 1.0), 0.0, 1.0), 2.0) * max_hp / 4.0)  # squared: an average unit reads exactly, only a poor one is crude (a guess)


static func judged(n: int, step: int) -> int:
	if step <= 1 or n <= 0:
		return n
	return maxi(step, roundi(float(n) / step) * step)


# What a skill tagged `subtle` (Grievance) shows an onlooker who has not noticed it: a mood, not a skill (docs/plans/w25-grievance.md).
const EMOTE_MAD := "mad"
const SUBTLE_DC := &"easy"
const SUBTLE_CHECK := &"vibe"  # wis + cha, a hybrid check (Hybrid)


# Whether `viewer` makes out a `subtle` skill for what it is: an easy vibe (wis + cha hybrid) check (Hybrid: the weaker mod, eased a rung), not rolled
# (the HUD asks every frame, a roll would move the rng): its odds (Battle.odds) against a number fixed for that viewer, caster and
# skill. The caster always knows its own; any other skill is plain to everyone.
static func noticed(viewer: Unit, caster: Unit, skill: Skill) -> bool:
	if &"subtle" not in skill.tags or viewer == caster:
		return true
	return Battle.luck([viewer.name, caster.name, skill.name]) < Battle.odds(viewer, SUBTLE_CHECK, null, Hybrid.dc(SUBTLE_DC, SUBTLE_CHECK), {bonus = Partners.bonded(viewer) if viewer.mate() == caster else 0})  # a pet and its keeper catch each other's (Bond)


# The word a perceiver reads off t for what `skill` just put on it (EMOTES; any other status a hostile
# skill put on: upset): "" for nothing it can name.
static func emote(skill: Skill, t: Unit) -> String:
	var tags: Array[StringName] = skill.tags.duplicate()
	var put := false
	for e in skill.effects:
		if e in t.timed and t.timed[e].skill == skill:
			tags.append(StringName(e.stat))
			put = true
	for pair in EMOTES:
		if pair[0] in tags and (put or not skill.effects):
			return pair[1]
	return "upset" if put and skill.hostile else ""
