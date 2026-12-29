class_name HudTuning
extends Resource

# How the HUD's newer parts look, as one resource to tweak (Tuning/hud.tres; HudTuning.current()): edit it in the Inspector or live
# in the Remote scene tree, no recompile. All guesses until tuned in play (w35: parametize everything).

@export_group("Hide UI")
@export var ui_hide_seconds := 30.0  # the hide_ui key: seconds before the UI returns by itself (the user, 2026-12-27: "30 seconds later")
@export var ui_double_press := 0.4  # two presses within this many seconds keep it hidden until pressed again ("unless it is hard pressed twice")
@export_group("AP bar")
@export var ap_overlap := 0.25  # of its neighbour's width, how far the pool a use draws on fades its colour into the shared one (the user, 2026-12-08: "25%")
@export var ap_soft := 0.5  # opacity of an AP pool that isn't at the front while another is
@export var ap_shared := 0.8  # ...and of the one beside the front (the shared middle: base AP)
@export var ap_border := 0.7  # opacity of the outline marking where a layer shorter than the longest of dex, wis and Con AP ends (the user, 2026-12-08: "a subtle border indicator")
@export var ap_height := 6.0  # pixels tall the AP bar stands: two layers share it, so a little more than the plain 4
@export var ap_skill := Color("#7cc4ff")  # skill AP: the card's blue as it was, soft
@export var ap_base := Color("#f0e08c")  # base AP: a soft, light yellow
@export var ap_dex := Color("#f2b274")  # dex AP: a soft, light orange

@export_group("Auto battle")
@export var auto_hold := 0.6  # seconds the auto battle key (auto_battle, "." by default) is held to toggle the whole party on auto: a medium hold (the user, 2026-12-10 F189); a guess

@export_group("Turn flow")
@export var transition := 1.0  # seconds a turn change takes on screen (other sides wait it out): the band sweeps in, holds, sweeps on (w51: was HUD.TRANSITION)
@export var quiet_transition := 0.5  # ...and when nothing of the side can be seen (no unit of it in the player's view): there is little to wait for, so a short band
@export var sign_hold := 0.3  # s a unit acting on its own holds on after each sign its turn shows (passives, tempers), up to sign_holds: an interesting turn runs longer, a plain one doesn't (was HUD.SIGN_HOLD)
@export var sign_holds := 3
@export var end_wait := 0.45  # s a side that showed something waits as its turn ends, under the last walks and blows (was the pace)
@export var auto_end_delay := 0.9  # s "Ending turn..." shows before a turn nobody can give another order in ends by itself; any key or click cancels (the Auto-end setting: on by default)
@export var fast_enemy_speed := 3.0  # times as fast the other sides' turns run (waits, band and walks) with the Fast enemy turns setting on: the hurry key held for you

@export_group("Party")
@export var party_flash := 0.4  # opacity of a party row's flash as its unit takes damage: visible but muted, a tint rather than a blink (0.16 could not be seen) (the user's cut-off line, read: "more muted when units take damage")
@export var party_flash_secs := 1.4  # and how long it takes to fade

@export_group("Skills bar along the bottom")
@export var square := 22.0  # a slot's side: a square icon (w78: the user, "square icons on bottom")
@export var square_touch := 30.0  # ...on a touchscreen (the mobile scheme): a fingertip's target
@export var square_min := 14.0  # the smallest they shrink to when three rows still don't hold them all
@export var square_rows := 3  # rows the slots wrap into before they shrink ("stacks up to 3")
@export var key_muted := 0.35  # the number keys' opacity muted (a click picked the skill; a touchscreen after a number key)

@export_group("Counters")
@export var tick_out := 0.22  # seconds the old number takes to drop and fade as a TickCounter ticks (the user, F164: "dropping and fading quickly")
@export var tick_in := 0.3  # ...and the new one to fade in
@export var tick_drop := 4.0  # pixels the old drops (the new rises half of it into place)
@export var guess_ring := 4.0  # radius of the circle of guesses left by a forecast, world pixels
@export var guess_gap := 3.0  # pixels between it and the forecast's bar

@export_group("Layout")
@export_range(1, 8, 1) var section_gap := 4  # design px between the HUD's sections, and between the left bar's groups (the user, 2026-12-22: "more buffer between sections"); the player's Section spacing setting overrides it
@export_range(0.0, 1.0, 0.05) var opacity_min := 0.4  # the lowest the UI opacity setting goes: below it panels stop reading as panels
@export_range(2.0, 24.0, 1.0) var snap := 10.0  # design px from a screen edge or centre line within which a dragged section snaps to it (Adjust UI)
@export_range(4.0, 40.0, 1.0) var follow := 20.0  # how fast a dragged section catches up with the pointer, per second (smooth, not glued to it)
@export_range(0.0, 0.5, 0.01) var settle := 0.12  # s a dropped section takes to glide onto its snap
@export_range(60, 120, 1) var bar_width := 81  # the left bar's column at its narrowest (skill names whole at the design size)
@export_range(90, 240, 1) var bar_width_max := 160  # ...and the widest the player can drag it

@export_group("Builder chrome on a touchscreen")
@export var chrome_text_pt := 8.0  # the smallest text (points on the device) in a forge's tab strip and top and bottom bars; the design px follow from the screen's scale (Chrome)
@export var chrome_tap_pt := 44.0  # the smallest a button there is on a side (points: Apple's tap target)
@export var body_tap_pt := 44.0  # the smallest a button a shared helper makes in a forge tab's body (chips, pick buttons, the picker's rows) is on a side (points); the bodies scroll, so no share cap (Chrome.body)
@export_range(0.1, 0.6, 0.01) var chrome_share := 0.24  # the most of the screen's height the chrome's rows (the tab strip and top bar are one row held wide, then the bottom bar) may take: where 44 pt would crowd the body they stop at this

@export_group("Walk plan")
@export_range(0.0, 0.6, 0.05) var dear_darken := 0.25  # how much darker the walk line and the reachable tiles draw where steps stop drawing on dex AP and start on the shared AP, at its dearer rate (the user, 2026-12-23: "movement line color shifts slightly darker, eligible movement tiles when planning get a little darker as well"; the card's MV bar is gone)

static var _current: HudTuning


static func current() -> HudTuning:
	if _current == null:
		_current = load("res://Tuning/hud.tres")
	return _current
