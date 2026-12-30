class_name Bio
extends Resource

# Who a unit is, past its stats (Unit.bio): how it behaves, how it looks, what it's made of and whom it
# has standing with. Scenes/<unit>.tscn carry one; Util/unit.py new writes it.
#   behaviour   drives its AI (AI.act()): timid waits for a stronger ally and backs off the aggressive;
#               brave charges the strongest; aggressive presses the weakest and heals last; helpful goes
#               to the wounded to heal them; stoic does as little as it can - holds, striking what comes;
#               vindictive holds grudges - goes after whoever landed blows on it or its side this fight (Unit.wrongs),
#               and whoever its grudges name; flirty aids, and only softly strikes, whom it fancies (AI._fancies());
#               flippant skirts the field aimlessly, out of reach, until it has lost FLIPPANT of its max HP this
#               fight (Unit.harmed), then turns aggressive (Unit.temper()); power hungry steps beside whoever holds
#               the most Power (else Energy, else reserves) and drains it, foes and neutrals alike (AI._feed());
#               pragmatic heals by cost (Unit.tends); compliant goes for whom its leader goes for, or would (AI._orders());
#               hungry wants skills that give back what they take (drain, siphon) on whoever they take most from (AI._hungry());
#               coordinated goes for whom its partner (keeper) goes for, else follows closely - what any pet near a keeper with
#               Field Training does, its own temper set aside (Unit.partner(), AI._coordinate()); loyal goes for whom its leader
#               (or keeper) goes for and whoever last struck it, and keeps up with it (AI._orders());
#               opportunistic keeps just out of its foes' reach and dashes in to strike only when a kill looks safe, bolder the longer
#               it has lived (Tuning/temper.tres, AI._opportunist()); it also grants a Curious persona and trickery (GRANTS, Unit.stat()).
#               sycophant (the user's name) guesses whom its leader, else the nearest ally, would go for and wants them too (AI._intent()),
#               and when its leader reads through it, reports allies and itself more capable than they are and foes less (Perception.report());
#               the leader's wisdom check sees through it (Tuning/judgement.tres).
#               defiant (the user's name) inverts that guess: it goes for the foe its leader (else a near ally) would want least (AI._intent()), and for the
#               enemy leaders it makes out and their followers; it is bold as the brave are and rolls trickery checks at advantage (Bio.edge());
#               it is the worst of partners to keep (Bio.modifier(), Partners.control()), loyal the best.
#               modest, insolent, arrogant and bleeding heart (the user's names) skew an estimate through the one hook (Perception.skew(),
#               skew_read(); the numbers are TemperTuning.modifiers): modest over-reports its AP cost (what the forecast shows, and the AP it
#               keeps back: Battle.can_afford(believed)); insolent reads other units' stats and Defense short; arrogant reads its own blows
#               stronger; a bleeding heart reads its allies' HP lower.
#               pious, spiteful and fanatic (the user's words, 2026-12-28) lean on kinds of skill through Disposition.lean() (TemperTuning.modifiers
#               lean_* and spite_*): pious prays more (faith), spiteful hinders whom it dislikes or fears rather than trading blows, fanatic
#               presses on when the fight looks hopeless (Disposition.daunted()) and strikes hardest at whom it dislikes.
#   also        further behaviours beside `behaviour`, each as it would add to that one (Unit.tempered(): a Starman is
#               flippant, and vindictive and power hungry besides)
#   appearance  what it looks like at a glance (Soldier, Knight, Caster): who can't make out its class
#   adjectives  goes by this, with the adjectives before it ("Injured Soldier"), and guesses from them
#               (Perception.looks(), AI._level()).
#   properties  what it's made of or full of (Aquatic, Rotting): their effects are always on it.
#   prefers     what it leans toward as it spends skill points (Unit.auto_spec()): skill tags (fire, healing), postures
#               (offensive, supportive, defensive) or kinds (active, passive, toggle). Plain words an item may add to.
#   spec        how it spends them: exploratory (new skills), training (ranks in those it has), remedial (what its
#               make-up holds least of); empty: its class tree, cheapest first. Outside its class tree only for a preference.
#   favours     gods it holds dear (God ids; a book's deity+): a unit with no god of its own prays to the first (Unit.deity()),
#               and spends skill points toward their domains (Unit.auto_spec(): God.tag)
#   clout       standing with a side: to that side's units its persona goes this much further (allies)
#               or its trickery does (foes), and doubting it is that much harder (Battle.doubt()).

const BEHAVIOURS: Array[StringName] = [&"timid", &"brave", &"aggressive", &"helpful", &"stoic", &"vindictive", &"flirty", &"flippant", &"power_hungry", &"pragmatic", &"compliant", &"hungry", &"coordinated", &"loyal", &"opportunistic", &"sycophant", &"defiant", &"modest", &"insolent", &"arrogant", &"bleeding_heart", &"cool", &"pious", &"spiteful", &"fanatic"]
const SPECS: Array[StringName] = [&"exploratory", &"training", &"remedial"]  # how it spends skill points (spec; Unit.auto_spec())
# A temper in a few words (the Guide's character page). Keyed by BEHAVIOURS; bio_test checks they match.
const TEMPERS := {&"timid": "waits for a stronger ally, backs off", &"brave": "charges the strongest", &"aggressive": "presses the weakest",
	&"helpful": "heals the wounded", &"stoic": "holds, strikes what comes", &"vindictive": "goes after whoever hurt it or its own",
	&"flirty": "aids, and only softly strikes, whom it fancies", &"flippant": "skirts the field aimlessly until it has lost 18% of its HP, then presses",
	&"power_hungry": "drains whoever holds the most Power, if confident or oblivious", &"pragmatic": "heals by cost, where it counts",
	&"compliant": "goes for whom its leader goes for", &"hungry": "feeds on what its blows give back",
	&"coordinated": "goes for whom its partner goes for, else follows closely", &"loyal": "follows its leader, goes for whom it goes for and whoever strikes it",
	&"opportunistic": "keeps out of reach, dashes in for a safe kill, bolder with age",
	&"sycophant": "guesses whom a nearby ally or its leader would strike and goes for them, and tells its leader its side is stronger and its foes weaker than they are",
	&"defiant": "goes for what its leader (or a near ally) would not, and for enemy leaders and their guard; bold, and hard to see through",
	&"modest": "over-reports what its actions will cost in AP, and leaves some of it unspent", &"insolent": "underestimates other units: their strength, their armor",
	&"arrogant": "overestimates itself: what its own blows will do", &"bleeding_heart": "sees its allies as more wounded than they are",
	&"cool": "gains less anxiety, and is slower to react to threats and to allies in trouble",
	&"pious": "leans on its faith: prays more, even where its god has little to act on",
	&"spiteful": "hinders and curses whom it dislikes or fears rather than trading blows with them",
	&"fanatic": "presses on when the fight looks hopeless, leans on its faith, and strikes hardest at whom it dislikes"}
# Opportunist's numbers (Tuning/temper.tres: opportunist_*; AI._opportunist()); a rank grows how fast it emboldens (STEPS grow). Its boldness is START + GROW per turn lived, to 1:
# at 1 it fights as an ordinary unit. A blow is taken from where it stands once worth KILL x (1 - boldness); a dash for a likely kill is
# allowed while no more than floor(boldness x RISK) other foes can reach the kill's tile.
# What a temper gives a unit as stats: the most of each, never added to what it has from elsewhere (Unit.stat()). Opportunist: 1 persona
# and 1 trickery, so a Curious look (Unit.shows_vibe) fools those it meets once.
const GRANTS := {&"opportunistic": {&"persona": 1.0, &"trickery": 1.0}}
const GRANT_STATS: Array[StringName] = [&"persona", &"trickery"]  # every stat a GRANTS entry names (Unit.stat() asks this first)
# How much stronger than itself an observer takes one of each appearance to be, in levels, when it
# can't read the level (AI._level()). Unlisted: as strong as itself.
const STANDING := {"knight": 2, "soldier": 1, "brute": 1, "beast": 1, "caster": 0, "scout": 0, "tradefolk": -1, "everyman": -1}
# What an adjective makes an observer guess: aura (as Unit.aura, -2 ominous .. +2 benevolent) where it
# A temper's rank steps, its flippant share and Opportunist's numbers live in Tuning/temper.tres (TemperTuning): tweak them there or live in the Remote tree.
static var _tuning: TemperTuning
# can't read one, standing (levels, on top of the appearance's), hurt (taken for bloodied).
const ADJECTIVES := {
	"beautiful": {aura = 1}, "precious": {aura = 1}, "radiant": {aura = 1},
	"horrific": {aura = -1, standing = 1}, "repulsive": {aura = -1}, "rotting": {aura = -1},
	"injured": {standing = -1, hurt = true},
}

@export var behaviour := &""  # one of BEHAVIOURS; empty: none in particular (Unit.behaviour's specials still apply)
@export var also: Array[StringName] = []  # more of BEHAVIOURS, beside `behaviour` (Unit.tempered())
@export var ranks: Dictionary[StringName, int] = {}  # temper -> rank (default 1): scales that temper's numbers (param(), TemperTuning.steps)
@export var appearance := ""  # "Knight"; empty: its class's noun (Role.noun)
@export var adjectives: Array[String] = []  # "Beautiful", "Horrific", "Injured", "Repulsive"
@export var properties: Array[Property] = []  # Properties/*.tres: Aquatic, Energized, Radiant, Rotting
@export var clout: Dictionary[Faction, int] = {}  # side -> standing with it
@export var grudges: Array[String] = []  # whom a vindictive one goes after on sight: a name, class, race, identity tag or look ("Starman", "undead"; names())
@export var fancies: Array[String] = []  # whom a flirty one feels for (names()); none: anyone of high charisma (AI._fancies())
@export var prefers: Array[StringName] = []  # tags, postures or kinds of skill it spends its points toward (Unit.auto_spec())
@export var favours: Array[StringName] = []  # gods it holds dear (God ids: a book's deity+): Unit.deity() when it has none, the domains it spends points toward
@export var spec := &""  # one of SPECS; empty: its class tree, cheapest first
@export var divinity := Color(0, 0, 0, 0)  # the colour of its Resolve halo (Unit.halo_tint()); clear: its god's (God.tint), else holy gold (AnxietyTuning.halo_gold)
@export_multiline var text := ""  # a line or two about it, shown on its own sheet


# What a book's tweak ({kind, word}: behaviour, prefers or favours, Item.tweaks()) changes in a bio, plain words in its lists.
const TWEAKS: Array[StringName] = [&"behaviour", &"prefers", &"favours"]


# Whether b (null: none) already has tweak t: its behaviour or one of its tempers, a preference, a favoured god.
static func holds(b: Bio, t: Dictionary) -> bool:
	if b == null:
		return false
	match t.kind:
		&"behaviour":
			return b.behaviour == t.word or t.word in b.also
		&"prefers":
			return t.word in b.prefers
		&"favours":
			return t.word in b.favours
	return true


static func tuning() -> TemperTuning:
	if _tuning == null:
		_tuning = load("res://Tuning/temper.tres")
	return _tuning


# The number `key` of temper t for bio b (null: rank 1), its default `base` scaled by the temper's rank (tuning().steps), never below 0.
static func param(b: Bio, t: StringName, key: StringName, base: float) -> float:
	var rank: int = b.ranks.get(t, 1) if b else 1
	return maxf(base * (1.0 + tuning().steps.get(key, 0.0) * (rank - 1)), 0.0)


# Every temper a bio holds, by its own character: its lead behaviour and those it adds (not the moment's Unit.temper()).
static func held(b: Bio) -> Array[StringName]:
	var out: Array[StringName] = []
	if b != null:
		if b.behaviour != &"":
			out.append(b.behaviour)
		out.append_array(b.also)
	return out


# What b's tempers add up to for `kind` (tuning().modifiers: control, ...), each scaled by its own rank as param() does, signs kept.
# u (the unit holding b, when known) weighs each temper's term as Social does: by its cha and wis, and a good temper's by its unease too.
static func modifier(b: Bio, kind: StringName, u: Unit = null) -> float:
	var table: Dictionary = tuning().modifiers.get(kind, {})
	var sum := 0.0
	for t in held(b):
		var v: float = table.get(t, 0.0)
		sum += signf(v) * Social.weigh(u, t, param(b, t, &"modifier", absf(v)))
	return sum


# Advantage (1) on a kind of check (tuning().edges: trickery) by what u's temper or bio gives it, else 0.
static func edge(u: Unit, kind: StringName) -> int:
	for t: StringName in tuning().edges:
		if kind in tuning().edges[t] and u.tempered(t):
			return 1
	return 0


# A copy of b (a scene's bio is shared among its units; null: a fresh one) with tweak t on it: a behaviour is its lead temper if it
# has none, else one more beside it (also); a preference or a god joins its list. One it holds already comes back as it is.
static func tweaked(b: Bio, t: Dictionary) -> Bio:
	var out: Bio = b.duplicate() if b else Bio.new()
	if holds(b, t):
		return out
	match t.kind:
		&"behaviour":
			if out.behaviour == &"":
				out.behaviour = t.word
			else:
				out.also = _added(out.also, t.word)
		&"prefers":
			out.prefers = _added(out.prefers, t.word)
		&"favours":
			out.favours = _added(out.favours, t.word)
	return out


# What a player's unit keeps of its bio between battles, as plain JSON (Unit.to_dict(): its books' tweaks), and back (null: nothing).
func kept() -> Dictionary:
	return {behaviour = str(behaviour), also = also.map(str), prefers = prefers.map(str), favours = favours.map(str)}


static func from_kept(d: Variant) -> Bio:
	if not d is Dictionary or d.is_empty():
		return null
	var out := Bio.new()
	out.behaviour = StringName(str(d.get("behaviour", "")))
	for k in ["also", "prefers", "favours"]:
		var l: Array[StringName] = []
		for w in d.get(k, []):
			l.append(StringName(str(w)))
		out.set(k, l)
	return out


static func _added(list: Array[StringName], w: StringName) -> Array[StringName]:
	var out: Array[StringName] = list.duplicate()
	out.append(w)
	return out


# Whether any of words names the unit read as r: a word of its name or looks, its class, its identity tags (race, role, unit tags).
static func names(words: Array[String], r: Read) -> bool:
	if words.is_empty() or r == null:
		return false
	var its := PackedStringArray()
	for w in (r.name + " " + r.looks).to_lower().split(" ", false):
		its.append(w)
	for t in r.tags:
		its.append(String(t).to_lower())
	if r.role:
		its.append(r.role.name.to_lower())
	return words.any(func(w: String): return w.to_lower() in its)


# Levels more (or less) than itself an observer guesses one looking like this to be ("Injured Knight": 1).
static func standing(looks: String) -> int:
	var n := 0
	for w in looks.to_lower().split(" ", false):
		n += STANDING.get(w, 0) + ADJECTIVES.get(w, {}).get("standing", 0)
	return n


# The aura one looking like this seems to give off: its adjectives' (Repulsive -1), clamped to -2..2.
static func aura(looks: String) -> int:
	var n := 0
	for w in looks.to_lower().split(" ", false):
		n += ADJECTIVES.get(w, {}).get("aura", 0)
	return clampi(n, -2, 2)


# Whether one looking like this looks hurt ("Injured").
static func hurt(looks: String) -> bool:
	return Array(looks.to_lower().split(" ", false)).any(func(w: String): return ADJECTIVES.get(w, {}).get("hurt", false))


# A unit's bio as its viewer may know it, in Glossary markup: temper, what it looks like (adjectives and
# appearance), what it's made of. r is the viewer's Read of it (Battle.read()), null for the viewer's own.
# A foe the viewer can't name shows nothing; one a persona fools shows the persona's looks and no temper
# or properties; else temper and properties as the Read allows them (an insightful viewer, its identity).
static func line(t: Unit, r: Read = null) -> String:
	var temper: StringName = t.temper()
	var looks: Array[String] = []
	var props: Array[String] = []
	if r:
		if r.name == "":
			return ""
		temper = r.temper
		if r.deceived:
			temper = &""
			looks.assign(t.shows_adjectives)
			if t.alias_noun:
				looks.append(t.alias_noun)
		elif t.bio:
			looks.assign(t.bio.adjectives)
			looks.append(Perception.kind_noun(t))
		if not r.deceived:
			props.assign(r.properties.map(func(p: Property) -> String: return p.name))
	else:
		looks.assign(t.bio.adjectives if t.bio else [])
		if t.bio and t.bio.appearance:
			looks.append(t.bio.appearance)
		props.assign(t.bio.properties.map(func(p: Property) -> String: return p.name) if t.bio else [])
	var out: PackedStringArray = []
	if temper:
		out.append("{x:%s|%s}" % [temper, String(temper).capitalize()])
	if not looks.is_empty():
		out.append(" ".join(looks))
	for p in props:
		out.append("{x:%s|%s}" % [p.to_lower(), p])
	return " · ".join(out)


# How bold an opportunist is after `lived` of its side's turns: its START and then GROW a turn (rank-scaled), to 1.
static func boldness(b: Bio, lived: int) -> float:
	return clampf(param(b, &"opportunistic", &"start", tuning().opportunist_start) + param(b, &"opportunistic", &"grow", tuning().opportunist_grow) * lived, 0.0, 1.0)


# The most stat s is granted by temper t, as a unit's bio sets them (GRANTS): its lead temper's and the ones beside it. 0: none.
static func granted(b: Bio, s: StringName) -> float:
	if b == null:
		return 0.0
	var out := 0.0
	for t in [b.behaviour] + b.also:
		out = maxf(out, GRANTS.get(t, {}).get(s, 0.0))
	return out
