@tool
class_name FolkLive
extends Resource

# The live part tree's costs as knobs (Tuning/folk_live.tres; the defaults here when the game has none): how much drawing work a frame
# may take, and how much a look keeps. A fight of many units draws each new pose once (FolkTree's cuts, shared by a look); a cold pose
# past this frame's budget waits, the unit showing what it showed, so the first seconds of a fight and every new wound or emote spread
# over frames instead of spiking one (docs/folk/tree.md).

@export var cut_budget_ms := 3.0  # cold cuts a frame may take, all trees together, in ms on this machine (0: no budget, every pose cut at once). The first cut of a frame always goes
@export var cut_wait_frames := 8  # frames a cold pose waits before it goes first (the others' cold work waits until it is drawn)
@export var inbetweens_wait := true  # past the budget, a cold in-between shows its key frame (when that is drawn already) rather than the last drawing
@export var cuts_max := 1536  # cuts a look keeps (each a texture per part); past it the least recently shown half goes
@export var cuts_all_max := 12000  # cuts all looks keep together; past it every look drops its older half
@export var skins_max := 6000  # dressed bones a look keeps (FolkTreePose.cut: a bone at the same ends draws the same pixels)
@export var inbs_max := 4096  # in-between poses a look keeps (FolkTree._inbetween)
@export var key_memo_max := 1024  # key poses a look keeps the joints of for its in-betweens (FolkTreePose.inbetween's memo)

const PATH := "res://Tuning/folk_live.tres"
static var _current: FolkLive


static func current() -> FolkLive:
	if _current == null:
		_current = load(PATH) as FolkLive if ResourceLoader.exists(PATH) else null
		if _current == null:
			_current = FolkLive.new()
	return _current


static func of(knob: StringName) -> Variant:
	return current().get(knob)
