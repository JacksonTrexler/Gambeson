class_name Hybrid

# A check that names several stats (docs/plans/w27-hybrid-checks.md; the user, 2026-11-30). Any word for a stat group - a stat
# (str, strength), a name (fitness, vibe), or a canonical id of the sorted core stats (str_dex_con) - resolves to its stats, one
# way, here. The check's bonus combines their mods by a mode (weakest link by default, or the mean); its difficulty drops a rung
# for each stat past the first (Difficulty.dc(tag, rank, stats)). Wiring: a stat anywhere a check names one (SkillCheck.stat,
# Battle.check) may be such a word; an Effect `check` that names a word adds to every check that includes a stat of it.

const ORDER: Array[StringName] = [&"strength", &"dexterity", &"constitution", &"intelligence", &"wisdom", &"charisma"]
const SHORT: Array[StringName] = [&"str", &"dex", &"con", &"int", &"wis", &"cha"]

# The user's names (no ??) -> their short stats. BST is the sum of all six read as a check bonus: the mean mod (MODES).
const NAMES := {
	&"fitness": [&"str", &"dex", &"con"], &"mindfulness": [&"cha", &"wis", &"int"], &"bodymind": [&"str", &"dex", &"con", &"int", &"wis", &"cha"],
	&"bst": [&"str", &"dex", &"con", &"int", &"wis", &"cha"], &"endurance": [&"str", &"con"], &"vibe": [&"wis", &"cha"],
}

const WEAKEST := &"weakest"
const MEAN := &"mean"
const DEFAULT_MODE := WEAKEST  # how the stats' mods combine, unless a name says otherwise
const MODES := {&"bst": MEAN}  # a word's own mode (BST is a total, so its check bonus is the mean)

# What a unit with this int sees of a hybrid check's readout: below SEE_NAME the plain readout, from it the name, from SEE_STATS also its stats.
const SEE_NAME := 10
const SEE_STATS := 15


# The full stat names a word stands for, in core order; empty for a word that is no stat group.
static func stats(word: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	var w := StringName(String(word).to_lower().replace("-", "_"))
	var parts: Array = NAMES[w] if w in NAMES else String(w).split("_", false)
	if parts.is_empty():
		return out
	var seen := {}
	for p in parts:
		var i := SHORT.find(StringName(p))
		if i < 0:
			i = ORDER.find(StringName(p))
		if i < 0:
			return [] as Array[StringName]
		seen[i] = true
	for i in range(ORDER.size()):
		if i in seen:
			out.append(ORDER[i])
	return out


static func is_hybrid(word: Variant) -> bool:
	return stats(word).size() > 1


# The canonical id of a group of stats (any words): the short ids in core order, joined: str_dex_con.
static func id(group: Variant) -> StringName:
	var parts: Array = group if group is Array else stats(group)
	var out: Array[String] = []
	for s in stats("_".join(parts.map(func(x): return String(x)))):
		out.append(String(SHORT[ORDER.find(s)]))
	return StringName("_".join(out))


# The user's name for a group, or its canonical id shown with hyphens (str-dex-con).
static func name_of(word: Variant) -> String:
	var g := id(word)
	for n in NAMES:
		if id(NAMES[n]) == g:
			return String(n)
	return String(g).replace("_", "-")


# Every group of two or more stats (a tag each): 57 ids.
static func all() -> Array[StringName]:
	var out: Array[StringName] = []
	for mask in range(1, 64):
		var g: Array[StringName] = []
		for i in range(6):
			if mask & (1 << i):
				g.append(SHORT[i])
		if g.size() > 1:
			out.append(id(g))
	return out


# How a word's mods combine.
static func mode(word: Variant) -> StringName:
	for n in MODES:
		if id(n) == id(word):
			return MODES[n]
	return DEFAULT_MODE


# Mods combined: the lowest, or (mean) their average rounded by `round_mean` (a unit's luck rounding).
static func combine(mods: Array, how := DEFAULT_MODE, round_mean := Callable()) -> int:
	if mods.is_empty():
		return 0
	if how == MEAN:
		var avg := float(mods.reduce(func(a, b): return a + b, 0)) / mods.size()
		return round_mean.call(avg) if round_mean.is_valid() else floori(avg)
	return mods.min()


# u's bonus in a check of this word: its check mods in each stat (kind: offensive or defensive), combined. `how` overrides the word's mode.
static func bonus(u: Object, word: Variant, kind: StringName, tags: Array[StringName] = [], how := &"") -> int:
	var g := stats(word)
	var mods := g.map(func(s): return u.check_mod(s, kind, tags))
	return combine(mods, how if how else mode(word), Callable(u, "rounded"))


# The DC of a check of `tag` difficulty in this word's stats, eased a rung for each stat past the first (Difficulty.dc).
static func dc(tag: StringName, word: Variant, rank := 0) -> int:
	return Difficulty.dc(tag, rank, maxi(stats(word).size(), 1))


# Whether a check in stat `s` counts for something that names `word` (an Effect's checks): s is in its group.
static func covers(word: Variant, s: StringName) -> bool:
	return s in stats(word)


# What a viewer sees of a hybrid word in a readout (the user: int 10-14 see the name, 15-20 also the stats; below, the plain readout).
static func label(word: Variant, viewer: Object = null, plain := "check") -> String:
	var g := stats(word)
	if g.size() < 2:
		return String(word)
	var score: float = viewer.stat(&"intelligence") if viewer else float(SEE_NAME)
	if score < SEE_NAME:
		return plain
	var n := name_of(word)
	if score >= SEE_STATS:
		return "%s (%s)" % [n, ", ".join(g.map(func(s): return String(SHORT[ORDER.find(s)])))]
	return n
