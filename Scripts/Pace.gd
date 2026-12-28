class_name Pace
extends RefCounted

# Pacing (w68, the user: "no dips below 60 ... with 40+ units ... in addition to units processing their AI"): long battle work - an AI
# turn (AI.act_paced()), a side's turn end (Battle.end_turn_paced()) - run over frames, so none of them runs long. The work is a coroutine
# with points where it may let the frame go (`await Pace.breathe()`: between reads, between phases, between units); once a slice of
# SLICE_MS is spent there, it waits for the next frame. Run whole (whole()), the same coroutine never waits and returns at once, so the
# plain callers (the tests, the sims, a turn the player orders) see a plain call. Nothing else changes the battle in the frames let by
# (the HUD only reads it while busy), so paced work decides exactly as whole work does (combat_test.test_paced_turns_decide_alike).
# Threads were the other way: the engine refuses add_child() off the main thread (a summon, a floater, a death), and Battle and Unit
# aren't thread-safe, so the work stays on the main thread.

const SLICE_MS := 4.0  # paced work's share of a frame (16.7 ms at 60 fps; the HUD's refresh and the drawing take the rest)
static var slice_ms := SLICE_MS  # (tests set it to 0: a frame at every point)
static var on := false  # paced work under way: breathe() may wait a frame
static var slice_from := 0  # usec the current slice began
static var _battle: Node  # the battle the paced work is in: if it leaves the tree while the work waits, the work never goes on
static var _halt := Halt.new()
static var waited_usec := 0  # usec paced work has spent letting frames go (breathe()), all told: work_ms() leaves it out


class Halt:
	signal never  # (never emitted)


# The slice is spent.
static func due() -> bool:
	return on and Time.get_ticks_usec() - slice_from > slice_ms * 1000.0


# A point where paced work may let the frame go: when its slice is spent it waits for the next frame. Whole, or within the slice: nothing.
static func breathe() -> void:
	if not due():
		return
	var from := Time.get_ticks_usec()
	var held := Unit.suspend()  # (a frame's other work runs outside the turn's stretch, and may change things: found afresh after)
	await (Engine.get_main_loop() as SceneTree).process_frame
	while not is_instance_valid(_battle) or not _battle.is_inside_tree():  # its battle left (a menu, a new scene)
		await _halt.never
	Unit.resume(held)
	slice_from = Time.get_ticks_usec()
	waited_usec += slice_from - from


# A clock of work time, in ms: real time less the frames paced work let go (breathe()). A budget read on it (AI._out_of_time()) is the
# work's own, whatever the drawing in between cost, so a paced turn decides as a whole one does (w80-cast-c-fix: on wall time, a slow
# frame cut a turn's lookahead and the battle went another way).
static func work_ms() -> int:
	return (Time.get_ticks_usec() - waited_usec) / 1000


# Runs work (a coroutine Callable) paced, in battle b: await it. from: usec this frame's paced work began (-1: now). Returns its result.
static func paced(b: Node, work: Callable, from := -1) -> Variant:
	slice_from = from if from >= 0 else Time.get_ticks_usec()
	var was := on
	on = true
	_battle = b
	var out: Variant = await work.call()
	on = was
	return out


# Runs work whole, now, even inside paced work (no point waits): its result.
static func whole(work: Callable) -> Variant:
	var was := on
	on = false
	var out: Variant = work.call()
	on = was
	return out
