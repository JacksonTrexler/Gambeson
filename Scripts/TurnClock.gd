class_name TurnClock
extends RefCounted

# The turn clock's time (w80-cast-c; the user, F281: "if player clicks at 1 second mark, they did something at 1 second mark whether or
# not they are using a weaker device"): what HUD.clock is charged, read from real time, not from frame deltas. A frame charges the time
# since the last one; an input is stamped with its own time, the earliest it could have been made (the engine reads input once a frame,
# so anything read this frame came after the last frame began); an order it gives (a step of the player's side: Journal.logged) charges
# the clock up to that stamp and no further until the frame after the one that resolved it has begun - the cast or walk resolving and
# the frame drawing its outcome are never the player's seconds. Real thinking time still runs out on schedule. Times are usec
# (Time.get_ticks_usec()), passed in, so a test sets them.

const HOLD_FRAMES := 2  # frames whose starts an order holds the clock across: the one it resolved in, and the one drawing its outcome

var _charged_to := -1  # usec the clock has been charged up to; -1: not running (the next frame starts it)
var _frame_at := -1  # usec the latest frame began (tick())
var _input_at := -1  # usec of the latest input this frame (stamp()); -1: none since the frame began
var _hold := 0  # frame starts left that charge nothing (order())


# The clock starts over (a new turn): the next frame starts charging.
func restart() -> void:
	_charged_to = -1
	_input_at = -1
	_hold = 0


# A frame began at now (HUD._process): the seconds the clock is charged since the last, 0 while an order holds it.
func tick(now: int) -> float:
	var d := 0.0
	if _hold > 0:
		_hold -= 1
	elif _charged_to >= 0:
		d = maxf(now - _charged_to, 0) / 1000000.0
	_charged_to = now
	_frame_at = now
	_input_at = -1
	return d


# An input (a key, button or click going down) is read at now: its time, the earliest it could have been made (as the last frame began).
func stamp(now: int) -> int:
	_input_at = mini(now, _frame_at) if _frame_at >= 0 else now
	return _input_at


# An order was given (a step logged): the seconds to charge up to the input that gave it, if one came this frame (else none); then the
# clock holds until HOLD_FRAMES frames have begun.
func order() -> float:
	var d := 0.0
	if _input_at >= 0 and _charged_to >= 0 and _input_at > _charged_to:
		d = (_input_at - _charged_to) / 1000000.0
		_charged_to = _input_at
	_hold = HOLD_FRAMES
	return d
