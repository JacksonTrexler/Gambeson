class_name Risk
extends RefCounted

# The risk icon (F287; docs/plans/w79-risk-death.md): one small square on every action and move forecast, for a unit with a positive wis mod
# (shows()), read through its own blurred estimate (Prediction.blur()). Two channels (the user, F287: "color / texture is failure risk,
# intensity / brightness [severity]"):
#   - the chance of failing sets its band (band()): a hue on RiskTuning's ramp AND a fill pattern (pattern()), outline only up to solid, so it
#     reads with no colour at all; under high contrast the ramp is the colourblind one;
#   - how bad failing would be sets its brightness (colour(): `severity`, 0 a wasted swing, 1 its death).
# Black is kept for Certain Death (CertainDeath.gd): a believed death shows the skull in the icon's place.

const CELLS := 6  # the pattern's side, in cells (Overlay draws each cell as a pixel or two)


# Whether u sees the icon: a positive wis mod (Jackson: "units capable of prediction"). Others keep the forecast as it was.
static func shows(u: Unit) -> bool:
	return u != null and u.mod(&"wisdom") > 0


# The band (0 surest .. 4 likeliest to fail) a chance of failing falls in (RiskTuning.bands).
static func band(fail: float) -> int:
	var n := 0
	for edge in RiskTuning.current().bands:
		if fail >= edge - 0.0001:
			n += 1
	return n


# What u reads of an action that succeeds with chance `success` (its own estimate's blur fixed by `key`, `over` past its guesses) and whose
# failure would cost `severity` (0-1): {band, fail, severity}; {} when u doesn't see the icon.
static func of(u: Unit, success: float, key: Array, over := 0, severity := 0.0) -> Dictionary:
	if not shows(u):
		return {}
	var fail := 1.0 - Prediction.blur(u, clampf(success, 0.0, 1.0), key + ["risk"], over)
	return {band = band(fail), fail = fail, severity = clampf(severity, 0.0, 1.0)}


# The severity of a failure that only wastes what was spent: RiskTuning.spend_weight x the larger share of its AP or Energy it costs.
static func spent(u: Unit, ap: float, energy: float) -> float:
	var share := maxf(ap / maxf(u.full_ap(), 1.0), energy / maxf(float(u.max_energy), 1.0))
	return clampf(share, 0.0, 1.0) * RiskTuning.current().spend_weight


# ...and of HP lost on the way: the share of what it has left (1: all of it).
static func harm(u: Unit, hp: float) -> float:
	return clampf(hp / maxf(float(u.hp), 1.0), 0.0, 1.0)


# The icon's colour: its band's hue (the colourblind ramp under high contrast), as bright as the failure is severe.
static func colour(b: int, severity: float, colorblind := false) -> Color:
	var t := RiskTuning.current()
	var ramp := t.ramp_colorblind if colorblind else t.ramp
	var c: Color = ramp[clampi(b, 0, ramp.size() - 1)]
	var k := lerpf(t.dim, 1.0, clampf(severity, 0.0, 1.0))
	return Color(c.r * k, c.g * k, c.b * k, c.a)


# The band's fill, CELLS x CELLS row by row (true: inked), denser the likelier failure is: an outline (drawn by Overlay) round nothing,
# sparse dots, stripes, crosshatch, solid. Each band its own pattern, so no band needs its colour to be told apart.
static func pattern(b: int) -> Array[bool]:
	var out: Array[bool] = []
	for y in CELLS:
		for x in CELLS:
			var on := false
			match clampi(b, 0, 4):
				1: on = x % 3 == 1 and y % 3 == 1
				2: on = (x + y) % 3 == 0
				3: on = (x + y) % 3 == 0 or (x - y + CELLS) % 3 == 0
				4: on = true
			out.append(on)
	return out
