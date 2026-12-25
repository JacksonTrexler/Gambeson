class_name Hue
extends RefCounted

# The one colouring of stats and the bars and skills that lean on them (the user, 2026-12-23: "use composable system for adaptive stat /
# resource bar coloring"). Three steps, each a small pure function, so a screen takes the ones it needs:
#   var c := Hue.stat_color(&"strength")              # 1. the stat's own hue: Settings > Visual, else Tuning/hue.tres
#   c = Hue.level(c, 0.8)                              # 2. how strong: a high score is its full hue, a low one drifts to neutral
#   c = Hue.paint(c, Hue.states_of(u, &"strength"))    # 3. what is on it now: each state's HueLayer, in order (boosted, cursed, ...)
# A resource bar starts from its own colour and takes step 3 alone (bar()). The states come from what is on a unit (states_of(): a stat or
# max HP above or below its base, a skill's rank raised or cursed down), so a new kind of boost reads without new drawing code: add its
# state to states_of() and a HueLayer to the tuning. StatHexagon, SkillSlot and the HUD's card rows all draw through here, and Tags.color()
# hands every stat word to stat_color(), so the reticle, the cast fill and the Glossary's stat words and gradients take the same hues
# (the Feature branch merges review, 2026-12-23: one source of stat colours).

const BOOSTED := &"boosted"
const CURSED := &"cursed"
const PREF := "stat_color_%s"  # Prefs key of a player's colour for a stat (Settings > Visual)
const GROUP := &"hue"  # nodes that draw with these colours: redrawn when a colour changes (set_stat_color())

static var _picked := {}  # stat -> the player's colour, or null for none: read from Prefs once
static var _still: Variant = null  # Settings > Display > Reduce motion: no pulse, steady colours (read from Prefs once, then kept by set_still())


# A stat's hue: the player's (Settings > Visual) if set, else the tuning's; a stat with neither, the neutral.
static func stat_color(s: StringName) -> Color:
	if not _picked.has(s):
		_picked[s] = Prefs.get_pref(PREF % s, null)
	var mine: Variant = _picked[s]
	return mine if mine is Color else default_color(s)


# The core stat a word names: a stat tag (str, dex...: Skill.STAT_TAGS) or the stat itself; &"" for any other word. Tags.color() asks it, so
# every stat colour in the game (tags, the Glossary, a cast's reticle and fill) is this one.
static func stat_of(word: StringName) -> StringName:
	if word in Skill.STAT_TAGS:
		return Skill.STAT_TAGS[word]
	return word if word in StatScale.RING else &""


static func default_color(s: StringName) -> Color:
	return HueTuning.current().stat_colors.get(s, HueTuning.current().neutral)


# Keeps the player's colour for a stat (null: back to the default, the key dropped from Prefs) and redraws whatever draws with it.
static func set_stat_color(s: StringName, c: Variant) -> void:
	_picked[s] = c
	Prefs.put(PREF % s, c)  # (ConfigFile drops a key set to null)
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		tree.call_group(GROUP, &"queue_redraw")


# Forgets what was read from Prefs (a test that points Prefs elsewhere).
static func forget() -> void:
	_picked.clear()
	_still = null


# Whether pulses are off (Reduce motion: "steady colours in place of pulses", help controls.md).
static func still() -> bool:
	if _still == null:
		_still = bool(Prefs.get_pref("reduce_motion", false))
	return _still


static func set_still(on: bool) -> void:
	_still = on


# A pulse's place at time `at` (s), `hz` swings a second: 0 to 1, or the steady middle (0.5) with Reduce motion on or a negative time.
static func wave(at: float, hz: float) -> float:
	return 0.5 if at < 0.0 or still() else 0.5 + 0.5 * sin(at * TAU * hz)


# c as strong as `t` (0 to 1: a score over the hexagon's rim): neutral at the floor, its full hue at 1 (the user: "the points / spikes for
# higher stats should have a more saturated coloring (more neutral towards center)").
static func level(c: Color, t: float) -> Color:
	var tune := HueTuning.current()
	var w := lerpf(tune.floor_share, 1.0, pow(clampf(t, 0.0, 1.0), tune.curve))
	return Color(tune.neutral.lerp(c, w), c.a)


# c under each state's layer, in the tuning's order. at: the time (s) a pulsing layer is drawn at; negative: steady (its middle).
static func paint(c: Color, states: Array, at := -1.0) -> Color:
	if states.is_empty():
		return c
	var out := c
	for l: HueLayer in HueTuning.current().layers:
		if l.state not in states:
			continue
		out = Color.from_hsv(out.h, clampf(out.s * l.saturation, 0.0, 1.0), clampf(out.v * l.value, 0.0, 1.0), out.a)
		if l.mix.a > 0.0:
			out = Color(out.lerp(Color(l.mix, 1.0), l.mix.a), out.a)
		if l.pulse > 0.0:
			out = Color(out.lerp(Color.WHITE, l.pulse * wave(at, l.pulse_hz)), out.a)
	return out


# Whether any of these states pulses (a node that draws them keeps redrawing while one does).
static func pulses(states: Array) -> bool:
	return not still() and HueTuning.current().layers.any(func(l: HueLayer) -> bool: return l.pulse > 0.0 and l.state in states)


# The time a pulse is drawn at: now, in seconds.
static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


# A resource bar's colour: its own, under what is on that resource (states_of(u, key)).
static func bar(c: Color, states: Array) -> Color:
	return paint(c, states)


# How far u's `key` stands from its base: a core stat's score less its base, max HP's net effects (an item's +, Asphyxia's and a
# burn's -). 0 for a key with no base to stand from.
static func shift(u: Unit, key: StringName) -> float:
	if u == null:
		return 0.0
	if key == &"hp":
		return roundf(u.stat(&"max_hp")) - roundf(u.stat(&"asphyxia") * maxf(u.max_hp, 1.0)) - float(u.burnt.get(&"hp", 0))
	if key in StatScale.RING:
		return u.stat(key) - float(u.get(key))
	return 0.0


# The states on u's `key` (a stat, &"hp"): BOOSTED above its base, CURSED below.
static func states_of(u: Unit, key: StringName) -> Array[StringName]:
	return states_by(shift(u, key))


static func states_by(delta: float) -> Array[StringName]:
	if delta > 0.0:
		return [BOOSTED]
	if delta < 0.0:
		return [CURSED]
	return []


# The states on u's skill s: BOOSTED if its rank is raised over what it learned (a Broadsword's Strike, a primed Chant) or the stat it leans
# on is boosted; CURSED if a curse disabled it, took ranks from it, or lowered that stat. Both can hold. *The sources are the reading of the
# user's "if a skill is boosted, cursed etc it should be adaptive accordingly".*
static func skill_states(u: Unit, s: Skill) -> Array[StringName]:
	var out: Array[StringName] = []
	if u == null or s == null:
		return out
	var lean := leans(s)
	var up := u.rank(s) > u.base_rank(s) and u.base_rank(s) > 0
	var down := u.cursed.has(s) or (u.base_rank(s) > 0 and u.rank(s) < u.base_rank(s))
	for st: StringName in lean:
		var d := shift(u, st)
		up = up or d > 0.0
		down = down or d < 0.0
	if up:
		out.append(BOOSTED)
	if down:
		out.append(CURSED)
	return out


# The core stats s's effect grows with: its damage tier's stat, the mods its heal adds up. Empty: none (it doesn't scale on a stat).
static func leans(s: Skill) -> Array[StringName]:
	var out: Array[StringName] = []
	for t: Tier in s.tiers:
		if t.stat in StatScale.RING and t.stat not in out:
			out.append(t.stat)
	for st: StringName in s.heal_mods:
		if st in StatScale.RING and st not in out:
			out.append(st)
	return out


# How much of what s does at rank `rank` its stats bring, by the scores `scores` (stat -> score, those the viewer makes out:
# Judgement.card().stats): stat -> share of 0 to 1. A damage tier's share is its stat mod against the flat power and the dice's mean; a heal
# is its mods against its flat bonus, split among them. A stat the viewer doesn't make out gives nothing (it can't foresee that part), nor does a mod of 0 or
# under. *Through no modifiers (emblems) and ignoring the attack roll: what a reader estimates, not the exact forecast.*
static func impact(s: Skill, rank: int, scores: Dictionary) -> Dictionary:
	var out := {}
	if s == null:
		return out
	var t := s.tier(maxi(rank, 1))
	if t and t.stat in scores:
		var m := maxf(floorf((float(scores[t.stat]) - 10.0) / 2.0), 0.0)
		var rest := float(t.power) + t.dice.x * (t.dice.y + 1) / 2.0
		if m > 0.0 and m + rest > 0.0:
			out[t.stat] = m / (m + rest)
	elif not s.heal_mods.is_empty():
		var mods := {}
		var sum := 0.0
		for st: StringName in s.heal_mods:
			if st in scores:
				var m := maxf(floorf((float(scores[st]) - 10.0) / 2.0), 0.0)
				if m > 0.0:
					mods[st] = mods.get(st, 0.0) + m
					sum += m
		var whole := sum / maxf(s.heal_split, 1.0) + s.heal_bonus  # what the heal comes to: its mods split, then its flat bonus
		for st: StringName in mods:
			out[st] = mods[st] / maxf(s.heal_split, 1.0) / whole
	return out
