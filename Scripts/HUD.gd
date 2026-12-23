class_name HUD
extends CanvasLayer

# The player's side of a battle. Click a unit to select it. With a unit that takes orders selected,
# hover a tile to plan a move and click to walk there; click a foe to walk into reach and use the
# primary skill (slot 1) on it; or press a hotbar number (or click the slot) to arm a skill, then
# click its target. A toggled passive switches instead. Unrestricted-click (Unrestricted Targeting held) strikes at a tile whatever seems
# to be there - empty, or only suspected - Shift-click selects a foe instead of attacking it, and
# Alt-click casts a Rift unchanneled.
# B opens the spellbook, S the skills (spending skill points), H holds an ally where it is, P invites
# it to the party (or lets it go), Tab steps through units taking orders, Space ends the turn, Esc or
# right-click backs out. A pad plays it all from the same input map: a tile cursor (PadControls) on the hover and click code the mouse uses. The cog opens Settings, the ? Help (the Guide to all this); nothing on screen
# explains it otherwise. Command decides who takes orders and which of their slots. Allies left
# without orders act on their own as the turn ends, and other sides play themselves, paced so they
# can be followed.
# Other sides are shown only as the player's units make them out (Perception, shared across the
# side): unlocated units aren't drawn, ones whose side can't be told glow grey with no bars (black
# shapes when they hide or stand in concealment: Read.silhouette(); a trick it suspects in plain view
# pops a "?" and shows as if unaffiliated, a "!" once seen through: _pop()), and areas
# where something is only suspected are marked. A unit's glow says how ready it is for what the
# player is about, in four strengths (glow_of()). Ground is judged the same way - safe, unsure (not
# made out, or something may lurk there) or bad (a known trap, or known detrimental) - which colours where a
# unit can walk, puts a '?' on move costs through unsure ground, and heads the tile pane, a corner
# panel with what's known of the hovered tile.

const STARPOWER_TINT := Color("#ffe48a")  # tile-pane lines about the star lattice
const NOWHERE := Vector2i(-9999, -9999)
const PAD_SCROLL := 240.0  # how fast the right stick scrolls a Help page, pixels a second
const POPUP := &"hud_popup"  # a small choice panel standing over the HUD (_choose(), the strategies panel): Esc closes it
const GOLD := Ui.GOLD
const MUTED := Ui.MUTED
const FOE := Ui.FOE
const RESTLESS := "Restless Dead ??"  # undead and Disturbed (Unit.restless())
const FRIEND := Ui.FRIEND
const AP_COLOR := Ui.MOVE
const MOVE_COLOR := Color("#b8c0cc")
const SLEEP := Color("#9db4ff")
const SUSPICION := Color("#b07ae8")  # the suspicion eye (suspicion_icons())
const SUSPICION_ICON := preload("res://Icons/Effects/suspicion.png")
# What a Downed unit died of (Downed.succumb()), for the log.
const DBNO_DEATHS := {&"limit": "its HP past its limit", &"rounds": "its rounds are up", &"actions": "one skill too many", &"melee": "a round without a melee attack", &"slain": "finished off"}
const GROUND := {&"safe": Color("#7cc4ff"), &"unsure": Color("#f2c94c"), &"bad": Color("#a32424")}
const PANE_FADED := 0.2  # the tile pane's opacity while the view scrolls
const PANE_FADE_OUT := 6.0  # opacity a second it loses going faded (a glance, not a wait)
const PANE_FADE_IN := 2.5  # ...and gains coming back
const PANE_REST := 0.25  # seconds the view must sit still before the pane comes back
const TARGET_HOLD := 0.2  # seconds a plain left click or tap waits before it targets, in case it's the first half of a focusing double click (press())
const PANE_LIST := 34.0  # tallest the tile pane's effect list gets before it scrolls
# The effect list's auto-scroll, when it's too long to show: fade in, hold at the top, scroll down
# (slowest in the middle), hold at the bottom, fade out, and round again from the top.
const HURRY := 4.0  # how much faster turn changes and units acting on their own go while the hurry key is held
const SCROLL_HOLD := 2.0  # seconds
const SCROLL_FADE := 0.35
const SCROLL_SPEED := 10.0  # average px a second while scrolling
const SCROLL_EASE := 0.7  # how much faster than average the ends go, and slower the middle

@export var battle: Battle
@export var auto := true  # sides the player doesn't run play themselves
@export var pace := 0.45  # seconds between units acting on their own
@export var together := true  # units acting on their own all move at once, their walks shown side by side, then the turn ends
@export var turn_clock := true  # the player has turn_seconds() to act each turn (on screen, top middle), then the turn ends
const TIP_GAP := 2.0  # the tip's distance from its tile and from the panels (tip_place())
var left_shown := 1.0  # how far in the left bar's unit half is (0 faded out, 1 shown: _fade_left())
var auto_end := true  # Settings: the turn ends by itself, after a short cancellable "Ending turn...", once no unit of the party can take another order (_check_auto_end())
var fast_enemy := false  # Settings: the other sides' turns run HudTuning.fast_enemy_speed times as fast (speed())
var _beat := {}  # the follow-up blows of one cause in progress: {by, skill, lines, framed}; empty: none (_on_interrupt_began())
var beat_hold := false  # a side's resolve (a together window) has framed the view: it stays there for the beat, no hop to each unit that acts (BattleCamera.acted())
var _ending_seq := 0
var _ending := 0  # the auto-end countdown in progress (an id: a later one, or a cancel, drops it); 0 none
var hand_over := true  # Settings: a unit that's spent (can't take another order this turn) hands the focus to the next that can
@export_file("*.tscn") var menu_scene := "res://Scenes/entry.tscn"

var command: Command
var selected: Unit
var slot := 0  # the selected hotbar slot of the selected unit: always set (the first, or with keep_slot the last used); past its hotbar, the band's (band())
var prep_aim := false  # the Prep button is on: the next click on a unit or tile spends one of the selected unit's in-battle prep uses on it (F180; Battle.prepare())
var aim := false  # an area or trap skill in the slot is aimed: tile clicks cast it (its key again, or a right click, steps back)
var picked: Array[Unit] = []  # picking(): the foes chosen so far, by click (empty: the skill chooses; Behaviour.picks())
var chose := ""  # the armed tile skill's choice (Behaviour.choices(): a path), asked before it aims ("": the skill chooses)
var bar_bottom := false  # the skills bar runs along the bottom of the screen, a square each (place_bar()): where bar_layout puts it now
var bar_layout := "default"  # Settings "Skills bar": "default" (InputScheme.layout(): the input scheme and the window say), "left" or "bottom"
var _by_key := true  # the last skill picked was by its number key (not a click or tap): the desktop's numbers in full (InputScheme.key_look())
var _key_seen := false  # a number key was pressed this battle: a touchscreen shows the numbers, muted
var keep_slot := false  # Settings: a unit keeps the slot it last used, rather than starting on the first
var _last_slot: Dictionary[Unit, int] = {}  # keep_slot: each unit's last used slot
var armed: Skill:  # the selected slot's skill (null: an empty slot, or nothing selected)
	get:
		var u := selected
		return _skill_in(u, slot) if u and hand(u) else null
var suggest_glow := true  # Settings: show what the selected unit would prefer to do (the glow); SuggestionTuning.enabled is the designer's master switch
var suggestion: Suggestion  # what the selected unit would prefer to do (_suggest(); drawn as a pulsing glow: Overlay._draw_suggestion())
var _tapped := -1  # the slot the player last pressed or clicked (-1: none since this unit was selected): its next press is a quick cast (quick_cast())
var hover := NOWHERE
var focus_cell := NOWHERE  # a tile (and whoever's made out on it) held up for a look: the card and the tile pane show it, whoever's selected (focus())
var _pending: Dictionary = {}  # a left click waiting out TARGET_HOLD: {cell, force, inspect, alt, wait} (press())
var busy := false  # units are acting on their own; the player waits
var resolving := false  # an order's cast is resolving over frames (_order_cast(): Battle.cast_paced()): inputs wait for it, the clock charges nothing
var _held: Array[InputEvent] = []  # inputs pressed while resolving, given again once it's done
var _closing := false  # a side's turn has ended under its last walks, still showing (_act_alone())
var plan := {}  # the hovered move, as the selected unit expects it (Battle.walk)
var caught: Array[Unit] = []  # the units an aimed area skill would catch at the hovered tile (_caught()): they glow fully
var reach: Dictionary[Vector2i, float] = {}  # tiles the selected unit expects to reach, and the cost
var cheap := 0.0  # movement points the selected unit's dex AP still buys from where it stands (dearer())
var charge := NOWHERE  # the hovered foe a click would walk up to and use a skill on
var hovered := {}  # what a click on the hovered tile means (intent())
var _pain: Dictionary[Unit, float] = {}  # when (s) each unit last took damage: its party row flashes, muted (_roster_flash())
var spend_skill: Skill  # the skill that plan uses, if any: which AP pool it draws on first (ap_front())
var spend := {}  # what the hovered plan would consume (drain()): drawn on the unit's own bars and card
var hurt := {}  # what the hovered attack would take off its target, when its HP is known: {unit, lo, hi, taken ({lo, hi} off Energy and reserves, a siphon), notes, left, by} (notes: what rides on a hit, Battle.foresee(); left: the guesses its viewer has left after this one, by [viewer, kind]: Overlay's counter)
var risk := {}  # the hovered plan's risk icon and skull, as its unit reads them (risk_of()): {cell, band, fail, severity, death}
var skulls: Array[Unit] = []  # the player's units that believe staying put kills them (CertainDeath.stay_fatal()), as of the last refresh: a skull on the HP bar
var skull_icon: Texture2D = preload("res://Icons/UI/skull.png")
var _balked: Unit  # the unit that last balked (Battle.balked): an action it was set on stops there
var aspect := {}  # the hovered attack lands on its target's &"rear" or &"flank" (Unit.side_of(), as Battle.hit_tags() reads it): {unit, side}; {} from the front or with no attack
var show_odds := false  # Alt held: the exact chance to hit, in the tip (only when the target's Defense is known)
var marked: Array[Unit] = []  # what the armed skill could be used on
var dubious: Dictionary[Vector2i, String] = {}  # tiles where something is only suspected, and the hint
var sleepers: Array[Unit] = []  # units the player can see are asleep, as of the last refresh
var traps: Dictionary[Vector2i, bool] = {}  # traps the player's side knows of: true for ones it laid
var grounds: Dictionary[Vector2i, StringName] = {}  # ground() for every tile, as of the last refresh
var marks: Dictionary[Unit, Dictionary] = {}  # per viewer (eyes()), what it last made of each trick in plain view (Read.mark()): a change pops a mark (_pop())
var _viewer: Unit  # whose eyes the last _show_units() drew through
var suspect: Dictionary[Vector2i, String] = {}  # concealed tiles the player has a hint about (a disguised trap) -> the hint
var _icons := {}  # [source id, atlas coords] -> AtlasTexture, for the tile pane
var _pane_list := ""  # what the pane's effect list last showed (a new one scrolls from the start)
var _scroll_t := 0.0  # seconds into the effect list's auto-scroll
var _pane_cell := NOWHERE  # the tile the pane last showed: it stays there while the pointer's off the map (over a panel)
var _reset_held := -1.0  # seconds the reset key (camera_reset, backslash) has been down; -1 up (reset_key())
var _auto_held := -1.0  # seconds the auto battle key has been down; -1 up (auto_key())
var _auto_long := false  # ...and its hold has already toggled the party
var _reset_long := false  # ...and its long press has already fired
var _view_at: Variant = null  # where the camera's view was last frame (the pane fades while it moves)
var _still := 1.0  # seconds since the view last moved
var _objective_on := false  # the objective panel has something to say
var _objective_key := ""  # what it last listed
var _spinning: Array[Label] = []  # initiative dice still rolling
var _intro: Tween  # the initiative roll on screen
var _turn_show: Tween  # the turn change on screen
var clock := 0.0  # seconds the player has left this turn (turn_clock)
var clock_on := false  # the clock was set for this turn of the player's (_on_turn()); off once it ends
var fill := CastFill.new()  # the player's cast fill: targets stuck, charge kept for the turn, a commit held until full (CastFill; _tick_fill())
var _bake: Array = []  # the [target, impact] pairs of the commit firing now (_fill_fire()): a half-baked cast's charge, for Battle.cast()
var turn_timer := TurnClock.new()  # what the clock is charged: real time, an input at its own time, never an order's resolution (TurnClock)
var _clock_at := 0.0  # the clock as the last step was logged (or the turn began): the time a step took is what it has run down since (_stamp())
var clock_label: Label  # the clock, top middle
var fill_cues := FillCues.new()  # the cast fill's cues (fill_event -> Feedback, FillCues)
var clock_fx := ClockFeedback.new()  # its countdown cues, the panels' tint and the music's tension as it runs down (ClockFeedback)
var phase_box: PhaseBox  # what the phase is for, top middle: "Preparing" and a row of symbols per use (prep_uses)
var prep_uses: Dictionary[StringName, Callable] = {}  # preparation's uses, in order: each Callable gives its row of chips for phase_box (PhaseBox: a lead symbol, then what is left to spend on what), [] to leave it out. A new use (Survey, Evaluate, Inquire) adds itself here.
var study_cursor: TextureRect  # a magnifying glass by the pointer over what a click would study (study_state()): grey when it can't

signal intro_done
signal refused(u: Unit, word: String)  # a click refused: the unit shook, saying one word (_refuse())
signal prepared  # preparation's over: the battle begins (begin_battle())
signal beat_framed(at: Unit)  # a cause's follow-up blows (one beat) fall on `at`: the camera frames it (BattleCamera)
signal fill_event(kind: StringName, ctx: Dictionary)  # the cast fill (fill: CastFill): started, progress, ready, held, committed, cancelled, invalid, half_baked, fizzled; ctx {unit, skill, target, progress...} (for the cues)
signal view_reset_asked  # the reset key's short press (or a long one, after closing everything): the camera goes back to the battle view (BattleCamera.reset_view())
var _opening := false  # preparation and the opening roll under way: the first turn waits for _begin()
var round_no := 0
var overlay: Overlay
var _last_turn := 999  # order index of the previous turn, for counting rounds
var _dirty := true
var _reach_of: Unit  # whose reach `reach` holds, until something changes
var _ways: Dictionary[Vector2i, Array] = {}  # the tiles its walk to each tile in `reach` crosses
var _unsure: Dictionary[Vector2i, bool] = {}  # tiles a walk can't be counted on to cross (_sure_walk()), as looked up since `reach` was found
var _note := ""  # a passing message, a refusal's reason ("Out of reach"): the note under the map's middle, fading after NOTE_SECS (_tick_note())
var _note_age := 0.0  # how long _note has shown
const NOTE_SECS := 2.5
var note_box: PanelContainer  # where _note shows
var _signs := 0  # signs shown so far (_on_passive()): how interesting a unit's turn was (_act_alone())
var _gate := false  # _replan() is judging a hover: a new guess waits out its confirm (_confirmed()); other readers (drain() for an action) don't
var _waits := {}  # [unit, kind, key] -> {t, need}: the new guesses the hover is confirming, seconds held so far and wanted (tick_confirm())
var _waited := {}  # the waits the current _replan() met (the rest are dropped: the hover moved on)
var confirm_ring: ConfirmRing  # by the pointer while a wait is long enough to see
var _mouse := Vector2.ZERO  # last pointer position, in screen (HUD) space (the pad cursor's tile, while it has the hover)
var pads: PadControls  # the board from a pad or the keys: a tile cursor on the same hover and click code (PadControls)
var _roll := {}  # the attack roll the next used signal is for (_on_attacked())
var _looks: Array = []  # [by, total, against, whether the player knows `against`]: investigations of the skill being used, logged after it
var _falls: Array[String] = []  # "X falls" lines, held until the hit that did it is logged (_flush_falls())
var _paid: Array[Item] = []  # the spoils the end screen paid into the stash (taken back if the blow is undone: _close_over())
var _xp_before: Array = []  # [entry, _xp_won as it stood before it] for the last few actions: an undo gives the tally back (_on_undone)
var _xp_won: Dictionary = {}  # name -> [XP its side's unit earned this battle, its level now, whether it levelled]: the end screen's "what was gained" (_on_phase())
var _earned: Array = []  # [what it's for, "Brick +6"]: XP its side earned, logged after the falls (_flush_falls())

@onready var card: UnitCard = %Card
@onready var bar: SlotColumns = %Hotbar
@onready var trait_bar: SlotColumns = %Traits  # after the hotbar, greyed: what takes no slot (band(): traits, free lends); the ones cast or switched are keyed and used there
@onready var book_button: IconButton = %BookButton  # the dock's book: the Spellbook
@onready var prep_button: Button = %PrepButton
@onready var auto_button: Button = %AutoButton  # the selected unit on auto (toggle_auto()); lit while the party is (the leader's is the party's)
@onready var party_button: Button = %PartyButton
@onready var round_label: Label = %Round
@onready var order_list: HFlowContainer = %Order  # the sides in turn order, the one whose turn it is lit
@onready var party_title: Label = %PartyTitle
@onready var roster: VBoxContainer = %Roster
@onready var party_panel: PanelContainer = %PartyPanel  # the party, a window of its own on the left (toggle_party_panel())
@onready var bottom_bar: PanelContainer = %BottomBar  # where the skills bar stands when Settings moves it to the bottom of the screen (place_bar())
@onready var log_box: RichTextLabel = %Log
@onready var log_panel: PanelContainer = %LogPanel  # the log, a window of its own from the dock's log icon (toggle_log())
@onready var end_button: Button = %EndTurn
@onready var banner: Label = %Banner
@onready var tip: PanelContainer = %Tip
@onready var tip_label: Label = %TipLabel
@onready var spellbook: Spellbook = %Spellbook
@onready var over: PanelContainer = %Over
@onready var pane: PanelContainer = %TilePane
@onready var objective: PanelContainer = %Objective
@onready var skills: SkillTree = %Skills
const SETTING_DEFAULTS := {"adjust_ui": false, "ui_opacity": 100, "high_contrast": false, "ally_glow": "Mint", "suspicious_marks": false, "hotbar_layout": "default", "keep_slot": false, "hand_over": true, "suggest_glow": true, "auto_end": true, "fast_enemy": false, "allies_together": false, "reduce_motion": false}  # the settings HUD plays by (SettingsPanel.changed)
@onready var settings: SettingsPanel = %Settings
@onready var help: PanelContainer = %Help  # the Help menu: the Guide pages (docs/help/*.md), apart from Settings
var guide_page := Guide.INDEX  # the Help page shown (Guide.ids())
var _guide_trail: Array[StringName] = []  # the pages before it, for Back
const ALLY_GLOW := Color("#b4ffd2")  # default glow of allies of another faction: a pale mint, to read on grass
const ALLY_GLOWS := {"Mint": ALLY_GLOW, "White": Color("#ffffff"), "Sky": Color("#8fe8ff"), "Gold": Color("#ffe27a")}  # Settings: the picker's choices
const ALLY_BOOST := 1.7  # an ally's glow is this much stronger than plain: pale on green ground it was hard to find
var ally_glow := ALLY_GLOW  # the glow of allies of another faction (look_of())
var high_contrast := false  # accessibility: brighter allied glow, heavier borders, whiter text
var suspicious_marks := false  # accessibility: every suspicious tile shows a plain ?
var persona := PersonaPanel.new()  # Personify's active half
var sheet := CharacterSheet.new()  # the character icon: equipment, hearts and the stash
var layout := HudLayout.new()  # Adjust UI: where the player moved the sections, the bar's width, the spacing and the opacity
var _personifying: Array = []  # [unit, skill] the persona panel is open for


static func shade(c: Color) -> Color:
	return c.lerp(Color.WHITE, 0.35)  # faction colours, lifted to read on dark panels


func _ready() -> void:
	add_to_group(&"hud")  # the battle camera finds it (BattleCamera)
	pads = PadControls.new()
	pads.hud = self
	add_child(pads)
	Pad.watch(self, _pad_target).changed.connect(func(_on: bool) -> void:
		_mark()
		_help_hint())  # the last input is a pad's (or a key's) now: the hints name its buttons
	Pad.load_saved()
	%Scrim.add_to_group(&"modal_scrim")  # VScroll's hints keep off a window
	command = Command.new(battle, battle.player if battle.player else _stand_in())
	var tight := ($Root/Left as PanelContainer).get_theme_stylebox(&"panel").duplicate() as StyleBoxFlat  # the left panel's top and bottom padding: tighter, so HP to DF, the hexagon and six skills fit a 270-high screen without a scroll
	tight.content_margin_top = 3.0
	tight.content_margin_bottom = 3.0
	($Root/Left as PanelContainer).add_theme_stylebox_override(&"panel", tight)
	var base := log_box.get_theme_font(&"normal_font")  # an amount rounded down is italic, up bold (amount_text()): slanted and emboldened faces of the log's own
	log_box.add_theme_font_override(&"italics_font", Overlay.face(base, -1))
	log_box.add_theme_font_override(&"bold_font", Overlay.face(base, 1))
	clock_label = Label.new()
	clock_label.name = &"Clock"
	clock_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	clock_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_label.position.y = 2
	clock_label.add_theme_font_size_override(&"font_size", Ui.SIZE_HEADING)
	clock_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
	clock_label.add_theme_constant_override(&"outline_size", 3)
	clock_label.tooltip_text = "Time left this turn: your wisdom plus half your intelligence, in seconds"
	clock_label.mouse_filter = Control.MOUSE_FILTER_PASS
	clock_label.hide()
	$Root.add_child(clock_label)
	phase_box = PhaseBox.new()
	phase_box.chose.connect(_swap_build)
	$Root.add_child(phase_box)
	note_box = PanelContainer.new()
	note_box.name = &"Note"
	note_box.theme_type_variation = &"Tip"
	note_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var note := Label.new()
	note.theme_type_variation = &"Small"
	note.add_theme_color_override(&"font_color", GOLD)
	note_box.add_child(note)
	note_box.hide()
	$Root.add_child(note_box)
	prep_uses[&"study"] = _study_line
	for id: StringName in Prep.USES:
		if Prep.granted(id):  # a skill's use (Surveys, Evaluates, Inquisitions) adds its own line, shown once its holder has one
			prep_uses[id] = _use_line.bind(id)
	study_cursor = TextureRect.new()
	study_cursor.name = &"StudyCursor"
	study_cursor.texture = load("res://Icons/UI/study.png")
	study_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	study_cursor.hide()
	$Root.add_child(study_cursor)
	confirm_ring = ConfirmRing.new()
	confirm_ring.name = &"ConfirmRing"
	confirm_ring.hide()
	$Root.add_child(confirm_ring)
	overlay = Overlay.new()
	overlay.hud = self
	battle.add_child(overlay)
	battle.move_child(overlay, battle.map.get_index() + 1)
	overlay.top = Node2D.new()
	overlay.top.z_index = 10
	overlay.top.draw.connect(overlay.draw_top)
	battle.add_child(overlay.top)
	battle.lazy_looks = pace > 0.0  # watched: a side's opening looks go over the turn change's frames (_act_alone())
	battle.turn_changed.connect(_on_turn, CONNECT_DEFERRED)
	battle.phase_changed.connect(_on_phase, CONNECT_DEFERRED)
	battle.build_swapped.connect(_on_build_swapped)
	battle.traveled.connect(overlay.walk)
	battle.traveled.connect(_mark.unbind(3))
	battle.traveled.connect(_on_touch_walk)
	battle.used.connect(_on_touch_use)
	battle.turn_changed.connect(func(_was: Faction, _now: Faction): _touch_all = true)
	battle.turn_changed.connect(func(_was: Faction, now: Faction) -> void:
		Feedback.fire(&"turn_start", {side = &"ally" if Faction.friends(now, command.faction()) else &"foe"}))
	battle.journal.logged.connect(_stamp)
	fill.event.connect(func(kind: StringName, ctx: Dictionary) -> void: fill_event.emit(kind, ctx))
	fill_event.connect(fill_cues.on_event)
	battle.journal.logged.connect(_keep_xp)
	battle.journal.undone.connect(_on_undone)
	battle.mind.rewound.connect(_on_rewound)
	battle.get_node("Units").child_entered_tree.connect(func(n: Node): _touched[n] = true)  # a unit raised or fielded: looked at at once
	battle.traveled.connect(_on_followed_walk)
	battle.traveled.connect(_on_beat_walk)
	battle.attacked.connect(_on_attacked)
	battle.attack_rolled.connect(_on_attack_rolled)
	battle.contested.connect(_on_contested)
	battle.used.connect(_on_used)
	battle.cast_applied.connect(_on_cast_applied)
	battle.sprung.connect(_on_sprung)
	battle.fell_through.connect(func(u: Unit): _log("%s falls through the void" % _tag(u)))
	battle.marked.connect(_on_marked)
	battle.toll_paid.connect(_on_toll)
	battle.investigated.connect(func(by: Unit, of: Unit, s: Skill, total: int, against: int, _close: bool):
		_looks.append([by, total, against, roll_known(of, s)]))
	battle.evaluated.connect(_on_evaluated)
	battle.downed.connect(_on_downed)
	battle.dbno_changed.connect(_on_dbno)
	battle.held_fire.connect(func(u: Unit, ally: Unit):
		_log("%s holds its fire: that's %s" % [_tag(u), _tag(ally)])
		_float_text(u, "Holds fire", FRIEND)
		_mark())
	battle.borrowed.connect(func(u: Unit, how: StringName):
		_log({&"begin": "%s is on borrowed time: its death put off %d round%s" % [_tag(u), u.deferred, Prep.s(u.deferred)],
				&"replay": "%s relives what harmed it" % _tag(u), &"survived": "%s's borrowed time runs out, and it lives" % _tag(u),
				&"executed": "%s's borrowed time runs out" % _tag(u)}.get(how, ""))
		if how == &"begin":
			_float_text(u, "Borrowed Time", FRIEND)
		_mark())
	battle.revived.connect(_on_revived)
	battle.reacted.connect(func(u: Unit, s: Skill, r: Behaviour.Reaction):
		_log("%s %s%s" % [_tag(u), u.skill_name(s), " (%d vs %d)" % r.rolled if r.rolled.size() == 2 else ""])
		_mark())  # its sign: passive_fired, right after
	battle.passive_fired.connect(_on_passive)
	battle.directed = _directs
	battle.interrupt_began.connect(_on_interrupt_began)  # now, not deferred: Battle's AI acts as it opens
	battle.interrupt_ended.connect(func(_u: Unit): _beat_end())
	battle.interrupt_began.connect(_on_interrupt, CONNECT_DEFERRED)
	battle.dropped.connect(_on_dropped_item)
	battle.pulsed.connect(_on_pulsed)
	battle.exploded.connect(_on_exploded)
	battle.shattered.connect(func(_u: Unit, _c: Vector2i): _mark())  # the layer that broke logs itself
	battle.layer_broke.connect(func(c: Vector2i, what: Terrain, by: Unit):
		_log("%s breaks the %s at %s" % [_tag(by), what.name.to_lower(), c] if by else "The %s at %s gives way" % [what.name.to_lower(), c])
		_mark())
	battle.teetered.connect(func(u: Unit, total: int, dc: int, kept: bool):
		_log("%s %s (%d vs %d)" % [_tag(u), "catches itself" if kept else "falls through", total, dc]))
	battle.shaped.connect(func(u: Unit, form: StringName, element: StringName):
		_log("%s %s" % [_tag(u), ("takes the shape of a %s%s" % [form, " of %s" % element if element else ""]) if form else "takes its own shape back"]))
	battle.bound.connect(func(_by: Unit, u: Unit, it: Item):
		_log("%s is in %s (weight %d)" % [_tag(u), it.name.to_lower(), it.heft()])
		_mark())
	battle.freed.connect(func(u: Unit, how: StringName, total: int, dc: int, done: bool):
		var verb: String = {&"unlock": "takes its shackles off", &"pick": "picks the lock", &"pry": "pries its shackles apart"}[how]
		_log("%s %s%s" % [_tag(u), verb if done else "fails: " + verb.trim_prefix("takes ").trim_prefix("picks ").trim_prefix("pries "), " (%d vs %d)" % [total, dc] if how != &"unlock" else ""])
		_mark())
	battle.sapped.connect(_on_sapped)
	battle.meditated.connect(func(u: Unit, room: int):
		if known(u) and room > 0 and not autopilot():
			_respec_window(u, room))
	battle.respecced.connect(func(u: Unit, changes: Dictionary):
		_log("%s shifts: %s" % [_tag(u), ", ".join(changes.keys().map(func(s): return "%s %+d" % [String(s).left(3), changes[s]]))])
		_mark())
	battle.perfect.connect(func(u: Unit):
		_log("[color=#e8c547]Perfect![/color] %s heals %d" % [_tag(u), Battle.PERFECT_HEAL])
		_mark())
	battle.reverted.connect(func(was: Unit, now: Unit):
		_watch_unit(now)
		_falls.append("%s falls back into %s" % [_tag(was), _tag(now)])
		_flush_falls.call_deferred())
	battle.reformed.connect(func(was: Unit, now: Unit):
		_watch_unit(now)
		_log("%s reforms into %s" % [_tag(was), _tag(now)])
		_mark())
	battle.leveled.connect(func(caster: Unit, t: Unit, n: int):
		_log("%s Level Down %s %s%s" % [_tag(caster), "-->" if n else "-x>", _tag(t), " (-%d level%s)" % [n, Prep.s(n)] if n else ""]))
	battle.gained_xp.connect(func(u: Unit, n: int, levels: int, from: Unit, saved: bool):
		if known(u):  # its own side's progress only
			var was: Array = _xp_won.get(_name(u), [0, 0, false])
			_xp_won[_name(u)] = [was[0] + n, u.level, was[2] or levels > 0]
			_earned.append(["XP for %s %s" % ["saving" if saved else "felling", _tag(from)],
					"%s +%d%s" % [_tag(u), n, " (level %d)" % u.level if levels else ""]])
			_flush_falls.call_deferred()
			_mark())
	for u: Unit in battle.get_node("Units").get_children():
		_watch_unit(u)
	book_button.pressed.connect(toggle_spellbook)
	prep_button.toggled.connect(func(on: bool): _arm_prep(on))
	auto_button.toggled.connect(func(_on: bool): toggle_auto(selected))
	party_button.pressed.connect(toggle_party)
	end_button.pressed.connect(_end_pressed)
	spellbook.switched.connect(func(s: Skill): switch(spellbook.unit, s))
	spellbook.equip_asked.connect(_on_equip_asked)
	skills.unlocked.connect(_on_unlocked)
	skills.raised.connect(_on_raised)
	skills.leveled.connect(_on_leveled)
	skills.auto_specced.connect(_on_auto_spec)
	%SkillsIcon.pressed.connect(toggle_skills)
	%PartyIcon.pressed.connect(toggle_party_panel)
	%PartyClose.pressed.connect(toggle_party_panel)
	%CogIcon.pressed.connect(toggle_settings)
	%HelpIcon.pressed.connect(toggle_help)
	%HelpClose.pressed.connect(_close_panels)
	%HelpBack.pressed.connect(guide_back)
	%Guide.meta_clicked.connect(_on_guide_link)
	get_viewport().gui_focus_changed.connect(_on_focus)
	settings.closed.connect(_close_panels)
	settings.changed.connect(_on_setting)
	var controls := get_node_or_null(^"/root/Controls")  # the input scheme (InputScheme): absent in a headless test, where it is a desktop's
	if controls:
		controls.changed.connect(_on_scheme)
	get_tree().root.size_changed.connect(_relayout)
	add_child(layout)
	layout.setup(self)
	layout.adjust_changed.connect(func(on: bool) -> void: settings.show_adjust(on))  # the lock and the Settings toggle agree
	for k: String in SETTING_DEFAULTS:
		_on_setting(k, Prefs.get_pref(k, SETTING_DEFAULTS[k]))  # as saved (a new player's: the defaults)
	_on_setting("section_gap", Prefs.get_pref("section_gap", HudTuning.current().section_gap))
	%LogIcon.pressed.connect(toggle_log)
	%LogClose.pressed.connect(_close_panels)
	add_to_group(&"guide")
	show_guide(guide_page)
	settings.get_parent().add_child(persona)
	settings.get_parent().add_child(sheet)
	sheet.hide()
	sheet.ap_of = battle.item_ap
	sheet.equipped.connect(_on_equipped)
	sheet.unequipped.connect(_on_unequipped)
	sheet.used_up.connect(_on_used_up)
	sheet.unshackled.connect(func(u: Unit, how: StringName) -> void:
		if _outfits(u) and not battle.unshackle(u, how):
			_say("%s needs %d AP for that" % [_name(u), u.trinket.ranked()] if u.trinket else "Nothing to take off")
		sheet.open(u, _outfits(u))
		_mark())
	persona.done.connect(_on_personified)
	battle.stalled.connect(_on_stalled)
	battle.struggled.connect(_on_struggled)
	battle.gripped.connect(_on_gripped)
	battle.discovered.connect(_on_discovered)
	battle.wary_passed.connect(_on_wary)
	battle.strained.connect(_on_strained)
	battle.bond_shifted.connect(_on_bond_shifted)
	battle.anxious.connect(_on_anxious)
	battle.balked.connect(_on_balked)
	sheet.ties = func(u: Unit) -> Array: return _ties(u)
	battle.objective_changed.connect(func(): _dirty = true)
	battle.unmasked.connect(_on_unmasked)
	battle.vanished.connect(_on_vanished)
	battle.left.connect(func(u: Unit, _how: StringName) -> void: overlay.leave(u, battle))
	battle.bumped.connect(_on_bumped)
	battle.untangled.connect(_on_untangled)
	battle.refused.connect(_on_refused)
	%CharacterIcon.pressed.connect(toggle_sheet)
	%MenuButton.pressed.connect(func(): get_tree().change_scene_to_file(menu_scene))
	banner.modulate.a = 0.0
	for c: Control in [tip, spellbook, skills, settings, help, over]:
		c.hide()
	if not battle.rolls.is_empty():
		_log("[color=#6b7180]Initiative: %s[/color]" % ", ".join(battle.order.map(
				func(f: Faction): return "%s %d" % [f.name, battle.total(f)])))
	_log("You lead %s" % _tag(command.leader))
	select(null)  # your own unit, to start with (even in preparation)
	_begin.call_deferred()


# The battle opens: the initiative roll plays out (when the HUD is paced to be watched), then the
# first turn starts.
func _begin() -> void:
	if battle.phase == Battle.Phase.PREP:
		_opening = true
		_mark()
		await prepared
		if not is_inside_tree():
			return
		for i in 2:  # the turn the roll set lands (deferred) while _opening, ignored: it starts below
			await get_tree().process_frame
		_log("[color=#6b7180]Initiative: %s[/color]" % ", ".join(battle.order.map(
				func(f: Faction): return "%s %d" % [f.name, battle.total(f)])))
	if pace > 0.0 and battle.phase == Battle.Phase.TURNS and not battle.unit_rolls.is_empty() and not (fast_enemy and not _side_seen(battle.turn)):  # Fast enemy turns: no roll to watch when an unseen side goes first
		busy = true
		_mark()
		_show_initiative()
		await intro_done
		if not is_inside_tree():
			return
		busy = false
	_opening = false
	if battle.phase == Battle.Phase.TURNS:
		_on_turn(null, battle.turn)
	elif battle.phase == Battle.Phase.OVER:
		_on_phase(Battle.Phase.TURNS, Battle.Phase.OVER)


func _exit_tree() -> void:
	clock_fx.stop(clock_label)  # the panels' tint and the music go with the battle
	if is_instance_valid(overlay):
		overlay.hud = null  # it may draw once more before it goes
		overlay.top.queue_free()
		if overlay.fog:
			overlay.fog.queue_free()
		overlay.queue_free()


func _process(delta: float) -> void:
	%Scrim.visible = _windowed()
	_tick_clock(turn_timer.tick(Time.get_ticks_usec()))  # real time since the last frame, not delta: a frame's own lag is no one's seconds (TurnClock)
	play_shows()
	tick_confirm(delta)
	tick_press(delta)
	tick_fill(delta)
	_hurry()
	for l in _spinning:
		l.text = str(randi_range(1, 20))
	if pane.visible:
		_auto_scroll(delta)
	if _dirty and (pace <= 0.0 or not busy or Time.get_ticks_msec() - _refreshed_at >= BUSY_REFRESH_MS):  # another side's turn: a refresh a beat, not one a unit
		_dirty = false
		_refreshed_at = Time.get_ticks_msec()
		_refresh()
	if hover != NOWHERE and pads.cell == NOWHERE and get_viewport().gui_get_hovered_control():
		hover_cell(NOWHERE)  # the mouse went over a panel
	var study := study_state(hover)
	study_cursor.visible = study != &""
	if study_cursor.visible:
		study_cursor.modulate = Color.WHITE if study == &"open" else Color(1, 1, 1, 0.3)
		var at := _pointer()
		study_cursor.position = Vector2(at.x + 5, maxf(at.y - 12, 0))
	if tip.visible:
		tip.position = tip_place(_tile_rect(hover), tip.size, _free_rect())
	if help.visible:  # a pad has no wheel: the right stick scrolls the page
		var v := Input.get_axis(&"camera_up", &"camera_down")
		if v != 0.0:
			%Guide.get_v_scroll_bar().value += v * PAD_SCROLL * delta
	_fade_pane(delta)
	_tick_reset(delta)
	_tick_auto(delta)
	_fade_left(delta)
	_fit_left()
	layout.place()  # (before what stands beside the sections: the windows, the pane, the objective)
	_tick_note(delta)
	_place_windows()
	if pane.visible:
		_place_pane()
	objective.visible = _objective_on and not _panel_open()  # a menu over the top-left would hide it: it waits
	if objective.visible:
		_place_objective()


func _input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton):
		turn_timer.stamp(Time.get_ticks_usec())  # its own time, for the clock (TurnClock): whatever the frame that handles it costs
	if resolving and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton):
		_held.append(e)  # (a press, or its release: they keep their order) given again when the cast is done
		get_viewport().set_input_as_handled()
		return
	pads.note(e)
	if help.visible and (e is InputEventJoypadButton or e is InputEventKey) and _guide_pad(e):
		get_viewport().set_input_as_handled()
		return
	if spellbook.visible and e is InputEventJoypadButton and _book_pad(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton and not _panel_open() and _window() == null:
		var layered := Pad.layer_step(e)  # a face button with a trigger pulled: an order that has no button of its own (Pad.LAYER)
		if layered != &"":
			_layer(layered, e.pressed)
			get_viewport().set_input_as_handled()
			return
	if _ending != 0 and e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and not e.is_action(&"end_turn"):
		_cancel_auto_end()  # any key, button or click (End turn itself ends it now)
	if e is InputEventMouse:
		_mouse = e.position
	if e is InputEventKey and e.keycode == KEY_ALT and e.pressed != show_odds:
		show_odds = e.pressed
		_update_tip()


var _trig := {}  # a trigger held down -> 1 (tapped so far: its release steps the bar), 2 (an order was given with it: it steps nothing)


# An order of the layer (Pad.LAYER) went down or up: the keys' own handlers, Hurry read by speed() while held.
func _layer(action: StringName, down: bool) -> void:
	for k: StringName in _trig:
		_trig[k] = 2
	match action:
		&"hold":
			if down:
				hold()
		&"party":
			if down:
				toggle_party()
		&"auto_battle":
			auto_key(down)
		&"undo":
			if down:
				undo_key()


# A trigger (slot_prev, slot_next) moved: tapped alone it steps the Skills bar when let go; held it is the modifier of the order layer, and steps nothing.
func _trigger(e: InputEventJoypadMotion) -> void:
	var act := &"slot_prev" if e.is_action(&"slot_prev") else &"slot_next"
	if e.is_pressed():
		if not _trig.has(act):
			_trig[act] = 1
	elif _trig.has(act):
		var tapped: bool = _trig[act] == 1
		_trig.erase(act)
		if tapped:
			step_slot(-1 if act == &"slot_prev" else 1)
			get_viewport().set_input_as_handled()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventJoypadMotion and (e.is_action(&"slot_prev") or e.is_action(&"slot_next")):
		_trigger(e)
		return
	if %Initiative.visible and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) and e.is_pressed():
		_end_intro()  # any key, button or click skips the roll
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion:
		hover_cell(_cell_at(e.position))
		return
	if e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_MIDDLE:  # a look-over (Shift-click already inspects)
			look_over(_cell_at(e.position))
			get_viewport().set_input_as_handled()
			return
		if not e.pressed or e.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			return
		if _panel_open():
			_pending.clear()
			_close_panels()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			press(_cell_at(e.position), Input.is_action_pressed(&"unrestricted_targeting") or e.meta_pressed, e.shift_pressed, e.alt_pressed, e.double_click)
		else:
			right_click(_cell_at(e.position))
		get_viewport().set_input_as_handled()
		return
	if e.is_action(&"auto_battle") and not e.is_echo():
		auto_key(e.is_pressed())
		return
	if e.is_action(&"camera_reset") and not e.is_echo():
		reset_key(e.is_pressed())
		return
	if not e.is_pressed() or e.is_echo():
		return
	_pending.clear()  # a key press settles it: the click that was waiting is dropped
	if Pad.back(e):
		cancel()
	elif e.is_action_pressed(&"spellbook"):
		toggle_spellbook()
	elif e.is_action_pressed(&"skills"):
		toggle_skills()
	elif e.is_action_pressed(&"end_turn"):
		_end_pressed()
	elif e.is_action_pressed(&"hold"):
		hold()
	elif e.is_action_pressed(&"undo"):
		undo_key()
	elif e.is_action_pressed(&"party"):
		toggle_party()
	elif e.is_action_pressed(&"prev_unit"):  # (before next_unit: Shift+Tab is Tab too)
		next_unit(true)
	elif e.is_action_pressed(&"next_unit"):
		next_unit()
	elif e.is_action_pressed(&"confirm"):
		pads.confirm()
	elif e.is_action_pressed(&"slot_prev"):
		step_slot(-1)
	elif e.is_action_pressed(&"slot_next"):
		step_slot(1)
	elif e.is_action_pressed(&"log"):
		toggle_log()
	elif e.is_action_pressed(&"help"):
		toggle_help()
	elif e.is_action_pressed(&"look_over"):
		look_over(hover)
	else:
		var i := _slot_key(e)
		if i < 0:
			return
		_by_key = true
		_key_seen = true
		use_slot(i)
	get_viewport().set_input_as_handled()


func _slot_key(e: InputEvent) -> int:
	var n := bar.get_child_count()
	var keyed := trait_bar.get_children().filter(func(c: SkillSlot): return c.keyed()).size()  # the band's numbers follow the bar's
	for i in n + keyed:
		var action := "hotbar_%d" % (i + 1)
		if InputMap.has_action(action) and e.is_action_pressed(action):
			return i if i < n or not selected else selected.hotbar.size() + i - n
	return -1


# The map cell under a point on screen (event positions, not the OS cursor: input can be synthetic).
func _cell_at(p: Vector2) -> Vector2i:
	var world := battle.get_viewport().get_canvas_transform().affine_inverse() * p
	var c := battle.map.local_to_map(battle.map.to_local(world))
	return c if battle.on_map(c) else NOWHERE


# --- What the player can do

# Focus: u, or with none given the player's own unit (its leader, while it stands and the battle's on).
# A new unit starts on its first slot, or with keep_slot the one it last used.
func select(u: Unit) -> void:
	picked.clear()
	focus_cell = NOWHERE
	if u == null and command and command.leader.is_alive() and battle.phase != Battle.Phase.OVER:
		u = command.leader  # nobody in particular: the player's own unit (deselect() is for nobody at all)
	_set_selected(u)


# Nobody selected (Esc, once there's nothing else to step back from): the card is empty and the left bar fades (_fade_left()).
func deselect() -> void:
	picked.clear()
	focus_cell = NOWHERE
	_set_selected(null)


func _set_selected(u: Unit) -> void:
	var was := selected
	selected = u if u and u.is_alive() else null
	if pads:
		pads.follow_selection()  # (the pad's cursor goes with it)
	if selected != was or not keep_slot:
		slot = _last_slot.get(selected, 0) if keep_slot else 0
	if selected != fill.unit:
		fill.clear()  # (its charges stay for the turn)
	_tapped = -1
	aim = false
	prep_aim = false
	_note = ""
	_rebuild_bar()
	_replan()
	_mark()


# A click on the map: does what intent() says it means. force (Unrestricted Targeting): strike at the tile, whatever
# seems to be there. inspect (Shift): select a foe rather than attack it. alt: a Rift cast unchanneled.
func click(c: Vector2i, force := false, inspect := false, alt := false) -> void:
	_pending.clear()
	unfocus()
	if aim and selected and Command.basic_strategy(armed) != null and battle.on_map(c):
		_basic(selected, armed, c)
		return
	var it := intent(c, force, inspect, alt)
	if _fill_on() and _fill_click(it, [c, force, inspect, alt]):
		return
	_run(it)


# A left click or tap from the pointer: it targets after TARGET_HOLD, so a second click on the same tile
# inside it (a double click or tap) focuses instead, and a right click does too (right_click()). At once
# when the tile is already focused (the look is over: act), with a modifier held (a deliberate Unrestricted Targeting, Shift
# or Alt click), in preparation, off the map, or when the OS calls it a double click. A click on another
# tile settles the one waiting first. Code and tests call click() and have no delay.
func press(c: Vector2i, force := false, inspect := false, alt := false, double := false) -> void:
	var waiting := _pending
	_pending = {}
	if double or (c != NOWHERE and waiting.get("cell") == c):
		focus(c)
		return
	if not waiting.is_empty():
		click(waiting.cell, waiting.force, waiting.inspect, waiting.alt)
	if c == NOWHERE or c == focus_cell or force or inspect or alt or battle.phase == Battle.Phase.PREP or prep_aim or TARGET_HOLD <= 0.0:
		click(c, force, inspect, alt)
	else:
		_pending = {cell = c, force = force, inspect = inspect, alt = alt, wait = TARGET_HOLD}


# Time passing for a click in its hold-off: when it's up, it targets.
func tick_press(delta: float) -> void:
	if _pending.is_empty():
		return
	_pending.wait -= delta
	if _pending.wait <= 0.0:
		click(_pending.cell, _pending.force, _pending.inspect, _pending.alt)


# A right click: with a skill aimed, it disarms it, wherever the pointer is (F61); otherwise on a tile that isn't focused
# yet, focus it (cancelling a click waiting to target it); on the focused one, or off the map, step back (cancel()).
func right_click(c: Vector2i) -> void:
	_pending.clear()
	if _fill_on() and fill.active():
		_fill_back()
	elif (aim and armed != null) or prep_aim:
		disarm()
	elif c != NOWHERE and c != focus_cell:
		focus(c)
	else:
		cancel()


# Hold a tile up for a look, without acting: the card shows whoever is made out there (the selected unit's
# aim, skill and bar stay as they are, so the next click on it targets at once), the tile pane shows the
# tile. Cleared by acting (click()), selecting, or stepping back (cancel()).
func focus(c: Vector2i) -> void:
	_pending.clear()
	if c == NOWHERE or not battle.on_map(c):
		return
	focus_cell = c
	hover_cell(c)
	_mark()
	_update_tip()


func unfocus() -> void:
	if focus_cell == NOWHERE:
		return
	focus_cell = NOWHERE
	_mark()
	_update_tip()


# Whoever is made out on the focused tile.
func focused_unit() -> Unit:
	return unit_seen(focus_cell) if focus_cell != NOWHERE else null


func hover_cell(c: Vector2i) -> void:
	if battle.phase == Battle.Phase.OVER:
		c = NOWHERE  # the end screen: no hover, no forecast on the map behind it
	if c == hover:
		return
	hover = c
	_replan()
	_update_tip()


# A hotbar slot's key or click: selects it. An area or trap skill aims as well (again: steps back); a
# self or automatic skill is used on the second press (or a click on the unit itself); a toggled
# passive switches; Personify opens its panel; a skill with elements asks which.
func use_slot(i: int) -> void:
	var u := selected
	if not u or not hand(u):
		return
	if i < u.hotbar.size():
		i = u.anchor(i)  # a slot a skill spanning several slots covers picks the skill: its first slot
	var s := _skill_in(u, i)
	if i < 0 or not s:
		return
	var again := i == slot
	var twice := again and i == _tapped  # (a second tap of the player's own: the slot a unit starts on isn't one)
	_tapped = i
	if s.passive and not s.toggle and not s.hybrid:
		_say("%s works while it's equipped: nothing to use" % s.name)
	elif not _orders(u):
		_refuse(u, _why_no_orders(u))
	elif Command.basic_strategy(s) != null:
		_pick_slot(u, i)
		aim = not again or not aim  # a basic command: the next tile clicked is where (click())
		_say("")  # (aimed, the reach shows where; Help says how)
		_replan()
		_mark()
	elif skill_sense(u, s, view(u) if u != command.leader else null) == 0:
		_say("Your side can't make out what %s could do there" % _name(u))
	elif not command.slot_open(u, i):
		_refuse(u, _why_locked(u))
	elif not _works(u, i):
		_say(SkillSlot.NO_LUCK)
	elif s in u.disabled:
		_say("%s's %s is disabled for %d more turn%s" % [_name(u), s.name, u.disabled[s], Prep.s(u.disabled[s])])
	elif u.bonus_off(i):
		_say("%s doesn't work in a bonus slot now: %s" % [s.name, u.bonus_why(i)])
	elif s.passive and s.hybrid:
		if not command.may_use(u, s):
			return
		if not u.can_afford(s):
			_refuse(u, _short(u, s))
		else:
			_close_panels()
			_personifying = [u, s]
			persona.open(u, s, Battle.persona_rank(u, s))
	elif s.passive:
		switch(u, s)
	elif not s.on_tile() and not battle.choices_of(u, s).is_empty():
		if not u.can_afford(s):
			_refuse(u, _short(u, s))
		else:
			_pick_choice(u, s)
	elif not s.on_tile() and chose == "" and battle.strategies_of(u, s).size() > 1:
		if not u.can_afford(s):
			_refuse(u, _short(u, s))
		else:
			_pick_slot(u, i)
			_pick_strategies(u, s)
	else:
		_pick_slot(u, i)
		if not u.can_afford(s):
			_refuse(u, _short(u, s))
		elif self_skill(u, s) and again and _fill_on():
			_fill_recast(u, s)  # the second press: committed (held until full)
		elif self_skill(u, s) and again:
			_quick_run(u, s, intent(u.cell))  # the second press: used
		elif twice and (aim or not s.on_tile()) and not s.passive:
			quick_cast()  # the second press: at the unit's own guess (Suggestion.aim_for())
		elif s.on_tile() and not (again and aim) and not battle.choices_of(u, s).is_empty():
			_pick_choice(u, s)
		elif s.on_tile():
			aim = not (again and aim)
		elif picks_of(u, s) > 0:
			aim = true  # a skill that takes picks: clicks on foes choose them, until its key again
		if _fill_on() and not _panel_open() and get_tree().get_nodes_in_group(POPUP).is_empty():
			_fill_start(u, s)  # selected: its own pick is stuck and fills (R8)
		_replan()
		_mark()


# The selected skill used at the target its unit would pick itself (Suggestion.aim_for(): the planner's weighing of that skill, as it reads the
# field), for the second press of its slot, a tap again, or a pad's confirm on the unit (quick_here()). Used where it stands, with
# the lighter universal exhaustion of a quick cast (Exhaustion.QUICK); no target worth it: a short refusal, nothing spent.
func quick_cast() -> void:
	var u := selected
	var s := armed
	if not u or not s or not hand(u) or not _slot_usable(u, slot) or self_skill(u, s):
		return
	if _fill_on():
		_fill_recast(u, s)  # pressed again: the stuck targets (else its own pick) commit, held until full
		return
	var at: Variant = Suggestion.aim_for(battle, u, s, command)
	if at == null:
		_refuse(u, "No target for %s" % s.name)
		return
	aim = s.on_tile()
	var it := intent(at if at is Vector2i else (at as Unit).cell)
	if it.kind != &"use" or not it.ready:
		aim = false
		var why: String = it.get("why", "") if it.kind == &"use" else ""
		_refuse(u, why if why != "" else "No target for %s" % s.name)
		return
	_quick_run(u, s, it)


# Whether a pad's confirm on tile c is a quick cast: the cursor on the selected unit, a skill the player picked (not the slot it started on) that it doesn't use on itself.
func quick_here(c: Vector2i) -> bool:
	var u := selected
	var s := armed
	return u != null and s != null and slot == _tapped and c == u.cell and hand(u) and _orders(u) and not s.passive and not self_skill(u, s) and not picking() and _slot_usable(u, slot)


# Whether a press of slot i (skill s) on u would be a quick cast (use_slot()'s `twice`, or a self skill's `again`): the slot is the player's
# selected one, tapped already, and usable. The slot's exhaustion pips then show the reduced quick cost (Exhaustion.of(s, true)).
func _quick_next(u: Unit, i: int, s: Skill) -> bool:
	return u != null and s != null and i == slot and i == _tapped and s == armed and hand(u) and _orders(u) and not s.passive and _slot_usable(u, i)


# Runs an intent for s as a quick cast: its unit's exhaustion takes it so for the length of the cast (Exhaustion.quick).
func _quick_run(u: Unit, s: Skill, it: Dictionary) -> void:
	u.exhaustion.quick = s
	await _run(it)
	u.exhaustion.quick = null


# The skill index i picks on u: its hotbar slot i, or past the hotbar the band's entry (band()) i - hotbar.size(); null for an
# empty slot or nothing there.
func _skill_in(u: Unit, i: int) -> Skill:
	if i < 0:
		return null
	if i < u.hotbar.size():
		return u.hotbar[i]
	var b := band(u)
	return b[i - u.hotbar.size()] if i - u.hotbar.size() < b.size() else null


# Whether index i works on u now: a hotbar slot as Unit.slot_works() says (clover, sealed); the band always.
func _works(u: Unit, i: int) -> bool:
	return i >= u.hotbar.size() or u.slot_works(i)


# What u shows past its hotbar, greyed (?214): what takes no slot (Unit.traits(): traits, skills its items lend free). The
# ones cast or switched first, keyed with numbers after the bar's and used from there; always-on passives after, unkeyed.
func band(u: Unit) -> Array[Skill]:
	var all := u.traits() if u else ([] as Array[Skill])
	var out: Array[Skill] = command.basics(u) if command else ([] as Array[Skill])  # the basic commands, for an ally the leader could order (Command.basics())
	out.append_array(all.filter(func(s: Skill): return not SkillSlot.muted(s)))
	out.append_array(all.filter(func(s: Skill): return SkillSlot.muted(s)))
	return out


# Selects slot i of u's hotbar (remembered for keep_slot).
func _pick_slot(u: Unit, i: int) -> void:
	if i != slot:
		aim = false
		prep_aim = false
		picked.clear()
		chose = ""
		fill.clear()
	slot = i
	_last_slot[u] = i
	_note = ""


# A skill used on oneself, or at once (automatic: Sing): its slot selected, it's previewed on the unit;
# a second press or a click on the unit uses it.
func self_skill(u: Unit, s: Skill) -> bool:
	return s != null and not s.passive and (s.on_self(u) or s.auto)


# Whether an area or trap skill is aimed: tile clicks cast it.
func aiming() -> bool:
	return aim and armed != null and armed.on_tile()


# How many targets the selected unit may pick by hand for s (Behaviour.picks(); 0 for most).
func picks_of(u: Unit, s: Skill) -> int:
	return battle.picks_of(u, s) if s and not s.passive and not s.on_tile() and self_skill(u, s) else 0


# Whether a skill that takes picks is being aimed: a click on a visible foe toggles it into `picked`.
func picking() -> bool:
	return aim and selected != null and picks_of(selected, armed) > 0


# The foes a quick cast would take while the skill is aimed and nothing is picked yet (Behaviour.defaults()).
func preview() -> Array[Unit]:
	var none: Array[Unit] = []
	return battle.defaults_of(selected, armed) if picking() and picked.is_empty() else none


# The units a pick could be: those the unit makes out (Battle.read() locates them), as the behaviour will -
# foes, and allies where the armed skill's picks include them (Behaviour.allies(): Assault).
func pickable(u: Unit, t: Unit) -> bool:
	var mates := _ally_picks(u)
	return t != null and t != u and t.is_alive() and battle.read(u, t).located() and (picks_of(u, armed) > mates if foe(t) else mates > 0)


# How many of the armed skill's picks are allies (Battle.allies_of()).
func _ally_picks(u: Unit) -> int:
	return battle.allies_of(u, armed) if armed and picks_of(u, armed) > 0 else 0


# Steps back from aiming (the selected slot stays).
func disarm() -> void:
	aim = false
	prep_aim = false
	picked.clear()
	chose = ""
	fill.clear()
	_replan()
	_mark()


func switch(u: Unit, s: Skill) -> void:
	if not _orders(u) or not command.may_use(u, s) or not u.toggle(s):
		return
	var to: Variant = u.switching()
	if to != null and u.channel.skill == s:  # Mana, Stamina: a channel switching what it runs on
		_log("%s: switching to %s, channeled" % [_tag(u), "Energy" if to is StringName else to.name])
	else:
		_log("%s: %s %s" % [_tag(u), s.name, "on" if u.is_on(s) else "off"])
	_mark()


# Right click / Esc steps back once: a panel, then an aimed skill, then back to the player's own unit.
func cancel() -> void:
	_pending.clear()
	var popups := get_tree().get_nodes_in_group(POPUP).filter(func(p: Node) -> bool: return is_instance_valid(p) and not p.is_queued_for_deletion())
	if not popups.is_empty():  # a small choice panel is the topmost thing: Esc is its Cancel
		popups.back().queue_free()
	elif _panel_open():
		_close_panels()
	elif focus_cell != NOWHERE:
		unfocus()
	elif _fill_on() and fill.active():
		_fill_back()  # (a pad's back too) the last stuck target let go, then the skill disarmed
	elif aiming() or picking() or prep_aim:
		disarm()
	elif selected != null and selected != command.leader and command.leader.is_alive():
		select(null)  # back to the player's own unit
	else:
		deselect()


# The auto battle key went down or up: held HudTuning.auto_hold, the whole party goes on (or off) auto (toggle_auto_party()).
func auto_key(down: bool) -> void:
	if down:
		if _auto_held < 0.0:
			_auto_held = 0.0
			_auto_long = false
	else:
		_auto_held = -1.0


func _tick_auto(delta: float) -> void:
	if _auto_held < 0.0 or _auto_long:
		return
	_auto_held += delta
	if _auto_held >= HudTuning.current().auto_hold:
		_auto_long = true
		toggle_auto_party()


# u (one of the player's) is left to its own behaviour, or taken back: it acts as AI.act() picks, as any unit not player-controlled,
# from now (an ally with AP, on the player's turn) and as each turn ends (Command.idle()). The leader's own toggle is the party's:
# it is who gives the orders.
func toggle_auto(u: Unit) -> void:
	if u == null or not is_instance_valid(u) or u.faction != command.faction() or not u.is_alive():
		return
	if u == command.leader or command.auto_party:  # a unit on auto only because the party is: the button turns the party's off
		toggle_auto_party()
		return
	if command.auto_units.has(u):
		command.auto_units.erase(u)
		_log("%s is yours to command again" % _tag(u))
	else:
		command.auto_units[u] = true
		_log("%s acts on its own" % _tag(u))
		if my_turn() and u not in command.locked:
			AI.act(battle, u)
			command.lock(u)
	_mark()


# The whole party on auto, or back to the player's hand. On, on the player's own turn: the side acts at once, as it does each turn after.
func toggle_auto_party() -> void:
	var was := my_turn()
	command.auto_party = not command.auto_party
	_log("[color=#6b7180]%s[/color]" % ("Your party plays itself" if command.auto_party else "Your party is yours to command"))
	if command.auto_party and was:
		clock_on = false
		_act_alone.call_deferred(command.faction(), battle.members(command.faction()))
	_mark()


# The reset key (camera_reset, backslash) went down or up. Released inside CameraTuning.reset_hold: the camera goes back to the battle view. Held that long
# (_tick_reset()): the same, and every window closes and what's being aimed or looked at steps back (back_to_battle()).
func reset_key(down: bool) -> void:
	if down:
		if _reset_held < 0.0:
			_reset_held = 0.0
			_reset_long = false
	elif _reset_held >= 0.0:
		var long := _reset_long
		_reset_held = -1.0
		if not long:
			view_reset_asked.emit()


func _tick_reset(delta: float) -> void:
	if _reset_held < 0.0 or _reset_long:
		return
	_reset_held += delta
	if _reset_held >= CameraTuning.current().reset_hold:
		_reset_long = true
		back_to_battle()


# The reset key's long press: every window shut and the aim, pick or look stepped back from - each through cancel(), as Esc
# would confirm or end it - then the camera's battle view. The selection stays.
func back_to_battle() -> void:
	for i in 8:
		if not (_panel_open() or focus_cell != NOWHERE or aiming() or picking()):
			break
		cancel()
	view_reset_asked.emit()


# The left bar's unit half (the card, the skills, the orders) fades out while nothing is selected (nor held up for a look), and back in
# when something is (the user, 2026-12-10). The bar itself stays: its foot is the dock of windows. The turn order and End turn stand
# apart, in the bottom right corner (TurnPanel), and Help and Settings in the top right (SystemBar): the user, 2026-12-22. `left_shown` (0..1) is how far in the unit half is.
func _fade_left(delta: float) -> void:
	var t := CameraTuning.current()
	var want := selected != null or focus_cell != NOWHERE
	var a := move_toward(left_shown, 1.0 if want else 0.0, (t.bar_fade_in if want else t.bar_fade_out) * delta)
	left_shown = a
	for c: Control in unit_half():
		c.modulate.a = a
		c.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if want else Control.MOUSE_BEHAVIOR_DISABLED  # unseen, it takes no clicks
	bottom_bar.modulate.a = a  # the skills bar, moved to the bottom, goes with it
	bottom_bar.visible = bar_bottom and bar.visible and (a > 0.01 or want)  # and has nothing to stand empty for (an enemy's skills aren't shown)


# The left bar is as tall as the design screen (BAR_TALL), or its content if that's taller, never past the screen: on a tall screen (4:3,
# square, a phone upright) it stays one block in the top left, not a column with an empty middle (w77). With the skills bar at the
# bottom it is only as tall as its content (w78).
const BAR_TALL := 264.0
func _fit_left() -> void:
	var left := $Root/Left as Control
	var room := left.get_viewport_rect().size.y - 6.0
	var tall := minf(maxf(BAR_TALL, left.get_combined_minimum_size().y), room)
	if bar_bottom:  # the skills at the bottom: as tall as its content, the whole card unscrolled, and no gap where they stood
		var scroll := $Root/Left/Column/CardScroll as Control
		tall = minf(left.get_combined_minimum_size().y - scroll.get_combined_minimum_size().y + (%Card as Control).get_combined_minimum_size().y, room)
	if left.anchor_bottom != 0.0:
		left.anchor_bottom = 0.0
	if not is_equal_approx(left.offset_bottom, left.offset_top + tall):
		left.offset_bottom = left.offset_top + tall  # (from wherever Adjust UI put its top)


# The left bar's parts about the selected unit, above its dock of windows (_fade_left()).
func unit_half() -> Array[Control]:
	var col: Control = $Root/Left/Column
	var out: Array[Control] = []
	for c in col.get_children():
		if c.name == &"Dock":
			break
		out.append(c)
	return out


# Where the left bar stands: the camera's safe rect, the corners and the windows beside it go by this.
func left_rect() -> Rect2:
	return ($Root/Left as Control).get_global_rect()


# The Party window and the bottom skills bar stand beside the left panel, which is as wide as its skill columns make it, and (the bar) up
# to the screen's right edge.
func _place_windows() -> void:
	if not (party_panel.visible or bottom_bar.visible):
		return
	var left := $Root/Left as Control
	var x := left_rect().end.x + layout.gap
	if party_panel.visible:
		party_panel.size = party_panel.get_combined_minimum_size().max(Vector2(88, 0))
		if x + party_panel.size.x > get_viewport().get_visible_rect().size.x - 3.0:  # the bar moved to the right (Adjust UI): the window opens on its left
			x = left_rect().position.x - layout.gap - party_panel.size.x
		party_panel.position = Vector2(x, left.position.y)
	if bottom_bar.visible:
		_place_bottom(x)


# The bottom skills bar: as wide as its squares' rows, centred along the bottom edge - beside the left bar (from x) while that reaches
# down to it, else across the whole width (a tall screen, where the left bar is a block at the top).
func _place_bottom(x: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var pad := bottom_bar.get_theme_stylebox(&"panel").get_minimum_size()
	var h := 0.0
	var from := 3.0
	var w := 0.0
	var to := view.x - 3.0
	var lb := left_rect()
	for pass_ in 2:  # the rows (so the height) go by the width, which goes by where it starts, which goes by the height: settled in two passes
		h = bottom_bar.get_combined_minimum_size().y
		from = x if lb.end.y > view.y - h - 6.0 and lb.get_center().x < view.x / 2.0 else 3.0
		to = view.x - 3.0
		var turn := (%TurnPanel as Control).get_global_rect()
		if (%TurnPanel as Control).visible and turn.end.y > view.y - h - 6.0 and turn.get_center().x > view.x / 2.0:
			to = turn.position.x - layout.gap  # never under the turn order and End turn (bottom right)
		if lb.get_center().x > view.x / 2.0 and lb.end.y > view.y - h - 6.0:
			to = minf(to, lb.position.x - layout.gap)  # nor under the left bar, moved to the right (Adjust UI)
		var room := to - from - pad.x
		w = maxf(bar.grid_size(room).x, trait_bar.grid_size(room).x) + pad.x
		for sc: SlotColumns in [bar, trait_bar]:
			sc.fit_width = w - pad.x
			sc.update_minimum_size()
	h = bottom_bar.get_combined_minimum_size().y
	var at := roundf(from + (view.x - 3.0 - from - w) / 2.0)  # centred, unless that runs under the turn panel
	at = maxf(from, minf(at, to - w))
	bottom_bar.offset_left = at
	bottom_bar.offset_right = at + w
	bottom_bar.offset_top = -3.0 - h
	bottom_bar.offset_bottom = -3.0


func hold() -> void:
	var u := selected
	if not u or u == command.leader or not _orders(u) or u in command.ordered:
		return
	_basic(u, Command.BASIC[1], u.cell)  # the Hold command where it stands (it was a lock: the user, 2026-12-21, basic commands replace it)


# Gives u basic command s at c (Command.basic()): logged, disarmed, and the turn handed on as after any order.
func _basic(u: Unit, s: Skill, c: Vector2i) -> void:
	if not command.basic(u, s, c):
		_refuse(u, _why_no_orders(u) if not _orders(u) else "%s can't take that order now" % _name(u))
		return
	_log("%s: %s" % [_tag(u), Command.basic_strategy(s).name])
	disarm()
	_hand_over(u)


func toggle_party() -> void:
	var u := selected
	if not u or u == command.leader or not my_turn():
		return
	if u in command.party:
		command.leave(u)
		_log("%s leaves your party" % _tag(u))
	elif command.join(u):
		_log("%s joins your party" % _tag(u))
	else:
		_say(_why_no_join(u))
	_mark()


# Tab (Shift+Tab, `back`): the next (previous) unit that can still take an order this turn.
func next_unit(back := false) -> void:
	var pool := battle.members(command.faction()).filter(func(u: Unit): return _orders(u) and u not in command.ordered)
	if pool.is_empty():
		return
	select(pool[posmod(pool.find(selected) + (-1 if back else 1), pool.size())])


# The next (previous) slot of the selected unit's Skills bar with a skill to use, selected as its key would (a pad's triggers; the number keys' round).
func step_slot(dir: int) -> void:
	var u := selected
	if not u or not hand(u) or u.hotbar.is_empty():
		return
	var n := u.hotbar.size()
	var from := u.anchor(slot)
	if from < 0:  # (a slot past the bar: the first from the start, or the last from the end)
		from = n - 1 if dir > 0 else 0
	for k in range(1, n):
		var i := posmod(from + dir * k, n)
		var s := u.hotbar[i]
		if s != null and not s.passive:
			use_slot(i)
			return


func toggle_spellbook() -> void:
	_mark()
	if spellbook.visible:
		spellbook.hide()
	else:
		_close_panels()  # one window at a time, whichever is up (the persona and the sheet too)
		if not (selected and known(selected)):
			select(observer())
		if selected:
			_open_book()
	_update_tip()


# S or the dock's branch: the selected unit's skill points and what they could unlock (your own
# side's units; another side's selected opens your leader's).
func toggle_skills() -> void:
	_mark()
	if skills.visible:
		skills.hide()
	else:
		_close_panels()
		if not (selected and known(selected)):
			select(observer())
		if selected:
			_open_skills()
	_update_tip()


# A window over the board is up (the Party drawer beside the card is not one): the scrim dims what is behind it.
func _windowed() -> bool:
	return spellbook.visible or skills.visible or settings.visible or help.visible or persona.visible or sheet.visible or log_panel.visible or layout.window_open()


# The window that's up (a pad's focus goes into it, Pad.watch()), or null.
func _window() -> Control:
	for p in get_tree().get_nodes_in_group(POPUP):  # a small choice panel stands over the rest
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			return p
	for w: Control in [persona, sheet, help, log_panel, settings, skills, spellbook, over]:
		if is_instance_valid(w) and w.visible:
			return w
	return null


# Where a pad's focus goes: the window that's up, else the Party drawer's roster (a read-out beside the card, so no window: the board's own
# cursor and buttons stay with the pad while it is shut). Its rows take the focus; a press selects that member, as a click does.
func _pad_target() -> Control:
	var w := _window()
	return w if w else (party_panel if party_panel.visible else null)


func _panel_open() -> bool:
	return spellbook.visible or skills.visible or settings.visible or help.visible or persona.visible or sheet.visible or party_panel.visible or log_panel.visible or layout.window_open()


# The Party window, on the left beside the unit panel: who is in the party, their HP and the party's orders help. Like the other
# windows it stands alone: opening one closes the rest (the user, 2026-12-08: "Party its own modal on the left side").
func toggle_party_panel() -> void:
	var open := not party_panel.visible
	_close_panels()
	party_panel.visible = open
	_refresh_side()
	_update_tip()


# The character icon: the selected unit's sheet (else the leader's), its items changeable on its side's
# turn - or once the battle's over - if it's the player's own.
func toggle_sheet() -> void:
	var open := not sheet.visible
	_close_panels()
	if open:
		var u := selected if selected and hand(selected) else command.leader
		sheet.open(u, _outfits(u))


# A look-over of whoever stands on c (middle-click, or the look_over key on the hovered tile): its sheet,
# read-only, with its bio as the player's eyes make it out (view(): the same Read the unit card goes by).
# The player's own side reads whole (null); no one made out there, nothing.
func look_over(c: Vector2i) -> void:
	var u := unit_seen(c) if c != NOWHERE else null
	if u == null:
		return
	_close_panels()
	sheet.open(u, false, null if known(u) else view(u))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Save.save()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_held = -1.0  # a release the window never sees


func _outfits(u: Unit) -> bool:
	return command.ours(u) and not busy and (battle.phase == Battle.Phase.OVER or (my_turn() and battle.outfitting(u)))


# The player's starter keeps what it has equipped for the next battle, and the save (Game.equipped).
func _keep_bar(u: Unit) -> void:
	if u == battle.player:
		Game.equipped = u.get_equipped()


# The player's starter keeps what it has on, and its hearts, for the next battle.
func _keep_outfit(u: Unit) -> void:
	if u == battle.player:
		Game.outfit = {}
		for slot in CharacterSheet.SLOTS + Array(u.plating.keys()):  # (a slot whose skill it hasn't learned this battle keeps what it holds)
			if u.get(slot):
				Game.outfit[slot] = u.get(slot)
		Game.hearts = u.hearts


func _on_equipped(u: Unit, it: Item, slot := "") -> void:
	if not _outfits(u) or it not in Game.stash or not u.can_wear(it):
		return
	var old: Item = u.get(slot if slot else it.slot)
	if not battle.equip(u, it, slot):
		_say("%s needs %s AP to put on %s" % [_name(u), Skill.num(battle.equip_ap(u, it)), it.name])
		return
	Game.stash.erase(it)
	if old:
		Game.stash.append(old)
	_log("%s puts on %s" % [_tag(u), it.name])
	_keep_outfit(u)
	Save.save()  # the stash and outfit last past the game
	sheet.open(u, true)
	_mark()


func _on_unequipped(u: Unit, slot: String) -> void:
	if _outfits(u) and u.get(slot):
		var it := battle.unequip(u, slot)
		if not it:
			return
		Game.stash.append(it)
		_keep_outfit(u)
		Save.save()
		sheet.open(u, true)
		_mark()


func _on_used_up(u: Unit, it: Item) -> void:
	if it.readable():
		_read(u, it)
		return
	if _outfits(u) and (it in Game.stash or it == u.trinket) and battle.use_item(u, it):
		Game.stash.erase(it)
		_log("%s uses %s" % [_tag(u), it.name])
		_keep_outfit(u)
		Save.save()
		sheet.open(u, true)
		_mark()


# u reads a book from the stash (Battle.study()): used up whatever comes of its two checks; passing both, the player picks one change
# for its unit (a small panel, _choose(); Cancel takes none).
func _read(u: Unit, it: Item) -> void:
	if not (_outfits(u) and it in Game.stash):
		return
	var r := battle.study(u, it)
	if r.is_empty():
		return
	Game.stash.erase(it)
	_log("%s reads %s: charisma %s, intelligence %s" % [_tag(u), it.name, "passes" if r.cha else "fails", "passes" if r.int else "fails"])
	Save.save()
	sheet.open(u, true)
	_mark()
	if not r.passed:
		return
	var picks := []
	for t: Dictionary in r.tweaks:
		if not Bio.holds(u.bio, t):
			picks.append([t.label, func() -> void:
				u.tweak(t)
				_log("%s takes %s" % [_tag(u), t.label])
				Save.save()
				_mark()])
	if picks.is_empty():
		_log("%s learns nothing new" % _tag(u))
	else:
		_choose(it.name, picks)


# The Help menu at a page - with a term, scrolled to it. Panels' "i"s (GuideLink) and terms
# clicked in descriptions come here, through the "guide" group.
func open_guide(page: StringName, term := &"") -> void:
	if not help.visible:
		_guide_trail.clear()
	_close_panels()
	help.show()
	show_guide(page if Guide.has(page) else Guide.INDEX)
	_update_tip()
	var at := Guide.terms(guide_page).find(term)
	if at >= 0:
		await get_tree().process_frame
		%Guide.scroll_to_paragraph(at * 2)  # a blank line between terms


# A setting the Settings panel changed (or, as this opens, holds): the Prefs key and its value.
func _on_setting(key: String, value: Variant) -> void:
	match key:
		"high_contrast":
			high_contrast = value
			clock_fx.high_contrast = value
			_apply_contrast()
		"reduce_motion":
			clock_fx.reduce_motion = value
		"ally_glow":
			ally_glow = HUD.ALLY_GLOWS.get(value, ALLY_GLOW)
		"suspicious_marks":
			suspicious_marks = value
		"hotbar_layout":
			bar_layout = String(value)
			_relayout()
		"keep_slot":
			keep_slot = value
		"hand_over":
			hand_over = value
		"auto_end":
			auto_end = value
			if not value:
				_cancel_auto_end()
		"fast_enemy":
			fast_enemy = value
		"suggest_glow":
			suggest_glow = value
		"adjust_ui":
			layout.set_adjust(bool(value))
		"ui_opacity":
			layout.set_opacity(int(value))
		"section_gap":
			layout.set_gap(int(value))
		"layout_reset":
			layout.reset_places()
	_mark()




func show_guide(page: StringName, back := false) -> void:
	if not back and page != guide_page and Guide.has(guide_page) and help.visible:
		_guide_trail.append(guide_page)
	guide_page = page
	_link = -1
	%Guide.text = Guide.text(page)
	%Guide.scroll_to_line(0)
	var box: VBoxContainer = %GuidePages
	if box.get_child_count() == 0:
		var group := ButtonGroup.new()
		for id in Guide.ids():
			var b := Button.new()
			b.text = Guide.title(id)
			b.toggle_mode = true
			b.button_group = group
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.theme_type_variation = &"SmallButton"
			b.pressed.connect(show_guide.bind(id))
			box.add_child(b)
	for i in box.get_child_count():
		(box.get_child(i) as Button).set_pressed_no_signal(Guide.ids()[i] == page)
		box.get_child(i).set_meta(Pad.FIRST, Guide.ids()[i] == page)  # a pad's focus starts on the page shown
	%HelpBack.disabled = _guide_trail.is_empty()
	_help_hint()


var _link := -1  # the link of the shown page a pad has marked (Guide.links()), -1 for none


# A button or key in Help: LB and RB (the keys help_link_prev and help_link_next, [ and ]) step through the page's links (the link is tinted, and the page
# scrolls to it), A (Enter) follows the one marked, and the d-pad lets it go (the focus moving to the page list: _on_focus). Whether it was one of those.
func _guide_pad(e: InputEvent) -> bool:
	if not e.is_pressed() or e.is_echo():
		return false
	var back := e.is_action(&"help_link_prev") or (e is InputEventJoypadButton and e.is_action(&"prev_unit"))  # (Tab and Shift+Tab stay the focus's in Help)
	var fwd := e.is_action(&"help_link_next") or (e is InputEventJoypadButton and e.is_action(&"next_unit"))
	if back or fwd:
		return step_link(-1 if back else 1)
	if _link >= 0 and e.is_action(&"confirm"):
		follow_link()
		return true
	return false


# The Help footer: the keys (or the pad's buttons, once a pad was the last input) that step through the shown page's links; none on a page with no link.
func _help_hint() -> void:
	var has := not Guide.links(Guide.text(guide_page)).is_empty()
	var step := "%s / %s" % [Pad.glyph(&"prev_unit"), Pad.glyph(&"next_unit")] if Pad.active and Pad.glyph(&"next_unit") != "" else "%s / %s" % [Pad.key(&"help_link_prev"), Pad.key(&"help_link_next")]
	%HelpHint.text = "%s step through the links, %s follows" % [step, Pad.key(&"confirm") if Pad.active else "Enter"]
	%HelpHint.visible = has


# The focus moved (the d-pad into the page list): a marked link is let go.
func _on_focus(_c: Control) -> void:
	if _link >= 0:
		_link = -1
		_show_link()


var _put := -1  # the Skills bar slot a pad has picked for the skill the spellbook shows, -1 none (A then equips by itself, as it did)


# A pad's button in the spellbook: LB and RB pick a slot of the Skills bar (it wears a gold rim), A puts the skill shown in it (what dropping it there does),
# B lets the slot go before it closes the book. Whether it was one of those.
func _book_pad(e: InputEventJoypadButton) -> bool:
	if not e.pressed or e.is_echo():
		return false
	var n := bar.get_child_count()
	if (e.is_action(&"prev_unit") or e.is_action(&"next_unit")) and n > 0 and spellbook.unit == selected:
		var dir := -1 if e.is_action(&"prev_unit") else 1
		_put = (0 if dir > 0 else n - 1) if _put < 0 else posmod(_put + dir, n)
		_mark_put()
		return true
	if _put >= 0 and e.is_action(&"confirm") and spellbook.picked:
		var f := get_viewport().gui_get_focus_owner()
		if f is SkillEntry and not f.lit:
			return false  # another entry is focused: A shows it first
		var at := _put
		_put = -1
		_on_dropped(at, spellbook.picked, -1)
		return true
	if _put >= 0 and Pad.back(e):
		_put = -1
		_mark_put()
		return true
	return false


# The picked slot wears its rim (only while the spellbook is up).
func _mark_put() -> void:
	for s: SkillSlot in bar.get_children():
		s.marked = spellbook.visible and s.index == _put


# The next (previous) link of the Help page marked, from the start (the end) with none marked yet; wraps. Whether the page has one.
func step_link(dir: int) -> bool:
	var n := Guide.links(Guide.text(guide_page)).size()
	if n == 0:
		return false
	_link = (0 if dir > 0 else n - 1) if _link < 0 else posmod(_link + dir, n)
	_show_link()
	return true


# The page's text with the marked link tinted, scrolled to it.
func _show_link() -> void:
	var text := Guide.text(guide_page)
	var all := Guide.links(text)
	%Guide.text = Guide.marked(text, _link, Color(GOLD, 0.4))
	if _link >= 0 and _link < all.size():
		await get_tree().process_frame
		%Guide.scroll_to_paragraph(all[_link].para)


# Follows the marked link, as a click on it would.
func follow_link() -> void:
	var all := Guide.links(Guide.text(guide_page))
	if _link >= 0 and _link < all.size():
		var meta: String = all[_link].meta
		_link = -1
		_on_guide_link(meta)


# Back to the page before.
func guide_back() -> void:
	if not _guide_trail.is_empty():
		show_guide(_guide_trail.pop_back(), true)


# A link clicked in a page: another page, a Glossary term's page, or the web.
func _on_guide_link(meta: Variant) -> void:
	var m := String(meta)
	if m.begins_with("page:"):
		show_guide(StringName(m.trim_prefix("page:")))
	elif m.begins_with("term:"):
		var id := StringName(m.trim_prefix("term:"))
		open_guide(Glossary.page(id), id)
	elif m.begins_with("http"):
		OS.shell_open(m)


# The ? : the Help menu, apart from Settings.
func toggle_help() -> void:
	var open := not help.visible
	_close_panels()
	if open:
		_guide_trail.clear()
		help.show()
		show_guide(guide_page)
	_update_tip()


# The cog: settings.
func toggle_settings() -> void:
	var open := not settings.visible
	_close_panels()
	settings.visible = open
	_update_tip()


func _close_panels() -> void:
	spellbook.hide()
	skills.hide()
	settings.hide()
	help.hide()
	log_panel.hide()
	persona.hide()
	sheet.hide()
	party_panel.hide()
	layout.close_window()  # a section docked as a window (Adjust UI)
	_mark()
	_update_tip()


# The end turn button (and Space): in preparation, Begin.
func _end_pressed() -> void:
	if battle.phase == Battle.Phase.PREP:
		begin_battle()
	else:
		end_turn()


# Preparation's over: the initiative roll, then the first turn (_begin()).
func begin_battle() -> void:
	if battle.phase != Battle.Phase.PREP:
		return
	battle.begin()
	prepared.emit()
	_mark()


# Whether a click on c would study something in preparation: &"open", &"spent" (already studied, or none
# of its kind left: the cursor greys), or &"" (not preparing, off the map, or the leader itself).
func study_state(c: Vector2i) -> StringName:
	if not is_instance_valid(battle) or battle.phase != Battle.Phase.PREP or c == NOWHERE or not battle.on_map(c):
		return &""
	var u := unit_seen(c)
	if u and u == command.leader:
		return &""
	var k: Variant = u if u else c
	if battle.prep_use(command.leader, k) == &"":
		return &"spent"
	return &"open"


# The row for a use a skill grants (Prep.granted()): its symbol, what it is spent on and how many are left (0 greyed); left out for a
# leader with none of it. `Prep.USES`' glyph and `of`.
func _use_line(id: StringName) -> Array:
	var use: Dictionary = Prep.USES[id]
	if Prep.total(command.leader, id) <= 0:
		return []
	return [{glyph = [use.glyph]}, {glyph = use.of, n = battle.uses_left(command.leader, id)}]


# Preparation's study row for phase_box: the magnifier, then the allies and the foes or tiles the leader can still study (none: a grey 0).
func _study_line() -> Array:
	var row: Array = [{glyph = [Prep.USES[&"study"].glyph]}]
	for id: StringName in [&"study_ally", &"study"]:
		var n := battle.studies_left(command.leader, id == &"study_ally")
		if n > 0:
			row.append({glyph = Prep.USES[id].of, n = n})
	if row.size() == 1:
		row.append({glyph = [], n = 0})
	return row


# The phase box: preparing lists each use in prep_uses; other phases say nothing.
func _refresh_phase_box() -> void:
	var sub: Array = []
	if battle.phase == Battle.Phase.PREP:
		for use: Callable in prep_uses.values():
			sub.append(use.call())
	phase_box.show_lines("Preparing" if battle.phase == Battle.Phase.PREP else "", sub)
	_show_builds()


# The unit whose lettered builds preparation offers: the selected one of the party, else the leader.
func _build_unit() -> Unit:
	var u := selected if selected in command.party else command.leader
	return u if is_instance_valid(u) else null


# Preparation's build letters (Builds.gd) for _build_unit(): those it has made, the one it is in lit, a letter its level can't pay greyed;
# none for a unit with one build.
func _show_builds() -> void:
	var u := _build_unit()
	if battle.phase != Battle.Phase.PREP or u == null or u.builds.is_empty():
		phase_box.show_builds([])
		return
	var d := u.to_dict()
	var all := Builds.letters(d)
	var off := []
	for k in Builds.made(d):
		if not Builds.affords(all[k], u.level):
			off.append(k)
	var made := Builds.made(d)
	phase_box.show_builds(made if made.size() > 1 else [], u.build, off)


func _swap_build(k: int) -> void:
	var u := _build_unit()
	if u:
		battle.swap_build(u, k)


func _on_build_swapped(u: Unit) -> void:
	_keep_bar(u)
	_mark()


# In preparation, a click spends a use on what's there for the battle (Battle.prepare()): Study's an ally
# by cha, a foe or the tile by wis; then Surveys, Evaluates, Inquisitions where it has them.
func _study(c: Vector2i, who: Unit) -> void:
	var u := unit_seen(c)
	var k: Variant = u if u else c
	if u and battle.phase == Battle.Phase.PREP:
		select(u)  # (in battle the unit that spends the use stays selected)
	if u == who:
		return
	var spent := battle.prepare(who, k)
	if spent != &"":
		_log("%s %s %s" % [_tag(who), Prep.USES[spent].verb, _tag(u) if u else _seen_as(who, c)])
	elif battle.studied.get(command.faction(), {}).has(k):
		_say("Already studied")
	else:
		_say("No studies left")
	_mark()


func end_turn() -> void:
	if not my_turn():
		return
	if _my_interrupt():
		battle.end_interrupt()  # passes the free action: the interrupted turn resumes
		_say("")
		_mark()
		return
	if clock_on and clock > 0.0:
		Feedback.fire(&"turn_end")  # the player ended it (out of time sounds its own)
	clock_on = false
	_half_bake()  # a cast stuck and partly filled resolves as it is (R6)
	if not my_turn():
		return
	spellbook.hide()
	_act_alone(command.faction(), command.idle())


# --- Auto-end: a turn nobody can give another order in ends by itself

# No unit of the player's side can take an order now (all tapped, out of caps, held...) or do anything with the AP it has left (nothing on its
# bar it can pay for, no step it can walk): nothing is left to click but End turn.
func nothing_to_order() -> bool:
	return my_turn() and not battle.interrupter and (not battle.can_act(command.faction()) or battle.members(command.faction()).all(func(u: Unit) -> bool: return not could_spend(u)))


# Whether u takes an order and has something to spend its AP on: a skill it can pay for, or a step it can walk (a walk that would reach a tile).
func could_spend(u: Unit) -> bool:
	if not command.can_order(u):
		return false
	for s in u.actives:
		if command.may_use(u, s) and u.can_afford(s) and not (u.rest_tapped(s) or u.rest_blocks(s)):
			return true
	if u.move_left() <= 0.0001:
		return false
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var c := u.cell + Vector2i(dx, dy)
			if (dx != 0 or dy != 0) and battle.on_map(c) and not battle.walk(u, c, true).path.is_empty():
				return true
	return false


# After an order (or as the turn opens, `lead` seconds on, once the turn change has shown), and with the Auto-end setting on, watched (a paced HUD):
# when nothing is left to order, "Ending turn..." counts down HudTuning.auto_end_delay, then the turn ends, as End turn does. Any key or click
# cancels it (_input()); the next order, if there is one, starts it again. Settings or Help open holds it.
func _check_auto_end(lead := 0.0) -> void:
	if not auto_end or pace <= 0.0 or _ending != 0 or not nothing_to_order():
		return
	_ending_seq += 1
	var id := _ending_seq
	_ending = id
	_mark()
	var left := HudTuning.current().auto_end_delay + lead
	while left > 0.0 and _ending == id and is_inside_tree():
		await get_tree().process_frame
		if not _panel_open():
			left -= get_process_delta_time() * speed()
	if _ending != id or not is_inside_tree():
		return
	_ending = 0
	if nothing_to_order():
		end_turn()
	_mark()


func _cancel_auto_end() -> void:
	if _ending != 0:
		_ending = 0
		_mark()


# The player's time to act a turn, in seconds: its wisdom plus half its intelligence.
func turn_seconds() -> float:
	return command.leader.stat(&"wisdom") + floorf(command.leader.stat(&"intelligence") / 2.0)


# The turn clock ticks while it's the player's turn - but not while Settings is open, nor unwatched
# (pace 0: tests) - and ends the turn when it runs out. Shown top middle; its last seconds tick and tint the panels (ClockFeedback).
func _tick_clock(delta: float) -> void:
	var on := turn_clock and pace > 0.0 and clock_on and my_turn()  # not before _on_turn() sets it: turns change deferred
	clock_label.visible = on
	if not on:
		clock_fx.update(0.0, false, false, clock_label)
		return
	var paused := settings.visible or help.visible
	if not (paused or resolving):
		clock = maxf(clock - delta, 0.0)
	var shown := minf(clock, turn_seconds())
	clock_label.text = "%ds" % ceilf(shown)  # seconds: a bare number reads as a score
	clock_fx.update(shown, true, paused, clock_label)
	if clock <= 0.0:
		_log("[color=#6b7180]Out of time[/color]")
		end_turn()


# A step of the player's side was logged (Journal.logged): it took the clock's run since the last one (entry.took), which Mindpalace gives a
# share of back if it is taken back (_on_rewound()).
func _keep_xp(e: Dictionary) -> void:
	_xp_before.append([e, _xp_won.duplicate(true)])
	if _xp_before.size() > 24:
		_xp_before.pop_front()


func _stamp(e: Dictionary) -> void:
	if e.get("by", "") != "" and selected and e.by == String(selected.name):
		fill.clear()  # an order of its own (a walk...) lets go of what was stuck; the charge stays
	if not clock_on:
		return
	clock = maxf(clock - turn_timer.order(), 0.0)  # up to the input that gave it; its resolution and the frame drawing it aren't the player's (TurnClock)
	e.took = maxf(_clock_at - clock, 0.0)
	_clock_at = clock


# A step was taken back (Journal.undone: Mindpalace's skill or key): the board as it was. What the player had armed or picked, and every
# unit's bars, are drawn again.
func _on_undone(e: Dictionary) -> void:
	for i in range(_xp_before.size() - 1, -1, -1):
		if is_same(_xp_before[i][0], e):
			_xp_won = _xp_before[i][1]  # the XP the undone action credited is taken back with it
			_xp_before.resize(i)
			break
	if over.visible and battle.phase != Battle.Phase.OVER:
		_close_over()  # the blow that ended the battle was taken back: play goes on
	picked.clear()
	aim = false
	prep_aim = false
	_touch_all = true
	_rebuild_bar()
	_replan()
	_mark()


# The clock gets back its share of the time the step took (Mindpalace.share()), no more than a turn's worth.
func _on_rewound(u: Unit, e: Dictionary, share: float) -> void:
	if clock_on and _directs(u):
		clock = maxf(clock, minf(clock + e.get("took", 0.0) * share, turn_seconds()))
	_clock_at = clock


# The undo key: the last step taken back, if the unit that made it has an undo (Mindpalace).
func undo_key() -> bool:
	var u := battle.journal.undoer()
	return my_turn() and u != null and _directs(u) and battle.mind.rewind(u)


func my_turn() -> bool:
	if battle.interrupter and battle.phase == Battle.Phase.TURNS:
		return _my_interrupt()  # only the interrupter acts: the player's turn while it's theirs
	return not busy and battle.phase == Battle.Phase.TURNS and command.leader.is_alive() \
			and battle.turn == command.faction() and not autopilot()


# The unit acting out of turn (Battle.interrupter: Final Act) is the player's to direct: the leader or
# its party, whoever's turn it is. Others' interrupts their AI takes (AI.interrupt()).
func _my_interrupt() -> bool:
	return battle.interrupter != null and _directs(battle.interrupter)


# Whether the player picks u's interrupt (Battle.directed): its own unit, while it isn't on autopilot.
func _directs(u: Unit) -> bool:
	return command.ours(u) and not autopilot()


# --- One beat: a cause's follow-up blows

# An interrupt opened. One a passive's reaction granted that no one picks - Pack Hunt's and Opportunist's aimed blows, a foe's Final Act - is part
# of its cause's beat: no "acts out of turn" line each; what each does is held (_log()) and shown as one line when the beat ends (_beat_end()),
# the view framed on its target once (beat_framed). The rest (a person's own pick) read as they always did.
func _on_interrupt_began(u: Unit) -> void:
	var c := battle.interrupt_cause
	if c.is_empty() or not (c.aimed or not _directs(u)):
		_log("%s acts out of turn" % _tag(u))
		return
	if _beat.is_empty() or _beat.by != c.by or _beat.skill != c.skill:
		_beat_flush()
		_beat = {by = c.by, skill = c.skill, lines = [], framed = false}


# A packmate's free step toward the foe (Battle.close_in(), after interrupt_began) is part of the beat it follows in: a "follows" in its line, before its blow.
func _on_beat_walk(u: Unit, _from: Vector2i, path: Array[Vector2i]) -> void:
	if not _beat.is_empty() and u == battle.interrupter and not path.is_empty():
		_log("%s follows" % _tag(u))


# An interrupt ended: the beat goes on if the next one in line has the same cause, else it is shown.
func _beat_end() -> void:
	var next := battle.queued_cause()
	if not _beat.is_empty() and (next.is_empty() or next.get("by") != _beat.by or next.get("skill") != _beat.skill):
		_beat_flush()


# The beat's one line: "↳ Wolf Strike I → Foe -3 · Wolf Strike I → Foe -4".
func _beat_flush() -> void:
	if _beat.is_empty():
		return
	var lines: Array = _beat.lines
	_beat = {}
	beat_hold = false
	if not lines.is_empty():
		_log("↳ " + " · ".join(lines))


# An interrupt opened (Battle.interrupt_began) for the player's own unit: they pick the free action (a
# skill, or End turn to pass). The AI picks for the rest, in Battle itself. The turn it interrupted resumes after.
func _on_interrupt(u: Unit) -> void:
	if battle.interrupter != u:
		return  # stale: already done
	if _my_interrupt():
		select(u)
		if overlay:
			_float_text(u, "Free action", GOLD)  # End turn reads Pass meanwhile (_refresh_buttons())


# Units on the player's side: everything about them is known.
func known(u: Unit) -> bool:
	return u.faction == command.faction()


# Units the player gives orders to as its own: its side's, and a traitor posing in its party (whose
# insides the player still only knows as it reads them).
func hand(u: Unit) -> bool:
	return known(u) or command.ours(u)


# A skill with choices (Behaviour.choices(): Theseus's paths, Elemental Strike's elements): the pick, then a tile
# skill aims, any other casts on u at once.
func _pick_choice(u: Unit, s: Skill) -> void:
	var picks := []
	for o in battle.choices_of(u, s):
		picks.append([o, func() -> void:
			chose = o
			if s.on_tile():
				aim = true
			elif battle.cast(u, s, u, false, [], o):
				_done(u)
			else:
				_say("%s doesn't take" % s.name)
			_replan()
			_mark()])
	_choose(s.name, picks)


# A skill that gives strategies (Behaviour.strategies(): Order, Compel, Marshal): the picker lists what it offers, built from the strategy data
# (Strategy.name and text), up to as many as it takes (Behaviour.chooses()), none for each unit's squad to say; then it aims, the units to order
# picked by click (picking()), and its key again casts with them (Cast.chose: the ids, "auto" for none picked).
func _pick_strategies(u: Unit, s: Skill) -> PanelContainer:
	var options := battle.strategies_of(u, s)
	var most := mini(battle.chooses_of(u, s), options.size())
	var panel := PanelContainer.new()
	panel.name = "Strategies"
	panel.add_to_group(POPUP)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	var row := HBoxContainer.new()
	var head := Label.new()
	head.theme_type_variation = &"Title"
	head.text = s.name
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(head)
	var count := Label.new()  # chosen of the most it takes (none: each squad decides, as Help says)
	count.theme_type_variation = &"Chip"
	row.add_child(count)
	col.add_child(row)
	var boxes: Array[Button] = []
	var tick := func() -> void:
		var n := boxes.filter(func(x: Button) -> bool: return x.button_pressed).size()
		count.text = "%d/%d" % [n, most]
		for x in boxes:
			x.disabled = n >= most and not x.button_pressed
	for o in options:
		var b := Button.new()
		b.text = o.name
		b.toggle_mode = true
		b.toggled.connect(func(_on: bool) -> void: tick.call())
		boxes.append(b)
		col.add_child(b)
		var what := Label.new()  # what the word means, on screen: Blitz and Haunt say little to choose by
		what.theme_type_variation = &"Muted"
		what.text = o.text
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.custom_minimum_size.x = 110
		col.add_child(what)
	tick.call()
	var go := Button.new()
	go.text = "Order"
	go.pressed.connect(func() -> void:
		var ids: Array[String] = []
		for i in boxes.size():
			if boxes[i].button_pressed:
				ids.append(String(options[i].id()))
		chose = ",".join(ids) if not ids.is_empty() else "auto"
		aim = true
		panel.queue_free()
		_replan()
		_mark())
	col.add_child(go)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(panel.queue_free)
	col.add_child(cancel)
	panel.add_child(col)
	settings.get_parent().add_child(panel)
	panel.reset_size()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	return panel


# A small themed choice panel in the HUD (a popup window would miss its theme and scale): a title, a
# button per [label, callable] - picking runs it and closes the panel - and Cancel.
func _choose(title: String, picks: Array) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Choice"
	panel.add_to_group(POPUP)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	var head := Label.new()
	head.theme_type_variation = &"Title"
	head.text = title
	col.add_child(head)
	for pick in picks:
		var b := Button.new()
		b.text = pick[0]
		var act: Callable = pick[1]
		b.pressed.connect(func() -> void:
			panel.queue_free()
			act.call())
		col.add_child(b)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(panel.queue_free)
	col.add_child(cancel)
	panel.add_child(col)
	settings.get_parent().add_child(panel)
	panel.reset_size()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	return panel


# The player's own unit is down (or gone): its side plays itself until the battle ends or the
# player gets back up (a heart, a Red Spinel Ring). Or Disturbed: no one is at the helm, and the same
# holds while it lasts (Unit.disturbed()).
func autopilot() -> bool:
	return (command != null and command.autoed(command.leader)) or (battle.player != null and (not is_instance_valid(battle.player) or not battle.player.is_alive() or battle.player.disturbed()))


# Someone on the player's side still standing: the leader if it can be.
func observer() -> Unit:
	if command.leader.is_alive():
		return command.leader
	var allies := battle.members(command.faction())
	return allies[0] if allies else null


# The player is commanding a unit: one of its side, selected, on its side's turn (taking an order
# right now or not, so the view holds steady as orders are spent).
func commanding() -> bool:
	return selected != null and is_instance_valid(selected) and selected.is_alive() and known(selected) \
			and battle.phase == Battle.Phase.TURNS and battle.turn == command.faction() and not autopilot()


# Whose eyes the player sees through: the unit it commands, else observer() (the leader if it can be).
func eyes() -> Unit:
	return selected if commanding() else observer()


# What the player's side makes out about a unit: what the player sees - through the unit it commands,
# else its leader, else whoever of its side is still standing (eyes()). The viewer's own card reads as
# the leader sees it. Others' sight reaches it only through skills that share what they make out
# (Coordinate: Battle.read()). The observer itself, and with no one left to look, nothing.
func view(u: Unit) -> Read:
	if _views != null and _views.has(u):
		return _views[u]
	var r := _view(u)
	if _views != null:
		_views[u] = r
	return r


var _views: Variant = null  # unit -> its view(), while a _refresh() runs: each unit is read once a refresh, not once per readout (w67: 114 -> 45 ms a refresh with 46 units)


func _view(u: Unit) -> Read:
	var o := eyes()
	if o == u:
		o = observer()
	if o == null or o == u:
		var none := Read.new()
		none.net = -4
		return none if o == null else battle.read(o, u)
	var r := battle.read(o, u)
	var pings := battle.pinged(o.faction)
	if not r.located() and pings.has(u):
		r.cell = pings[u]  # sensed there, though it's since moved on (Clairvoyance): drawn where it was
		r.concealed = true
	return r


func tile_view(c: Vector2i) -> Read:
	var o := eyes()
	return battle.read(o, c) if o else Read.new()


# How the player's side judges a tile: &"bad" (a known trap, or known to be detrimental), &"unsure"
# (not made out, or something may be lurking there), or &"safe" (most ground: neutral, or beneficial).
# `r`: its tile_view(), if already read.
func ground(c: Vector2i, r: Read = null) -> StringName:
	if r == null:
		r = tile_view(c)
	if r.trap == true or (r.worth != null and r.worth < 0):
		return &"bad"
	if r.net < 0 or r.hint or c in dubious:
		return &"unsure"
	return &"safe"


# The unit at c, if the player's side can make out that something's there.
func unit_seen(c: Vector2i) -> Unit:
	var u := battle.unit_at(c)
	return u if u and (known(u) or view(u).cell == c) else null


# Asleep, as far as the player can tell (another side's sleep shows only to a close look).
func sleeping(u: Unit) -> bool:
	return u.asleep() if known(u) else view(u).effects.any(func(e: Effect): return e.stat == "sleep")


# A unit the player would attack by clicking it: not on their side, nor reading as a friend.
func foe(u: Unit) -> bool:
	return u != null and not known(u) and view(u).faction != command.faction()


# Units the armed skill could be used on, as far as the player can tell.
func targets() -> Array[Unit]:
	var out: Array[Unit] = []
	if selected and armed and not armed.on_tile() and not (busy and pace > 0.0):  # (none while others act: nothing to aim, w68: 6 ms a refresh)
		for t: Unit in battle.units.values():
			if unit_seen(t.cell) == t and why_not(selected, armed, t) == "":
				out.append(t)
	return out


# Why using s on target (a Unit, or a cell for area skills) wouldn't work, as far as the player can
# tell; "" if it looks like it would.
func why_not(u: Unit, s: Skill, target: Variant) -> String:
	if u.rest_tapped(s):
		return "%s takes a rested unit: it has moved or acted" % s.name
	if u.rest_blocks(s):
		return "Committed to resting this turn"
	if target is Unit:
		if not target.is_alive():
			return "Already fallen"
		if (s.on_self(u) or s.auto) and target != u:
			return "%s is used on oneself" % s.name if s.on_self(u) else "%s is used at once, on whoever is nearest" % s.name
		var ally: bool = target.faction == u.faction if known(target) else _reads_as_ally(target)
		if ally and not s.for_allies():
			return "%s is for foes" % s.name
		if not ally and not s.for_foes():
			return "%s is for allies" % s.name
		for b: Behaviour in s.behaviours:  # the same filter Battle.cast() makes (Resuscitate: only the Downed)
			if not b.fits(battle, u, target):
				return b.unfit()
		if not battle.in_reach(u, s, target):
			return "Out of reach"
	elif target is Vector2i and s.channel and u.channel and u.channel.skill == s:
		if target not in battle.strike_tiles(u):
			return "Out of the channel's reach: %d tile%s from where it was cast" % [u.channel.turns, Prep.s(u.channel.turns)]
		return "" if u.can_strike(s) else "Not enough to strike: %s AP, %d Energy" % [Skill.num(u.strike_ap(s)), u.strike_cost(s)]
	elif target is Vector2i:
		var span := battle.area_reach(u, s) if s.on_tile() else battle.skill_range(u, s)
		if not battle.on_map(target) or Vector2(u.cell).distance_to(Vector2(target)) > span + 0.0001:
			return "Out of reach"
		if s.lays and (unit_seen(target) or tile_view(target).trap == true):
			return "Can't set a trap there"
	else:
		return "Pick a unit"
	var at: Unit = target if target is Unit else (unit_seen(target) if target is Vector2i else null)  # whom to ask for a cut
	return _short(u, s) if not battle.can_afford(u, s, at) else ""


# --- Acting

# What a click on c means, worked out once: the overlay draws it (hovered, plan, charge), the tooltip
# words it, click() runs it (_run()). {kind, cell, unit (who acts), skill, target (a Unit, or the cell
# for an area skill), dest (where it walks first: its own cell if nowhere), walk (Battle.walk() there,
# expected, or {}), ready (the skill should be usable from dest), why (a refusal's reason), alt}.
# Kinds: none, study (preparation), walk, use (walk to dest, then use skill on target: on itself for a
# self skill), strike_at (walk, then strike at the tile whatever's there), command_walk (the leader walks
# into order range of an ally), rest / continue (a channel) / done (it already acted): itself, ending
# only its own turn; select, let_go, refuse.
func intent(c: Vector2i, force := false, inspect := false, alt := false) -> Dictionary:
	var me := selected
	var it := {kind = &"none", cell = c, unit = me, skill = null, target = null, dest = me.cell if me else NOWHERE, walk = {}, ready = false, why = "", alt = alt, fall = force}
	if c == NOWHERE:
		return it
	if battle.phase == Battle.Phase.PREP:
		it.kind = &"study"
		return it
	var t := unit_seen(c)
	var s := armed
	var mine := _orders(me)
	if mine and prep_aim and prep_left(me) > 0:  # the Prep button: the click spends a use on what is there
		it.kind = &"prep"
		return it
	if mine and aiming() and _slot_usable(me, slot):  # an area or trap skill: the tile
		it.skill = s
		it.target = c
		var why_tile := why_not(me, s, c)
		if why_tile == "Out of reach":
			return _refusal(it, why_tile)
		it.kind = &"use"
		it.ready = true
		it.why = why_tile
		return it
	if mine and t == me and self_skill(me, s) and _slot_usable(me, slot):  # a self skill selected: used on itself
		it.kind = &"use"
		it.skill = s
		it.target = me
		it.why = why_not(me, s, me)
		it.ready = it.why == ""
		return it
	if mine and picking() and pickable(me, t) and not force and _slot_usable(me, slot):  # a foe toggled in or out of the picks
		it.kind = &"pick"
		it.skill = s
		it.target = t
		return it
	if mine and force and not (t and known(t)):  # Unrestricted Targeting: strike at the tile, whatever seems to be there
		var p := s if s and s.for_foes() and not s.on_tile() and not self_skill(me, s) else _primary(me)
		if p:
			it.skill = p
			it.target = c
			return _walk_to(it, &"strike_at", _approach(me, p, c).dest, true)
	if mine and t and s and _slot_usable(me, slot) and not s.on_tile() and not self_skill(me, s) and t != me and not (inspect and foe(t)):
		var why := why_not(me, s, t)
		if why == "" or why == "Out of reach":  # the selected skill is for it
			return _use_intent(it, s, t, force)
	if mine and t and not inspect and foe(t):
		var p := _primary(me)
		if p:
			return _use_intent(it, p, t, force)
	if mine and t == me:  # itself: rest, keep a channel going, or (having acted) stand down for the turn
		it.target = me
		it.kind = (&"continue" if me.channel else &"rest") if me.idle() else &"done"
		return it
	if mine and t and me == command.leader and known(t) and command.could_order(t) and not command.in_range(t):
		var w := _into_command(t)  # an ally out of reach of orders: the leader's walk into range of it
		if w.dest != me.cell and w.sure:
			it.target = t
			return _walk_to(it, &"command_walk", w.dest, true)
	if t:
		it.kind = &"select"
		it.target = t
		return it
	if me and hand(me) and battle.turn == command.faction():
		if not mine:
			return _refusal(it, _why_no_orders(me))
		if c == me.cell:
			return it
		it.kind = &"walk"
		it.dest = c
		it.walk = battle.walk(me, c, true)
		return it
	it.kind = &"let_go"
	return it


# Using s on t: from here; after a walk it can count on into reach; refused when only a walk it can't
# count on gets there (unsure: a click refuses, a forced one (Unrestricted Targeting) walks it anyway); or, out of reach this
# turn, a walk as close as it gets (not ready).
func _use_intent(it: Dictionary, s: Skill, t: Unit, force := false) -> Dictionary:
	var me: Unit = it.unit
	it.skill = s
	it.target = t
	var why := why_not(me, s, t)
	if why != "Out of reach":
		it.kind = &"use"
		it.ready = why == ""
		it.why = why
		return it
	var a := _approach(me, s, t.cell, true)
	if a.ready:
		return _walk_to(it, &"use", a.dest, true)
	a = _approach(me, s, t.cell)
	if a.ready:
		it.unsure = true  # only a walk it can't count on gets there: a click doesn't walk
		if force:
			return _walk_to(it, &"use", a.dest, true)
		return _refusal(it, why)
	it.why = why
	return _walk_to(it, &"use", a.dest, false)


# Whether u thinks about hazards at all (Battle.foresight_allowance(): its int mod and its foresight stat). Below 0 it doesn't
# even know what it doesn't know (drain(): no "?").
func foresight_allowance(u: Unit) -> int:
	return battle.foresight_allowance(u)


# How many hazard estimates it has left this turn: its move guesses (Prediction.budget(): wis and dex mods) and its foresight stat,
# less the walks it acted on (Prediction: one each). Past 0 the player's estimates still show, blurrier (Prediction.spread()).
func foresight(u: Unit) -> int:
	return battle.prediction.left(u, Prediction.MOVE, roundi(u.stat(&"foresight")))


# The key of u's guess at a walk ending at c (acting on it spends one, once).
static func _walk_key(u: Unit, c: Vector2i) -> Array:
	return [u.cell, c]


# What stepping onto c would cost u that the player's side can foresee, by pool (&"hp", &"ap"): the
# one estimate behind drain()'s forecast, Battle.hazard() read through tile_view(c) - known traps and
# their wounds over their length, known ground's afflicts (and at_end, if `ends`: the walk ends there), fire, its own per_tile tolls (the nth tile of a walk; Meander passes traps and afflicts by). {}: nothing foreseen.
func hazard(u: Unit, c: Vector2i, nth := 0, ends := false) -> Dictionary:
	return battle.hazard(u, c, tile_view(c), nth, ends)


# What carrying out an intent would consume, as the unit expects it - the "will consume" signal, drawn
# as a draining segment on its own bars and card rows, and as pips for AP and movement on the map:
# {move, ap, hp, energy, <Reserve>: amount;
# unsure: [keys whose cost it can't foresee: a flashing "?" after the number]; estimated: true when a
# hazard estimate went into it (acting on it spends foresight()); read: {pool: Prediction.read() of that
# estimate: its range, blurrier the further past its guesses}}. The walk's movement and the skill's
# AP and cost (after exhaustion) always show; what known hazards on the way would do (hazard()) is an
# estimate: their average on whatever pools they take, blurred (the player has no hard cap on estimates:
# past foresight() they are only less sure); below 0, nothing - the walk looks safe.
func drain(it: Dictionary) -> Dictionary:
	var d := {}
	var u: Unit = it.get("unit")
	if not u or not _orders(u) or it.get("kind") not in [&"walk", &"use", &"strike_at", &"command_walk"]:
		return d
	var modesty := Perception.skew(u, &"cost", Perception.SELF)  # a Modest unit reports the AP it will spend as more than it is
	var w: Dictionary = it.get("walk", {})
	if not w.is_empty() and not w.path.is_empty():
		d[&"move"] = w.costs.reduce(func(sum, x): return sum + x, 0.0) * modesty
		if foresight_allowance(u) >= 0:  # below 0 it plans as if the way were safe
			var guessed := {}  # what the hazards on the way come to, by pool
			for i in w.path.size():
				var owed := hazard(u, w.path[i], i + 1, i == w.path.size() - 1)  # (the nth tile: its own per_tile tolls, and Meander's passing by; the last: what ending a turn there puts on it)
				for key in owed:
					guessed[key] = guessed.get(key, 0.0) + owed[key]
			if not guessed.is_empty():  # no hard cap for the player: past its guesses the estimate only blurs (Prediction.read())
				var gkey := _walk_key(u, w.path[-1])
				var extra := roundi(u.stat(&"foresight"))
				if _confirmed(u, Prediction.MOVE, gkey, extra, false):  # (a new path waits out its hover confirm: until then the cost reads "?")
					var over := battle.prediction.over_for(u, Prediction.MOVE, gkey, extra)
					d[&"read"] = {}
					for key in guessed:
						d[key] = d.get(key, 0.0) + guessed[key]
						d[&"read"][key] = Prediction.read(u, guessed[key], guessed[key], 1.0, over)
					d.estimated = true
				else:
					d[&"unsure"] = guessed.keys()
	var s: Skill = it.get("skill")
	if s and (it.ready or it.kind == &"strike_at"):
		var t: Variant = it.get("target")
		var rb := battle.rebate(u, s, t, foe(t)) if t is Unit and t != u and it.kind == &"use" else Vector2.ZERO  # the price a behaviour cuts (sure), or gives back on a hit
		var fund: Variant = u.funding(s, rb.x)
		d[&"ap"] = d.get(&"ap", 0.0) + u.ap_cost(s, fund, rb.x) * modesty
		var cost := u.cost_from(s, fund, rb.x)
		var key: Variant = fund if fund is Reserve else &"energy"
		if cost:
			d[key] = d.get(key, 0.0) + cost
		if rb.y > 0.0:  # "on hit: -N" beside each number
			d[&"on_hit"] = {&"ap": u.ap_cost(s, fund, rb.x) * rb.y * modesty}
			if cost:
				d[&"on_hit"][key] = floori(cost * rb.y + 0.0001)
				if t is Unit:  # what it may cost is a range: the whole price, or less when the blow lands (its chance: the other variance)
					var rd := Prediction.read(u, cost - d[&"on_hit"][key], cost, Battle.hit_chance(u, s, t, battle, view(t).believed(), u), battle.prediction.over_for(u, Prediction.kind_of(s), Prediction.attack_key(u, s, t)))
					rd.phi = minf(rd.phi, cost)
					d.get_or_add(&"read", {})[key] = rd
	return d


# The span of HP the hovered attack would take off its target when a hit lands, if the player's side
# can make out its HP: {unit, lo, hi}; {} otherwise (an unknown HP keeps its read; no number is made up).
func _hurt(it: Dictionary) -> Dictionary:
	var t: Variant = it.get("target")
	var s: Skill = it.get("skill")
	var u: Unit = it.get("unit")
	if it.get("kind") != &"use" or not it.ready or not (t is Unit) or t == u or not s or not s.for_foes() or not foe(t):
		return {}
	if (not known(t) and view(t).hp == null) or not _guessed(it):
		return {}
	var d := Battle.damage_range(u, s, t, battle)  # as Battle.cast() deals it: through its modifiers
	var more := battle.foresee(u, s, t)  # what its behaviours add (Kick's trap), and say of what rides on it
	if more.has("taken"):
		d = {}  # a blow that takes Energy and reserves (siphon, drain) takes no HP: its note says what
	if d.is_empty() and more.is_empty():
		return {}
	var odds_p := Battle.hit_chance(u, s, t, battle, view(t).believed(), u) if s.attacks() or _contests(s) else 1.0
	var span := Prediction.read(u, d.get("lo", 0) + more.get("lo", 0), d.get("hi", 0) + more.get("hi", 0), odds_p, battle.prediction.over_for(u, Prediction.kind_of(s), Prediction.attack_key(u, s, t)), &"power")  # (what an Arrogant unit expects of its own blow)
	if more.has("taken"):
		span.taken = more.taken  # {lo, hi, siphon} off its Energy and reserves (F239): taken_split() says which pool, Overlay.taken_bands() and the unit card draw it
	span.merge({unit = t, notes = more.get("notes", [] as Array[String]), left = battle.prediction.left(u, Prediction.kind_of(s)), by = [u, Prediction.kind_of(s)]})
	return span



# What the hovered siphon (hurt.taken) would take off each of t's pools, by where Unit.siphon() takes it: Overcharge first (no bar), then
# Unit.siphon_order() (a drain, `energy` alone, takes Energy only): {&"energy" or a Reserve: Vector2(sure, most)} - the sure part and the
# most it might take, as Overlay's bands on the map bar and the unit card's row both read it. {} when the hover is no siphon on t.
func taken_split(t: Unit) -> Dictionary:
	var out := {}
	if hurt.is_empty() or hurt.unit != t or not hurt.has("taken"):
		return out
	var left := Vector2(hurt.taken.lo, hurt.taken.hi)
	if hurt.taken.get("siphon", true):
		left = (left - Vector2.ONE * float(t.overcharge)).max(Vector2.ZERO)
	for fund: Variant in (t.siphon_order() if hurt.taken.get("siphon", true) else [&"energy"]):
		if left.y <= 0.0:
			break
		var held := float(maxi(t.energy, 0) if fund is StringName else maxi(t.store(fund), 0))
		var off := Vector2(minf(held, left.x), minf(held, left.y))
		if off.y > 0.0:
			out[fund] = off
		left -= off
	return out


# Which side of its target the hovered attack would come from, when that isn't the front: {unit, side}.
# From where the attacker would stand (a plan walks first), by the target's facing; a ranged attack too.
func _aspect(it: Dictionary) -> Dictionary:
	var t: Variant = it.get("target")
	var s: Skill = it.get("skill")
	var u: Unit = it.get("unit")
	if it.get("kind") != &"use" or not it.ready or not (t is Unit) or t == u or not s or not (s.attacks() or _checked(s)) or not foe(t):
		return {}
	var side: StringName = t.side_of(it.get("dest", u.cell))
	return {} if side == &"front" else {unit = t, side = side}


# Whether the hovered intent forecasts an attack or a check on a foe (and so makes a guess): _hurt() and odds() read it.
func _predicts(it: Dictionary) -> bool:
	var t: Variant = it.get("target")
	var s: Skill = it.get("skill")
	return it.get("kind") == &"use" and t is Unit and t != it.get("unit") and s != null and foe(t) and (s.attacks() or _contests(s) or s.for_foes())


# Whether the unit has a guess at the hovered attack's forecast (Prediction): one a turn is spent per skill on a target where it
# stands. The player's side has no hard cap (soft): past its budget the forecast still shows, each guess blurrier (_hurt()'s span).
func _guessed(it: Dictionary) -> bool:
	var u: Unit = it.unit
	return _confirmed(u, Prediction.kind_of(it.skill), Prediction.attack_key(u, it.skill, it.target), 0, true)


# Whether the hover may read u's guess `key` of `kind`: one made already is free (re-checking an old tile, the same skill on the same
# target: the user, F148); a new one waits out Prediction.confirm() of the hover first, then is spent (soft: no hard cap for the player).
# Only a hover (_replan()) waits: a read for an action (drain() from _run) never does. `spend`: whether reading it spends the guess
# (an attack's forecast does; a walk's is spent when acted on, or when its hover confirms).
func _confirmed(u: Unit, kind: StringName, key: Variant, extra: int, spend := true) -> bool:
	var p := battle.prediction
	if p.known(u, kind, key):
		return true
	if not _gate:
		if spend:
			p.guess(u, kind, key, extra, true)
		return true
	var k := [u, kind, key]
	_waited[k] = true
	var w: Dictionary = _waits.get_or_add(k, {t = 0.0, need = p.confirm(u, kind, extra)})
	if w.t + 0.0001 < w.need:
		return false
	_waits.erase(k)
	p.guess(u, kind, key, extra, true)
	return true


# Time passes on the hover's confirms (_process(); a test calls it with a span): once one is held long enough, the forecast it was holding back shows.
func tick_confirm(delta: float) -> void:
	if _waits.is_empty():
		return
	var done := false
	for k in _waits:
		_waits[k].t += delta
		done = done or _waits[k].t + 0.0001 >= _waits[k].need
	if done:
		_replan()
	else:
		_show_ring()


# The confirm ring by the pointer: the longest wait's progress, once it is long enough to see (PredictionTuning.confirm_ring_from).
func _show_ring() -> void:
	var best: Dictionary = {}
	for w in _waits.values():
		if best.is_empty() or w.need > best.need:
			best = w
	confirm_ring.visible = not best.is_empty() and best.need >= PredictionTuning.current().confirm_ring_from and overlay.reticles.is_empty()  # (one wait: the reticle shows it)
	if confirm_ring.visible:
		confirm_ring.progress = best.t / best.need
		confirm_ring.position = _pointer() + Vector2(9, -16)


# How likely the hovered attack is to land, as the target's brackets show it: &"likely" (solid),
# &"even" (broken), &"unlikely" (faint), &"unknown" (its Defense can't be made out: wavering), or &""
# (not an attack roll). A skill whose check stands in place of the roll (a save, a drag) shows the chance
# it wins it (Battle.hit_chance(): the one check helper's odds).
func odds(it: Dictionary) -> StringName:
	var t: Variant = it.get("target")
	var s: Skill = it.get("skill")
	if it.get("kind") != &"use" or not (t is Unit) or not s or not (s.attacks() or _contests(s)) or not foe(t):
		return &""
	if not _defense_shows(t) or [it.unit, Prediction.kind_of(s), Prediction.attack_key(it.unit, s, t)] in _waits or not _guessed(it):  # (not while the hover is still confirming it: the overlay asks every frame)
		return &"unknown"
	var p := Battle.hit_chance(it.unit, s, t, battle, view(t).believed(), it.unit)
	p = Prediction.blur(it.unit, p, [it.unit.name, s.name, t.name, "odds"], battle.prediction.over_for(it.unit, Prediction.kind_of(s), Prediction.attack_key(it.unit, s, t)))  # as sure of the odds as of the HP (F179)
	return &"likely" if p >= 0.65 else (&"even" if p >= 0.35 else &"unlikely")


# The hovered plan's risk icon (Risk.gd: F287) and skull (CertainDeath: F288), as its unit reads them: {cell (where it shows), band, fail,
# severity, death}; {} for none. Failing a skill is missing (its chance as odds() reads it, through the unit's own blur), costing what it spent;
# a walk fails by the harm it expects on the way, as severe as that is against its HP. A unit with no positive wis mod sees no band (Risk.shows()),
# but any unit may believe it dies: the skull (the same belief and key as Battle.travel()'s gate, so what shows is what it will balk at).
# An attack whose Defense can't be made out keeps its wavering brackets and gets no band.
func risk_of(it: Dictionary, d: Dictionary) -> Dictionary:
	var u: Unit = it.get("unit")
	if not u or not _orders(u) or it.get("kind") not in [&"walk", &"use", &"strike_at", &"command_walk"]:
		return {}
	var w: Dictionary = it.get("walk", {})
	var path: Array = w.get("path", [])
	var harm := battle.death.walk_loss(u, path) if not path.is_empty() else 0.0
	var out := {cell = it.get("cell", path[-1] if not path.is_empty() else u.cell), death = not path.is_empty() and battle.death.believes(u, harm, harm, [u.name, u.cell, path[-1], "walk"])}
	var s: Skill = it.get("skill")
	var t: Variant = it.get("target")
	var success := 1.0 if harm <= 0.0 else 0.0
	var severity := Risk.harm(u, harm)
	var key: Array = [u.name, "walk", out.cell]
	var over := 0
	if s and (it.get("ready", false) or it.kind == &"strike_at"):
		success = 1.0
		severity = maxf(severity, Risk.spent(u, float(d.get(&"ap", 0.0)), float(d.get(&"energy", 0.0))))
		if t is Unit and t != u and foe(t) and (s.attacks() or _contests(s)):
			if not _defense_shows(t) or [u, Prediction.kind_of(s), Prediction.attack_key(u, s, t)] in _waits or not battle.prediction.known(u, Prediction.kind_of(s), Prediction.attack_key(u, s, t)):
				out.erase("band")
				return out if out.death else {}
			success = Battle.hit_chance(u, s, t, battle, view(t).believed(), u)
			key = [u.name, s.name, t.name, "odds"]
			over = battle.prediction.over_for(u, Prediction.kind_of(s), Prediction.attack_key(u, s, t))
	elif not s and path.is_empty():
		return {}
	out.merge(Risk.of(u, success, key, over, severity))
	return out if out.death or out.has("band") else {}


# Whether s rolls its declared check in place of an attack roll (Skill.check, not Sing's).
static func _checked(s: Skill) -> bool:
	return s.check != null and not s.check.suspicion


# Whether s rolls a check of its own on a foe that hit_chance() forecasts: a declared one, or a behaviour's (Level Down's, Death's).
static func _contests(s: Skill) -> bool:
	return s.contests()


# What the hovered investigated skill (Hide) would be seen through by, in %, to the foes the player can
# make out beside it (Battle.seen_odds()); -1 for none: not that skill, or no one to see through it.
func _seen(it: Dictionary, t: Unit) -> int:
	var s: Skill = it.get("skill")
	if it.get("kind") != &"use" or not s or not s.investigated() or t == null or foe(t):
		return -1
	var eyes: Array[Unit] = []
	eyes.assign(battle.watchers(t).filter(func(o: Unit): return unit_seen(o.cell) == o))
	return roundi(Battle.seen_odds(it.unit, s, t, eyes, battle) * 100.0) if not eyes.is_empty() else -1


# A refused order: the unit shakes and one word floats off it ("Too far", "Spent"); the full reason
# shows as the note (_say()).
func _refuse(u: Unit, why: String) -> void:
	_nag(why)
	if not why or not u:
		return
	var word := "No"
	for pair in [["reach", "Too far"], ["within", "Too far"], ["closer", "Too far"], ["Not enough", "Short"], ["movement", "Spent"], ["Asleep", "Asleep"],
			["Wait", "Wait"], ["Downed", "Down"], ["Held", "Held"], ["commands", "Spent"], ["order", "Spent"], ["Pick", "Pick"]]:
		if pair[0] in why:
			word = pair[1]
			break
	refused.emit(u, word)
	if overlay:
		_float_text(u, word, FOE)
	var tw := u.create_tween()
	var at := u.position
	for dx in [2.0, -2.0, 1.5, -1.0, 0.0]:
		tw.tween_property(u, "position:x", at.x + dx, 0.04)


func _refusal(it: Dictionary, why: String) -> Dictionary:
	it.kind = &"refuse"
	it.why = why
	return it


# The intent walks to dest first (none if it's already there), then does `kind`.
func _walk_to(it: Dictionary, kind: StringName, dest: Vector2i, ready: bool) -> Dictionary:
	it.kind = kind
	it.dest = dest
	it.ready = ready
	if dest != it.unit.cell:
		it.walk = battle.walk(it.unit, dest, true)
	return it


# Does what an intent says (click()).
func _run(it: Dictionary) -> void:
	var u: Unit = it.unit
	var s: Skill = it.skill
	if it.kind in [&"walk", &"use", &"strike_at", &"command_walk"] and drain(it).get("estimated", false):
		battle.prediction.guess(u, Prediction.MOVE, _walk_key(u, it.get("dest", u.cell)), roundi(u.stat(&"foresight")), true)  # it acted on a hazard estimate: one of its turn's guesses spent
	match it.kind:
		&"study":
			_study(it.cell, command.leader)
		&"prep":
			_study(it.cell, u)
			prep_aim = prep_aim and prep_left(u) > 0
		&"disarm":
			disarm()
		&"pick":
			_toggle_pick(u, it.target)
		&"refuse":
			_refuse(u, it.why)
		&"select":
			var t: Unit = it.target
			select(t)
			if uses_intents(t) and not intent_options(t).is_empty():
				_show_intents(t)  # a commander who can only direct it by intent: ATTACK / DEFEND / HELP
		&"let_go":
			select(null)
		&"walk":
			_move(u, it.cell)
		&"command_walk":
			_move(u, it.dest)
		&"rest", &"continue", &"done":
			command.lock(u)  # only this unit's turn ends
			_log("%s %s" % [_tag(u), {&"rest": "rests", &"continue": "keeps channeling", &"done": "stands down"}[it.kind]])
			_done(u, true)
		&"use", &"strike_at":
			var walked: bool = it.dest != u.cell
			if walked:
				_balked = null
				battle.travel(u, it.dest)
				if _balked == u:  # it balked at the walk (Certain Death): the rest of the action doesn't happen either
					_replan()
					return
				command.order(u)
			if it.kind == &"strike_at":
				_strike_at(u, s, it.cell, walked)
				return
			var target: Variant = it.cell if s.on_tile() else unit_seen(it.cell)
			var why := why_not(u, s, target)
			var took := false
			if why == "" or not walked:
				if s.on_tile():
					took = battle.cast_at(u, s, it.cell, not it.alt, chose, it.get("fall", false), _bake.duplicate())
				elif target != null:
					took = await _order_cast(u, s, target)
			if took:
				_done(u, walked)
				return
			_refuse(u, why if why else "%s doesn't take" % s.name)
			_replan()
			_mark()


# An order's cast of s by u on t (_run()): watched, over frames (Battle.cast_paced(): a frame may go between its steps, w87-cast-b-rest), the
# inputs pressed meanwhile held and given again after it; unwatched (pace 0: tests), whole. Whether it took.
func _order_cast(u: Unit, s: Skill, t: Unit) -> bool:
	var bake := _bake.duplicate()
	if pace <= 0.0 or not bake.is_empty():  # (a half-baked one too: the turn may be ending under it)
		return battle.cast(u, s, t, false, picked, chose, bake)
	resolving = true
	var took: bool = await battle.cast_paced(u, s, t, picked.duplicate(), chose)
	resolving = false
	var again := _held.duplicate()
	_held.clear()
	for e in again:
		Input.parse_input_event(e)
	return took


# --- Cast time (fill: CastFill; docs/plans/w89-cast-fill.md, cast-fill-feedback.md R1-R8)
# No extra input: selecting a skill sticks its own pick (_fill_start()) and it fills; a click or tap on a target sticks it, and one that brings
# the stuck count to the skill's limit commits (a one-target skill: any click on a valid target, replacing the pick); pressing the skill again
# commits (_fill_recast()). A commit before full is held and fires when every target is (_tick_fill()); with the half_bake stat it resolves
# at once at its charge. Right-click (or back) lets go of the last stuck target, then disarms; charge stays for the turn. The turn's end
# resolves a cast stuck and part-filled as it is (_half_bake()). The AI never fills.

# Whether the player's casts fill now: its turn, in battle, unless the suite turns it off (CastFillTuning.instant).
func _fill_on() -> bool:
	return not CastFillTuning.current().instant and is_instance_valid(battle) and battle.phase == Battle.Phase.TURNS and my_turn()


# How many targets a commit of s by u takes: its picks (Battle.picks_of()), else one.
func _fill_limit(u: Unit, s: Skill) -> int:
	return maxi(picks_of(u, s), 1)


static func _cell_of(x: Variant) -> Vector2i:
	return x if x is Vector2i else (x as Unit).cell


# s selected on u: its own pick stuck (provisional) and filling: a picking skill's defaults (Battle.defaults_of()), a self skill's caster,
# else the target quick cast would take (Suggestion.aim_for()), when it would take it.
func _fill_start(u: Unit, s: Skill) -> void:
	fill.aim(u, s, _fill_limit(u, s))
	fill.auto.clear()
	if picks_of(u, s) > 0:
		fill.auto.assign(battle.defaults_of(u, s))
	elif self_skill(u, s):
		fill.auto.append(u)
	else:
		var at: Variant = Suggestion.aim_for(battle, u, s, command)
		if at == null:
			return
		var was := aim
		aim = s.on_tile()
		var it := intent(at if at is Vector2i else (at as Unit).cell)
		aim = was
		if it.kind == &"use" and it.ready and it.skill == s:
			fill.auto.append(it.target)
	_show_reticles()


# A click's intent, with the fill on: a pick toggles a stuck target (the limit reached commits); a use sticks its target and commits
# (held until full); an invalid one says so (and _run() refuses as before). Whether it took the click.
func _fill_click(it: Dictionary, args: Array) -> bool:
	var u: Unit = it.unit
	var s: Skill = it.skill
	if it.kind == &"pick":
		fill.aim(u, s, _fill_limit(u, s))
		var was := picked.size()
		_toggle_pick(u, it.target)
		fill.auto.clear()
		fill.stuck.assign(picked)
		if picked.size() < was:
			overlay.reticle_cancel(_cell_of(it.target))
			fill_event.emit(&"cancelled", _fill_ctx({target = it.target}))
		elif picked.size() >= fill.limit:
			_fill_commit(false)
		_show_reticles()
		return true
	if it.kind != &"use":
		return false
	if not it.ready:
		fill_event.emit(&"invalid", {unit = u, skill = s, target = it.target, why = it.why})
		return false
	fill.aim(u, s, _fill_limit(u, s))
	if picks_of(u, s) == 0 or it.target != u:  # (a picking skill's caster clicked: what's stuck commits)
		fill.auto.clear()
		fill.stuck.clear()  # one target: the click's replaces the pick
		fill.stick(it.target)
	_fill_commit(false, args)
	return true


# The skill pressed again (its slot, key, or a pad's confirm on the unit): what's stuck (else its own pick) commits.
func _fill_recast(u: Unit, s: Skill) -> void:
	if fill.unit != u or fill.skill != s or not fill.active():
		_fill_start(u, s)
	if not fill.active():
		_refuse(u, "No target for %s" % s.name)
		return
	_fill_commit(true)


# A commit: fires now when every target is full (or, with the half_bake stat, all past the fail threshold: at its charge), else is held until.
func _fill_commit(quick: bool, args: Array = []) -> void:
	fill.commit = _fill_fire.bind(quick, args)
	var t := CastFillTuning.current()
	if fill.full() or (fill.unit.stat(&"half_bake") > 0.0 and fill.targets().all(func(x: Variant) -> bool: return fill.charge(x) >= t.fail_below)):
		_fill_fire(quick, args)
		return
	if not fill.held:
		fill.held = true
		fill_event.emit(&"held", _fill_ctx())
	_show_reticles()


# The commit goes out: whole when full; else half-baked, each target at its charge's impact (CastFill.impacts(), Battle.cast()'s charge),
# those under the threshold dropped; none left, it fizzles and nothing is paid (R5). quick: a press of the skill again (Exhaustion.quick).
# args: the click's [cell, force, inspect, alt], to aim it as clicked.
func _fill_fire(quick: bool, args: Array = []) -> void:
	var u := fill.unit
	var s := fill.skill
	if u == null or s == null or u != selected or not _orders(u):
		fill.clear()
		_show_reticles()
		return
	var targets := fill.targets()
	var pairs: Array = []
	if not fill.full():
		var imp := fill.impacts()
		if imp.is_empty():
			fill_event.emit(&"fizzled", _fill_ctx())
			_log("%s's %s fizzles" % [_tag(u), s.name])
			for x in targets:
				overlay.reticle_cancel(_cell_of(x))
			fill.clear()
			_show_reticles()
			return
		targets = imp.keys()
		for x in imp:
			pairs.append([x, imp[x]])
		fill_event.emit(&"half_baked", _fill_ctx({impacts = imp}))
	var it := _fill_intent(u, s, targets, args)
	fill_event.emit(&"committed", _fill_ctx())
	var colors := CastFill.colors(s)
	for x in targets:
		overlay.reticle_burst(_cell_of(x), colors)
	fill.clear()
	_show_reticles()
	_bake = pairs
	if quick:
		_quick_run(u, s, it)
	else:
		_run(it)
	_bake = []


# The intent a commit runs: a picking skill's on its caster with the targets as picks, a self skill's on its caster, a click's as clicked,
# else at its first target.
func _fill_intent(u: Unit, s: Skill, targets: Array, args: Array) -> Dictionary:
	if picks_of(u, s) > 0:
		picked.assign(targets.filter(func(x: Variant) -> bool: return x is Unit and x != u))
		return intent(u.cell)
	if self_skill(u, s):
		return intent(u.cell)
	if not args.is_empty():
		return intent(args[0], args[1], args[2], args[3])
	aim = s.on_tile()
	return intent(_cell_of(targets[0]))


# Right-click or back with something stuck: the last stuck target (else the pick) let go, its reticle shrinking; nothing left, disarmed.
func _fill_back() -> void:
	var was: Variant = fill.unstick()
	if was != null:
		overlay.reticle_cancel(_cell_of(was))
		fill_event.emit(&"cancelled", _fill_ctx({target = was}))
		if was is Unit:
			picked.erase(was)
	if not fill.active():
		disarm()
	_show_reticles()


# The turn ends (clock out, End turn, auto-end) under a cast stuck and part-filled: it resolves as it is (R6), a held click as clicked.
func _half_bake() -> void:
	if CastFillTuning.current().instant or not fill.active() or fill.unit != selected or not _orders(fill.unit):
		return
	if fill.targets().all(func(x: Variant) -> bool: return fill.charge(x) <= 0.0):
		fill.clear()  # nothing filled: nothing to bake
		return
	if fill.commit.is_valid():
		fill.commit.call()
	else:
		_fill_fire(false)


# Time passes on the fill (_process(); a test calls it with a span): the hovered valid target fills too while there's room, and a held
# commit fires once full. Paused with the clock (Settings, Help, a cast resolving).
func tick_fill(delta: float) -> void:
	if CastFillTuning.current().instant:
		return
	if not _fill_on() or selected == null:
		if not overlay.reticles.is_empty():
			overlay.reticles = []
		return
	if settings.visible or help.visible or resolving:
		return
	if fill.unit != null and fill.unit != selected:
		fill.clear()
	var it := hovered
	var h: Variant = null
	var k: StringName = it.get("kind", &"")
	if (k == &"pick" or (k == &"use" and it.get("ready", false))) and it.get("unit") == selected and it.get("skill") != null:
		var s: Skill = it.skill
		if not fill.active() and (fill.skill != s or fill.unit != selected):
			fill.aim(selected, s, _fill_limit(selected, s))
		if fill.skill == s and not (picks_of(selected, s) > 0 and it.target == selected):
			h = it.target
	fill.hover = h
	if fill.tick(delta) and fill.commit.is_valid():
		fill.commit.call()
	_show_reticles()


# The reticles Overlay draws (Overlay.reticles): each target filling or stuck, at its charge (for the hovered one, the forecast's wait
# too when it is longer: one wait), held, locked when full; a hovered target the skill can't take, invalid. ConfirmRing hides under them.
func _show_reticles() -> void:
	var out: Array = []
	if _fill_on() and fill.unit and fill.skill:
		var colors := CastFill.colors(fill.skill)
		var full_at := CastFillTuning.current().full_at
		var now := fill.filling()
		var seen := {}
		var all: Array = now + fill.targets() + ([fill.hover] if fill.hover != null else [])
		for x in all:
			var c := _cell_of(x)
			if seen.has(c):
				continue
			seen[c] = true
			var k := minf(fill.charge(x), _forecast_share(x))
			var st := &"locked" if k >= full_at else (&"held" if fill.held and x in fill.targets() else (&"filling" if x in now else &"hover"))
			out.append({cell = c, fill = k, colors = colors, state = st})
	var it := hovered
	if _fill_on() and it.get("kind") == &"use" and not it.get("ready", true) and it.get("target") != null:
		var c := _cell_of(it.target)
		if out.all(func(r: Dictionary) -> bool: return r.cell != c):
			out.append({cell = c, fill = 0.0, colors = [] as Array[Color], state = &"invalid"})
	if out != overlay.reticles:
		overlay.reticles = out
	if not out.is_empty() and confirm_ring.visible:
		confirm_ring.hide()


# How far the forecast's wait on unit x has run (_waits, Prediction.confirm()): 1 with none.
func _forecast_share(x: Variant) -> float:
	var k := 1.0
	if x is Unit:
		for w in _waits:
			if w[2] is Array and w[2].size() > 2 and w[2][2] == x:
				k = minf(k, _waits[w].t / maxf(_waits[w].need, 0.0001))
	return k


func _fill_ctx(extra := {}) -> Dictionary:
	var d := {unit = fill.unit, skill = fill.skill, targets = fill.targets(), stat = fill.skill.stat() if fill.skill else &""}
	d.merge(extra, true)
	return d


# A click on a foe while picking: in or out of the picks, no more than the skill takes.
func _toggle_pick(u: Unit, t: Unit) -> void:
	var mates := _ally_picks(u)
	var room := mates if not foe(t) else picks_of(u, armed) - mates  # allies and foes each up to their share
	if t in picked:
		picked.erase(t)
	elif picked.filter(func(x: Unit) -> bool: return foe(x) == foe(t)).size() >= room:
		_say("%s takes no more than %d %s" % [armed.name, room, "all%s" % ("y" if room == 1 else "ies") if not foe(t) else "foe" + Prep.s(room)] if mates > 0 else "%s takes no more than %d" % [armed.name, room])
		return
	else:
		picked.append(t)
	_replan()
	_mark()


# Strikes at a tile, whatever seems to be there (Battle.attempt).
func _strike_at(u: Unit, s: Skill, c: Vector2i, counted := false) -> void:
	match battle.attempt(u, s, c):
		&"hit":
			_done(u, counted)
		&"miss":
			_done(u, counted)
			_say("Nothing there")
		&"shattered":
			_done(u, counted)
		_:
			var why := why_not(u, s, c)
			_say(why if why else "Can't strike there")


# The persona panel's Done: Personify pays its AP and puts the picks forward.
func _on_personified(changes: Dictionary) -> void:
	var u: Unit = _personifying[0]
	if battle.personify(u, _personifying[1], changes):
		_done(u)
	else:
		_say("%s doesn't take" % _personifying[1].name)
	_update_tip()


# Ramut's Ire builds on a unit stalling the fight. Who it is shows only where the player can place it.
func _on_stalled(u: Unit, rank: int) -> void:
	var who := _tag(u) if known(u) or view(u).located() else "something"
	_log("%s %s --> %s" % [Battle.IRE.name, Skill.roman(rank), who])
	_mark()


# A held unit tries to break free of its holder's grip (Drown), where the player can make out either.
func _on_struggled(u: Unit, by: Unit, total: int, against: int) -> void:
	if not (known(u) or known(by) or view(u).located()):
		return
	_log("%s breaks free%s%s%s" % [_tag(u), _arrow(total > against), _tag(by), _rolls(total, against if known(by) else null)])
	_mark()


# Still held as its turn ends, it takes the grip.
func _on_gripped(u: Unit, by: Unit, dealt: int) -> void:
	if not (known(u) or known(by) or view(u).located()):
		return
	var a := battle.held_by(u)
	var grip := "%s %s" % [a.skill.name, Skill.roman(by.rank(a.skill))] if a and a.skill else "grip"
	_log("%s %s%s%s%s" % [_tag(by), grip, _arrow(true), _tag(u),  " " + amount_text("-", dealt, "#ff6b5e", _taken_rounded(u, dealt)) if _hp_shows(u) else ""])
	_mark()


# Suspicion is logged at its turns, not stack by stack: one of the player's units finds something odd
# about a unit or tile ("?": its first suspicion of it), sees through it ("!": what it took it for,
# then what it is), or watches a unit vanish before its eyes ("!?": it goes on taking it for its side).
func _on_discovered(by: Unit, of: Variant) -> void:
	if known(by):
		_log("%s [color=#%s]?[/color] %s" % [_tag(by), GOLD.to_html(false), _seen_as(by, of)])
		_mark()


# A Wary check passed (Battle.wary_passed): where the player's side sees it, a faint fading \\|/ over the noticer and a light
# yellow flash (25%) on it and each it alerted. A unit of the player's hidden from the noticer that still makes it out
# sees it flash yellow: it sensed something.
const WARY_LIGHT := Color("#fff3a0")
const WARY_YELLOW := Color("#ffd23a")


func _on_wary(u: Unit, alerted: Array[Unit]) -> void:
	if unit_seen(u.cell) == u:
		_float_text(u, "_\\|/_", WARY_LIGHT)
		for o in alerted:
			if unit_seen(o.cell) == o:
				overlay.flash(o, WARY_LIGHT)
		if known(u):
			_log("%s grows [color=#%s]Wary[/color]" % [_tag(u), WARY_LIGHT.to_html(false)])
	if not known(u) and battle.members(command.faction()).any(func(o: Unit): return battle.read(u, o).concealed and battle.read(o, u).located()):
		overlay.flash(u, WARY_YELLOW)


# A subtle skill (Battle.strained: Grievance) that strained units' ties: where the player's side follows it, _on_used() says so. Where
# it doesn't (none of the side that witnesses it passes the easy check), just a mood: "X seems uninterested" / "X and Y aren't
# getting along", and a mad emote over each it sees (Perception.EMOTE_MAD).
func _on_strained(caster: Unit, skill: Skill, units: Array[Unit]) -> void:
	if units.is_empty() or _understood(caster, skill, units[0]):
		return
	var names := units.map(func(u: Unit): return _tag(u))
	_log("%s seems uninterested" % names[0] if names.size() == 1 else "%s and %s aren't getting along" % [", ".join(names.slice(0, -1)), names[-1]])
	for u in units:
		if unit_seen(u.cell) == u:
			overlay.float_emote(u, Perception.EMOTE_MAD)


# u's bonds the leader makes out (Bonds.seen()), as the card and the sheet word them.
func _ties(u: Unit) -> Array:
	var out := []
	var by: Dictionary = {}  # rung -> names: one line per rung ("Gets on with Fighter, Paladin and Rogue."), not one per pair
	for p: Array in battle.bonds.seen(command.leader, u):
		by[p[1]] = by.get(p[1], []) + [_name(p[0])]
	for rung: int in by:
		var names: Array = by[rung]
		out.append(Bonds.line(rung, names[0] if names.size() == 1 else "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]))
	return out


# A unit failed its composure (Battle.anxious: Anxiety): where it is seen and the leader's senses catch such a thing (Perception.perceives), its squiggles and shake.
func _on_anxious(u: Unit, unease: float) -> void:
	if unit_seen(u.cell) == u and Perception.perceives(command.leader):
		overlay.float_anxiety(u, unease)


# A unit balked at a death it believes in (Battle.balked: CertainDeath.dares()): a skull floats off it where it is seen; no words.
func _on_balked(u: Unit) -> void:
	_balked = u
	if unit_seen(u.cell) == u:
		overlay.float_sign(u, skull_icon, "", Color.WHITE)


# A pair's bond moved a rung (Battle.bond_shifted): where the leader makes the bond out (Bonds.seen()), an emote over each of them seen.
func _on_bond_shifted(a: Unit, c: Unit, was: int, now: int) -> void:
	var word := Bonds.emote(was, now)
	if word == "" or not battle.bonds.seen(command.leader, a).any(func(p: Array): return p[0] == c):
		return
	for u in [a, c]:
		if unit_seen(u.cell) == u:
			overlay.float_emote(u, word)


func _on_unmasked(by: Unit, of: Variant, was: Read) -> void:
	if known(by):
		var then := (was.name if was.name else ("a %s" % was.looks if was.looks else "Something")) if of is Unit else \
				"%s at %d, %d" % [was.name if was.name else "The ground", of.x, of.y]
		var now := battle.read(by, of)
		var is_now := (now.name if now.name else "Something") if of is Unit else (("a " + now.name) if now.name else "something")
		_log("%s [color=#%s]![/color] %s is %s" % [_tag(by), FOE.to_html(false), then.replace("[", "[lb]"), is_now.replace("[", "[lb]")])
		_mark()


func _on_vanished(by: Unit, of: Unit, was: Read) -> void:
	if known(by):
		_log("%s [color=#%s]!?[/color] %s vanishes" % [_tag(by), SUSPICION.to_html(false), (was.name if was.name else "Something").replace("[", "[lb]")])
		_mark()


# One of the player's units walked into something it couldn't see (Battle.bumped): a recon level on it.
func _on_bumped(u: Unit, into: Unit) -> void:
	if known(u):
		_log("%s bumps into %s" % [_tag(u), _seen_as(u, into).to_lower() if battle.read(u, into).name else "something unseen"])
		_mark()


# A unit or tile as `by` knows it, for the log: "Precious Friend", "Grass at 3, 4".
func _seen_as(by: Unit, of: Variant) -> String:
	if of is Unit:
		return known_name(by, of).replace("[", "[lb]")
	var r := battle.read(by, of)
	return "%s at %d, %d" % [(r.name if r.name else "The ground").replace("[", "[lb]"), of.x, of.y]


# One of the player's units, under Haluca, sees an ally's tags straight again.
func _on_untangled(by: Unit, of: Unit, total: int, against: int) -> void:
	if known(by) and total >= against:
		_log("%s sees through Haluca%s%s%s" % [_tag(by), _arrow(true), _tag(of), _rolls(total, against)])
		_mark()


# A traitor posing in the player's party won't do as it's told (or acted on its own side's turn).
func _on_refused(u: Unit, leader: Unit) -> void:
	if leader == command.leader:
		_log("%s refuses %s" % [_tag(u), _tag(leader)])
		_mark()


# The order went through: the unit has acted, and whatever was armed is spent. counted: the order
# was already counted (a charge's walk, then its strike: one order).
func _done(u: Unit, counted := false) -> void:
	if not counted:
		command.order(u)
	aim = false
	picked.clear()
	chose = ""
	if not keep_slot:
		slot = 0
	_note = ""
	_replan()
	_mark()
	_hand_over(u)


# Pace (hand_over): a spent unit - one that can't take another order this turn - hands the focus to
# the next that can (next_able()). Only the selected one, on the player's turn; none left, it stays.
func _hand_over(u: Unit) -> void:
	_check_auto_end()
	if not hand_over or u != selected or not my_turn() or _orders(u):
		return
	var to := next_able(u)
	if to:
		select(to)


# The next unit after u (the side's order, as Tab walks it, wrapping) that can take an order: the
# first that hasn't had one this turn, else the first that can still act.
func next_able(u: Unit) -> Unit:
	var side := battle.members(command.faction())
	var at := side.find(u)
	var any: Unit = null
	for k in range(1, side.size() + 1):
		var v := side[(at + k) % side.size()]
		if v == u or not _orders(v):
			continue
		if v not in command.ordered:
			return v
		if not any:
			any = v
	return any


# The skill a click on a foe uses: the first attack from the selected slot rightward, wrapping around,
# that the unit may be told to use and can make out.
func _primary(u: Unit) -> Skill:
	var n := u.hotbar.size() + band(u).size()  # the band's too: a free lend can be the attack (Hobnail Boots' Kick)
	var from := slot if u == selected else 0
	for k in n:
		var i := (from + k) % n
		var s := _skill_in(u, i)
		if s and s.for_foes() and not s.on_tile() and not self_skill(u, s) and _slot_usable(u, i):
			return s
	return null


# Whether u may use the active skill in slot i now, as far as the bar goes: the slot's open to it (on
# the leader's orders), works (clover), and the skill isn't disabled and can be made out.
func _slot_usable(u: Unit, i: int) -> bool:
	var s := _skill_in(u, i)
	return s != null and not s.passive and _open(u, i) and _works(u, i) and s not in u.disabled \
			and skill_sense(u, s, view(u) if u != command.leader else null) > 0


# Where u would walk to use s on whatever is at c: the cheapest tile it expects to reach that has c
# in reach and leaves the AP to use s; failing that, the reachable tile nearest c. Its own tile if
# it's already in reach. {dest, ready}: ready says s should be usable from dest. sure: only by a walk
# it can count on (_sure_walk()).
func _approach(u: Unit, s: Skill, c: Vector2i, sure := false) -> Dictionary:
	var span := battle.skill_range(u, s, unit_seen(c))
	var near := func(at: Vector2i) -> bool: return Vector2(at).distance_to(Vector2(c)) <= span + 0.0001
	var whom := unit_seen(c)  # who may grant a cut on its price
	if near.call(u.cell):
		return {dest = u.cell, ready = battle.can_afford(u, s, whom)}
	_find_reach()
	var best := u.cell
	var best_cost := INF
	var closest := u.cell
	for at in reach:
		if near.call(at) and battle.can_afford(u, s, whom, reach[at]) and reach[at] < best_cost and (not sure or _sure_walk(u, _ways[at])):
			best = at
			best_cost = reach[at]
		var d := Vector2(at).distance_to(Vector2(c))
		if d < Vector2(closest).distance_to(Vector2(c)) - 0.0001:
			closest = at
	return {dest = best, ready = true} if best_cost < INF else {dest = closest, ready = false}


func _move(u: Unit, c: Vector2i) -> void:
	if c == u.cell:
		return
	if u != command.leader and not command.fine(u):
		_refuse(u, "%s can't tell %s where to go (%s): only the basic commands past its bar" % [_name(command.leader), _name(u), command.basis(0, u)])
		return
	_balked = null
	if battle.travel(u, c).is_empty():
		if _balked == u:  # it balked (Certain Death): the skull it floated says so
			_replan()
			return
		if battle.held_by(u):
			_refuse(u, "Held fast: breaking free takes %s movement and a %s contest" % [Skill.num(battle.escape_cost(u)), String(battle.held_by(u).skill.stat()).left(3)])
		else:
			_refuse(u, "Can't get any closer" if u.move_left() > 0.0001 else "No movement left this turn")
		return
	command.order(u)
	_note = ""
	_replan()
	_mark()
	_hand_over(u)


const BUSY_REFRESH_MS := 100  # while units act on their own (busy), the HUD refreshes at most this often (w67: 250, a squad acting a frame each refreshed every frame; w68: a refresh of the touched units still costs ~9 ms, every frame was 15% of frames over 16.7 ms)
var _refreshed_at := 0  # msec of the last _refresh()
const FRAME_WORK_MS := 8.0  # AI turns run back to back in one frame until they take this long, then the rest wait for the next (_act_alone)
var _frame_from := 0  # usec the first AI turn of the current frame began
var _frame_no := -1  # ...and that frame (Engine.get_process_frames())


# Units acting on their own (AI), one at a time so it can be followed; then f's turn ends.
func _act_alone(f: Faction, units: Array[Unit], wait := 0.0) -> void:
	units = Command.cognizant_first(AI.in_groups(units))  # kin back to back (a group acts in quick sequence), the Disturbed last
	var last: Unit = null
	var showed := true  # the last unit to act showed something (its log, or a sign): an idle one is no pause for the next (w51)
	var any := false  # ...and any of them did: a side that showed nothing ends without a stare
	var t := HudTuning.current()
	var ended := false
	_cancel_auto_end()
	busy = true
	aim = false
	plan = {}
	_mark()
	if pace > 0.0 and wait > 0.0:
		await _wait(wait, battle.look_ahead)  # its opening looks, one a frame while the turn change shows
		if not is_inside_tree():
			return
	var opened := Battle.allies_together() and not battle.together and units.size() > 1
	if opened:
		battle.together_begin(units)  # a side that isn't the player's resolves together too: its units aim from one board (Command.idle() opens the player's)
	var grouped := battle.together and units.size() > 1  # a side's resolve is one beat: its blows one log line, the view framed once
	var framed := false
	if grouped:
		_side_beat()
	for u in units:
		if battle.phase != Battle.Phase.TURNS or battle.turn != f:
			break
		if not u.is_alive():
			continue
		if pace > 0.0 and not together and showed and not AI.kin(last, u):  # kin follow on without a pause: one group's moves and blows in quick sequence; so does what follows a unit that did nothing
			await _wait(pace)
			if not is_inside_tree():
				return
		if not together:
			select(u if unit_seen(u.cell) == u else null)
		var signs := _signs
		last = u
		if grouped and not framed and view(u).located():
			framed = true
			beat_framed.emit(u)  # the first to act: the view goes there once
			beat_hold = not _beat.is_empty()
		if Engine.get_process_frames() != _frame_no:
			_frame_no = Engine.get_process_frames()
			_frame_from = Time.get_ticks_usec()
		var log: Array[String] = await AI.act_paced(battle, u, &"", _frame_from) if pace > 0.0 else AI.act(battle, u)  # paced: over frames, a slice each (w68)
		if not is_inside_tree():
			return
		if Engine.get_process_frames() != _frame_no:  # it ran over frames: this one's AI work began as its last slice did
			_frame_no = Engine.get_process_frames()
			_frame_from = Pace.slice_from
		showed = not log.is_empty() or _signs > signs
		any = any or showed
		_mark()
		if pace > 0.0 and Time.get_ticks_usec() - _frame_from > FRAME_WORK_MS * 1000.0:  # this frame's turns already fill it: the next one waits a frame (w67: a squad in one frame hitched 270 ms)
			await get_tree().process_frame
			if not is_inside_tree():
				return
		if pace > 0.0 and _signs > signs:  # an interesting turn: what it showed gets a moment
			await _wait(t.sign_hold * mini(_signs - signs, t.sign_holds))
			if not is_inside_tree():
				return
		if pace > 0.0 and together and showed:  # a frame per unit: its walk or blow shows while the next one plans
			await get_tree().process_frame
			if not is_inside_tree():
				return
		if battle.interrupter:  # its turn was interrupted (Final Act): wait it out, then it carries on
			showed = true
			any = true
			await _interrupted()
			if not is_inside_tree():
				return
			if battle.phase == Battle.Phase.TURNS and battle.turn == f and u.is_alive():
				if grouped and _beat.is_empty():
					_side_beat(true)  # the interrupt's own beat ended: the side's goes on
				AI.act(battle, u)
				_mark()
	_beat_flush()
	if pace > 0.0 and battle.phase == Battle.Phase.TURNS:
		_closing = true  # the turn ends under the last walks and blows (no stare): the next turn's change waits them out (_on_turn())
		if battle.turn == f:
			await battle.end_turn_paced()  # over frames, under the last walks and blows (w68: 50-140 ms in one with 40+ units)
			if not is_inside_tree():
				return
			ended = true
		if any:
			await _wait(t.end_wait)
		while is_inside_tree() and overlay.walking_left() > 0.0:  # together: till the last walk is done
			await get_tree().process_frame
		_closing = false
		if not is_inside_tree():
			return
	busy = false
	_mark()
	if not ended and battle.phase == Battle.Phase.TURNS and battle.turn == f:
		battle.end_turn()
	if opened:
		battle.together_end()  # (end_turn() closed it already unless the turn moved on some other way)


# A side's resolve opens one beat (_beat, `side`): every line its units' turns log reads as one "↳" line (_beat_flush()). framed: the view is already on it.
func _side_beat(framed := false) -> void:
	_beat_flush()
	_beat = {by = null, skill = null, lines = [], framed = true, side = true}
	beat_hold = framed


# Waits while an interrupt is open (Battle.interrupter): the player's is theirs to act in (not busy).
func _interrupted() -> void:
	var was := busy
	while is_inside_tree() and battle.interrupter:
		busy = not _my_interrupt()
		_mark()
		await get_tree().process_frame
	busy = was


# Pace: how fast paced shows run - HURRY times while the hurry key is held, and HudTuning.fast_enemy_speed times on another side's turn with Fast enemy turns on, else 1.
func speed() -> float:
	var s := HURRY if Input.is_action_pressed(&"hurry") or Pad.layer_held(&"hurry") else 1.0
	if fast_enemy and battle.phase == Battle.Phase.TURNS and battle.turn != command.faction():
		s *= HudTuning.current().fast_enemy_speed  # another side's turn: the hurry key held for you (Settings)
	return s


# Waits `seconds` of paced time: hurried (speed()) for as long as the key is held, frame by frame. work: a
# step to take each frame meanwhile, till it returns false (Battle.look_ahead()).
func _wait(seconds: float, work := Callable()) -> void:
	var t := 0.0
	while t < seconds and is_inside_tree():
		if work.is_valid() and not work.call():
			work = Callable()
		await get_tree().process_frame
		t += get_process_delta_time() * speed()


# The turn change and the walks under way run at speed() (read every frame: letting go slows them back).
func _hurry() -> void:
	var s := speed()
	if _turn_show and _turn_show.is_valid():
		_turn_show.set_speed_scale(s)
	if is_instance_valid(overlay):
		overlay.hurry(s)


# --- Battle events

func _on_turn(_was: Faction, now: Faction) -> void:
	_beat_flush()
	while _closing and is_inside_tree():  # the side before still showing its last walks (_act_alone())
		await get_tree().process_frame
	if battle.phase != Battle.Phase.TURNS or now != battle.turn or _opening:
		return  # stale: the turn moved on before this ran (or the opening's still showing: _begin() starts it)
	var i := battle.order.find(now)
	if i <= _last_turn:
		round_no += 1
	_last_turn = i
	var mine := now == command.faction() and command.leader.is_alive() and not autopilot()
	_log("[color=#6b7180]Round %d · %s[/color]" % [round_no, now.name])
	var band := _band_secs(now)
	_transition(now, mine, band)
	if mine and pace > 0.0:  # its units' opening looks, one a frame under the turn change, before the player can act (busy)
		busy = true
		while battle.look_ahead():
			await get_tree().process_frame
			if not is_inside_tree():
				return
		battle.looks_done()
		busy = false
		if battle.phase != Battle.Phase.TURNS or now != battle.turn:
			return
	if mine:
		command.new_turn()
		select(command.leader)
		_check_auto_end(band)  # a leader that starts out tapped (Stunned...): nothing to wait for
		clock = turn_seconds() + (band if pace > 0.0 else 0.0)  # its clock starts once the turn change has shown
		_clock_at = clock
		clock_on = true
		turn_timer.restart()
	elif auto or now == command.faction():  # the player's down: its side fights on (autopilot())
		if now == command.faction() and autopilot() and not command.autoed(command.leader):
			_log("[color=#6b7180]%s: your side fights on without you[/color]" % ("Your mind is Disturbed" if battle.player.is_alive() else "You're down"))
		_act_alone(now, battle.members(now), band)
	_mark()


# The spoils as icons under the text (UnitCard.item_row()); none: the row goes.
func _show_spoils(won: Array[Item]) -> void:
	var col: Node = %OverText.get_parent()
	var old := col.get_node_or_null("Spoils")
	if old:
		col.remove_child(old)
		old.queue_free()
	if won.is_empty():
		return
	var row := UnitCard.item_row(won, UnitCard.CARD_ICON, true)
	row.name = "Spoils"
	col.add_child(row)
	col.move_child(row, %OverText.get_index() + 1)


# What its side's units earned this battle: "Shrike +14 XP (level 2) · Fighter +6 XP" (the three most, then a count). "" if none.
func _gains() -> String:
	var names: Array = _xp_won.keys()
	names.sort_custom(func(a: String, c: String) -> bool: return _xp_won[a][0] > _xp_won[c][0])
	var parts: Array[String] = []
	for n: String in names.slice(0, 3):
		parts.append("%s +%d XP%s" % [n, _xp_won[n][0], " (level %d)" % _xp_won[n][1] if _xp_won[n][2] else ""])
	if names.size() > 3:
		parts.append("+%d more" % (names.size() - 3))
	return " · ".join(parts)


# The end screen's one action is the main menu: the Primary button, focused (a pad has no pointer) once a moment has passed, so a key still being
# mashed for End turn does not leave the screen before it is read.
func _offer_menu() -> void:
	%MenuButton.theme_type_variation = &"Primary"
	if pace > 0.0:
		await get_tree().create_timer(0.6).timeout
	if is_inside_tree() and over.visible:
		%MenuButton.grab_focus()


# The end screen closes (a battle-ending blow undone): the spoils it paid out go back, the battle HUD returns.
func _close_over() -> void:
	over.hide()
	for it in _paid:
		Game.stash.erase(it)
	if not _paid.is_empty():
		Save.save()
	_paid.clear()
	_show_spoils([] as Array[Item])
	_mark()


func _on_phase(_was: Battle.Phase, now: Battle.Phase) -> void:
	if now != Battle.Phase.OVER:
		return
	_beat_flush()
	var winner := battle.victor()
	var ours := battle.won(command.faction())
	%OverTitle.text = "Victory" if ours else "Defeat"
	%OverTitle.add_theme_color_override(&"font_color", GOLD if ours else FOE)  # the result at a glance
	%OverText.text = ("%s holds the field." % (command.faction().name if ours else winner.name)) if winner else "No one is left standing."
	var gains := _gains()
	if gains != "":
		%OverText.text += "\n" + gains
	var won: Array[Item] = battle.winnings(command.faction()) if ours else ([] as Array[Item])
	if not won.is_empty():
		Game.stash.append_array(won)
		_paid = won.duplicate()
	_show_spoils(won)  # (the icons name them: one signal, not a text list besides)
	Save.save()  # the spoils, and the level and XP the battle gave the starter
	_log("[color=#e8c547]%s[/color]" % %OverText.text)
	if not won.is_empty():
		_log("[color=#e8c547]Spoils: %s[/color]" % ", ".join(won.map(func(it: Item): return it.name)))
	spellbook.hide()
	select(null)
	_clear_markers()
	over.show()
	_offer_menu()
	_mark()
	for u: Unit in battle.get_node("Units").get_children():
		if u.is_alive():
			u.appear(null)  # the battle's over: everyone shows as they are


# The battle's over: nothing aimed, hovered or foreseen stays drawn behind the end screen (Overlay reads these).
func _clear_markers() -> void:
	aim = false
	prep_aim = false
	picked.clear()
	hover = NOWHERE
	focus_cell = NOWHERE
	charge = NOWHERE
	plan = {}
	hovered = {}
	hurt = {}
	spend = {}
	risk = {}
	aspect = {}
	reach.clear()
	marked.clear()
	caught.clear()
	traps.clear()
	suspect.clear()
	dubious.clear()
	suggestion = null


# An attack roll, kept for the log line _on_used() writes next.
func _on_attacked(caster: Unit, target: Unit, d20: int, total: int, defense: int) -> void:
	_roll = {caster = caster, target = target, d20 = d20, total = total, defense = defense,
			hit = d20 == 20 or total >= defense, crit = d20 == 20}


# The same roll's outcome (Check.Roll): a critical or a glance as the battle judged it (its crit range, glancing).
func _on_attack_rolled(caster: Unit, target: Unit, r: Check.Roll) -> void:
	if _roll.get("caster") == caster and _roll.get("target") == target:
		_roll.hit = r.hit
		_roll.crit = r.crit
		_roll.glance = r.glance
		_roll.friction = r.friction


# A contest in place of an attack roll (Drown), likewise.
func _on_contested(caster: Unit, target: Unit, total: int, against: int) -> void:
	_roll = {caster = caster, target = target, total = total, against = against, hit = total >= against, crit = false}


func _on_used(caster: Unit, skill: Skill, at: Variant, dealt: int) -> void:
	Unit.begin_read()  # its line only reads (who of the player's side follows it: _understood()): each unit's effects found once (w68: 13 ms a use with 50 units)
	_tell_used(caster, skill, at, dealt)
	Unit.end_read()


func _tell_used(caster: Unit, skill: Skill, at: Variant, dealt: int) -> void:
	if not _beat.is_empty() and not _beat.framed and at is Unit:
		_beat.framed = true
		beat_framed.emit(at)
	if suggestion and suggestion.unit == caster:
		suggestion.follow(battle, command, null, at)
	_mark()
	var looks := _looks
	_looks = []
	var roll := _roll if _roll.get("caster") == caster and _roll.get("target") == at else {}
	_roll = {}
	if skill.lays and not known(caster):
		if unit_seen(caster.cell) == caster:
			_log("%s is setting something up" % _tag(caster))
		return  # where, and what, is theirs to know
	var hit: bool = roll.is_empty() or roll.hit
	if at is Unit and not _understood(caster, skill, at):
		_sensed(caster, skill, at, hit)
		_flush_falls()
		return
	var text := "%s %s %s" % [_tag(caster), caster.skill_name(skill), Skill.roman(caster.rank(skill))]
	if at is Unit and at != caster:
		text += _arrow(hit) + _tag(at)
	elif at is Vector2i and skill.lays:
		var told: int = battle.snares[at].known.size() - 1 if at in battle.snares else 0
		text += "%s%d, %d%s" % [_arrow(true), at.x, at.y, ", %d %s told" % [told, "ally" if told == 1 else "allies"] if told > 0 else ""]
	elif at is Vector2i and not skill.on_tile():
		text += _arrow(false) + "air"
	elif at is Vector2i:
		text += "%s%d, %d" % [_arrow(true), at.x, at.y]
	if not roll.is_empty():
		text += _roll_text(roll, at)
		if roll.get("friction", 0) > 0 and unit_seen(caster.cell) == caster:
			_float_text(caster, "Friction -%d" % roll.friction, MUTED)
		if not roll.hit:
			if unit_seen(at.cell) == at:
				_float_text(at, "Miss", MUTED)
			_log(text)
			return
		if roll.crit and unit_seen(at.cell) == at:
			_float_text(at, "Critical!", GOLD)
		elif roll.get("glance", false) and unit_seen(at.cell) == at:
			_float_text(at, "Glance", MUTED)
	if at is Unit and dealt > 0:
		if _hp_shows(at):
			text += " " + amount_text("-", dealt, "#ff6b5e", _taken_rounded(at, dealt))
		elif known(caster):
			_float_text(at, "Hit!", FOE)
	_log(text)
	for l in looks:
		_log("%s investigates%s%s%s" % [_tag(l[0]), _arrow(l[1] >= l[2]), _tag(at) if at is Unit else _tag(caster),
				_rolls(l[1], l[2] if l[3] else null)])
	_flush_falls()


# Whether the player's side follows caster's skill on t (docs/plans/w25-perceive.md): its own side's,
# or one of its side that makes out the caster or t understands it (Perception.understands()). With
# no one of its side there to see, as before: the line is the log's.
func _understood(caster: Unit, skill: Skill, t: Unit) -> bool:
	if known(caster):
		return true
	var witnessed := false
	for o in battle.members(command.faction()):
		if o == t or battle.read(o, caster).located() or battle.read(o, t).located():
			if Perception.understands(o, caster, skill) and Perception.noticed(o, caster, skill):  # a subtle one: seen through, too
				return true
			witnessed = true
	return not witnessed


# A skill on t that none of the player's side there understands (_understood()): its name is lost on
# them. One that perceives (Perception.perceives()) still tells t was hurt (the HP floater, as ever)
# and roughly how: an emote over t (Perception.emote(): sick, cursed, upset).
func _sensed(caster: Unit, skill: Skill, t: Unit, hit: bool) -> void:
	if &"subtle" in caster.skill_tags(skill):
		return  # it tells itself, as a mood (_on_strained())
	var text := "%s does something%s" % [_tag(caster), (" to " + _tag(t)) if t != caster else ""]
	if not hit:
		_log(text + ", to no effect")
		return
	var word := Perception.emote(skill, t) if battle.members(command.faction()).any(Perception.perceives) else ""
	if word:
		text += ": %s looks %s" % ["it" if t == caster else _tag(t), word]
		if unit_seen(t.cell) == t:
			overlay.float_emote(t, word)
	_log(text)


# Logs the units that fell, after whatever felled them: a skill's line (_on_used()), else - a grip,
# a bleed, a trap - once the moment's lines are in.
func _flush_falls() -> void:
	for line in _falls:
		_log(line)
	_falls.clear()
	var lines: Array = []  # [what for, its parts]: "XP for felling Siren: Brick +6, Ash +3 (level 2)"
	for e in _earned:
		if lines and lines[-1][0] == e[0]:
			lines[-1][1].append(e[1])
		else:
			lines.append([e[0], [e[1]]])
	_earned.clear()
	for l in lines:
		_log("%s: %s" % [l[0], ", ".join(l[1])])


# Whether the player knows the roll u's skill was put on it with (Clever Disguise): u is on its
# side, and an ally's Self-evaluation saw it.
func roll_known(u: Unit, s: Skill) -> bool:
	return u.faction == command.faction() and s.effects.any(func(e: Effect): return e in u.timed and u.timed[e].evaluated)


# An ally's Self-evaluation saw a roll u made: on the player's side, it tallies up above u.
func _on_evaluated(u: Unit, _s: Skill, d20: int, total: int) -> void:
	if u.faction == command.faction():
		overlay.float_roll(u, d20, total)
	_mark()


# An attack roll or contest, the log's way: " (14 vs 11)" against Defense (or the other side's roll),
# " (14)" where the player can't make Defense out, " (nat 20)", " (critical)" (in a wider crit range), " (glance)".
func _roll_text(roll: Dictionary, target: Unit) -> String:
	return _roll_note(roll, target) + _friction_text(roll.get("friction", 0))


# " (friction: disadvantage, -2)" on a roll made under friction (Unit.friction: disadvantage and -N to hit), "" for none.
func _friction_text(friction: int) -> String:
	return " [color=#c08a4a](friction: disadvantage, -%d)[/color]" % friction if friction > 0 else ""


func _roll_note(roll: Dictionary, target: Unit) -> String:
	if roll.has("against"):
		return _rolls(roll.total, roll.against)
	if roll.crit and roll.d20 == 20:
		return " [color=#6b7180](nat 20)[/color]"
	if roll.get("glance", false):
		return " [color=#6b7180](glance)[/color]"
	if roll.crit:
		return " [color=#6b7180](critical)[/color]"
	return _rolls(roll.total, roll.defense + view(target).skew(target) if _defense_shows(target) else null)


# The log's rolls: " (ours vs theirs)", or " (ours)" where theirs is unknown to the player.
func _rolls(total: int, against: Variant) -> String:
	return " [color=#6b7180](%d%s)[/color]" % [total, " vs %d" % against if against != null else ""]


# The log's arrow from actor to target: " --> " when it lands, " -x> " when it misses or fails.
func _arrow(landed: bool) -> String:
	return " --> " if landed else " -x> "


# Whether the player can make out u's Defense: its own side, or one it can identify (armor shows).
func _defense_shows(u: Unit) -> bool:
	return known(u) or view(u).defense != null


func _on_energy(was: int, now: int, u: Unit) -> void:
	_mark()
	if now > was and battle.phase == Battle.Phase.TURNS and (known(u) or view(u).energy != null):
		_float_text(u, "+%d EN" % (now - was), Unit.ENERGY_COLOR)


func _on_sprung(_c: Vector2i, by: Unit) -> void:
	if unit_seen(by.cell) == by:
		_float_text(by, "Trap!", GOLD)
	_log("Trap --> %s" % _tag(by))


func _on_marked(_c: Vector2i, u: Unit, m: Battle.Mark) -> void:
	if unit_seen(u.cell) == u:
		_float_text(u, m.name, m.tint)
	_log("%s --> %s" % [m.name, _tag(u)])


func _on_toll(u: Unit, hp: int) -> void:
	if unit_seen(u.cell) == u and hp > 0:
		_float_text(u, "-%d (walking)" % hp, FOE)


# The blow a unit is taking (Unit.taking_hit), for its damage number's colour: kept until the frame ends.
var _blows := {}


func _on_taking_hit(u: Unit, blow: Dictionary) -> void:
	_blows[u] = blow
	if u not in _taken:
		_taken[u] = []
		_forget_blow.call_deferred(u)
	_taken[u].append(blow)


# The frame ended: what _on_taking_hit() kept of u goes. A method, not a lambda: a deferred call on a HUD freed meanwhile (a test's teardown)
# is dropped by the engine, where a lambda's captured self is gone ("Bad address index"). u is a Variant: it may be freed too (a key erase is safe).
func _forget_blow(u: Variant) -> void:
	_blows.erase(u)
	_taken.erase(u)


# The blows each unit is taking, until the frame ends: the log's line for a use (several blows) and a blast reads them.
var _taken := {}
var _healed := {}  # the heal each is getting (_on_being_healed())


# How the n a unit took was rounded, if it all came of its blows this frame (the sum of their damage after listeners cut it)
# and they were all rounded one way: -1 down, 1 up, else 0 (exact, mixed, or not what the blows made up).
func _taken_rounded(u: Unit, n: int) -> int:
	var sum := 0
	var way := 0
	for blow: Dictionary in _taken.get(u, []):
		sum += blow.damage
		if blow.rounded != 0:
			if way != 0 and way != blow.rounded:
				return 0
			way = blow.rounded
	return way if sum == n else 0


# An amount for the log in its colour, in italics if luck rounded it down, bold if up (the log's RichTextLabels carry
# those faces: _ready()).
static func amount_text(sign_: String, n: int, colour: String, rounded: int) -> String:
	var text := "[color=%s]%s%d[/color]" % [colour, sign_, n]
	return text if rounded == 0 else ("[i]%s[/i]" if rounded < 0 else "[b]%s[/b]") % text


# The heal a unit is about to get (Unit.being_healed), for its number's face: kept (its hp is cut by what listens after this) until the frame ends.
func _on_being_healed(u: Unit, got: Dictionary) -> void:
	_healed[u] = got
	_forget_heal.call_deferred(u)


func _forget_heal(u: Variant) -> void:  # (a method for the same reason as _forget_blow())
	_healed.erase(u)


# How the n it was healed was rounded, if all of it came of its latest heal this frame (_on_being_healed()).
func _healed_rounded(u: Unit, n: int) -> int:
	var got: Variant = _healed.get(u)
	return got.rounded if got != null and got.hp == n else 0


# A damage number in the colour of what the blow was made of (Tags.mark() past the broad words: a
# fireball's in fire's), else red; tinted by a tweak its dealer carries (Unit.tint_for(): the Ring of Blue Blazes' blue fire).
func _hurt_colour(u: Unit) -> Color:
	var blow: Dictionary = _blows.get(u, {})
	var by: Variant = blow.get(&"by")
	if by is Unit and is_instance_valid(by):
		var tint: Color = by.tint_for(blow.tags)
		if tint.a > 0.0:
			return tint
	var t := Tags.mark(blow.get(&"tags", []), Tags.BROAD)
	return Tags.color(t) if t else FOE


# A hit or heal of `n` on u as the viewing unit judges it (Perception.judged_step(), F121): its own as it is, another's cruder the poorer its
# wis and cha (its information), never under 1 for something that happened.
func _judged(u: Unit, n: int) -> int:
	var o := eyes()
	if o == null or not is_instance_valid(o):
		return n
	return n if o == u else maxi(1, Perception.judged(n, Perception.judged_step(o, u.max_hp)))  # as it reads another's HP (Perception.unit)


func _on_hp(was: int, now: int, u: Unit) -> void:
	_mark()
	if now < was and u.faction == command.faction():
		_pain[u] = Time.get_ticks_msec() / 1000.0
	if not _hp_shows(u):
		return
	if now < was:
		var blow: Variant = _blows.get(u)  # rounded as the blow it came from was, if it all came from one (Unit.hit())
		_float_text(u, "-%d" % _judged(u, was - now), _hurt_colour(u), blow.rounded if blow != null and blow.damage == was - now else 0)
	elif now > was:
		# (rounded as the heal was, if it was the whole of the change)
		_float_text(u, "+%d" % _judged(u, now - was), FRIEND, _healed_rounded(u, now - was))


# Signs for what isn't the stat itself (null skill: Luck, Regen): their colours. Anything else takes the tag colour of its name.
const SIGN_TINT := {&"luck": SkillSlot.CLOVER, &"regen": FRIEND, &"grudge": Color("#e0705a"), &"smitten": Color("#ee95c0")}  # grudge, smitten: a temper's first turn (Battle.first_time())


# A passive acted on u (Battle.passive_fired, docs/plans/w7-passives.md). On the unit the player views, its slot (hotbar
# or traits) lights up (SkillSlot.flash()); otherwise, or with no slot to light, its sign floats over the unit: icon,
# name, amount, in its tag's colour (a stat acting by itself, as Luck, with a glint). Only what the player's side can
# see, and only as much of it as it makes out (skill_sense()).
func _on_passive(u: Unit, s: Skill, amount: int, stat: StringName, rounded: int) -> void:
	if not is_instance_valid(u):
		return
	var sense := 2  # its own side's passives are its own to see; another's, only seen and as far as it makes them out (one read)
	if not known(u):
		var r := view(u)
		if r.cell != u.cell:
			return
		sense = skill_sense(u, s, r) if s else 2
	if sense == 0:
		return
	if stat == &"exhaustion" and s:  # a passive eased its holder's exhaustion (Battle.neutralize()/_settle_wear()): the log says so, whatever its sign does
		_log("%s's %s eases its exhaustion" % [_tag(u), u.skill_name(s)])
	_signs += 1
	if s and u == selected and bar.visible:
		for slot: SkillSlot in bar.get_children() + trait_bar.get_children():
			if slot.skill == s:
				slot.flash()
				return
	var text := u.skill_name(s) if s else String(stat).capitalize()
	if amount != 0 and sense == 2:
		text += " %+d%s" % [amount, " " + String(stat) if s and stat else ""]
	var col: Color = SkillSlot.tint(s).lerp(Color.WHITE, 0.3) if s else SIGN_TINT.get(stat, MUTED)
	overlay.float_sign(u, s.icon() if s else null, text, col, rounded, s == null)


func _watch_unit(u: Unit) -> void:
	u.hp_changed.connect(_on_hp.bind(u))
	u.taking_hit.connect(_on_taking_hit)
	u.being_healed.connect(_on_being_healed)
	u.energy_changed.connect(_on_energy.bind(u))
	u.reserve_changed.connect(_mark.unbind(3))
	u.overcharge_changed.connect(_mark.unbind(2))
	u.died.connect(_on_died)


# Down with a heart spent: it lies faded where it fell until the turn ends.
func _on_downed(u: Unit) -> void:
	u.modulate.a = 0.45
	_falls.append("%s is down, a heart spent (%d left)" % [_tag(u), u.lives_left()])
	_flush_falls.call_deferred()
	_mark()


# Downed (down but not out, on its last life - not the hearts' going down): it goes down, is saved, or
# dies of it - told just before it falls (_on_died()).
func _on_dbno(u: Unit, how: StringName) -> void:
	match how:
		&"down":
			var n := u.dbno.left
			_falls.append("%s is Downed%s: %d round%s to get it above 0 HP" % [_tag(u), ", and fights on" if u.dbno.rule.acts else "", n, Prep.s(n)])
			_float_text(u, "Downed", FOE)
		&"saved":
			_falls.append("%s is saved: no longer Downed" % _tag(u))
			_float_text(u, "Saved", FRIEND)
		_:
			_falls.append("%s, Downed, dies of it: %s" % [_tag(u), DBNO_DEATHS.get(how, String(how))])
	_flush_falls.call_deferred()
	_mark()


# Back up as the turn ends - with whatever it brings (a Regeneration Probe), which the HUD now follows.
func _on_revived(u: Unit, came: Unit) -> void:
	u.modulate.a = 1.0
	_log("%s gets back up" % _tag(u))
	if came:
		_watch_unit(came)
		_log("%s appears beside it" % _tag(came))
	_mark()


func _on_dropped_item(u: Unit, it: Item) -> void:
	_falls.append("%s drops %s" % [_tag(u), it.name])
	_flush_falls.call_deferred()


# Starsap the player's side can see: who lost what to whom.
func _on_sapped(u: Unit, drained: Dictionary) -> void:
	if unit_seen(u.cell) != u:
		return
	_log("%s saps %s" % [_tag(u), ", ".join(drained.keys().map(func(o: Unit): return "%s %d" % [_tag(o), drained[o]]))])
	_mark()


# A Regeneration Pulse the player's side can see: who it healed, and by how much.
func _on_pulsed(u: Unit, healed: Dictionary) -> void:
	if unit_seen(u.cell) != u:
		return
	var parts := healed.keys().filter(func(o: Unit): return healed[o] > 0).map(func(o: Unit): return "%s %s" % [_tag(o), amount_text("+", healed[o], "#3fbf4f", _healed_rounded(o, healed[o]))])
	_log("%s pulses%s" % [_tag(u), ": " + ", ".join(parts) if parts else ", healing no one"])


# A channeled skill's blast: what it did to each unit caught in it.
func _on_exploded(_u: Unit, s: Skill, _at: Vector2i, hit: Dictionary) -> void:
	var parts := hit.keys().map(func(o: Unit): return "%s %s" % [_tag(o), amount_text("-", hit[o], "#ff6b5e", _taken_rounded(o, hit[o]))] if _hp_shows(o) else _tag(o))
	_log("%s's blast%s" % [s.name, " catches " + ", ".join(parts) if parts else " catches no one"])
	_mark()


func _hp_shows(u: Unit) -> bool:
	return known(u) or view(u).hp != null


func _on_died(u: Unit) -> void:
	command.leave(u)
	overlay.fade(u)
	_falls.append("%s falls" % _tag(u))
	_flush_falls.call_deferred()
	if u == selected:
		select(null)
	if u == command.leader:
		_banner("%s has fallen" % _name(u), FOE)
		_falls.append("Your allies fight on alone")
		if auto and battle.phase == Battle.Phase.TURNS and battle.turn == command.faction() and not busy:
			_act_alone.call_deferred(command.faction(), command.idle())
	_mark()


# --- Showing it

# The tiles whose look the map shows (grounds, traps, suspect): those the selected unit can move to,
# and those that could hide something from the player's side (Battle.maybe_suspicious(), what it finds
# dubious) - the rest read as plain ground. Reading every tile of a plane as big as the Meadows' grows,
# on every refresh, was what slowed it.
func _shown_cells() -> Array[Vector2i]:
	var out: Dictionary[Vector2i, bool] = {}
	for c in reach:
		out[c] = true
	for c in dubious:
		out[c] = true
	var o := eyes()
	if o:
		for c in battle.maybe_suspicious(o):
			out[c] = true
	return out.keys()


# What the selected unit of the player's side would prefer (Suggestion), on its own turn, while it is theirs to act.
func _suggest() -> void:
	var u := selected
	suggestion = null
	if u and u.is_alive() and my_turn() and u.faction == command.faction() and battle.phase == Battle.Phase.TURNS and suggest_glow and SuggestionTuning.current().enabled:
		suggestion = Suggestion.make(battle, u, command)


# A walk (or a use) that went where the standing suggestion pointed: a sound one earns the leader's trust (Suggestion.follow()).
func _on_followed_walk(u: Unit, _from: Vector2i, path: Array[Vector2i]) -> void:
	if suggestion and suggestion.unit == u and not path.is_empty():
		suggestion.follow(battle, command, path[-1])


func _mark() -> void:
	_dirty = true
	_reach_of = null


func _refresh() -> void:
	_views = {}
	Unit.begin_read()  # a refresh only reads: each unit's effects are found once for all of it (Unit._effects()), not once a read (w68: 0.5 -> 0.04 ms a far read)
	_refresh_all()
	Unit.end_read()
	_views = null


func _refresh_all() -> void:
	_find_reach()
	_suggest()
	_show_units()
	overlay.fog_of_war(battle, command.faction() if battle.phase != Battle.Phase.OVER else null)
	grounds.clear()
	traps.clear()
	suspect.clear()
	var eye := eyes()
	for c in _shown_cells():
		var tv := tile_view(c)
		grounds[c] = ground(c, tv)
		if battle.phase == Battle.Phase.OVER:
			continue  # known traps and suspicions mean nothing once it's over: they would sit behind the end screen
		if tv.trap == true:
			traps[c] = c in battle.snares and battle.snares[c].faction == command.faction()
		if (tv.hint != "" or (eye and tv.net < 0 and eye.suspects(c) > 0)) and c not in dubious:  # concealed ground it suspects is more than it looks (a hidden mark too: Battle.suspicious())
			suspect[c] = tv.hint
	marked = targets()
	sleepers.assign(battle.units.values().filter(func(u: Unit): return unit_seen(u.cell) == u and sleeping(u)))
	skulls.assign(battle.members(command.faction()).filter(func(u: Unit): return u.is_alive() and battle.death.stay_fatal(u)) if battle.phase != Battle.Phase.OVER else [])
	card.set_info(_card_info())
	_refresh_bar()
	_refresh_buttons()
	_refresh_side()
	if spellbook.visible:
		if selected and known(selected):
			_open_book()
		else:
			spellbook.hide()
	if skills.visible:
		if selected and known(selected):
			_open_skills()
		else:
			skills.hide()
	var lead := command.leader
	var who: Array = ([lead] if lead.is_alive() else []) + command.party
	var points: int = who.reduce(func(n: int, u: Unit) -> int: return n + u.skill_points, 0)
	var picks: int = who.reduce(func(n: int, u: Unit) -> int: return n + u.flex_due() + u.free_due(), 0)  # a flex tree or a free choice (a Monster's Path) to take up too: counted when no points are owed
	%SkillsIcon.badge = points if points > 0 else picks
	_update_tip()


# Draws other sides as the player's side makes them out, and notes where something is only suspected.
# Then every unit glows by how ready it is for what the player is about (glow_of()).
func _show_units() -> void:
	if battle.phase == Battle.Phase.OVER:
		dubious.clear()
		return
	var o := eyes()
	var quiet := o != _viewer and _viewer != null and not marks.has(o)  # a first look through new eyes: noted, not popped
	var all := _touch_all or not (busy and pace > 0.0) or o != _viewer or _touched.has(o)  # what the player is about (glows) only changes off others' turns
	_viewer = o
	Glossary.viewer = o  # hybrid checks in readouts read by this unit's int (Hybrid.label)
	if o and not marks.has(o):
		marks[o] = {}
	var units: Array[Node] = battle.get_node("Units").get_children()
	var whom := {}  # the units looked at again this refresh
	var paced := busy and pace > 0.0
	if all:
		for u: Node in units:
			_owed[u] = true
		_touch_all = false
	else:
		_owed.merge(_touched)
		for i in mini(SWEEP, units.size()):  # the rest a few at a time: what no signal told of (a ping, a far reveal) shows within a few refreshes
			_sweep = (_sweep + 1) % units.size()
			_owed[units[_sweep]] = true
	_touched = {}
	var from := Time.get_ticks_usec()
	for u: Node in units:  # while others act, as many as SHOW_MS allows a refresh (the rest the next frame: _dirty); else all
		if not _owed.has(u):
			continue
		if paced and Time.get_ticks_usec() - from > SHOW_MS * 1000.0:
			_dirty = true
			break
		_owed.erase(u)
		whom[u] = true
		if u.is_alive():
			_look_again(u, o, quiet)
	if paced and _views != null:
		for u: Node in units:  # the rest read as they were last looked at, for the rest of the refresh (sleepers, glows: w68, a read each was 11 ms)
			if not whom.has(u) and _last_view.has(u) and not _views.has(u):
				_views[u] = _last_view[u]
	dubious.clear()
	for u: Unit in units:  # every unit's suspicions as last looked at, in order
		if u.is_alive() and _doubts.has(u):
			dubious.merge(_doubts[u], true)
		elif not u.is_alive():
			_doubts.erase(u)
			_last_view.erase(u)
	for u: Unit in units:  # once every suspicion is noted: whether a walk is sure reads them
		if u.is_alive() and u.visible and whom.has(u):
			_apply_look(u, look_of(u))


# What the player's side makes of u now, on the map: its look (appear()), a mark popping, where it shows, and the suspicions it raises (_doubts).
func _look_again(u: Unit, o: Unit, quiet: bool) -> void:
	if known(u):
		u.appear(null, Perception.pale(battle, o, u) if o else 0, Perception.hp_unsure(battle, o, u) if o else false)  # an aware viewer sees its Illusion Damage as a pale segment
		_doubts.erase(u)
		return
	var r := view(u)
	_last_view[u] = r
	u.appear(r)
	if o:
		_pop(u, r, marks[o], quiet)
	u.position = battle.map.map_to_local(r.cell if r.located() else u.cell)  # a stale ping: where it was sensed
	var doubts := {}
	if r.located() and r.silhouette() and battle.pinged(command.faction()).has(u):
		doubts[r.cell] = "sensed"  # Clairvoyance marks the tile
	for c in r.area:
		if battle.on_map(c):
			doubts[c] = r.hint
	_doubts[u] = doubts


# While others act (busy), a refresh looks again only at the units something happened to (w68: every unit's read each refresh was
# 40-70 ms with 50 units): a walk (the walker, and who stood by where it left and arrived), a use (the caster, and those within
# TOUCH_NEAR of where it landed), and every unit as a turn changes or the eyes change.
const SWEEP := 4  # units beyond the touched that a busy refresh looks at again, in turn
const SHOW_MS := 2.0  # a busy refresh's time for looking at units again; those left over are looked at the next frame (_owed)
var _owed := {}  # unit -> true: to be looked at again, as time allows
var _last_view := {}  # unit -> its view() as last looked at (_look_again())
const TOUCH_NEAR := 5  # tiles around a used skill's target whose units it may have changed (an area, a push)
var _touched := {}  # unit -> true: looked at again on the next refresh
var _touch_all := true  # ...every unit is
var _sweep := 0
var _doubts := {}  # unit -> {cell: hint}: what its last look put in `dubious`


func _touch_near(c: Vector2i, r: int) -> void:
	for u: Unit in battle.units.values():
		if Command.tiles(u.cell, c) <= r:
			_touched[u] = true


func _on_touch_walk(u: Unit, from: Vector2i, _path: Array[Vector2i]) -> void:
	_touched[u] = true
	_touch_near(from, 1)
	_touch_near(u.cell, 1)


func _on_touch_use(caster: Unit, _s: Skill, at: Variant, _dealt: int) -> void:
	_touched[caster] = true
	if at is Unit and is_instance_valid(at):
		_touched[at] = true
		_touch_near(at.cell, TOUCH_NEAR)
	elif at is Vector2i:
		_touch_near(at, TOUCH_NEAR)


# Once per change in what one viewer makes of a trick in plain view (Read.mark()), a mark pops over
# it and fades: "?" (neutral) when suspicion first lands on it, "!" in its true side's colour when
# that suspicion sees through it. seen: that viewer's last marks (marks[eyes()]), so switching eyes
# pops nothing by itself; quiet: only note them (a viewer's first look).
func _pop(u: Unit, r: Read, seen: Dictionary, quiet := false) -> void:
	var m := r.mark()
	if m == seen.get(u, Read.Mark.NONE):
		return
	seen[u] = m
	if quiet:
		return
	if m == Read.Mark.DOUBT:
		u.pop_mark("?", Color.WHITE)
	elif m == Read.Mark.CAUGHT:
		u.pop_mark("!", r.faction.primary.lightened(0.15))


# The move cost line in the tile pane: nothing for plain ground (1) or free ground, "Mv -N" for a
# real cost (a walker pictogram would read better; follow-up), a trailing "?" when the tile is
# suspicious and the cost is known.
func _move_label(cost: Variant, suspicious: bool) -> String:
	if cost == null or cost <= 1:
		return ""
	return "Mv -%s%s" % [Skill.num(cost), " ?" if suspicious else ""]


# The tile is known to be something more than it shows, its effects concealed: a hint read off it,
# or a spot where something may lurk.
func _suspicious(c: Vector2i, r: Read) -> bool:
	return r.hint != "" or c in dubious or c in suspect or r.obscured


# The tile the pane shows: the hovered one; with the pointer off the map (over a panel), the last it showed;
# before any, the selected unit's (else the leader's) - so the pane is always up, top right.
func pane_cell() -> Vector2i:
	if focus_cell != NOWHERE and battle.on_map(focus_cell):
		return focus_cell
	if hover != NOWHERE:
		return hover
	if _pane_cell != NOWHERE and battle.on_map(_pane_cell):
		return _pane_cell
	var u := selected if selected and is_instance_valid(selected) else observer()
	return u.cell if u and u.is_alive() else NOWHERE


# The tile pane: what the player's side knows of the hovered tile - its cost, a list of its
# effects (auto-scrolling when long), and notes on what's uncertain about it.
func _show_pane() -> void:
	var c := pane_cell()
	pane.visible = c != NOWHERE and battle.on_map(c) and not _panel_open()  # a tile that has gone (a pocket ended) shows nothing
	if not pane.visible:
		_pane_list = ""
		return
	_pane_cell = c
	var r := tile_view(c)
	var kind := ground(c)
	%TileMark.color = GROUND[kind]
	%TileIcon.texture = _tile_icon(c)
	%TileIcon.self_modulate = battle.map.get_cell_tile_data(c).modulate
	%TileName.text = r.name if r.name else "Unknown ground"
	var suspicious := _suspicious(c, r)
	%TileCost.text = _move_label(r.cost, suspicious)
	%TileCost.visible = %TileCost.text != ""
	var effects := _tile_effects(c, r)
	var notes := _tile_notes(c, r)
	if suspicious:
		effects.append(["?", GROUND[&"unsure"]])  # something more, its effects concealed
	elif effects.is_empty() and notes.is_empty() and kind != &"safe":
		notes.append(["Hard to make out", MUTED])  # (plain ground says nothing: no filler line)
	var listed := "%s %s" % [c, effects]
	if listed != _pane_list:
		_pane_list = listed
		_scroll_t = 0.0
	_fill_lines(%TileLines, effects)
	_fill_lines(%TileNotes, notes)
	%TileScroll.visible = not effects.is_empty()
	_place_pane()


# [Glossary markup, colour] for each thing the tile is known to do: beneficial or detrimental, a trap,
# conditions on whoever stands there, steps in or ends a turn there (Effect.conditions: Haste's two
# effects are one line), sticky ground, and what whoever stands there is (Moist, Wet) - each kind
# named by its term.
func _tile_effects(c: Vector2i, r: Read) -> Array:
	var out := _layer_lines(c, r)
	var sig := battle.signal_at(c)  # astral power on it (Battle.signal_at); shown where it is, or on star flooring
	if sig > 0 or (sig >= 0 and battle.reached(c).any(func(l: Battle.Layer): return &"star" in l.terrain.tags)):
		out.append(["%s: %d" % [Glossary.term(&"signal"), sig], STARPOWER_TINT])
	if r.worth != null and r.worth != 0:
		out.append(["Beneficial" if r.worth > 0 else "Detrimental", FRIEND if r.worth > 0 else FOE])
	if r.trap == true:
		var t := battle.terrain(c)
		var dmg := "%dd%d" % [t.dice.x, t.dice.y] + (" x%d" % t.times if t.times != 1 else "") + (" %+d" % t.bonus if t.bonus else "")
		out.append(["%s: %s %s" % [Glossary.term(&"trap"), dmg, " ".join(t.damage_tags.filter(func(x): return x != &"trap").map(func(x): return "{x:%s}" % x))], FOE])
	for group in Effect.conditions(r.effects):
		out.append([Effect.summarize(group, true), _tone(group)])
	for when in [[r.afflicts, &"on_enter", "on entering"], [r.at_end, &"turn_end", "at turn end"]]:
		for group in Effect.conditions(when[0]):
			var n: int = group[0].turns if group[0].turns else battle.terrain(c).turns
			var span := " · {t:%d turn%s}" % [n, Prep.s(n)] if n > 0 else ""  # no turns: it lasts only while its holder stands in it
			out.append(["%s%s · %s" % [Effect.summarize(group, true), span, Glossary.term(when[1], when[2])], _tone(group)])
	if r.exit:
		out.append(["%s: +%d to leave" % [Glossary.term(&"sticky"), r.exit], MUTED])
	for t in r.tags.filter(func(t): return t not in [&"trap", &"sticky"] and String(t) not in r.name.to_lower() and not Battle.material(t)):
		out.append(["{x:%s|%s}" % [t, String(t).capitalize()], MUTED])
	return out


# [markup, colour] for the layers the player can make out on c, top down: each one's name and traits
# by term (Brittle, Unstable...), and a mending startile's progress. Under obscuring leaves, only the
# leaves themselves.
func _layer_lines(c: Vector2i, r: Read) -> Array:
	var out := []
	var shown: Array = [battle.top_layer(c)] if r.obscured else battle.reached(c)
	for l: Battle.Layer in shown:
		if l == null:
			continue
		var t := l.terrain
		var traits: PackedStringArray = []
		for pair in [[l.passes, &"lets_through"], [t.obscures, &"obscuring"], [t.cover, &"cover"], [t.brittle, &"brittle"],
				[t.unstable, &"unstable"], [t.flammable, &"flammable"], [t.windswept, &"windswept"]]:
			if pair[0]:
				traits.append(Glossary.term(pair[1]))
		out.append(["%s: %s" % [t.name, ", ".join(traits)] if not traits.is_empty() else t.name, MUTED])
		if l.repair_goal > 0:
			out.append(["%s: %d/%d" % [Glossary.term(&"repairing"), l.repairing, l.repair_goal], STARPOWER_TINT])
	return out


func _tone(group: Array[Effect]) -> Color:
	return FRIEND if group.reduce(func(sum: int, e: Effect): return sum + e.helps(), 0) > 0 else FOE


# [text, colour] for what's uncertain about the tile, and how it bears on the selected unit.
func _tile_notes(c: Vector2i, r: Read) -> Array:
	var out := []
	if r.hint:
		out.append([_sentence(r.hint), GROUND[&"unsure"]])
	var eye := eyes()
	if eye and eye.suspects(c) > 0 and (c in dubious or c in suspect):
		out.append(["Suspicious of it: %d" % eye.suspects(c), GROUND[&"unsure"]])  # (each Clairvoyance ping, each look adds one)
	if c in dubious:
		out.append(["Something may be here" + (": " + dubious[c] if dubious[c] else ""), GROUND[&"unsure"]])
	if c in battle.snares and battle.snares[c].faction == command.faction() and tile_view(c).trap == true:
		out.append(["Set by %s" % _name(battle.snares[c].by), GOLD])
	for z in battle.zones:
		if c in z.levels and z.faction == command.faction():
			out.append(["Your %s cover %d%s, %d turns left" % [z.kind, z.levels[c], " (hides only your side)" if z.allied else "", z.turns], MUTED])
	if c in battle.debris and r.net >= 0:
		var d: Battle.Debris = battle.debris[c]
		out.append([d.kind + (": left by %s hiding" % _name(d.by) if d.faction == command.faction() else ": someone hid nearby?"),
				MUTED if d.faction == command.faction() else GROUND[&"unsure"]])
	if battle.on_lattice(c):
		var what := Glossary.term(&"starpane")
		if c in battle.starpower:  # an empty source isn't "0% full": it reads as the tile it is until it holds Power
			what = "Starpower source, %d%% full" % roundi(100.0 * battle.charge[c] / Battle.STAR_CAPACITY) if battle.charge[c] > 0 else (r.name if r.name else "Startile")
		var rate := "Power back x%s" % Skill.num(snappedf(battle.star_rate(c), 0.1)) if battle.star_source(c) != null else "linked to no source"
		out.append(["%s: %s" % [what, rate], STARPOWER_TINT])
	for m: Battle.Mark in r.marks:
		var ours := m.faction == command.faction()
		if m.kind == &"earthwork":
			var who := " (yours): your enemies pay" if ours else ": you pay"
			out.append(["%s%s 50%% more to enter, {t:%d turns} left" % [Glossary.term(&"disturbed_earth"), who, m.turns], FRIEND if ours else FOE])
		else:
			out.append([_mark_note(m, ours), FRIEND if ours else FOE])
	var u := selected if selected and known(selected) else null
	var there := unit_seen(c)
	if u and there and there != u:
		var extra := battle.pass_cost(u, there)
		out.append(["Walking through %s costs %s %s movement" % [_name(there), Skill.num(absf(extra)), "less" if extra < 0.0 else "more"],
				FRIEND if extra < 0.0 else MUTED])  # (extra: on top of the tile's own cost; below 0, a Relay's shove)
	if u and r.cost != null:
		var t := battle.terrain(c)
		var own := maxf(t.enter + u.stat(&"move_cost", t.tags), 0.0)
		if not is_equal_approx(own, t.enter):
			out.append(["%s pays %s to enter" % [_name(u), Skill.num(own)], MUTED])
		for skill in u.paused_on(t.tags):
			out.append(["%s's %s stops working here" % [_name(u), skill.name], MUTED])
	return out


# What a mark on a tile says: its name, whom it's for, what it does when they come on (or end a turn there), and how long it has.
func _mark_note(m: Battle.Mark, ours: bool) -> String:
	var who: String = {&"allies": "allies", &"foes": "foes", &"any": "anyone"}[m.who]
	var does: Array[String] = []
	if m.cost > 0.0:
		does.append("%s more movement" % Skill.num(m.cost))
	for e in m.effects:
		does.append(e.describe(m.rank))
	return "%s%s, for %s %s: %s, {t:%d turns} left" % [m.name, " (yours)" if ours else "", who, "entering" if m.on == &"enter" else "ending a turn there",
			"; ".join(does) if not does.is_empty() else "marks the ground", m.turns]


func _fill_lines(box: Container, lines: Array) -> void:
	_clear(box)
	for line in lines:
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.scroll_active = false
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.text = Glossary.rich(line[0])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = pane.custom_minimum_size.x - 14  # wrap at the pane's width from the start
		l.add_theme_color_override(&"default_color", line[1])
		box.add_child(l)


func _auto_scroll(delta: float) -> void:
	var lines: Control = %TileLines
	var span: float = lines.get_combined_minimum_size().y - PANE_LIST
	if span <= 0.5:
		%TileScroll.scroll_vertical = 0
		lines.modulate.a = 1.0
		return
	_scroll_t += delta
	var travel := maxf(span / SCROLL_SPEED, 1.0)
	var marks := [SCROLL_FADE, SCROLL_FADE + SCROLL_HOLD, SCROLL_FADE + SCROLL_HOLD + travel,
			SCROLL_FADE + SCROLL_HOLD * 2.0 + travel, SCROLL_FADE * 2.0 + SCROLL_HOLD * 2.0 + travel]
	var t := fmod(_scroll_t, marks[4])
	var down := 0.0
	var alpha := 1.0
	if t < marks[0]:
		alpha = t / SCROLL_FADE
	elif t >= marks[1] and t < marks[2]:
		down = slow_middle((t - marks[1]) / travel)
	elif t >= marks[2]:
		down = 1.0
		if t >= marks[3]:
			alpha = 1.0 - (t - marks[3]) / SCROLL_FADE
	%TileScroll.scroll_vertical = roundi(down * span)
	lines.modulate.a = alpha


# 0..1 -> 0..1, moving fastest at the ends and slowest in the middle.
static func slow_middle(u: float) -> float:
	return u + SCROLL_EASE * sin(TAU * u) / TAU


# The map as the HUD's corners see it: [top left, bottom right] of what's on screen of it, right of the left
# panel (a small map doesn't reach them), 3 px in.
func _corners() -> Array[Vector2]:
	var view := pane.get_viewport_rect().size
	var lo := Vector2(3, 3)
	var hi := view - Vector2(3, 3)
	var lb := left_rect()
	if lb.get_center().x < view.x / 2.0:  # the left bar, on the left as the HUD puts it (or the right, if Adjust UI moved it there)
		lo.x = lb.end.x + layout.gap
	else:
		hi.x = lb.position.x - layout.gap
	var map := battle.map
	var used := map.get_used_rect()
	var half := Vector2(map.tile_set.tile_size) / 2.0
	var xf := battle.get_viewport().get_canvas_transform() * map.get_global_transform()
	lo = lo.max(xf * (map.map_to_local(used.position) - half) + Vector2(3, 3))
	hi = hi.min(xf * (map.map_to_local(used.end - Vector2i.ONE) + half) - Vector2(3, 3))
	return [lo, hi]


# Always the map's top right corner (it fades while the view scrolls: _fade_pane()).
func _place_pane() -> void:
	var want: float = %TileLines.get_combined_minimum_size().y
	%TileScroll.custom_minimum_size.y = minf(want, PANE_LIST)
	pane.reset_size()
	var at := _corners()
	var at_x: float = at[1].x - pane.size.x
	var y: float = at[0].y
	for k: String in ["system", "turn"]:  # never under a section (Help and Settings above it by default; wherever Adjust UI put them)
		var r := layout.section(k).get_global_rect()
		if Rect2(at_x, y, pane.size.x, pane.size.y).intersects(r):
			y = r.end.y + layout.gap
	pane.position = Vector2(at_x, y)


# The view moved (the camera glides, pans, or follows): the pane goes faint; still for a moment, it returns.
func _fade_pane(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var now: Variant = cam.get_screen_center_position() if cam else null
	var moved: bool = now != null and _view_at != null and not (now as Vector2).is_equal_approx(_view_at)
	_view_at = now
	_still = 0.0 if moved else _still + delta
	pane.modulate.a = fade_step(pane.modulate.a, _still < PANE_REST, delta)


# The pane's opacity a frame on: down to PANE_FADED quickly while the view scrolls, back up more slowly.
static func fade_step(alpha: float, scrolling: bool, delta: float) -> float:
	return move_toward(alpha, PANE_FADED if scrolling else 1.0, (PANE_FADE_OUT if scrolling else PANE_FADE_IN) * delta)


# The objective panel: the map's top left (the pane's top right mirrored).
func _place_objective() -> void:
	objective.reset_size()
	objective.position = _corners()[0]


# What the battle asks of the player's side, as the objective panel lists it: the map's own objectives
# (Battle.objectives), else - where the fight is to the last one standing - the foes left.
func objective_lines() -> Array[String]:
	var out := battle.objective_lines(command.faction())
	var foes := battle.units.values().filter(func(u: Unit): return u.is_alive() and u.faction != null and not u.faction.neutral and not Faction.friends(u.faction, command.faction()))
	if not battle.lasting.any(func(f: Faction): return not Faction.friends(f, command.faction())):
		out.push_front(foes_text(foes.filter(func(u: Unit): return unit_seen(u.cell) == u).size(), not battle.sight))
	return out


# "Foes left: 3", or with fog (the count of the unseen is unknown) "Foes left: 3+" (none seen: "?").
static func foes_text(seen: int, exact: bool) -> String:
	return "Foes left: %d" % seen if exact else ("Foes left: %d+" % seen if seen > 0 else "Foes left: ?")


func _show_objective() -> void:
	var lines := objective_lines() if battle.phase != Battle.Phase.OVER else ([] as Array[String])
	_objective_on = not lines.is_empty()
	var key := "\n".join(lines)
	if key == _objective_key:
		return
	_objective_key = key
	_clear(%ObjectiveLines)
	for t in lines:
		var l := Label.new()
		l.text = t
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%ObjectiveLines.add_child(l)


func _tile_icon(c: Vector2i) -> Texture2D:
	var map := battle.map
	var key := [map.get_cell_source_id(c), map.get_cell_atlas_coords(c)]
	if key not in _icons:
		var src := map.tile_set.get_source(key[0]) as TileSetAtlasSource if map.tile_set.has_source(key[0]) else null  # no cell: source -1
		if not src:
			return null
		var tex := AtlasTexture.new()
		tex.atlas = src.texture
		tex.region = src.get_tile_texture_region(key[1])
		_icons[key] = tex
	var art: Texture2D = battle.top_layer(c).terrain.look if battle.top_layer(c) else null
	if art and _icons[key] is AtlasTexture:  # a layer with art of its own (Stardust) over the ground: the ground with it on, as the map draws it
		var lk := [key, art]
		if lk not in _icons:
			var img: Image = _icons[key].get_image()
			var top := art.get_image()
			img.convert(Image.FORMAT_RGBA8)
			top.convert(Image.FORMAT_RGBA8)
			img.blend_rect(top, Rect2i(Vector2i.ZERO, top.get_size().min(img.get_size())), Vector2i.ZERO)
			_icons[lk] = ImageTexture.create_from_image(img)
		return _icons[lk]
	return _icons[key]


func _open_skills() -> void:
	skills.open(selected, _name(selected), _can_spend(selected))


# Skill points are the player's to spend for the leader and the party.
func _can_spend(u: Unit) -> bool:
	return u != null and not busy and command.ours(u)


func _on_unlocked(s: Skill) -> void:
	var u := skills.unit
	if _can_spend(u) and u.unlock(s):
		_log("%s learns %s" % [_tag(u), s.name])
		_keep_bar(u)
		_rebuild_bar()
	_mark()


func _on_raised(s: Skill) -> void:
	var u := skills.unit
	if _can_spend(u) and u.raise(s):
		_log("%s raises %s to rank %s" % [_tag(u), s.name, Skill.roman(u.rank(s))])
		_rebuild_bar()
	_mark()


# Spec Automatically (held, on the skills screen): its points spent as an NPC's are (Unit.auto_spec()).
func _on_auto_spec() -> void:
	var u := skills.unit
	if _can_spend(u):
		var had := u.purchases.size()
		var n := u.auto_spec()
		if n > 0:
			_log("%s specs automatically: %s" % [_tag(u), ", ".join(u.purchases.slice(had).map(func(p: Array): return "%s %s" % [p[0].name, Skill.roman(u.own_rank(p[0]))]))])
			_keep_bar(u)
			_rebuild_bar()
	_mark()


func _on_leveled() -> void:
	var u := skills.unit
	if _can_spend(u) and u.level < Unit.MAX_LEVEL:
		u.level_up()
		_log("%s reaches level %d" % [_tag(u), u.level])
	_mark()


func _open_book() -> void:
	var u := selected
	spellbook.open(u, _name(u), _editable(u), func(s: Skill) -> bool: return _orders(u) and command.may_use(u, s))


func _rebuild_bar() -> void:
	SkillSlot.rebuild(bar, _bar_slots(selected if selected and hand(selected) else null), bar_bottom, _on_dropped, _on_cleared, _click_slot)


# Moves the skills bar (the bar and the band after it) between the left panel and a bar along the bottom of the screen, where each
# skill is a square in up to three rows (Settings; the user, 2026-12-08 and 2026-12-21). Both are the same nodes, so nothing else changes.
func place_bar(bottom: bool) -> void:
	bar_bottom = bottom
	var t := HudTuning.current()
	var col: Control = $Root/Left/Column
	var box: Container = %Box
	var target: Control = box if bottom else col
	for n: Control in [bar, trait_bar]:
		if n.get_parent() != target:
			n.reparent(target, false)
	if not bottom:
		col.move_child(bar, 2)
		col.move_child(trait_bar, 3)
	else:
		box.move_child(bar, 0)
		box.move_child(trait_bar, 1)
	for sc: SlotColumns in [bar, trait_bar]:
		sc.horizontal = bottom
		sc.side = _square_side()
		sc.side_min = t.square_min
		sc.most_rows = t.square_rows
		for c: SkillSlot in sc.get_children():
			c.set_square(bottom)
		sc.update_minimum_size()
		sc.queue_sort()
	bottom_bar.anchor_right = 0.0  # (placed by hand: _place_windows())
	bottom_bar.visible = bottom and bar.visible
	_dirty = true


# Where the skills bar stands now (InputScheme.layout()): the setting, and for Default the input scheme and the window; moved if that changed.
func _relayout() -> void:
	var win := Vector2(get_tree().root.size)
	if win.x < 480.0 or win.y < 270.0:
		win = Vector2(480, 270)  # a window under the design size is drawn as designed (ScreenFit): a headless run's 100x100 among them
	var want := InputScheme.layout(bar_layout, scheme(), win) == InputScheme.BOTTOM
	if want != bar_bottom or bottom_bar.anchor_right != 0.0 or bar.side != _square_side():
		place_bar(want)


# A bottom square's side: larger on a touchscreen, a fingertip's target.
func _square_side() -> float:
	var t := HudTuning.current()
	return t.square_touch if scheme() == InputScheme.MOBILE else t.square


# The input scheme now (InputScheme, the autoload Controls): a desktop's where there is none (a headless test).
func scheme() -> StringName:
	var controls := get_node_or_null(^"/root/Controls")
	return controls.scheme if controls else InputScheme.DESKTOP


func _on_scheme(_now: StringName) -> void:
	_relayout()
	_mark()


# How the slots' number keys are drawn now (InputScheme.key_look()).
func key_look() -> InputScheme.Keys:
	return InputScheme.key_look(scheme(), _by_key, _key_seen)


# Hotbar slots shown for u: all of them, but its clover slot (the last) only while it's lucky - unlucky,
# it's gone, though it remembers what was in it for when the luck comes back.
func _bar_slots(u: Unit) -> int:
	if not u:
		return Unit.SLOTS
	var c := u.clover()
	if c >= 0 and u.luck <= 0:
		return c
	return u.bar_size()


func _refresh_bar() -> void:
	if selected:
		selected.sync_bar()  # its bar up to date with what it has newly got (auto-equip)
	_rebuild_bar()
	var u := selected if selected and hand(selected) else null
	bar.visible = u != null or not selected  # other sides' skills aren't the player's to see
	_refresh_traits(u if bar.visible else null)
	trait_bar.visible = bar.visible
	var orders := u != null and _orders(u)
	var edit := u != null and _editable(u)
	var r := view(u) if u and u != command.leader else null
	if not spellbook.visible:
		_put = -1
	var keys := key_look()
	for slot: SkillSlot in bar.get_children():
		var i := slot.index
		slot.key_look = keys
		slot.marked = _put == i
		var s: Skill = u.hotbar[i] if u and i < u.hotbar.size() else null
		var locked := u != null and hand(u) and u != command.leader and not command.slot_open(u, i)
		var works := u == null or u.slot_works(i)
		var sense := skill_sense(u, s, r)
		var off: int = u.disabled.get(s, 0) if u and s else 0
		var usable := orders and s != null and sense > 0 and not locked and works and off == 0 and not u.bonus_off(i) and (s.passive or u.can_afford(s)) and not (s and (u.rest_tapped(s) or u.rest_blocks(s)))  # a rest skill is tapped once it could no longer rest
		slot.set_state(i, s, u.rank(s) if s else 0, s != null and s == armed, s != null and u.is_on(s), usable, edit and not (s and s.pillar()), locked, sense, u.mods(s).label() if s else "", u)
		var holder: Skill = u.skill_at(i) if u and not s else null  # a slot another skill spans
		slot.set_badge(_charges(u, s))
		slot.set_cover(holder, holder.slots_taken() if holder else 0)
		slot.set_kind(u.slot_kind(i) if u else &"", works)
		var bonus: Variant = u.bonus_slots().get(i) if u else null  # Cram's caster bonus slots
		slot.set_bonus(bonus[0] if bonus != null else &"", bonus[1] if bonus != null else 0, u.bonus_why(i) if bonus != null else "")
		slot.set_lent(u.lent_by(s) if u and s and sense == 2 else "")
		slot.label = u.skill_name(s) if u and s else ""
		var taken := u != null and s != null and u.base_rank(s) > 0 and u.rank(s) == 0  # a level curse took it back (Unit.unranked())
		slot.set_off(maxi(off, 1) if taken else off, u != null and s != null and (u.cursed.has(s) or taken), u != null and u.sealed(i), u.disabled_by.get(s) if u != null and s != null else null)
		var to: Variant = u.switching() if u and s and u.channel and u.channel.skill == s else null
		slot.set_switching("" if to == null else "Energy" if to is StringName else to.name)
		if locked:
			slot.tooltip_text += "\n" + _why_locked(u)
		slot.set_exhausted(u.exhaustion.of(s, _quick_next(u, i, s)) if u and s and sense == 2 and not s.passive else 0.0)  # (the selected slot shows what its re-tap would cost)
		_hue_slot(slot, u, s, r)
		slot.set_meta(SlotColumns.RUN, u.span(s).size() if u and s else 1)  # a skill spanning several slots is one tall button: kept in a column
	bar.update_minimum_size()  # (what they say of themselves changes how it wraps)


# How many in-battle prep uses (the ones a skill grants, Prep.granted(): a Surveyor's Surveys) u has left, while it could still rest
# (Unit.rest_eligible()): what the Prep button spends (F180). Gossip's are its skill's own cast (Battle.prep_use()), not these.
func prep_left(u: Unit) -> int:
	if u == null or battle.phase != Battle.Phase.TURNS or not u.rest_eligible():
		return 0
	var n := 0
	for id: StringName in Prep.USES:
		if Prep.granted(id) and not Prep.USES[id].get("tell", false):
			n += battle.uses_left(u, id)
	return n


func _arm_prep(on: bool) -> void:
	if on and prep_left(selected) > 0:
		aim = false
		picked.clear()
		prep_aim = true
	else:
		prep_aim = false
	_replan()
	_mark()


# The charges s has left to spend while its unit rests (the badge on its card): its preparation use's count left (Prep.use_of(): Tea Talk's
# Gossips, a Surveyor's Surveys) while the unit could still rest, 0 otherwise (none shown).
func _charges(u: Unit, s: Skill) -> int:
	if u != null and s != null and Mindpalace.rewinds_by(s):
		return battle.mind.left(u)  # the undos it has left this battle
	if u == null or s == null or battle.phase not in [Battle.Phase.PREP, Battle.Phase.TURNS] or not u.rest_eligible():
		return 0
	var id := Prep.use_of(s)
	return battle.uses_left(u, id) if id != &"" else 0


# The band after the hotbar's last slot (band()): one SkillSlot each, drawn apart (SkillSlot.trait_slot). They take no slot,
# so no drag or clearing reaches them; suppressed ones dim. One cast or switched has a number after the bar's and is used
# by it or a click, as a hotbar slot is (use_slot(): index hotbar.size() + its place); an always-on passive has none.
func _refresh_traits(u: Unit) -> void:
	var list: Array[Skill] = band(u) if u else ([] as Array[Skill])
	if trait_bar.get_child_count() != list.size():
		for c in trait_bar.get_children():
			trait_bar.remove_child(c)
			c.queue_free()
		for k in list.size():
			var t := SkillSlot.new()
			t.trait_slot = true
			t.set_square(bar_bottom)
			t.pressed.connect(_use_band.bind(k))
			trait_bar.add_child(t)
	var r := view(u) if u and u != command.leader else null
	var orders := u != null and _orders(u)
	var keys := key_look()
	for k in list.size():
		var t: SkillSlot = trait_bar.get_child(k)
		t.key_look = keys
		var s := list[k]
		var i := u.hotbar.size() + k
		var sense := skill_sense(u, s, r)
		var off: int = u.disabled.get(s, 0)
		var on := u.is_on(s) if s.toggle else true
		var usable := not u.traits_suppressed() if SkillSlot.muted(s) else \
				(orders and sense > 0 and _open(u, i) and off == 0 and not u.traits_suppressed() and (s.passive or u.can_afford(s)) and not (u.rest_tapped(s) or u.rest_blocks(s)))
		t.set_state(bar.get_child_count() + k if not SkillSlot.muted(s) else -1, s, u.rank(s), s == armed and i == slot, on, usable, false, false, sense, u.mods(s).label(), u)
		t.set_badge(_charges(u, s))
		t.set_lent(u.lent_by(s) if sense == 2 else "")
		t.set_off(off)
		_hue_slot(t, u, s, r)
		if u.traits_suppressed():
			t.tooltip_text = "Suppressed: it does nothing while its traits are\n" + t.tooltip_text
	trait_bar.update_minimum_size()


# A click on the band's entry k (band()): used as its number key is.
func _use_band(k: int) -> void:
	if selected:
		_click_slot(selected.hotbar.size() + k)


# A click or tap on slot i: used as its key would be, but the numbers mute (InputScheme.key_look(): hotkeys aren't expected now).
func _click_slot(i: int) -> void:
	_by_key = false
	use_slot(i)


# A slot's stat fill and states (SkillSlot.set_hue()): how much of what s does u's stats bring, as the player's side foresees it from the
# scores it makes out (the leader knows its own whole: Judgement.own(); an ally as its read judges it, r.judged; nothing judged, no fill),
# and what is on the skill (Hue.skill_states()).
func _hue_slot(slot: SkillSlot, u: Unit, s: Skill, r: Read) -> void:
	if u == null or s == null:
		slot.set_hue({}, {}, [] as Array[StringName])
		return
	var seen: Dictionary = Judgement.own(u).stats if u == command.leader or r == null else (r.judged.stats if r.judged else {})
	slot.set_hue(Hue.impact(s, u.rank(s), seen), seen, Hue.skill_states(u, s))


# How much of u's skill s the player's side makes out (r: its read of u): 2 all of it (the leader's
# own, or net 3), 1 its name (an ally's kit), 0 nothing - an unperceptive side can't use it.
func skill_sense(u: Unit, s: Skill, r: Read) -> int:
	if u == null or s == null or u == command.leader or s in Command.BASIC or s in r.skills:
		return 2
	return 1 if s in r.kit else 0


func _on_dropped(i: int, s: Skill, _from: int) -> void:
	var u := selected
	if u and _editable(u):
		if i == u.clover() and battle.phase == Battle.Phase.TURNS and battle.turn != u.faction:
			_say("A clover slot is filled on its unit's own turn")
		elif not u.bar_place(s, i):
			var why := u.bar_refusal(s, i, _name(u))
			if why != "":
				_say(why)
		_keep_bar(u)
		_mark()


# A pad's accept on a spellbook entry already shown: onto the bar where it goes by itself, or off it if it is there (the drag and the right click, by hand).
func _on_equip_asked(s: Skill) -> void:
	var u := selected
	if not u or u != spellbook.unit or not _editable(u):
		return
	var at := u.hotbar.find(s)
	if at >= 0:
		_on_cleared(at)
	elif u.equip_skill(s):
		_keep_bar(u)
		_mark()
	else:
		_say("%s has no slot to take %s" % [_name(u), s.name])


func _on_cleared(i: int) -> void:
	if selected and _editable(selected):
		if i == slot:
			aim = false
		selected.bar_clear(i)
		_keep_bar(selected)
		_mark()


func _refresh_buttons() -> void:
	var u := selected
	var why := _why_idle(u)  # a greyed Invite says why on hover (Hold is a basic command on the ally's own bar: the user, 2026-12-22)
	var prep := prep_left(u) if u and _orders(u) else 0
	prep_button.visible = prep > 0
	prep_button.text = "Prep %d" % prep
	prep_button.set_pressed_no_signal(prep_aim and prep > 0)
	prep_button.tooltip_text = "Spend one of this unit's preparation uses (Survey, Evaluate, Inquire) on a unit or tile: click it. Right click or %s steps back" % Pad.key(&"cancel")
	var member := u != null and u in command.party
	party_button.text = "Dismiss" if member else "Invite"
	party_button.disabled = not (u and my_turn() and (member or command.can_join(u)))
	party_button.tooltip_text = "Let %s go from your party (%s)" % [_name(u), Pad.key(&"party")] if member else \
			"Invite the selected ally to your party (%s)\n%s" % [Pad.key(&"party"), why if why != "" else (_why_no_join(u) if u else "Select an ally first")]
	_refresh_phase_box()
	var prepping := battle.phase == Battle.Phase.PREP
	var over := battle.phase == Battle.Phase.OVER
	end_button.visible = not over  # nothing left to end or hand over once the battle is: the Victory panel and the log say the rest
	auto_button.visible = not over
	end_button.disabled = not (my_turn() or prepping)
	end_button.tooltip_text = _end_tip() if not end_button.disabled else ""  # greyed: the lit side in the turn order says whose turn it is
	var runs := battle.phase != Battle.Phase.OVER and u != null and u.faction == command.faction() and u.is_alive()
	auto_button.disabled = not runs
	auto_button.set_pressed_no_signal(runs and command.autoed(u))
	var held := Pad.key(&"auto_battle")  # (the scene's tooltips don't know which key, or button, it is)
	auto_button.tooltip_text = "Auto: %s\nLeave the selected unit to its own behaviour, as any unit you don't command. The leader's is the whole party's (hold %s anywhere)" % ["your whole party plays itself" if command.auto_party else "off", held]
	book_button.tooltip_text = Pad.hint("Spellbook", &"spellbook")
	end_button.theme_type_variation = &"Primary" if prepping else &""  # Begin is the screen's one main action
	end_button.text = "Begin" if prepping else ("Ending..." if _ending != 0 else ("Pass" if _my_interrupt() else "End turn"))  # its key on the tooltip: beside the dock's icons there's no room
	if prepping:
		end_button.tooltip_text = Pad.hint("Begin", &"end_turn")
	%BookClose.tooltip_text = "Close (%s or %s)" % [Pad.key(&"spellbook"), Pad.key(&"cancel")]
	%SkillsClose.tooltip_text = "Close (%s or %s)" % [Pad.key(&"skills"), Pad.key(&"cancel")]
	%HelpClose.tooltip_text = "Close (%s or %s)" % [Pad.key(&"help"), Pad.key(&"cancel")]
	%LogIcon.tooltip_text = "Log (%s)" % Pad.key(&"log")
	%LogClose.tooltip_text = "Close (%s or %s)" % [Pad.key(&"log"), Pad.key(&"cancel")]


# A side in the turn order (_refresh_side()): its colour and initiative total, lit while it is its turn.
func _side_chip(f: Faction, now: bool) -> Control:
	var chip := HBoxContainer.new()
	chip.name = f.name
	chip.add_theme_constant_override(&"separation", 1)
	chip.tooltip_text = "%s%s · initiative %d" % [f.name, " (you)" if f == command.faction() else "", battle.total(f) if f in battle.rolls else 0]
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(5, 5)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.color = shade(f.primary)
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(swatch)
	var n := Label.new()
	n.theme_type_variation = &"Small"
	n.text = str(battle.total(f)) if f in battle.rolls else "-"
	n.add_theme_color_override(&"font_color", (GOLD if f == command.faction() else Color.WHITE) if now else MUTED)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(n)
	chip.modulate.a = 1.0 if now else 0.55
	return chip


func _refresh_side() -> void:
	round_label.text = "Round %d" % maxi(round_no, 1)
	round_label.get_parent().visible = battle.phase != Battle.Phase.PREP  # no rounds, nor a turn order, before the roll
	_show_objective()
	_clear(order_list)
	for f in battle.order:  # the sides in turn order: a swatch of each one's colour and its initiative; whose turn it is lit, the rest dim
		order_list.add_child(_side_chip(f, f == battle.turn and battle.phase == Battle.Phase.TURNS))
	party_title.text = "PARTY  %d/%d  (?)" % [command.party.size(), command.party_size()]
	var owner := get_viewport().gui_get_focus_owner()
	var kept := owner.get_index() if owner and owner.get_parent() == roster else -1  # (a pad's focus on a row survives the rebuild)
	_clear(roster)
	for u in [command.leader] + command.party:
		var b := Button.new()
		b.icon = u.sprite.sprite_frames.get_frame_texture(&"default", 0)
		b.expand_icon = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 14
		b.disabled = not u.is_alive()
		var nm := MarqueeLabel.new()  # a long name scrolls instead of clipping
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.text = _name(u)
		nm.color = b.get_theme_color(&"font_disabled_color" if b.disabled else &"font_color", &"Button")
		b.add_child(nm)
		nm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		nm.offset_left = 18
		nm.offset_right = -3
		b.tooltip_text = "%s · HP %d/%d\n%s" % [_name(u), Perception.felt(u, u.hp), Perception.felt(u, u.max_hp), "Leader" if u == command.leader else
				"Party member: hears orders from %s" % _tiles(command.party_reach())]
		b.pressed.connect(select.bind(u))
		_roster_flash(b, u)
		var hp := ProgressBar.new()
		hp.show_percentage = false
		hp.max_value = Perception.felt(u, u.max_hp)
		hp.value = Perception.felt(u, u.hp)
		hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hp)
		hp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		hp.offset_left = 3
		hp.offset_right = -3
		hp.offset_top = -3
		hp.offset_bottom = -2
		roster.add_child(b)
		if kept == b.get_index() and b.is_visible_in_tree() and not b.disabled:
			b.grab_focus.call_deferred()
	var help := _party_help()
	party_title.tooltip_text = help
	for i in command.party_size() - command.party.size():
		var l := Label.new()
		l.theme_type_variation = &"Muted"
		l.text = "  open slot"
		l.add_theme_color_override(&"font_color", Color(MUTED, 0.75))
		roster.add_child(l)  # (no tip: the title's, with its "(?)", says how the party works)


# A party row's flash as its unit takes damage: a red tint, muted (HudTuning.party_flash) and slow to fade, not a blink. The row is
# rebuilt on every refresh, so the tint carries on from where the last one's fade had got to.
func _roster_flash(row: Control, u: Unit) -> void:
	var t := HudTuning.current()
	var left: float = t.party_flash_secs - (Time.get_ticks_msec() / 1000.0 - _pain.get(u, -100.0))
	if left <= 0.0 or not u.is_alive():
		return
	var tint := ColorRect.new()
	tint.name = &"Flash"
	tint.color = Color(FOE, t.party_flash * left / t.party_flash_secs)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tint)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.create_tween().tween_property(tint, "color:a", 0.0, left)


# How the party and orders work, for the party header's tooltip.
func _party_help() -> String:
	var leader := _name(command.leader)
	var n := command.slots()
	return "\n".join([
		"Your party: up to %d %s (%s's charisma)." % [command.party_size(), "ally" if command.party_size() == 1 else "allies", leader],
		"Select an ally within %s of %s and press P to invite it; P again lets it go." % [_tiles(command.reach()), leader],
		"Orders reach allies within %s of %s; party members hear them from %s." % [_tiles(command.reach()), leader, _tiles(command.party_reach())],
		"Commanded allies use Skills slot%s 1%s." % [Prep.s(n), "" if n == 1 else "-%d" % n] if n > 0
				else "Commanded allies only take move orders.",
	])


static func _sentence(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _tiles(n: float) -> String:
	return "%s %s" % [Skill.num(n), "tile" if is_equal_approx(n, 1.0) else "tiles"]


func _clear(box: Container) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


# What Recovery Endurance's rule has taken off its maxes for good (Unit.burnt): "Burnt -3 HP", one chip a pool.
func _burnt_chips(u: Unit, chips: Array) -> void:
	for pool in u.burnt:
		var what: String = pool.short() if pool is Reserve else ("HP" if pool == &"hp" else ("PW" if u.powered() else "EN"))
		chips.append(["Burnt -%d %s" % [u.burnt[pool], what], FOE])


# Its unease (Anxiety), where its side knows it: the weight it carries and what it costs it, as a chip (Resolve is its status icon, effect_icons()).
func _unease_chips(u: Unit, chips: Array) -> void:
	if u.unease > 0.0:
		chips.append(["Uneasy %s" % Skill.num(snappedf(u.unease, 0.1)), FOE if u.unease >= AnxietyTuning.current().cap * 0.5 else GOLD])


# A primed status (Unit.prime(): a Chant's next skill, a rank up) as a chip with its tags - "Primed ?? Warlock" - a glance for what the next skill
# will be, in place of a two-letter status icon (effect_icons() leaves it out). Its own side's only: a rival's focus is not read off it.
func _primed_chips(u: Unit, chips: Array) -> void:
	for e: Effect in u.timed:
		if e.stat == &"primed":
			chips.append(["%s %s" % [e.name, " ".join(e.tags.map(func(t: StringName) -> String: return String(t).capitalize()))] if not e.tags.is_empty() else e.name, GOLD])


# A keeper's Bond (Unit.bond_points(): its gear and skills tagged bond, F227) and its pet's loyalty rank against what their Bond lets it reach
# (Partners.cap()), as chips on the card of a kept pair where its side knows them.
func _bond_chips(u: Unit, chips: Array) -> void:
	var m := u.mate()
	if m == null:
		return
	if m.keeper == u:
		chips.append(["Bond %s" % Skill.num(u.bond_points()), GOLD])
	else:
		chips.append(["Loyalty %d/%d" % [u.loyalty, Partners.cap(m, u)], GOLD if u.devoted else MUTED])


func _info(u: Unit) -> Dictionary:
	var info := {look = u.sprite.sprite_frames.get_frame_texture(&"default", 0)}
	var chips := []
	if u == command.leader:  # it knows itself; everyone else, the side sees as it reads them
		info.name = _name(u)
		var kind := " ".join([u.race.name if u.race else "", u.role.name if u.role else ""]).strip_edges()
		info.sub = kind if kind else ", ".join(u.tags)
		chips.append(["Leader", GOLD])
		chips.append(["Lv %d" % u.lv(), MUTED])  # a chip of its own, after who it is (the kind under the head is shorter for it)
		if u.asleep():
			chips.append(["Asleep", SLEEP])
		if u.restless():
			chips.append([RESTLESS, FOE])
		if u.bio:  # its own side knows its bio
			for p in u.bio.properties:
				chips.append([p.name, MUTED])
			if u.bio.behaviour:
				chips.append([String(u.bio.behaviour).capitalize(), MUTED])
			for t in u.bio.also:  # the further tempers beside it (a Starman's)
				if t != u.bio.behaviour:
					chips.append([String(t).capitalize(), MUTED])
		_heart_chips(u, chips)
		_burnt_chips(u, chips)
		_unease_chips(u, chips)
		_primed_chips(u, chips)
		_bond_chips(u, chips)
		var unsure := Perception.hp_unsure(battle, u, u)
		var rows := [["HP", Perception.felt(u, u.hp), Perception.felt(u, u.max_hp), Hue.bar(Unit.HP_COLOR, Hue.states_of(u, &"hp"))]]  # as it makes itself out (Numbed, a suspected illusion); its colour by what raises or cuts its max (Hue)
		for r in u.held_reserves():  # what it runs on first, then a second it holds (Focus)
			rows.append([u.view(r).short(), u.store(r), u.pools()[r], u.view(r).color])
		if u.holds_energy(u.energy):
			rows.append(["PW" if u.powered() else "EN", u.energy, u.max_energy, Unit.POWER_COLOR if u.powered() else Unit.ENERGY_COLOR])
		for pool in ([&"energy"] + u.held_reserves()):  # what a seal holds out of use (Unit.locked)
			if u.locked(pool) > 0:
				rows.append(["LK", "locked %d" % u.locked(pool), null, FOE])
		if u.overcharge > 0:  # Overcharge: the buffer spent before them, while it lasts
			rows.append(["OC", "+%d" % u.overcharge, null, Unit.OVERCHARGE_COLOR])
		rows.append(["RE", "%d/%d" % [u.endurance, u.endurance_max()], null, FOE if u.endurance <= 0 else MUTED])  # Recovery Endurance
		rows.append(["AP", u.ap_left() - battle.free_ap(u), u.full_ap(), AP_COLOR])  # its own: not an interrupt's free pool
		rows.append(["DF", _defense_line(u), null, MOVE_COLOR])
		info.rows = rows
		info.hp_doubt = {pale = Perception.pale(battle, u, u), unsure = unsure}
		info.judged = Judgement.own(u).card()
		info.effects = effect_icons(u) + suspicion_icons(u, u.suspicion)
		info.trims = trims(u)
		info.chips = chips
		return info
	var r := view(u)
	info.name = battle.stack_name(u, r.name, r.net) if r.name else ("Looks like a %s" % r.looks if r.looks else "Unknown")
	info.face = r.face
	var doubt := r.mark() == Read.Mark.DOUBT  # a trick it suspects: as if unaffiliated
	info.shape = r.faction == null or doubt
	info.silhouette = r.silhouette()
	var parts: PackedStringArray = []
	if r.role:
		parts.append(r.role.name)
	elif r.looks and r.name:  # its class lost on the observer: how it looks (Bio)
		parts.append(r.looks)
	elif not r.tags.is_empty():
		parts.append(" ".join(r.tags.map(func(t): return String(t).capitalize())))
	if not parts:
		parts.append(_sentence(r.hint) if r.hint else ("Kind unknown" if r.name else "Hard to make out"))
	info.sub = " ".join(parts)
	if r.faction == null:
		chips.append(["Unknown", MUTED])
	elif doubt:
		chips.append(["?", MUTED])
	elif r.stance in [&"aggressive", &"passive", &"traitor"]:
		chips.append([String(r.stance).capitalize(), FOE if r.attitude(eyes()) == &"avoid" else MUTED])
	elif known(u) and r.faction == command.faction():
		chips.append(["Party", GOLD] if u in command.party else ["Ally", shade(u.faction.primary)])
	elif r.faction == command.faction():
		chips.append(["Friendly", FRIEND])
	else:
		chips.append(["Enemy", FOE])
	if r.level != null:
		chips.append(["Lv %d" % r.level, MUTED])  # after who it is
	if command.ours(u):
		_burnt_chips(u, chips)
	if known(u):  # its own side's: how uneasy it is, what it is primed for
		_unease_chips(u, chips)
		_primed_chips(u, chips)
		_bond_chips(u, chips)
	for word in r.traits:
		chips.append([word, MUTED])
	if r.restless or (known(u) and u.restless()):  # noticed turning, or its own side knows
		chips.append([RESTLESS, FOE])
	if sleeping(u):
		chips.append(["Asleep", SLEEP])
	elif known(u) and battle.turn == command.faction() and battle.phase == Battle.Phase.TURNS:
		var given: int = command.ordered.get(u, 0)
		if command.can_order(u):
			chips.append(["Takes orders" if given == 0 or u == command.leader else "Ordered %d/%d" % [given, command.order_cap(u)], FRIEND])
		elif given > 0:
			chips.append(["Ordered", MUTED])
		elif not command.under_caps(u):
			chips.append(["Command spent", MUTED])
		else:
			chips.append(["Out of range", MUTED])
	if r.vibe:
		chips.append([r.vibe, MUTED])
	for t in r.also:  # the tempers beside its lead, read as far as its temper is
		if t != r.temper:
			chips.append([String(t).capitalize(), MUTED])
	for p in r.properties:
		chips.append([p.name, MUTED])
	if r.hp != null:
		_heart_chips(u, chips)
	var rows := []
	if r.hp != null:
		rows.append(["HP", r.hp, r.max_hp, Hue.bar(Unit.HP_COLOR, Hue.states_of(u, &"hp") if not r.effects.is_empty() else [])])  # what raises or cuts its max shows once its effects are made out
	elif r.healthy != null:
		rows.append(["HP", "Healthy" if r.healthy else "Bloodied", null, Unit.HP_COLOR if r.healthy else FOE])
	else:
		rows.append(["HP", "?", null, MUTED])
	if r.energy != null:
		rows.append(["PW" if u.powered() else "EN", r.energy, null, Unit.POWER_COLOR if u.powered() else Unit.ENERGY_COLOR])
	if known(u) and command.can_order(u):  # what it has left to follow orders with
		rows.append(["AP", u.ap_left() - battle.free_ap(u), u.full_ap(), AP_COLOR])  # its own: not an interrupt's free pool
	if r.net >= 0:
		rows.append(["DF", _defense_line(u, r.defense), null, MOVE_COLOR])
	info.rows = rows
	info.hp_doubt = {pale = r.pale, unsure = r.unsure}
	if not known(u):  # how much of it the viewer makes out, at a glance (Read.eyes()): an ally's own side needs no such signal
		info.eyes = [r.eyes(), r.eyes_doubted()]
	if r.judged:
		info.judged = r.judged.card()
	if not info.silhouette and not info.face and _defense_shows(u):  # its gear can be made out
		info.trims = trims(u)
	if known(u):
		info.effects = effect_icons(u, r.effects) + suspicion_icons(u, r.suspects)
		if info.effects.is_empty() and r.affected == true:  # it can tell something's on it, not what
			info.effects = [["?", MUTED, "Something's affecting %s; your side can't make out what" % _name(u), ""]]
	info.note = "" if r.insight.ends_with("appear otherwise.") else r.insight  # an honest unit goes without saying
	if r.temper:
		info.note = (info.note + "\n" if info.note else "") + "Seems %s." % r.temper
	for line: String in _ties(u):  # a bond the leader makes out (an easy wis check: Bonds.seen())
		info.note = (info.note + "\n" if info.note else "") + line
	if r.intention or not r.strategy.is_empty():
		info.note = (info.note + "\n" if info.note else "") + "Intends to %s%s." % [r.intention.to_lower() if r.intention else "fight",
				"; goes for the %s" % " and ".join(r.strategy) if not r.strategy.is_empty() else ""]
	info.chips = chips
	return info


# [colour, item name, icon] for each item u wears: the card's equipment, its icon (Item.icon()) with its
# trim as a banner beside it (a clear colour when it has none). The armor in the slots its skills give (Unit.plate_slots())
# follows, named for its slot ("Bulwark (Power Armor)"), worn whether the slot works now or not.
static func trims(u: Unit) -> Array:
	var out := []
	for it: Item in [u.weapon, u.armor, u.trinket]:
		if it:
			out.append([it.trim(), it.name, it.icon()])
	for slot in u.plate_slots():
		var it: Item = u.get(slot)
		if it:
			out.append([it.trim(), "%s (%s)" % [it.name, u.slot_label(slot)], it.icon()])
	return out


# The selected unit's card, with what the hovered plan would consume (spend) on its rows: a number
# drains a segment off the row's bar; "?" (an effect it can't foresee) mutes the row and flashes a ?.
func _card_info() -> Dictionary:
	var held := focused_unit()
	var info := _card_rows(held)
	var u: Unit = held if held and held != selected else selected
	if u == null:
		return info
	for r: Array in info.get("rows", []):
		if r[0] == "AP" and r[2] != null:  # its pools side by side (ap_bar()); what the plan drains rides the same row
			while r.size() < 6:
				r.append(null if r.size() == 4 else 0)
			r.append(ap_bar(u))
	return info


# Its AP as a segmented bar's data (SegmentedBar.set_segments(), for the unit card's AP row): base AP (soft yellow) at the left; dex
# AP (orange), wis AP ("skill", blue) and Con AP (whiteish yellow) layered over one another to its right (`layer`), the bar as wide as
# base AP and the longest of them. The pool the hovered plan or aimed skill draws on comes to the front (ap_front()), and what the plan
# would spend drains out of that pool first, then the shared base (Unit.pay()); a pool it won't draw on shows no drain.
func ap_bar(u: Unit) -> Dictionary:
	var t := HudTuning.current()
	var split := u.ap_split()
	var cut := {&"skill": 0.0, &"": 0.0, &"move": 0.0}
	if u == selected and not spend.is_empty():
		var uses := [[spend_skill.pays_with if spend_skill and spend_skill.pays_with else &"skill", spend.get(&"ap", 0.0)]]
		var walk := u.move_draw(spend.get(&"move", 0.0))  # a walk's tiles cost AP by the pool paying them: dex first, then base (Unit.move_draw())
		for k: StringName in walk:
			uses.append([k, walk[k]])
		var shared: float = split[&""][0]
		for use: Array in uses:
			var own := minf(use[1], split[use[0]][0] if use[0] in split else 0.0)
			cut[use[0]] = cut.get(use[0], 0.0) + own
			var rest: float = use[1] - own
			cut[&""] += minf(rest, maxf(shared - cut[&""], 0.0))
	var free := battle.free_ap(u)  # an interrupt's own pool isn't the card's
	var segs := []
	var rows := [[&"", "Base AP", t.ap_base], [&"move", "Dex AP", t.ap_dex], [&"skill", "Wis AP", t.ap_skill]]
	if split.has(AP.CON):  # Con AP (Constitution AP): the penalty buffer, whiteish yellow, a layer beside dex and wis
		rows.append([AP.CON, "Con AP", ApTuning.current().con_color])
	for row: Array in rows:
		var pair: Array = split.get(row[0], [0.0, 0.0])
		var left: float = maxf(pair[0] - (free if row[0] == &"" else 0.0), 0.0)
		segs.append({id = &"base" if row[0] == &"" else row[0], color = row[2], value = left, max = maxf(pair[1], left), drain = cut.get(row[0], 0.0), tip = row[1], layer = row[0] != &""})
	return {segments = segs, front = ap_front(u)}


# The AP pool at the front of u's bar: the one the hovered plan draws on (its skill's pays_with, else skill AP; a walk's dex AP; a
# skill with both takes its skill's), or with nothing hovered the aimed skill's. &"": neither (idle).
func ap_front(u: Unit) -> StringName:
	if u != selected or not _orders(u):
		return &""
	if spend.get(&"ap", 0.0) > 0.0 and spend_skill:
		return spend_skill.pays_with if spend_skill.pays_with else &"skill"
	if spend.get(&"move", 0.0) > 0.0:
		return &"move"
	if aiming() and armed:
		return armed.pays_with if armed.pays_with else &"skill"
	return &""


func _card_rows(held: Unit) -> Dictionary:
	var shown := held if held and held != selected else selected
	if not shown:
		return {}
	var info := _info(shown)
	var plan := spend if shown == selected else {}
	var taken := taken_split(shown)  # a hovered siphon aimed at this card's unit: the same bands the map's bars show (Overlay.taken_bands())
	if plan.is_empty() and taken.is_empty():
		return info
	var keys := {"HP": &"hp", "AP": &"ap", "EN": &"energy", "PW": &"energy"}  # (no MV bar: the walk line and the tiles show where moving gets dearer, dearer())
	for r: Array in info.get("rows", []):
		var key: Variant = keys.get(r[0])
		if key == null:
			for res in shown.held_reserves():
				if shown.view(res).short() == r[0]:
					key = res
		if key == null:
			continue
		if key in taken and r.size() == 4:
			r.append(taken[key])  # (text rows too: a foe's Energy it can't gauge gets the numbers)
		elif r[2] == null:
			continue
		elif key in plan.get("unsure", []):
			r.append("?")
		elif plan.get(key, 0.0) > 0.0:
			r.append(plan[key])
			if plan.get(&"on_hit", {}).get(key, 0.0) > 0.0:
				r.append(plan[&"on_hit"][key])  # "on hit: -N"
	return info


# Its hearts, if it has any: how many lives it has left, and whether it's down. And whether it's Downed
# (down but not out): the rounds it has left, and for one that fights on (Enmity) the skill uses left
# to it and the melee attack it owes this round.
func _heart_chips(u: Unit, chips: Array) -> void:
	if u.reviving:
		chips.append(["Down", FOE])
	if u.dbno:
		chips.append(["Downed: %d round%s left" % [u.dbno.left, Prep.s(u.dbno.left)], FOE])
		if u.dbno.spare() >= 0:
			chips.append(["%d skill use%s left" % [u.dbno.spare(), Prep.s(u.dbno.spare())], FOE if u.dbno.spare() == 0 else GOLD])
		if u.dbno.rule.melee and not u.dbno.meleed and not u.dbno.fresh:
			chips.append(["Owes a melee attack", GOLD])
	if u.deferred > 0:  # Borrowed Time: death put off, the harms taken in the window waiting to be replayed
		chips.append(["Borrowed time: %d round%s left" % [u.deferred, Prep.s(u.deferred)], FOE if u.deferred == 1 else GOLD])
		if not u.harms.is_empty():
			chips.append(["%d harm%s to replay" % [u.harms.size(), Prep.s(u.harms.size())], FOE])
	if u.lives() > 0:
		chips.append(["%d heart%s left" % [u.lives_left(), Prep.s(u.lives_left())], FOE if u.lives_left() == 0 else GOLD])


# [mark, colour, tooltip, roll] for what's timed on u, an icon per skill that put it on (its mark:
# Clever Disguise's "CD") or per condition (its first letters: "Po"), green if it helps. roll: the
# roll it was put on with, where the player knows it (roll_known()), else "". only: just these
# effects (what the side can make out), unless null.
func effect_icons(u: Unit, only: Variant = null) -> Array:
	var out := []
	var at := {}
	for e: Effect in u.timed:
		if (only != null and e not in only) or e.stat == &"primed":  # a primed status is a chip on the card (_primed_chips)
			continue
		var a: Unit.Applied = u.timed[e]
		var key: Variant = a.skill if a.skill else e.label()
		var line := status_line(u, e, a)
		if key in at:
			out[at[key]][2] += "\n" + line
			continue
		at[key] = out.size()
		var known_roll := a.evaluated and a.roll != 0 and u.faction == command.faction()
		var corner := str(a.roll) if known_roll else (str(a.rank) if e.per_rank and a.rank > 1 else "")  # its roll, else the rank a stacking effect has built to (Cadence)
		out.append([_status_mark(a.skill) if a.skill else _chip_mark(e.label()), FRIEND if e.helps() > 0 else FOE,
				(a.skill.name + "\n" if a.skill else "") + line + ("\nRolled %d" % a.roll if known_roll else ""),
				corner])
	return out


# One status on u, as the viewer makes it out (Perception.details(): the one gate): its numbers and time left, else its
# label and what it does in words ("Poison: taking damage over time"), the gist's phrase for it (Gist.effect()).
func status_line(u: Unit, e: Effect, a: Unit.Applied) -> String:
	if Perception.details(Glossary.viewer if is_instance_valid(Glossary.viewer) else null, u):
		return e.describe(a.rank) + _time_left(a)
	return "%s: %s" % [e.label(), Glossary.plain(Gist.effect(e, a.rank))]


# A skill's status mark on a card: its art in Icons/Effects/<skill id>.png when it has any (Dread's eye), else its letters.
func _status_mark(skill: Skill) -> Variant:
	var p := "res://Icons/Effects/%s.png" % skill.resource_path.get_file().get_basename()
	return load(p) if ResourceLoader.exists(p) else skill.mark()


# A condition's two letters on its chip, with the ?? a name made up by an AI still wears ("Ja ??").
static func _chip_mark(label: String) -> String:
	return label.left(2) + (" ??" if label.ends_with(" ??") else "")


# Suspicion (Battle.suspect()) as one utility status, a purple eye, whatever u has grown suspicious of:
# its tooltip names each unit and tile as u knows it - the name it goes by to u, or how it looks; the
# ground it seems to be - with the ranks of trickery and concealment u sees through there, and the
# eye's corner counts them. [] when it suspects nothing (still standing).
func suspicion_icons(u: Unit, of: Dictionary) -> Array:
	var lines: PackedStringArray = []
	for t: Variant in of:
		var ranks := "%d rank%s" % [of[t], Prep.s(of[t])]
		if t is Vector2i:
			var seen := battle.read(u, t)
			lines.append("%s at %d, %d: sees through %s of what hides there" % [seen.name if seen.name else "The ground", t.x, t.y, ranks])
		elif t.is_alive():
			lines.append("%s: sees through %s of its trickery and concealment" % [known_name(u, t), ranks])
	if lines.is_empty():
		return []
	return [[SUSPICION_ICON, SUSPICION, "Suspicious\n" + "\n".join(lines), str(lines.size()) if lines.size() > 1 else ""]]


# What o calls t: the name it goes by to o, else how it looks ("a Beautiful Minstrel"), else "Something".
func known_name(o: Unit, t: Unit) -> String:
	var r := battle.read(o, t)
	return r.name if r.name else ("A %s" % r.looks if r.looks else "Something")


# " · 2 turns left", " · until it moves", " · until it breaks free", " · 1 turn left, then fading".
func _time_left(a: Unit.Applied) -> String:
	if a.lasting:
		return " · until it breaks free" if a.skill and a.skill.holds() else " · for the rest of the battle"
	if a.until_move and a.turns == 0:
		return " · until it moves"
	return " · %d turn%s left%s" % [a.turns, Prep.s(a.turns), ", then fading" if a.fades and a.rank > 1 else ""]


# "11 · Gambeson", "2 · unarmored", with tagged Defense after: "+2 vs magical".
func _defense_line(u: Unit, shown: Variant = null) -> String:
	var text := "%d" % (u.defense() if shown == null else shown)  # (what it wears is the card's item icons, not repeated here)
	var tagged := u.tagged_defense()
	for t in tagged:
		text += ", %+d vs %s" % [tagged[t], t]
	return text


# Where tile c is on the screen, as a rect in the HUD's space (the tip stands beside it).
func _tile_rect(c: Vector2i) -> Rect2:
	var t := battle.get_viewport().get_canvas_transform()
	var size := Vector2(battle.map.tile_set.tile_size) * t.get_scale()
	return Rect2(t * battle.map.to_global(battle.map.map_to_local(c)) - size / 2.0, size)


# The part of the screen the map shows through: the viewport less the left bar. A tip stays inside it, so it never covers the bar.
func _free_rect() -> Rect2:
	var out: Rect2 = tip.get_viewport_rect()
	var left := $Root/Left as Control
	if left.visible:
		var edge := left_rect().end.x + TIP_GAP
		out = Rect2(edge, out.position.y, out.end.x - edge, out.size.y)
	return out


# Where the pointer's companions (the study cursor, the confirm ring) stand: at the pointer while it is over the hovered tile, else (a look-over,
# a pad's cursor or focus hovered it; `_mouse` is wherever the pointer last was) at that tile's centre.
func _pointer() -> Vector2:
	return pointer_at(_tile_rect(hover) if hover != NOWHERE else Rect2(), _mouse)


static func pointer_at(tile: Rect2, mouse: Vector2) -> Vector2:
	return mouse if tile.size == Vector2.ZERO or tile.has_point(mouse) else tile.get_center()


# Where a tip of `size` stands for the tile `at`: right of it, level with its middle; left of it if the right has no room; kept inside `free`
# (a tile under a panel gets its tip at the panel's edge). Static: a test reads it for the rects it is given.
static func tip_place(at: Rect2, size: Vector2, free: Rect2) -> Vector2:
	var x := at.end.x + TIP_GAP
	if x + size.x > free.end.x:
		x = at.position.x - TIP_GAP - size.x
	var y := at.get_center().y - size.y / 2.0
	return Vector2(clampf(x, free.position.x, maxf(free.end.x - size.x, free.position.x)), clampf(y, free.position.y, maxf(free.end.y - size.y, free.position.y)))


func _update_tip() -> void:
	var text := "" if _panel_open() else _tip_text()
	tip.visible = text != ""
	if tip.visible:
		tip_label.text = text
		tip.reset_size()
	_show_pane()


# The tooltip: a unit's name and read, no more - what a click does is drawn (the plan, glow, brackets,
# the drain on the bars), and the instructions are in the Guide. Alt held: the exact chance to hit,
# once the target's Defense is known. An aimed area skill: its name.
func _tip_text() -> String:
	if hover == NOWHERE:
		return ""
	var it := hovered if not hovered.is_empty() else intent(hover)
	var u := unit_seen(hover)
	if aiming() and selected:
		return armed.name + ("\nCtrl: land on void" if not it.fall and _void_lands(selected, armed, hover) else "")
	if not u:
		return ""
	var line := _unit_line(u)
	if show_odds and odds(it) not in [&"", &"unknown"]:
		line += "\n%d%% to %s" % [roundi(Battle.hit_chance(it.unit, it.skill, u, battle, view(u).believed(), it.unit) * 100.0), "win" if _contests(it.skill) else "hit"]
		var glance := Battle.attack_odds(it.unit, it.skill, u, battle, view(u).believed(), 0, 0, -1, it.unit)[2] if it.skill.attacks() and not _contests(it.skill) else 0.0
		if glance >= 0.005:
			line += " (%d%% a glance)" % roundi(glance * 100.0)
	var seen := _seen(it, u)
	if show_odds and seen >= 0:
		line += "\n%d%% to be seen through" % seen
	if not hurt.is_empty() and hurt.unit == u:
		for note: String in hurt.notes:
			line += "\n" + note
	return line


# Whether the tile skill s, aimed at c, is refused for want of footing that Ctrl would grant (F103): its landing is void.
func _void_lands(u: Unit, s: Skill, c: Vector2i) -> bool:
	return battle.on_map(c) and s.on_tile() and not s.behaviours.all(func(b: Behaviour): return not b or b.fits_at(battle, u, c)) \
			and s.behaviours.all(func(b: Behaviour): return not b or b.fits_at(battle, u, c, true))


func _unit_line(u: Unit) -> String:
	if u == command.leader:
		return _name(u)  # (its HP is its bar, and the card's)
	var r := view(u)
	var text: String = r.name if r.name else "Something"
	if r.faction == null and r.hint:
		text += "\n" + _sentence(r.hint)
	if r.hp == null and r.healthy != null:  # (an HP it knows is its bar; only a read of it needs words)
		text += "\n" + ("Healthy" if r.healthy else "Bloodied")
	if not r.traits.is_empty():
		text += "\n" + ", ".join(r.traits)
	if r.vibe:
		text += "\n" + r.vibe
	return text


# --- Rules of thumb for the player

func _orders(u: Unit) -> bool:
	return u != null and my_turn() and command.can_order(u)


# Whether index i of u's bar is open to the leader's orders: Command.slot_open(), or a basic command (always, to an ally it orders).
func _open(u: Unit, i: int) -> bool:
	return command.slot_open(u, i) or Command.basic_strategy(_skill_in(u, i)) != null


# The leader's and party's hotbars are the player's to arrange; other allies keep their own.
func _editable(u: Unit) -> bool:
	return u != null and not busy and command.ours(u)


func _why_locked(u: Unit = null) -> String:
	var n := command.slots(u)
	if u != null and not command.fine(u):
		return "%s can give %s only the basic commands past its bar (%s)" % [_name(command.leader), _name(u), command.basis(0, u)]
	if n == 0:
		return "Allies only take move orders from %s (%s)" % [_name(command.leader), command.basis(0, u)]
	return "Allies use only slot%s 1%s on %s's orders" % [Prep.s(n), "" if n == 1 else "-%d" % n, _name(command.leader)]


# Says `why` only when there's something to say: a too-far unit no longer nags (its grayed hotbar
# and the lit commandable units carry that), but asleep / fallen / wrong-turn still speak.
func _nag(why: String) -> void:
	if why:
		_say(why)


const INTENTS := {&"attack": &"offensive", &"defend": &"defensive", &"help": &"supportive"}


# The commander can't give u a specific skill order - either it can't convey complex strategy (cha mod
# <= 0: no hotbar slot is open to orders) or it can't read what u can do (low wisdom). It commands by
# intent instead (ATTACK / DEFEND / HELP) and u uses its own default skill (Unit.intent_skill(): HELP counts what it restores, Skill.serves()).
func uses_intents(u: Unit) -> bool:
	return _orders(u) and u != command.leader and (command.slots(u) <= 0 or command.leader.mod(&"wisdom") < 0)


# How well an order lands: the commander's clarity (wis mod) + how well u takes direction (cha mod). At
# -5 or lower the commander is guessing: every intent shows with a "?", even ones u can't carry out.
func _command_read(u: Unit) -> int:
	return command.leader.mod(&"wisdom") + u.mod(&"charisma")


# The intents to offer for u: [intent, eligible (u has a skill for it), uncertain (shown with ?)].
# Normally only intents u can carry out show; while guessing (read <= -5) all three show, with a "?".
func intent_options(u: Unit) -> Array:
	var guessing := _command_read(u) <= -5
	var out := []
	for intent in [&"attack", &"defend", &"help"]:
		var has := u.intent_skill(INTENTS[intent]) != null
		if has or guessing:
			out.append([intent, has, guessing])
	return out


# Issues an intent to u: eligible, u uses its default skill for it; ineligible (only reachable while
# guessing), the order is wasted and u takes no more commands this faction turn.
func issue_intent(u: Unit, intent: StringName) -> bool:
	if not uses_intents(u):
		return false
	if u.intent_skill(INTENTS[intent]) == null:  # ineligible: it has no skill for this posture
		_say("%s can't %s that way - a wasted order" % [_name(u), String(intent)])
		command.lock(u)
		_mark()
		return false
	# It takes the rest of its turn on its own, restricted to the ordered posture (AI.act).
	select(u if unit_seen(u.cell) == u else null)
	AI.act(battle, u, INTENTS[intent])
	command.order(u)
	_mark()
	_check_auto_end()
	return true


# After a Meditation: a small panel to move up to `room` points between u's six ability scores, one
# down for each one up. Shift (open once they balance) commits them (Battle.respec()); Keep closes it -
# either way the room is spent.
func _respec_window(u: Unit, room: int) -> void:
	var panel := PanelContainer.new()
	panel.name = "Respec"
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	var head := HBoxContainer.new()
	var title := Label.new()
	title.theme_type_variation = &"Title"
	title.text = "Meditate"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var note := Label.new()  # points moved up, of the room
	note.theme_type_variation = &"Chip"
	note.text = "0/%d" % room
	head.add_child(note)
	col.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 4
	var picked := {}
	var shift := Button.new()
	var balance := func() -> void:  # Shift opens once the points down pay for the points up, within room
		var total := 0
		var moved := 0
		for t in picked:
			total += picked[t] - int(u.get(t))
			moved += maxi(picked[t] - int(u.get(t)), 0)
		shift.disabled = total != 0 or moved == 0 or moved > room
		note.text = "%d/%d" % [moved, room]
	for s: StringName in Skill.STAT_TAGS.values():
		var now := int(u.get(s))
		picked[s] = now
		var name := Label.new()
		name.text = String(s).left(3).capitalize()
		name.custom_minimum_size.x = 22
		var value := Label.new()
		value.text = str(picked[s])
		value.custom_minimum_size.x = 14
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var less := Button.new()
		less.text = "-"
		var more := Button.new()
		more.text = "+"
		for pair in [[less, -1], [more, 1]]:
			var btn: Button = pair[0]
			var step: int = pair[1]
			btn.focus_mode = Control.FOCUS_NONE
			btn.custom_minimum_size = Vector2(11, 0)
			btn.pressed.connect(func() -> void:
				picked[s] = clampi(picked[s] + step, maxi(now - room, 1), now + room)
				value.text = str(picked[s])
				value.add_theme_color_override(&"font_color", GOLD if picked[s] != now else Color.WHITE)
				balance.call())
		grid.add_child(name)
		grid.add_child(less)
		grid.add_child(value)
		grid.add_child(more)
	col.add_child(grid)
	var row := HBoxContainer.new()
	var keep := Button.new()
	keep.text = "Keep"
	shift.text = "Shift"
	balance.call()
	row.add_child(keep)
	row.add_child(shift)
	col.add_child(row)
	panel.add_child(col)
	var close := func() -> void:
		u.respec_room = 0
		panel.queue_free()
		_mark()
	keep.pressed.connect(close)
	shift.pressed.connect(func() -> void:
		var changes := {}
		for s in picked:
			if picked[s] != int(u.get(s)):
				changes[s] = picked[s] - int(u.get(s))
		battle.respec(u, changes)
		close.call())
	settings.get_parent().add_child(panel)
	panel.reset_size()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


# A small ATTACK / DEFEND / HELP choice for an ally the commander can only direct by intent ("?" while
# guessing: an impossible pick wastes the order).
func _show_intents(u: Unit) -> void:
	var picks := []
	for opt in intent_options(u):
		var intent: StringName = opt[0]
		picks.append([String(intent).to_upper() + (" ?" if opt[2] else ""), func() -> void: issue_intent(u, intent)])
	_choose("Order %s" % _name(u), picks)


# How a unit of the player's own stands this turn, for the map: &"ready"


# High contrast (accessibility): whiter body text and a heavier faction trim; the brighter allied
# glow comes through Unit.set_glow() (passed high_contrast in _show_units), the bolder suspicious marks
# through the Overlay. A plain, easy win on legibility.
func _apply_contrast() -> void:
	%Guide.add_theme_color_override(&"default_color", Color.WHITE if high_contrast else Color(0.78, 0.8, 0.85))
	%TileLines.modulate = Color.WHITE
	_mark()


# How a unit is drawn for what the player is about - the one place glow, colour and tint are decided:
# {glow: a strength (glow_of(), -1 plain), sat: how much colour it keeps (command_sat(): only the player's
# own side drains), tint: its glow's colour, or null for its side's own, heading: its glow leans the way it
# faces (heading_seen(): only to eyes wise enough, never on a silhouette), reach: its glow's size by level
# (level_reach(): not while a skill is targeting, which keeps its look)}. An ally of another faction
# glows ally_glow (green by default) rather than its own primary: plainly on the player's side, not its.
func look_of(u: Unit) -> Dictionary:
	var look := {glow = glow_of(u), sat = command_sat(u) if known(u) else 1.0, tint = null, heading = heading_seen(u), reach = level_reach(u)}
	var f: Faction = u.faction if known(u) else view(u).faction
	var doubt := not known(u) and view(u).mark() == Read.Mark.DOUBT
	if f and f != command.faction() and Faction.friends(f, command.faction()) and not doubt and not (not known(u) and view(u).silhouette()):
		look.tint = ally_glow
	return look


# How large u's glow is for its level, against the average level of the player's side (the units standing,
# Battle.members()): Unit.level_reach(). 1 whenever the glow shows targeting (_target_glow()); readiness for an order
# doesn't count, and on a silhouette (nothing but a shape of it is made out).
func level_reach(u: Unit) -> float:
	if _target_glow(u) != NOT_TARGETED or (not known(u) and view(u).silhouette()):
		return 1.0
	var side := battle.members(command.faction())
	if side.is_empty():
		return 1.0
	var total := 0
	for m: Unit in side:
		total += m.level
	return Unit.level_reach(u.level, float(total) / side.size())


# Whether the player reads which way u faces: through eyes() (the unit it commands, else its observer) with
# wisdom Unit.HEADING_SIGHT, and not on a silhouette (nothing but a shape of it is made out).
func heading_seen(u: Unit) -> bool:
	return Unit.reads_heading(eyes()) and (known(u) or not view(u).silhouette())


# Puts look_of() on the unit.
func _apply_look(u: Unit, look: Dictionary) -> void:
	u.set_saturation(look.sat)
	u.see_heading(look.heading)
	u.see_reach(look.reach)
	u.set_glow(look.glow, high_contrast and (known(u) or look.glow >= 0))
	u.set_halo(Resolve.stacks(u) if known(u) else 0, u.halo_tint())  # Resolve as a radiant halo (F250)
	if look.tint != null and u.glow.visible:
		u.glow.modulate = Color(look.tint, clampf(u.glow.modulate.a * ALLY_BOOST, 0.0, 1.0))


# How a unit of the player's own side stands for orders, for the map: &"ready" (it can take an order
# now, with AP to act on it: lit), &"far" (it would, but for standing out of reach of the leader's
# orders: in colour, its glow weaker), &"reduced" (it takes orders, but only in a reduced capacity -
# Mindless Fury, Drone: Unit.reduced()), &"spent" (on the player's turn it's tapped - Command.tapped():
# out of AP, helpless, past the turn's command caps: grey) or &"idle" (not the player's turn, or not
# its side: allies of another side and foes are drawn as they are).
func command_state(u: Unit) -> StringName:
	if not my_turn() or not known(u):
		return &"idle"
	if not command.could_order(u):
		return &"spent"
	if u.reduced():
		return &"reduced"
	return &"ready" if command.in_range(u) else &"far"


# How strongly a unit glows (Unit.set_glow()): one of the four strengths, by how ready it is for what
# the player is about - or -1, its plain glow, when that says nothing of it. With a skill armed, the
# units it's for glow by how reachable they are (skill_glow()); with none, on the player's turn, its
# own side glows by how ready each is for an order (command_glow()).
func glow_of(u: Unit) -> int:
	var g := _target_glow(u)
	return g if g != NOT_TARGETED else command_glow(u)


const NOT_TARGETED := -2  # _target_glow(): a skill's reach has nothing to say of this unit

# What a skill being armed or aimed says of u's glow (-1 plain, or a strength), or NOT_TARGETED when none does:
# then glow_of() is only how ready u is for an order, and level_reach() may size it.
func _target_glow(u: Unit) -> int:
	var me := selected if _orders(selected) else null
	var s := armed
	if me and aiming():
		return Unit.Intensity.FULLY if u in caught else NOT_TARGETED
	if me and s and support_view():  # the support view: the units it's for glow by reach, foes fall back
		if unit_seen(u.cell) != u:
			return -1
		var g := skill_glow(me, s, u)
		return g if g >= 0 else (Unit.Intensity.BARELY if foe(u) else NOT_TARGETED)
	if me and foe(u) and unit_seen(u.cell) == u:
		var p := _primary(me)
		return skill_glow(me, p, u) if p else -1
	return NOT_TARGETED


# The selected slot holds a skill for allies, not foes (support or defence), used on a unit: the map
# turns to it - allies glow by how reachable they are, foes fall back, hovering an ally plans the walk.
func support_view() -> bool:
	var s := armed
	return s != null and not s.on_tile() and not self_skill(selected, s) and s.for_allies() and not s.for_foes()


# How reachable t is for u's s, as far as the player can tell: fully, in reach now; mostly, a walk it
# can count on brings u into reach with the AP left to use it (a click walks there and uses it:
# _use_on()); somewhat, only a walk it can't count on does (_sure_walk()); barely, not this turn.
# -1: s isn't for t at all.
func skill_glow(u: Unit, s: Skill, t: Unit) -> int:
	var why := why_not(u, s, t)
	if why == "":
		return Unit.Intensity.FULLY
	if why != "Out of reach":
		return -1
	if _approach(u, s, t.cell, true).ready:
		return Unit.Intensity.MOSTLY
	return Unit.Intensity.SOMEWHAT if _approach(u, s, t.cell).ready else Unit.Intensity.BARELY


# How ready one of the player's own side is for an order, on the player's turn: fully, it takes one
# now. Out of reach of the leader's orders with nothing else against it (far): mostly when a walk
# the leader can count on, straight toward it, brings it into reach; somewhat when only one it can't
# count on does; barely when none does this turn. One that can't take another at all (spent: grey)
# glows barely too. -1: not the player's turn, or not its side.
func command_glow(u: Unit) -> int:
	match command_state(u):
		&"ready", &"reduced":
			return Unit.Intensity.FULLY
		&"spent":
			return Unit.Intensity.BARELY
		&"far":
			var w := _into_command(u)
			if w.dest == command.leader.cell:
				return Unit.Intensity.BARELY
			return Unit.Intensity.MOSTLY if w.sure else Unit.Intensity.SOMEWHAT
	return -1


# Where the leader's walk straight toward u first brings u into reach of its orders, and whether that
# walk is one it can count on (_sure_walk()); {dest = the leader's own cell} if none does this turn.
func _into_command(u: Unit) -> Dictionary:
	var lead := command.leader
	var span := maxf(command.party_reach() if u in command.party else float(command.reach()), command.reach_for(u))  # (a stand-in mod: Word to the Wise)
	var path: Array[Vector2i] = []
	for c in battle.walk(lead, u.cell, true).path:
		path.append(c)
		if Command.tiles(c, u.cell) <= span and not unit_seen(c):
			return {dest = c, sure = _sure_walk(lead, path)}
	return {dest = lead.cell, sure = false}


# Whether u's walk across `path` is one the player can count on: nothing holds u (breaking free is a
# contest), and none of the ground it crosses is unsure - not made out, hinting at more, or where
# something may lurk (ground(): the '?' on a move cost) - or a known trap (it springs: dice).
func _sure_walk(u: Unit, path: Array) -> bool:
	if battle.held_by(u):
		return false
	for c: Vector2i in path:
		if c not in _unsure:
			var r := tile_view(c)
			_unsure[c] = r.trap == true or ground(c, r) == &"unsure"
		if _unsure[c]:
			return false
	return true


const SAT_LOW := 0.75  # the colour a unit that can still be commanded keeps on its last AP, or its last order
const SAT_REDUCED := 0.5  # acting in a reduced capacity (Unit.reduced(): Mindless Fury, Drone)


# How much colour it draws with (Unit.set_saturation()): full, but for the player's own side on its
# turn. One that can still be commanded - or could, were it in reach - drains only a little, as its
# AP runs out or its orders toward the caps are used (SAT_LOW at the last); one acting in a reduced
# capacity is half grey; one that's tapped this turn (Command.tapped()) is grey.
func command_sat(u: Unit, state := command_state(u)) -> float:
	match state:
		&"ready", &"far":
			var used := float(command.ordered.get(u, 0)) / command.order_cap(u) if u != command.leader else 0.0
			return 1.0 - (1.0 - SAT_LOW) * maxf(pow(1.0 - u.ap_share(), 2.0), minf(used, 1.0))
		&"reduced":
			return SAT_REDUCED
		&"spent":
			return 0.0
	return 1.0


func _why_no_orders(u: Unit) -> String:
	if battle.phase != Battle.Phase.TURNS:
		return "The battle is over"
	if not hand(u):
		return "Not yours to command"
	if not command.leader.is_alive():
		return "Your leader has fallen"
	if busy or battle.turn != command.faction():
		return "Wait for your turn"
	if not u.is_alive():
		return "Fallen"
	if command.via(u) and not command.can_order(command.via(u)):  # a Pet: only its keeper orders it (Command.via())
		return "Takes orders only from %s" % _name(command.via(u))
	if u.stopped() or u.ap_left() <= 0.001:
		return _why_tapped(u)
	if not command.under_caps(u):
		if u in command.ordered:  # what skills and items add to a cap is named beside the charisma (Command.basis())
			return "%s gives an ally %d order%s a turn (%s)" % [_name(command.leader), command.order_cap(u), Prep.s(command.order_cap(u)), command.basis(command.order_bonus(), u)]
		return "%s commands %d all%s a turn (%s)" % [_name(command.leader), command.ally_cap(), "y" if command.ally_cap() == 1 else "ies", command.basis(command.ally_bonus())]
	return ""  # too far: no nag - its hotbar is grayed, and the units you can command are lit


# What taps it, of its own sources (Unit.tapped()): each can be lifted, and the tap with it.
func _why_tapped(u: Unit) -> String:
	if u.helpless() and u.tally.get(Unit.FURY, 0) > 0:
		return "Tapped: its Mindless Fury is spent this turn"
	if u.asleep():
		return "Asleep: an ally ending the turn beside it wakes it"
	if u.dbno != null and not u.dbno.rule.acts:
		return "Downed: helpless until it's healed above 0 HP"
	if u.stat(&"helpless") > 0.0:
		var names := u.timed.keys().filter(func(e: Effect): return e.stat == "helpless").map(func(e: Effect): return e.label())
		return "%s: helpless%s" % [", ".join(names), " till healed or cleansed" if u.timed.keys().any(func(e: Effect): return e.stat == "helpless" and e.wound) else ""]
	return "Tapped: out of AP"


static func _end_tip() -> String:
	return "Allies you haven't given an order act on their own, then the turn passes (%s)" % Pad.key(&"end_turn")


# Why Hold is greyed (one line, for its tooltip).
func _why_no_hold(u: Unit) -> String:
	if u == null:
		return "Select an ally first"
	if u == command.leader:
		return "Only allies can be held: %s acts directly" % _name(u)
	if not my_turn():
		return "Not your turn"
	if u in command.ordered:
		return "%s has already been given an order" % _name(u)
	return "%s can't take orders now" % _name(u)


# What greys Hold (a party member) or Invite (an ally outside it) for the selected unit on the player's turn, in words for their tooltips; "" for
# anything else (a foe, the leader, a unit Hold and Invite both fit). The leader's and no-one's reasons stay on the tooltip: said on every select they are noise.
func _why_idle(u: Unit) -> String:
	if u == null or u == command.leader or not u.is_alive() or not my_turn() or not _reads_as_ally(u):
		return ""
	if u in command.party:
		return "" if _orders(u) and u not in command.ordered else _why_no_hold(u)
	return "" if command.can_join(u) else _why_no_join(u)


func _why_no_join(u: Unit) -> String:
	if not (known(u) or command.can_join(u)) or u == command.leader:
		return "Only allies can join"
	if command.party.size() >= command.party_size():
		return "Party full (%d/%d)" % [command.party.size(), command.party_size()]
	if Command.tiles(command.leader.cell, u.cell) > command.reach():
		return "Must be within %s of %s" % [_tiles(command.reach()), _name(command.leader)]
	return ""


func _short(u: Unit, s: Skill) -> String:
	var fund: Variant = u.funding(s)
	if fund == null:
		return "Not enough energy for %s" % s.name
	var need := u.ap_cost(s, fund)  # what a cast would charge (Exhaustion's rise included), against the pool it draws on
	var has := u.ap_for(s.pays_with if s.pays_with else &"skill")
	return "Not enough AP for %s%s" % [s.name, " (needs %s, has %s)" % [snappedf(need, 0.1), snappedf(has, 0.1)] if need > has else ""]


func _reads_as_ally(t: Unit) -> bool:
	return view(t).faction == command.faction()


# Tiles the selected unit expects to reach this turn, with what each would cost (kept until the
# next change) and the tiles its walk there crosses. With a skill armed they aren't drawn (Overlay),
# but say which of its targets a walk reaches (skill_glow()).
func _find_reach() -> void:
	var u := selected if _orders(selected) else null
	if u and u == _reach_of:
		return
	_reach_of = u
	reach.clear()
	_ways.clear()
	_unsure.clear()
	if not u or u.move_left() <= 0.0001:
		return
	cheap = u.cheap_moves() - battle.escape_cost(u)
	var far := u.move_left() + 2.0  # every step costs at least 1, and luck squeezes in one more: nothing farther is reached
	var r := ceili(far)
	for dx in range(-r, r + 1):
		for dy in range(-r, r + 1):
			var c := u.cell + Vector2i(dx, dy)
			if Vector2(dx, dy).length() > far or not battle.on_map(c) or c == u.cell or unit_seen(c):
				continue
			var w := battle.walk(u, c, true)
			if not w.path.is_empty() and w.path[-1] == c:
				reach[c] = w.costs.reduce(func(sum, x): return sum + x, 0.0)
				_ways[c] = w.path


# Whether a walk that has spent `spent` movement points has run past the selected unit's dex AP onto the shared AP, at its dearer rate:
# drawn a little darker (Overlay: the walk line and the reachable tiles), in place of a movement bar.
func dearer(spent: float) -> bool:
	return spent > cheap + 0.0001


# What hovering shows: the intent of a click on the hovered tile (intent()), its walk as `plan` and the
# unit it would be used on as `charge`.
func _replan() -> void:
	_gate = true
	_waited.clear()
	hovered = intent(hover) if hover != NOWHERE else {}
	plan = hovered.get("walk", {})
	var it := hovered
	if (it.is_empty() or it.kind not in [&"walk", &"use", &"strike_at", &"command_walk"]) and selected and self_skill(selected, armed) and _orders(selected):
		it = intent(selected.cell)  # a self skill selected: its use, previewed
	spend = drain(it)
	spend_skill = it.get("skill")
	if _predicts(it):
		_guessed(it)  # (the brackets' odds() only reads: the hover confirms the guess itself)
	risk = risk_of(it, spend)
	hurt = _hurt(it)
	aspect = _aspect(it)
	_gate = false
	for k in _waits.keys():
		if k not in _waited:
			_waits.erase(k)  # the hover moved off what it was confirming: a fresh wait next time
	_show_ring()
	if card:
		card.set_info(_card_info())
	charge = hovered.cell if hovered.get("kind") == &"use" and hovered.target is Unit and hovered.target != selected else NOWHERE
	var now := _caught()
	if now != caught:
		caught = now
		for u: Unit in battle.get_node("Units").get_children():
			if u.is_alive() and u.visible:
				_apply_look(u, look_of(u))


# The units an aimed area skill would catch, cast on the hovered tile: those made out standing in its
# footprint (Skill.footprint()). None while it couldn't be cast there, or isn't aimed.
func _caught() -> Array[Unit]:
	var out: Array[Unit] = []
	var me := selected
	if not me or hover == NOWHERE or not _orders(me) or not aiming() or why_not(me, armed, hover) != "":
		return out
	for c in armed.footprint(battle, me, hover):
		var t := unit_seen(c)
		if t and t not in out:
			out.append(t)
	return out


# Without a starter (the scene run on its own) the player leads a unit marked its own (player_unit), else the highest-level unit.
func _stand_in() -> Unit:
	var best: Unit = null
	for u: Unit in battle.units.values():
		if u.player_unit and u.is_alive():  # the player's own, set with no starter (a builder's Try it: Arena._field())
			return u
		if best == null or u.level > best.level:
			best = u
	return best


func _name(u: Unit) -> String:
	if not u:
		return ""
	if known(u):
		return battle.stack_name(u, u.nick if u.nick else String(u.name), 3)
	var r := view(u)
	return battle.stack_name(u, r.name, r.net) if r.name else "Something"


# A name for the log, in its side's colour as far as the player can tell.
func _tag(u: Unit) -> String:
	var f: Faction = u.faction if known(u) else view(u).faction
	var col := shade(f.primary) if f else MUTED
	return "[color=#%s]%s[/color]" % [col.to_html(false), _name(u).replace("[", "[lb]")]


func _log(text: String) -> void:
	if not _beat.is_empty():
		_beat.lines.append(text)  # a beat in progress (_on_interrupt_began()): its blows read as one line
		return
	_show(log_box.append_text.bind(text + "\n"))


# Presentation (w80-cast-c; review-cast-composition.md Stage C): what the HUD draws of the battle as it happens - the floating numbers and
# words (_float_text()), the log's lines (_log()) - plays from a queue, PLAY_MS of a frame at a time (play_shows()), so resolving never
# waits on drawing, a burst of it is spread over frames, and it catches up. What a cast shows is held until the whole cast has applied
# (Battle.cast_applied), then plays in the order it happened. Unwatched (pace 0: tests, sims): at once.
const PLAY_MS := 2.0  # presentation's share of a frame while it catches up (at least one piece a frame)
var _shows: Array[Callable] = []  # waiting to play, oldest first
var _held_shows: Array[Callable] = []  # a cast's, until it has applied


func _show(piece: Callable) -> void:
	if pace <= 0.0:
		piece.call()
	elif battle.casting():
		_held_shows.append(piece)
	else:
		_shows.append(piece)


# The outermost cast is over (Battle.cast_applied): what it showed plays.
func _on_cast_applied(_caster: Unit, _skill: Skill, _done: bool) -> void:
	_shows.append_array(_held_shows)
	_held_shows.clear()


# Plays what waits, oldest first, for up to budget_ms (at least one piece): the number played.
func play_shows(budget_ms := PLAY_MS) -> int:
	var from := Time.get_ticks_usec()
	var n := 0
	while not _shows.is_empty() and (n == 0 or Time.get_ticks_usec() - from < budget_ms * 1000.0):
		_shows.pop_front().call()
		n += 1
	return n


# A floating number or word over u (Overlay.float_text()), as presentation (_show()).
func _float_text(u: Unit, text: String, col: Color, rounded := 0) -> void:
	_show(_float_now.bind(u, text, col, rounded))


func _float_now(u: Variant, text: String, col: Color, rounded: int) -> void:
	if is_instance_valid(u) and is_instance_valid(overlay):  # it may have gone while it waited (a summon dismissed)
		overlay.float_text(u, text, col, rounded)


# The log icon (and its key): the whole log, a window like Help's; the floating numbers on the units carry the moment, so nothing of it
# stands on the screen while it is shut. Its lines stay across opening and shutting.
func toggle_log() -> void:
	var open := not log_panel.visible
	_close_panels()
	log_panel.visible = open
	_update_tip()


func _say(text: String) -> void:
	_note = text
	_note_age = 0.0
	_mark()


# The note fades out NOTE_SECS after it was said.
func _tick_note(delta: float) -> void:
	if _note == "":
		note_box.hide()
		return
	_note_age += delta
	(note_box.get_child(0) as Label).text = _note
	note_box.visible = _note_age < NOTE_SECS
	note_box.modulate.a = clampf((NOTE_SECS - _note_age) / 0.5, 0.0, 1.0)
	note_box.reset_size()
	var free := _free_rect()
	note_box.position = Vector2(free.get_center().x - note_box.size.x / 2.0, free.end.y - note_box.size.y - 3.0).round()


# How long f's turn change shows: HudTuning.transition, or the shorter quiet_transition when nothing of f can be seen to wait for
# (another side, none of whose units is in the player's view); with Fast enemy turns, no band at all then (0).
func _band_secs(f: Faction) -> float:
	var t := HudTuning.current()
	if f != command.faction() and not battle.can_act(f):
		return 0.0  # another side that cannot act (Battle.can_act(): all stopped or asleep) has nothing to show, seen or not
	if _side_seen(f):
		return t.transition
	return 0.0 if fast_enemy else minf(t.quiet_transition, t.transition)  # Fast enemy turns: no band at all for a side nothing of which shows


# Whether f is the player's side or any unit of it can be seen (to wait for).
func _side_seen(f: Faction) -> bool:
	return f == command.faction() or battle.members(f).any(func(u: Unit) -> bool: return unit_seen(u.cell) == u)


# A turn changes hands (about a second): the screen dims as a band in the side's colour sweeps in
# to centre with its name, holds, and sweeps on.
func _transition(f: Faction, mine: bool, secs := -1.0) -> void:
	secs = HudTuning.current().transition if secs < 0.0 else secs
	var band: Control = %Band
	var curtain: ColorRect = %Curtain
	%BandTitle.text = f.name
	%BandSub.text = "%s · Round %d" % ["Your turn" if mine else "Their turn", maxi(round_no, 1)]
	%BandFill.color = Color(f.primary.darkened(0.3), 0.92)
	if pace <= 0.0 or secs <= 0.0:
		return  # unwatched, or nothing to show: no show
	if _turn_show:
		_turn_show.kill()
	var across := band.get_viewport_rect().size.x
	band.position.x = -across
	band.show()
	curtain.show()
	curtain.modulate.a = 0.0
	_turn_show = create_tween()
	_turn_show.tween_property(curtain, "modulate:a", 1.0, 0.22)
	_turn_show.parallel().tween_property(band, "position:x", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_turn_show.tween_interval(maxf(secs - 0.56, 0.0))
	_turn_show.tween_property(band, "position:x", across, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_turn_show.parallel().tween_property(curtain, "modulate:a", 0.0, 0.28)
	_turn_show.tween_callback(band.hide)
	_turn_show.tween_callback(curtain.hide)


# The opening initiative roll, as the player sees it: by side in turn order, each unit's d20
# (units the player can't make out, or can't tell the side of - a persona's lie - roll as "?"),
# the side's best bonus and its total.
func initiative_rows() -> Array:
	var out := []
	for f in battle.order:
		var dice := []
		for u: Unit in battle.unit_rolls:
			if u.faction == f:
				var plain := known(u) or (unit_seen(u.cell) == u and view(u).faction == u.faction)
				dice.append([u if plain else null, battle.unit_rolls[u]])
		out.append([f, dice, battle.initiative_bonus(f), battle.total(f)])
	return out


# Every die spins, then lands on its number one after another; the totals follow and the side
# that goes first stays lit, the rest dim. Any key or click skips it.
func _show_initiative() -> void:
	var rows := initiative_rows()
	_clear(%InitRows)
	_spinning.clear()
	var dice: Array[Label] = []
	var finals: Array[int] = []
	var totals: Array[Label] = []
	for row in rows:
		var f: Faction = row[0]
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 4)
		var side := Label.new()
		side.text = f.name
		side.custom_minimum_size.x = 36
		side.add_theme_color_override(&"font_color", shade(f.primary))
		line.add_child(side)
		var chips := HBoxContainer.new()
		chips.add_theme_constant_override(&"separation", 2)
		chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(chips)
		for d in row[1]:
			var chip := VBoxContainer.new()
			chip.add_theme_constant_override(&"separation", 0)
			var u: Unit = d[0]
			var face := TextureRect.new()
			face.custom_minimum_size = Vector2(14, 14)
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.texture = u.sprite.sprite_frames.get_frame_texture(&"default", 0) if u else null
			face.tooltip_text = _name(u) if u else "Something unseen"
			chip.add_child(face)
			var die := Label.new()
			die.text = "?"
			die.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			die.add_theme_font_size_override(&"font_size", Ui.SIZE_TITLE)
			chip.add_child(die)
			chips.add_child(chip)
			dice.append(die)
			finals.append(d[1])
		var total := Label.new()
		total.custom_minimum_size.x = 30
		total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		total.add_theme_color_override(&"font_color", GOLD)
		line.add_child(total)
		totals.append(total)
		%InitRows.add_child(line)
	var panel: Control = %Initiative
	panel.modulate.a = 0.0
	panel.show()
	panel.reset_size()
	_spinning.assign(dice)
	_intro = create_tween()
	_intro.tween_property(panel, "modulate:a", 1.0, 0.15)
	_intro.tween_interval(0.35)
	for i in dice.size():
		_intro.tween_callback(_land.bind(dice[i], finals[i]))
		_intro.tween_interval(0.12)
	_intro.tween_interval(0.2)
	_intro.tween_callback(func():
		for r in rows.size():
			var bonus: int = rows[r][2]
			totals[r].text = "= %d%s" % [rows[r][3], " (+%d)" % bonus if bonus else ""]
			%InitRows.get_child(r).modulate.a = 1.0 if r == 0 else 0.45)  # who goes first: the row left lit
	_intro.tween_interval(0.9)
	_intro.tween_property(panel, "modulate:a", 0.0, 0.25)
	_intro.tween_callback(_end_intro)


func _land(die: Label, value: int) -> void:
	_spinning.erase(die)
	die.text = str(value)
	die.add_theme_color_override(&"font_color", GOLD if value == 20 else (FOE if value == 1 else Color.WHITE))


func _end_intro() -> void:
	if _intro:
		_intro.kill()
		_intro = null
	_spinning.clear()
	%Initiative.hide()
	intro_done.emit()


func _banner(text: String, col: Color) -> void:
	banner.text = text
	banner.add_theme_color_override(&"font_color", col)
	var tw := banner.create_tween()
	banner.modulate.a = 0.0
	tw.tween_property(banner, "modulate:a", 1.0, 0.2)
	tw.tween_interval(0.9)
	tw.tween_property(banner, "modulate:a", 0.0, 0.5)
