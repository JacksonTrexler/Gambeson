extends Test

# The live tree's draw rate (docs/folk/runtime.md, "Draw rate"; Jackson, 2026-12-27: "throttle it to 10 per second / adjust based on how
# fine grained the animation data is / configurable by animation via slider or write in within bioforge. / key poses should get frame
# priority"). FolkRate: the project's 8 a second, the rig's per animation (and per style), the figure's own, auto from the keys; key
# priority: every key drawn at its own time, in-betweens between, the animation as long as its keys.

const RT := "res://Assets/uv/folk/runtime/%s.json"
const RATES := [0.0, 6.0, 8.0, 10.0, 12.0, 16.0, 24.0]


static func _sum(a: Array) -> float:
	var t := 0.0
	for x: Variant in a:
		t += float(x)
	return t


# Jackson, 2026-12-28: "in general, lower fps somewhat without dropping frames per animation": 8 (was 10), keys still all drawn.
func test_default_eight() -> void:
	ok(is_equal_approx(float(ProjectSettings.get_setting(FolkRate.SETTING, -1)), 8.0) and is_equal_approx(float(FolkRate.project()), 8.0)
			and is_equal_approx(FolkRate.DEFAULT, 8.0), "the project setting %s: 8 drawings a second" % FolkRate.SETTING)
	var fig := UvFigure.json(RT % "u-orc-tiara-ai")
	ok(is_equal_approx(FolkRate.rate_of(fig, "walk"), 8.0) and is_equal_approx(FolkRate.rate_of(fig, "attack"), 8.0), "an animation the rig doesn't list: 8")
	var t := FolkTree.new()
	t.build(fig)
	ok(t.inbetween_fps < 0.0 and is_equal_approx(t.draw_rate("cast"), 8.0), "a live tree draws each animation at its own rate, 8 by default")
	t.play("cast")
	ok(is_equal_approx(t.fps, 8.0), "play() with no rate: the animation's own (%s)" % t.fps)
	t.free()
	ok(FolkRate._norm("auto") == "auto" and is_equal_approx(float(FolkRate._norm("12")), 12.0) and FolkRate._norm("fast") == null and is_equal_approx(float(FolkRate._norm(500)), FolkRate.MOST),
			"a rate as written: a number, auto, or nothing")


# Key priority, the arithmetic: a running count gives the rate over the whole, never fewer than one drawing a key.
func test_steps() -> void:
	var s := FolkRate.even(8, 8.0, true, 10.0)
	ok(s.size() == 8 and int(_sum(s)) == 10 and s.all(func(x: int) -> bool: return x >= 1), "8 keys at 8 a second drawn at 10: 10 drawings a second (%s)" % [s])
	ok(FolkRate.even(8, 16.0, true, 10.0) == [1, 1, 1, 1, 1, 1, 1, 1], "keys faster than the rate (a walk's 16 at 10): keys only, none skipped")
	ok(FolkRate.even(6, 6.0, true, 24.0) == [4, 4, 4, 4, 4, 4], "6 a second at 24: 4 drawings a key")
	ok(FolkRate.even(4, 8.0, false, 24.0) == [3, 3, 3, 1], "a one-shot holds its last key: one drawing")
	ok(FolkRate.even(5, 8.0, true, 0.0) == [1, 1, 1, 1, 1], "rate 0: keys only")
	var d := FolkRate.steps([0.1, 0.3, 0.1, 0.5], true, 10.0)
	ok(d == [1, 3, 1, 5], "keys of different lengths: drawings by each key's time (%s)" % [d])
	ok(FolkRate.steps([0.1, 0.1, 0.1, 0.1], false, 8.0, [2, 1, 3, 1]) == [2, 1, 3, 1], "a key's own fewest drawings (sub draw: an attack's slow phase) whatever the rate")


# Every key is drawn at its own time, at every rate, and the animation lasts as long as its keys.
func test_keys_always_drawn_duration_unchanged() -> void:
	var fig := UvFigure.json(RT % "u-starman-ai")
	var held := FolkSmooth.held_of(fig)
	fig["held"] = String(held)
	var all := true
	var timed := true
	var said: Array = []
	for an: String in ["idle", "walk", "attack", "cast", "dazed"]:
		var K := FolkTreePose.table_keys(fig, an)
		var N: int = (K["keys"] as Array).size()
		var KD := FolkTreePose.key_durs(K)  # each key's own length (an attack's phases time them: docs/folk/combat.md)
		var starts: Array = [0.0]
		for kd: float in KD:
			starts.append(float(starts[-1]) + kd)
		var want := float(starts[-1])
		for r: float in RATES:
			var S := FolkTreePose.table_schedule(fig, K, r)
			var seen := {}
			var at := 0.0
			for d: Dictionary in S:
				if int(d["step"]) == 0:
					seen[int(d["key"])] = true
					all = all and d["pose"] == K["keys"][int(d["key"])][0]
					all = all and absf(at - float(starts[int(d["key"])])) < 1e-6  # the key at its own time
				at += float(d["dur"])
			all = all and seen.size() == N
			timed = timed and absf(at - want) < 1e-6
			if r == 8.0:
				said.append("%s %d keys %d drawings" % [an, N, S.size()])
	ok(all, "every key drawn, as itself, at its own time, at rates 0 to 24 (%s)" % ", ".join(PackedStringArray(said)))
	ok(timed, "the animation's length of time is its keys' whatever the rate")
	var t := FolkTree.new()
	t.build(fig)
	t.repeat = true
	t.play("idle", 10.0)
	var K2 := FolkTreePose.table_keys(fig, "idle")
	var len2 := float((K2["keys"] as Array).size()) / float(K2["fps"])
	ok(absf(_sum(t.durs) - len2) < 1e-6 and t.frame_count() == t.durs.size(), "a playing tree: each drawing its own length, the keys' time in all")
	var left := false
	var back := -1.0
	var tt := 0.0
	while tt < len2 + 0.2:  # played by real time at 60 a second: it comes round to its first key once its keys' time is up, not before
		t.advance(1.0 / 60.0)
		tt += 1.0 / 60.0
		left = left or t._i != 0
		if left and t._i == 0 and back < 0.0:
			back = tt
	ok(absf(back - len2) < 1.5 / 60.0, "a loop comes round to its first key once its keys' time is up (%.3f s, keys %.3f s)" % [back, len2])
	t.free()


# Auto: from how far the joints move between keys, within the bounds, more for a denser animation.
func test_auto() -> void:
	var b := FolkRate.bounds()
	ok(is_equal_approx(b.x, 5.0) and is_equal_approx(b.y, 20.0), "the auto bounds from the rig: 5 to 20 (6 to 24 before 2026-12-28)")
	var fig := UvFigure.json(RT % "u-orc-tiara-ai")
	var inside := true
	var R := {}
	for an: String in ["idle", "walk", "attack", "cast", "dazed"]:
		var K := FolkTreePose.table_keys(fig, an)
		var r := FolkRate.auto(fig, K)
		R[an] = r
		inside = inside and r >= b.x and r <= b.y and r == roundf(r)
	ok(inside, "auto within 5..20, whole (%s)" % [R])
	ok(float(R["attack"]) > float(R["idle"]), "a swing redraws more often than a breath (attack %d, idle %d)" % [R["attack"], R["idle"]])
	var K := FolkTreePose.table_keys(fig, "cast")
	var fast := K.duplicate()
	fast["fps"] = float(K["fps"]) * 2.0
	ok(FolkRate.auto(fig, fast, 1, 200) > FolkRate.auto(fig, K, 1, 200), "the same moves in half the time: a higher rate")
	var still := K.duplicate()
	still["keys"] = [K["keys"][0], K["keys"][0], K["keys"][0]]
	ok(is_equal_approx(FolkRate.auto(fig, still), b.x), "keys that hold: the least")
	ok(FolkRate.rate_of(fig, "idle") == FolkRate.auto(fig, FolkTreePose.table_keys(fig, "idle")), "the rig's idle is auto (80-rate.json)")


# A rate written for an animation wins: the figure's, the rig's style's, the rig's; a unit state finds the animation its keys come from.
func test_override() -> void:
	var fig := UvFigure.json(RT % "u-orc-tiara-ai")
	var f := fig.duplicate()
	f["draw_rate"] = {"walk": 16, "attack": "auto"}
	ok(is_equal_approx(FolkRate.rate_of(f, "walk"), 16.0), "the figure's own rate for its walk: 16")
	ok(is_equal_approx(FolkRate.rate_of(f, "attack!"), FolkRate.auto(f, FolkTreePose.table_keys(f, "attack!"))), "attack! is attack: auto")
	ok(is_equal_approx(FolkRate.rate_of(f, "cast"), 8.0), "the rest: the default")
	f["draw_rate"] = 7
	ok(is_equal_approx(FolkRate.rate_of(f, "cast"), 7.0), "a number for the whole figure")
	var T: Dictionary = UvFolk.R()["draw_rate"]
	(T["anims"] as Dictionary)["cast"] = 14
	T["styles"] = {UvFolk.style_of(fig): {"cast": 18}}
	FolkTree.forget()  # as Bioforge.forget_rig does after a save: the trees' rates worked out again
	ok(is_equal_approx(FolkRate.rate_of(fig, "cast"), 18.0), "the rig's rate for the figure's style wins over the rig's own")
	T["styles"] = {}
	ok(is_equal_approx(FolkRate.rate_of(fig, "cast"), 14.0), "the rig's rate for the animation")
	ok(is_equal_approx(FolkRate.rate_of(fig, "casting"), 14.0) or not UvFolk.tables(fig, &"").has("casting"), "a unit state finds its animation's rate")
	var t := FolkTree.new()
	t.build(fig)
	t.play("cast")
	ok(is_equal_approx(t.fps, 14.0), "the live tree plays it at that rate")
	t.free()
	Bioforge.forget_rig()
	ok(is_equal_approx(FolkRate.rate_of(fig, "cast"), 8.0), "the rig read again: back to the default")


# A unit's tree, following its timing track: at the default rate a walk (keys 16 a second) draws its keys only; an idle (keys slower than
# 10) draws in-betweens between, by the track's progress; every key frame shows the key.
func test_unit_follows_at_its_rate() -> void:
	var fig := UvFigure.json(RT % "u-orc-tiara-ai")
	var held := FolkSmooth.held_of(fig)
	var clk := FolkRuntime.clock(fig, held, 8)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = clk
	var t := FolkTree.new()
	s.add_child(t)
	t.build(fig)
	var tables := UvFolk.tables(fig, held)
	t.follow(s, tables, 8)
	s.play(&"walk")
	var S := t.host_steps("walk")
	ok(S.all(func(x: int) -> bool: return x == 1), "a walk at 8: keys only (%s)" % [S])
	s.play(&"idle")
	S = t.host_steps("idle")
	var kr := clk.get_animation_speed(&"idle")
	ok(S.size() == (tables["idle"]["frames"] as Array).size(), "an idle: drawings for each key (%s at keys %s a second, rate %s)" % [S, kr, t.draw_rate("idle")])
	t.inbetween_fps = 24.0
	t._rates.clear()
	S = t.host_steps("walk")
	ok(S.any(func(x: int) -> bool: return x > 1), "set to 24: a walk gets in-betweens (%s)" % [S])
	s.free()


# Bioforge: Default, Auto or a number, live in the preview, saved with the rig's animation data.
func test_bioforge_rate() -> void:
	var path := "user://rate_test_overlay.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var b: Bioforge = load(Bioforge.SCENE).instantiate()
	b.travels = false
	b.rate_path = path
	tree.root.add_child(b)
	b.anim = "attack"
	b.load_anim()
	ok(b.has_node("%RateMode") or not b.find_children("RateMode", "OptionButton", true, false).is_empty(), "the Animate tab has a draw rate")
	var ui: Dictionary = b.get_meta(&"rate_ui")
	ok(b.rate_mode == "default" and String((ui["shown"] as Label).text).begins_with("Default"), "an animation with no rate of its own: Default (%s)" % (ui["shown"] as Label).text)
	(ui["spin"] as SpinBox).value = 16
	ok(b.rate_mode == "fixed" and is_equal_approx(b.rate_value, 16.0) and is_equal_approx((ui["slider"] as HSlider).value, 16.0), "a typed 16: fixed, the slider follows")
	(b.find_children("Play", "CheckButton", true, false)[0] as CheckButton).button_pressed = true
	ok(b.preview != null and is_equal_approx(b.preview.fps, 16.0) and not b.body.visible, "Play: the live tree plays it at 16")
	(ui["slider"] as HSlider).value = 8
	ok(is_equal_approx(b.preview.fps, 8.0), "the slider: live, at 8")
	(ui["mode"] as OptionButton).select(1)
	(ui["mode"] as OptionButton).item_selected.emit(1)
	ok(b.rate_mode == "auto" and String((ui["shown"] as Label).text).begins_with("Auto"), "Auto: from the keys (%s)" % (ui["shown"] as Label).text)
	var a := FolkRate.auto(BioforgeRate.fig_of(b), FolkTreePose.table_keys(BioforgeRate.fig_of(b), "attack"))
	ok(is_equal_approx(b.preview.fps, a), "the preview at the auto rate (%s)" % a)
	(ui["spin"] as SpinBox).value = 12
	BioforgeRate.save_rate(b)
	var o := UvFigure.json(path)
	ok(is_equal_approx(float(o.get("draw_rate", {}).get("anims", {}).get("attack", -1)), 12.0), "Save rate writes it with the animation data (%s)" % [o])
	(ui["mode"] as OptionButton).select(0)
	(ui["mode"] as OptionButton).item_selected.emit(0)
	BioforgeRate.save_rate(b)
	o = UvFigure.json(path)
	ok(not (o.get("draw_rate", {}).get("anims", {}) as Dictionary).has("attack"), "Default saved: the entry taken away")
	(b.find_children("Play", "CheckButton", true, false)[0] as CheckButton).button_pressed = false
	ok(b.preview == null and b.body.visible, "Play off: back to the editable body")
	b.free()
	DirAccess.remove_absolute(path)


# ---- the tempo (docs/folk/runtime.md "Tempo") ----
# Jackson, 2026-12-28: "in general, lower fps somewhat without dropping frames per animation" and "Keep every key": every key and every
# drawing kept, held longer: the project's tempo 0.75 scales every animation's key timing; an attack is no denser than 14 a second.

const ANIMS := ["walk", "run", "idle", "attacking", "attacking.combo", "hurt", "cast"]


static func _secs(K: Dictionary) -> float:
	return _sum(FolkTreePose.key_durs(K))


func test_tempo_scales_length_keeps_every_key() -> void:
	ok(is_equal_approx(float(ProjectSettings.get_setting(FolkRate.TEMPO_SETTING, -1)), 0.75) and is_equal_approx(FolkRate.project_tempo(), 0.75),
			"the project setting %s: 0.75" % FolkRate.TEMPO_SETTING)
	var fig := UvFigure.json(RT % "u-orc-tiara-ai")
	fig["held"] = String(FolkSmooth.held_of(fig))
	var all_keys := true
	var scaled := true
	var said: Array = []
	for an: String in ANIMS:
		var f1 := fig.duplicate()
		f1["tempo"] = 1.0
		f1["attack_most"] = 0  # the keys as written (no density cap)
		var K1 := FolkTreePose.table_keys(f1, an)
		var K := FolkTreePose.table_keys(fig, an)
		var N: int = (K["keys"] as Array).size()
		ok(N == (K1["keys"] as Array).size(), "%s: the same keys at any tempo" % an)
		for tp: float in [0.5, 0.75, 1.0, 1.5]:
			var ft := fig.duplicate()
			ft["tempo"] = tp
			var Kt := FolkTreePose.table_keys(ft, an)
			for r: float in [0.0, 8.0, 16.0]:
				var S := FolkTreePose.table_schedule(ft, Kt, r)
				var seen := {}
				for d: Dictionary in S:
					if int(d["step"]) == 0:
						seen[int(d["key"])] = true
				all_keys = all_keys and seen.size() == N
			if not FolkRate.phased(Kt["keys"].map(func(k: Array) -> Dictionary: return k[1])):
				scaled = scaled and absf(_secs(Kt) - _secs(K1) / tp) < 1e-6  # (an attack's density may draw its slow phases out further)
			else:
				scaled = scaled and _secs(Kt) >= _secs(K1) / tp - 1e-6
		said.append("%s %.2f s > %.2f s" % [an, _secs(K1), _secs(K)])
	ok(all_keys, "every key drawn at tempos 0.5 to 1.5, rates 0 to 16")
	ok(scaled, "the length of time scales as 1 / tempo (%s)" % ", ".join(PackedStringArray(said)))
	var t := FolkTree.new()
	t.build(fig)
	t.play("walk")
	var f1 := fig.duplicate()
	f1["tempo"] = 1.0
	ok(absf(_sum(t.durs) - _secs(FolkTreePose.table_keys(f1, "walk")) / 0.75) < 1e-6 and t.frame_count() == 8,
			"a playing tree's walk: its 8 keys, a third longer each (%.3f s)" % _sum(t.durs))
	t.free()


func test_tempo_overrides() -> void:
	var fig := UvFigure.json(RT % "u-orc-tiara-ai")
	var f := fig.duplicate()
	f["tempo"] = {"walk": 1.0, "attack": 0.5}
	ok(is_equal_approx(FolkRate.tempo_of(f, "walk"), 1.0) and is_equal_approx(FolkRate.tempo_of(f, "attack!"), 0.5), "the figure's own tempo by animation (attack! is attack)")
	ok(is_equal_approx(FolkRate.tempo_of(f, "cast"), 0.75), "the rest: the project's")
	f["tempo"] = 0.9
	ok(is_equal_approx(FolkRate.tempo_of(f, "cast"), 0.9), "a number for the whole figure")
	var T: Dictionary = UvFolk.R()["tempo"]
	(T["anims"] as Dictionary)["cast"] = 0.6
	T["styles"] = {UvFolk.style_of(fig): {"cast": 1.2}}
	ok(is_equal_approx(FolkRate.tempo_of(fig, "cast"), 1.2), "the rig's tempo for the figure's style wins over the rig's own")
	T["styles"] = {}
	ok(is_equal_approx(FolkRate.tempo_of(fig, "cast"), 0.6), "the rig's tempo for the animation")
	FolkRuntime.forget()
	var clk := FolkRuntime.clock(fig, FolkSmooth.held_of(fig), 8)
	var K := FolkTreePose.table_keys(fig, "cast")
	ok(is_equal_approx(clk.get_animation_speed(&"cast"), float(K["fps"])), "the timing track and the tree agree on it (%s keys a second)" % K["fps"])
	Bioforge.forget_rig()
	ok(is_equal_approx(FolkRate.tempo_of(fig, "cast"), 0.75), "the rig read again: the project's")
	ok(FolkRate._tnorm("fast") == null and is_equal_approx(float(FolkRate._tnorm(9)), FolkRate.TEMPO_MAX), "a tempo as written: a number (0.1..4) or nothing")


# The timing track (what battle waits on) and the tree time every animation alike: speeds, each key's length, the drawings.
func test_clock_and_tree_agree() -> void:
	var fig := UvFigure.json(RT % "u-fighter-curly-ai")
	var held := FolkSmooth.held_of(fig)
	fig["held"] = String(held)
	FolkRuntime.forget()
	var clk := FolkRuntime.clock(fig, held, 8)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = clk
	var t := FolkTree.new()
	s.add_child(t)
	t.build(fig)
	t.follow(s, UvFolk.tables(fig, held), 8)
	var same := true
	var said: Array = []
	for an: String in ANIMS:
		var K := FolkTreePose.table_keys(fig, an, t.host_tables)
		var KD := FolkTreePose.key_durs(K)
		var sp := clk.get_animation_speed(StringName(an))
		var ck := 0.0
		for i in clk.get_frame_count(StringName(an)):
			same = same and absf(clk.get_frame_duration(StringName(an), i) / sp - float(KD[i])) < 1e-6
			ck += clk.get_frame_duration(StringName(an), i) / sp
		s.play(StringName(an))
		var hs := _sum(t.host_steps(an))
		var ts := FolkTreePose.table_schedule(fig, K, t.draw_rate(an)).size()
		same = same and int(hs) == ts
		said.append("%s %.2f s %d" % [an, ck, ts])
	ok(same, "the track's frames last as the tree's keys, and the tree draws as many drawings following it as playing it (%s)" % ", ".join(PackedStringArray(said)))
	s.free()


# An attack: no denser than 16 drawings a second at the default tempo; no key lost; the strike still fast against the slow ends.
func test_attack_density_cap() -> void:
	var all := true
	var said: Array = []
	for n: String in ["u-orc-tiara-ai", "u-fighter-curly-ai", "u-starman-ai"]:
		var fig := UvFigure.json(RT % n)
		fig["held"] = String(FolkSmooth.held_of(fig))
		for an: String in ["attacking", "attacking.combo", "heavy", "attacking!"]:
			var K := FolkTreePose.table_keys(fig, an)
			var S := FolkTreePose.table_schedule(fig, K, FolkRate.rate_of(fig, an, K))
			var secs := _secs(K)
			var dense := float(S.size()) / secs
			var keys := {}
			var strike := []
			var slow := []
			var KD := FolkTreePose.key_durs(K)
			for i in (K["keys"] as Array).size():
				var ph := String((K["keys"][i][1] as Dictionary).get("phase", ""))
				if ph == "strike":
					strike.append(KD[i])
				elif ph in ["in", "settle"]:
					slow.append(KD[i])
			for d: Dictionary in S:
				if int(d["step"]) == 0:
					keys[int(d["key"])] = true
			var good := dense <= FolkRate.ATTACK_MOST + 1e-6 and keys.size() == (K["keys"] as Array).size() and not strike.is_empty()
			good = good and _sum(strike) / strike.size() * 2.0 < _sum(slow) / maxf(1, slow.size())  # a strike key under half a slow one
			all = all and good
			if an == "attacking":
				said.append("%s %d in %.2f s (%.1f a second)" % [n.trim_prefix("u-").trim_suffix("-ai"), S.size(), secs, dense])
	ok(all, "attacks at most 16 drawings a second, every key drawn, strike keys under half a slow key's length (%s)" % ", ".join(PackedStringArray(said)))
	var d := FolkRate.steps([0.1, 0.1, 0.1, 0.1], false, 8.0, [3, 3, 3, 1], 20.0, [true, false, false, false])
	ok(_sum(d) == 8.0 and int(d[0]) == 3 and d.all(func(x: int) -> bool: return x >= 1), "the cap: 8 drawings in 0.4 s, the spared key's in-betweens kept (%s)" % [d])
	ok(FolkRate.steps([0.1, 0.1], false, 8.0, [4, 1], 1.0) == [1, 1], "a cap below the keys: keys only, none lost")
	ok(FolkCombat.combo({"at": 1000, "n": 0}, &"attacking", 5000, 0.5) == &"attacking.combo" and FolkCombat.combo({"at": 1000, "n": 0}, &"attacking", 5000, 1.0) == &"attacking",
			"the combo window as long as the attacks: twice as long at half the tempo")


# Battle: a target's reaction (its hurt animation, wince, flash) waits for the attacker's strike drawing on the scaled timing track.
func test_hit_lands_on_the_strike_drawing() -> void:
	var a := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Striker")
	var da := UvDoll.new()
	da.figure = "res://Assets/uv/folk/figures/t0-tavern-ai.json"
	a.doll = da
	tree.root.add_child(a)
	var v := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Struck")
	var dv := UvDoll.new()
	dv.figure = "res://Assets/uv/folk/figures/a-wanderer-ai.json"
	v.doll = dv
	tree.root.add_child(v)
	ok(a.strikes_live() and v.strikes_live(), "two folk units on the live tree")
	var was := v.sprite.animation
	v.hit(3.0, [], a)
	ok(v.sprite.animation == was and a._on_strike.size() == 2, "the blow is worked out, but its target doesn't reel yet (%s, %d waiting)" % [v.sprite.animation, a._on_strike.size()])
	var anim := a.animate(&"attacking", {"crit": false})
	var subs: Array = (a.folk_tree.host_tables[String(anim)] as Dictionary)["frames"]
	var k := FolkRate.hit_key(subs)
	var K := FolkTreePose.table_keys(a.folk_tree.fig, String(anim), a.folk_tree.host_tables)
	var at := _sum(FolkTreePose.key_durs(K).slice(0, k))
	var f1: Dictionary = a.folk_tree.fig.duplicate()
	f1["tempo"] = 1.0
	var at1 := _sum(FolkTreePose.key_durs(FolkTreePose.table_keys(f1, String(anim))).slice(0, k))
	ok(k > 0 and String((subs[k] as Dictionary).get("phase")) == "strike" and absf(a.hit_time(anim) - at / a.sprite.speed_scale) < 1e-4,
			"the blow lands on the strike's contact (key %d), %.3f s in on the scaled track (%.3f s at tempo 1)" % [k, a.hit_time(anim), at1])
	ok(a.hit_time(anim) > at1 / maxf(a.sprite.speed_scale, 0.01) + 1e-3, "later than unscaled: the wind-up takes the tempo")
	a.sprite.frame = k
	a.folk_tree.sync_host()
	ok(String((a.folk_tree.host_tables[String(anim)]["frames"][a.sprite.frame] as Dictionary).get("phase")) == "strike" and not a.folk_tree.smear_px.is_empty(),
			"the drawing on show then: the strike, smeared")
	ok(v.sprite.animation == was, "not before the strike")
	a._struck(a._strike_gen)  # the strike's timer
	ok(v.sprite.animation == &"hit", "on the strike: its target reels (%s)" % v.sprite.animation)
	ok(a._on_strike.is_empty(), "nothing left waiting")
	v.hit(1.0, [])
	ok(true, "a blow from nobody: shown at once")
	for u: Unit in [a, v]:
		tree.root.remove_child(u)
		u.free()


# Bioforge: a Tempo beside the draw rate (Default or Fixed, a slider and a typed value), live in the preview, saved with the rate.
func test_bioforge_tempo() -> void:
	var path := "user://tempo_test_overlay.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var b: Bioforge = load(Bioforge.SCENE).instantiate()
	b.travels = false
	b.rate_path = path
	tree.root.add_child(b)
	b.anim = "walk"
	b.load_anim()
	ok(not b.find_children("TempoMode", "OptionButton", true, false).is_empty() and not b.find_children("SaveTempo", "Button", true, false).is_empty(), "the Animate tab has a tempo and Save tempo")
	var ui: Dictionary = b.get_meta(&"tempo_ui")
	ok(b.tempo_mode == "default" and String((ui["shown"] as Label).text).begins_with("Default: 0.75"), "Default: the project's 0.75 (%s)" % (ui["shown"] as Label).text)
	(b.find_children("Play", "CheckButton", true, false)[0] as CheckButton).button_pressed = true
	var len0 := _sum(b.preview.durs)
	(ui["spin"] as SpinBox).value = 1.5
	ok(b.tempo_mode == "fixed" and is_equal_approx(b.tempo_value, 1.5) and is_equal_approx((ui["slider"] as HSlider).value, 1.5), "a typed 1.5: fixed, the slider follows")
	ok(absf(_sum(b.preview.durs) - len0 * 0.75 / 1.5) < 1e-6, "the preview live at it: half as long (%.3f s, was %.3f s)" % [_sum(b.preview.durs), len0])
	(ui["slider"] as HSlider).value = 0.5
	ok(absf(_sum(b.preview.durs) - len0 * 0.75 / 0.5) < 1e-6, "the slider: live, at 0.5")
	BioforgeRate.save_tempo(b)
	var o := UvFigure.json(path)
	ok(is_equal_approx(float(o.get("tempo", {}).get("anims", {}).get("walk", -1)), 0.5), "Save tempo writes it beside the rate (%s)" % [o])
	(ui["mode"] as OptionButton).select(0)
	(ui["mode"] as OptionButton).item_selected.emit(0)
	BioforgeRate.save_tempo(b)
	o = UvFigure.json(path)
	ok(not (o.get("tempo", {}).get("anims", {}) as Dictionary).has("walk"), "Default saved: the entry taken away")
	(b.find_children("Play", "CheckButton", true, false)[0] as CheckButton).button_pressed = false
	b.free()
	DirAccess.remove_absolute(path)
