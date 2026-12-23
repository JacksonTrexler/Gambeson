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
@export var reply_seen := 10  # tiles from a tile within which the foes' replies are counted into its loss (CertainDeath.replies(): a walk's reach and a blow's)
@export var skull_size := 9.0  # the skull's side on the map, px (Icons/UI/skull.png)

@export_group("Glare")  # Glare.gd (the user, 2026-12-21/22; docs/plans/w79-death-skills.md): rungs at the caster's rank impact
@export var glare_dodge := &"unfair"  # the dex dodge's rung ("very difficult"), tried only by a target that noticed the cast
@export var glare_save := &"unfair"  # the mental save's rung ("very difficult")
@export var glare_save_stat := &"wisdom"  # its stat unless the skill declares a SkillCheck (`against`): the per-skill knob
@export var glare_impact_dc := 12  # the con check whose blurry margin sets how much builds up: flat, whatever the caster's rank (rank grows the stacks), so
		# armor can Dampen it at every rank and units still usually fall a little short (the user: "units are expected to not quite make it even with sturdy armor")
@export_range(0.0, 2.0) var glare_blur := 0.75  # its blurry band either side, a share of that DC (Check.blur): wide, so a clean pass is uncommon (high variance)
@export_range(0.0, 2.0) var dampen_share := 1.0  # Dampens: the share of the gap (armor over the con DC) taken off it, blurred by the target's own spread
@export var dampen_most := 4  # ...never more than this many DC points: sturdy armor helps, yet units usually fall a little short (the user, 12-22)
@export_range(0.0, 1.0) var dampen_sturdy_only := 1.0  # 1: only armor's sturdy part (its Defense less its dex part) dampens; 0: the whole of it

@export_group("Dread")  # Effects/dread.tres (stat foreboding x stacks), Behaviours/dread.gd
@export var dread_per_rank := 2.0  # stacks a wholly failed impact check builds, x rank impact (the blurry share of it otherwise; luck rounds)
@export var dread_cap := 12  # the most stacks a unit holds
@export var dread_hold := 1  # turns a stack holds before they fade one a turn
@export var dread_over := 2.0  # convinced it will die past this many stacks more than its wis mod...
@export var dread_floor := 3.0  # ...and never below this many
@export var dread_worth := 1.5  # what the AI counts a stack on a foe worth, in HP (a convinced one: dread_convinced_worth more)
@export var dread_convinced_worth := 6.0

@export_group("Grave Sight")  # the death_sight stat (CertainDeath.sight())
@export_range(0.0, 1.0) var sight_per_rank := 0.25  # sharpness a tile inside its reach (reach + 1 - distance tiles of it): bias, error and Dread's push all cut by it
@export_range(0.0, 1.0) var sight_most := 0.9  # never sharper than this


static var _current: RiskTuning


static func current() -> RiskTuning:
	if _current == null:
		_current = load("res://Tuning/risk.tres")
	return _current
