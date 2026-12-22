class_name RiskTuning
extends Resource

# The risk icon (Risk.gd: F287) and Certain Death (CertainDeath.gd: F288); Tuning/risk.tres: edit in the Inspector. All guesses until tuned in play
# (docs/plans/w79-risk-death.md). Jackson (2026-12-20): "colored on spectrum from forest green to light green to yellow to red to dark red to black";
# the user (F287): "color / texture is failure risk, intensity / brightness [severity] (colorblind users need to be considered)".

@export_group("Risk icon")
@export var bands: Array[float] = [0.15, 0.35, 0.6, 0.85]  # chance of failing at which each band after the first begins (5 bands)
@export var ramp: Array[Color] = [Color("#2e6b2e"), Color("#8fd16a"), Color("#f2d33b"), Color("#d93a2e"), Color("#7a1414")]  # a band's hue; black is Certain Death's
@export var ramp_colorblind: Array[Color] = [Color("#3b4cc0"), Color("#8db0fe"), Color("#f2f2d0"), Color("#f49a7b"), Color("#b40426")]  # the same under high contrast (blue to red: CVD-safe)
@export var dim := 0.4  # brightness at no severity (1 at full): what failing would cost reads as how bright the icon is
@export var spend_weight := 0.5  # severity of a failed action that only wastes what it spent: this x the share of its AP (or Energy) it costs
@export var size := 8.0  # the icon's side on the map, px (its texture is Risk.CELLS square)

@export_group("Certain Death")
@export var aware_edge := 1.0  # where in its confirmed range a self-aware unit's belief sits: 0 its low end, 1 its high ("the range reaches its HP": F288)
@export var blur_share := 0.5  # share of its estimate's spread (Prediction.spread()) its belief may be off by, by a die fixed per estimate: a sound unit near the edge errs, rarely
@export var unease_bias := 0.1  # per point of unease (Anxiety), the share more harm it believes it will take
@export var wary_bias := 0.25  # while Wary (Paranoia's), the share more harm it believes
@export var check_stat := &"wisdom"  # what it rolls to act toward a death it believes in
@export var difficulty := &"standard"  # ...at this rung (Difficulty), flat: the F288 default
@export var skull_size := 9.0  # the skull's side on the map, px (Icons/UI/skull.png)


static var _current: RiskTuning


static func current() -> RiskTuning:
	if _current == null:
		_current = load("res://Tuning/risk.tres")
	return _current
