class_name ReticleTuning
extends Resource

# How the targeting reticle looks and moves (Reticle, drawn by Overlay; Tuning/reticle.tres; ReticleTuning.current()): edit it in
# the Inspector or live in the Remote scene tree. Looks only, none of it touches the rules. All guesses until seen in play
# (docs/plans/w89-reticle.md; the spec: docs/plans/cast-fill-feedback.md).

@export_group("Shape")
@export var diamond := 22.0  # px across, corner to corner, inside the 32 px tile (the spec: about 22)
@export var line := 1.0  # px a line is wide
@export var line_high := 2.0  # ...with High contrast on
@export var trace_steps := 6  # pieces an edge's coloured trace is cut into, so a two-stat gradient shows along it
@export var shadow := 0.35  # alpha of the dark line under the outline so a white diamond reads on pale ground (0 = none)
@export var halo_extra := 1.0  # px wider than the line the halo under the outline is (the inner lines stay bare: a light, thin diamond)
@export var halo_max := 0.7  # alpha of the halo where the line and the ground are alike in brightness (shadow is its floor)
@export var halo_ok := 0.25  # luminance gap (0..1) between line and ground at which the halo is down to `shadow`
@export var halo_flip := 0.05  # a halo is white under lines whose darkest colour is under this luminance, else black
@export var tick_from := 0.15  # the inner lines start this share of the half-diagonal out from the centre...
@export var tick_len := 0.2  # ...a short tick this long at first (hover), growing to the corner as the fill fills

@export_group("Looks")
@export var hover_alpha := 0.6  # the thin white diamond (the spec: 60%)
@export var base_alpha := 0.3  # the unfilled part of the outline while filling
@export var base_alpha_held := 0.55  # ...when a click is held
@export var inner_alpha := 0.55  # inner lines before they take the stat colour (at full fill)
@export var held_lighten := 0.45  # how far toward white the traced outline of a held click is brightened
@export var invalid_color := Color(0.62, 0.63, 0.66)  # dashed grey
@export var invalid_alpha := 0.75
@export var dash := 3.0  # px a dash of an invalid diamond
@export var dash_gap := 2.0

@export_group("Locked")
@export var flash_time := 0.2  # s the lock's one flash lasts
@export var flash_lighten := 0.8  # how white the flash starts
@export var pulse_rate := 1.2  # pulses a second after the flash
@export var pulse_alpha := 0.25  # how far the outline dims at a pulse's low
@export var pulse_scale := 0.04  # and how far the diamond swells at its high (none with Reduce motion)

@export_group("Commit and cancel")
@export var burst_time := 0.15  # s a commit takes: the diamond swells and fades (the spec: 125% over 0.15 s)
@export var burst_scale := 1.25
@export var cancel_time := 0.1  # s a cancel takes: shrinks and fades grey
@export var cancel_scale := 0.7
@export var cancel_grey := Color(0.6, 0.6, 0.62)

static var _current: ReticleTuning


static func current() -> ReticleTuning:
	if _current == null:
		_current = load("res://Tuning/reticle.tres")
	return _current
