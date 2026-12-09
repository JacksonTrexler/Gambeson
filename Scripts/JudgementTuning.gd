class_name JudgementTuning
extends Resource

# What a unit makes of another's stats, and what it passes on, as one resource to tweak (Tuning/judgement.tres; JudgementTuning.current()):
# edit it in the Inspector, or live in the Remote scene tree. The tier cut-offs are words of StatScale (the reference table): a viewer's
# wisdom (Unit.information(&"wisdom")) reaching a word's score reaches that tier (Judgement). All guesses until tuned in play (w35).
@export var full := &"serviceable"  # wisdom at this level or more: the full hexagon, every stat judged
@export var some := &"middling"  # ...this: only some stats (its own best and its neighbours on the ring)
@export var triad := &"low"  # ...this: only the triad of affinities (specialist, caster, martial)
@export var words := &"negative"  # ...this: an adjective or two (smart, dumb, strong, weak); below it, one general adjective
@export var some_span := 1  # the stats the middling make out: its best stat and this many neighbours each side on the ring
@export var word_gap := 2  # an adjective for a stat only if it is this far from 10 (else the one furthest alone)
@export var liability_below := 0.75  # an ally reads as a liability if its mean stat is under this share of the viewer's, else a friend
@export var share_at := &"serviceable"  # charisma at this level or more passes on everything it makes out; each level below passes on less
@export var share_none := &"low"  # ...at this level or below, nothing at all
@export var share_drop := 1  # per level below share_at: the detail a Memories report loses, and the recon a shared read loses
@export var sycophant_skew := 0.25  # the share a Sycophant's report puts on an ally's (and its own) stats, and takes off a foe's
@export var sycophant_dc := &"standard"  # the rung of the wisdom check that lets a reader see through the report (Perception.report())
@export var sycophant_want := 4.0  # how much more a Sycophant wants the foe it guesses its leader (or a near ally) would go for: as AI.ORDERED
@export var sycophant_near := 6  # tiles within which a Sycophant guesses what a nearby ally would go for (AI._intent())

@export var defiant_want := 4.0  # how much more a Defiant wants the foe its leader (or a near ally) would want least, and each enemy leader it makes out (AI._intent()): as AI.ORDERED
@export var defiant_guard := 0.5  # the share of that want an enemy leader's followers carry: what the leader least wants hurt

static var _current: JudgementTuning


static func current() -> JudgementTuning:
	if _current == null:
		_current = load("res://Tuning/judgement.tres")
	return _current
