extends SceneTree

# A rendered (windowed) timing run of a 40+ unit battle (docs/plans/w67-anim-manager.md): the UV Legion arena (Arenas/uv_legion.tres:
# 10 UV Journeyers and 10 UV Duelists, duplicates in one squad under group control, beside the player's starter, against a Necromancer
# whose Skeleton fills the field, cast by its own AI (w68), and 21 class units), every unit on the AI (the player's party on auto), at the project's window size
# (1920 x 1080) and the HUD's own pacing. Not in the suite. It needs a display (no --headless). Run:
#   godot --path . -s Tests/sims/render_fight.gd -- [secs=60] [seed=7] [novsync] [full]
# The AI's planning budget is fixed at none (AiTuning leader_ms = unit_ms = 0, w87): a limit read on work time still shifts with CPU load, so a
# run reproduces only with no limit. Its turn costs then show whole in the frame times.
# novsync: frames run free (headroom past 60); full: fullscreen at the screen's native size.
# Prints, over the run after the opening: frames, fps average / minimum / 1% low, frame time mean / p95 / max, the frames in which a
# unit's AI acted (their process time is that AI turn's cost plus the frame's other work), the process and render times, and the units
# on the field at the start and the end. "RENDER ..." lines.

const FIELD_SCRIPT := "res://Tests/sims/field.gd"
const SETUP := "res://Arenas/uv_legion.tres"
const PLAY := "res://Scenes/arena.tscn"  # the map Play.go lays
const WARMUP := 2.0  # s of the battle not counted (the opening's first compositions and the turn change)

var _secs := 60.0
var _probe: Variant


func _initialize() -> void:
	var seed := 7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("secs="):
			_secs = float(a.substr(5))
		elif a.begins_with("seed="):
			seed = int(a.substr(5))
	if "novsync" in OS.get_cmdline_user_args():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if "full" in OS.get_cmdline_user_args():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	AiTuning.current().leader_ms = 0
	AiTuning.current().unit_ms = 0
	_probe = load(FIELD_SCRIPT).new()
	_probe.isolate()
	Engine.max_fps = 0
	var setup: Resource = load(SETUP).copy()
	setup.seed = seed
	load("res://Scripts/Arena.gd").chosen = setup
	change_scene_to_file.call_deferred("res://Scenes/entry.tscn")
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await process_frame
	var entry := current_scene
	entry.role.pick(entry.roles[0])
	entry.next_scene = ""  # stay: the arena comes next, not the scenario picked
	entry._play()
	load("res://Scripts/Play.gd").go(self, PLAY)
	var hud: Node = null
	while hud == null:
		await process_frame
		hud = get_first_node_in_group(&"hud")
	await process_frame
	var b: Node = hud.battle
	hud.begin_battle()  # out of preparation (none: nothing)
	for i in 3:
		await process_frame
	hud.toggle_auto_party()  # every unit on the AI
	var acted := {now = false}
	b.traveled.connect(func(_u: Unit, _f: Vector2i, _p: Array[Vector2i]) -> void: acted.now = true)
	b.used.connect(func(_c: Unit, _s: Skill, _a: Variant, _d: int) -> void: acted.now = true)
	var necro: Unit = null
	for u: Unit in b.units.values():
		if u.nick.begins_with("Necromancer") or String(u.name).begins_with("Necromancer"):
			necro = u
	var start_units: int = b.units.size()
	var skeletons := 0
	var raised := {}  # every unit its own AI raised (AI._summon(): Skeleton), as each comes onto the field
	b.get_node("Units").child_entered_tree.connect(func(n: Node) -> void:
		(func() -> void: if is_instance_valid(n) and n is Unit and n.raised_by == necro: raised[n] = true).call_deferred())
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var dts: Array[float] = []
	var procs: Array[float] = []
	var act_procs: Array[float] = []
	var cpu: Array[float] = []
	var gpu: Array[float] = []
	var t0 := Time.get_ticks_usec()
	var last := t0
	while (Time.get_ticks_usec() - t0) / 1e6 < _secs + WARMUP:
		acted.now = false
		await process_frame
		var now := Time.get_ticks_usec()
		if (now - t0) / 1e6 > WARMUP:
			var dt := (now - last) / 1000.0
			var proc := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			dts.append(dt)
			procs.append(proc)
			if acted.now:
				act_procs.append(proc)
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		last = now
		if not is_instance_valid(b) or b.phase == 2:  # Battle.Phase.OVER
			break
	for u: Unit in b.units.values():
		if u.raised_by:
			skeletons += 1
	var size := DisplayServer.window_get_size()
	print("RENDER necromancer %s, raised %d units on its own" % ["fielded" if necro else "MISSING", raised.size()])
	print("RENDER window %dx%d vsync %s, %.0f s counted, units on the field at the start %d, at the end %d (skeletons raised and standing %d)" % [size.x, size.y, "off" if "novsync" in OS.get_cmdline_user_args() else "on", _secs, start_units, b.units.size(), skeletons])
	var s := dts.duplicate()
	s.sort()
	var sum := 0.0
	for x in s:
		sum += x
	var low1: Array = s.slice(int(s.size() * 0.99))
	var low_mean := 0.0
	for x in low1:
		low_mean += x
	low_mean /= maxf(low1.size(), 1.0)
	print("RENDER frames %d: fps average %.1f, minimum %.1f, 1%% low %.1f | frame ms mean %.2f p95 %.2f max %.2f | frames over 16.7 ms: %d" % [s.size(), 1000.0 * s.size() / sum, 1000.0 / s[-1], 1000.0 / low_mean, sum / s.size(), _pct(s, 0.95), s[-1], s.filter(func(x: float) -> bool: return x > 1000.0 / 60.0 + 0.5).size()])
	print("RENDER process ms (scripts: AI, HUD, tweens) mean %.2f p95 %.2f max %.2f" % [_mean(procs), _pct(procs, 0.95), _pct(procs, 1.0)])
	print("RENDER frames with an AI act (n=%d): process ms mean %.2f p95 %.2f max %.2f" % [act_procs.size(), _mean(act_procs), _pct(act_procs, 0.95), _pct(act_procs, 1.0)])
	print("RENDER render ms: cpu mean %.2f p95 %.2f | gpu mean %.2f p95 %.2f" % [_mean(cpu), _pct(cpu, 0.95), _mean(gpu), _pct(gpu, 0.95)])
	print("RENDER UV compositions %d (one per unique figure, dye, body and sub-frame)" % UvDoll.composed)
	var perf: Dictionary = Engine.get_meta(&"perf", {})
	for k: String in perf:
		if not k.ends_with("#") and not k.ends_with("max"):
			print("PERF %-28s %9.1f ms %6d calls %7.2f ms each, max %.1f" % [k, perf[k] / 1000.0, perf[k + "#"], perf[k] / 1000.0 / perf[k + "#"], perf[k + "max"][0] / 1000.0])
	_probe.clean_up()
	quit()


func _mean(a: Array[float]) -> float:
	var sum := 0.0
	for x in a:
		sum += x
	return sum / maxf(a.size(), 1.0)


func _pct(a: Array, p: float) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[mini(int(s.size() * p), s.size() - 1)]
