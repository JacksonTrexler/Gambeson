class_name FolkReact
extends RefCounted

# How strongly a unit reacts (docs/folk/face.md): a blow, a heal, a buff or a debuff weighed against the unit itself (its max HP, the
# stat it changes), 0 (a scratch, a trifle) to 1 (a blow that takes SEVERE of its max HP, a buff that doubles a stat). The red flash
# of a hit deepens with it; a wince, a cheer or a sigh of relief plays stronger (FolkFx.scaled). Looks only: no game rule reads it.

const SEVERE := 0.4  # a blow or heal of this share of max HP is the heaviest there is
const FLASH := [0.18, 0.8]  # a hit's red flash: how far toward red, from a scratch to SEVERE
const FLASH_TIME := [0.12, 0.32]  # and how long it takes to fade
const FLASH_COLOR := Color(0.9, 0.08, 0.06)
const STRENGTH := [0.45, 1.8]  # an emote's strength (FolkFx.scaled), from a trifle to the heaviest

# debuff stats -> the emote they bring on (others: headache)
const AFRAID := ["fear", "entrance", "disturbed", "scrambled"]
const SHAKEN := ["jammed", "helpless", "winded", "grappled", "dex_lost", "frail", "shove", "disarm"]


# amount against what it is set beside (max HP): 0 to 1.
static func impact(amount: float, of: float) -> float:
	return clampf(absf(amount) / maxf(of, 1.0) / SEVERE, 0.0, 1.0)


static func flash_depth(k: float) -> float:
	return lerpf(FLASH[0], FLASH[1], clampf(k, 0.0, 1.0))


static func flash_time(k: float) -> float:
	return lerpf(FLASH_TIME[0], FLASH_TIME[1], clampf(k, 0.0, 1.0))


static func strength(k: float) -> float:
	return lerpf(STRENGTH[0], STRENGTH[1], clampf(k, 0.0, 1.0))


# How much an effect changes u (0 to 1): a multiplier by how far from 1 it is; an amount by its share of the stat it changes (or of 4,
# a stat at 0); a status with no number (fear, sleep) by its rank. More ranks, more.
static func effect_impact(u: Unit, e: Effect, rank: int) -> float:
	var x := absf(e.amount * (rank if e.per_rank else 1))
	var k: float
	if e.op == "mul":
		k = absf(e.amount - 1.0) * (rank if e.per_rank else 1)
	elif e.op == "divide":
		k = 0.5
	else:
		var base := absf(u.stat(StringName(e.stat))) if u else 0.0
		k = x / maxf(base, 4.0) if x > 0.0 else 0.25 * rank
	return clampf(k, 0.1, 1.0)


# The emote an effect on a unit plays: a buff cheers; a debuff frightens (fear), shakes (reeling), lulls (sleepy) or aches (headache).
static func effect_emote(e: Effect) -> StringName:
	if e.helps() > 0:
		return &"cheer"
	if e.stat in AFRAID:
		return &"fear"
	if e.stat in SHAKEN:
		return &"reeling"
	if e.stat == "sleep":
		return &"sleep"  # the doze held, breathing (folk.d/76-faces.json); Unit.wake() stops it
	var nm := String(e.name).to_lower()  # by its name (76-faces.json faces.emotes_by_effect): blinded squints, exhaustion slumps
	var by: Dictionary = (UvFolk.R().get("faces", {}) as Dictionary).get("emotes_by_effect", {})
	var ks: Array = by.keys()
	ks.sort()
	for w: String in ks:
		if nm.contains(w):
			return StringName(by[w])
	return &"headache"


# The emote a blow plays, its tags and weight (impact) considered: a burn scorches; a heavy blunt blow sets it reeling; the rest a wince
# away from where it came from (Unit._winced picks that). &"" for the plain wince.
static func blow_emote(tags: Array, k: float) -> StringName:
	if &"fire" in tags:
		return &"scorch"
	if (&"blunt" in tags or &"bludgeon" in tags) and k >= 0.6:
		return &"reeling"
	return &""


# A heal's emote: a big one from someone else, gratitude; otherwise relief.
static func heal_emote(k: float, by_other: bool) -> StringName:
	return &"gratitude" if by_other and k >= 0.35 else &"relief"
