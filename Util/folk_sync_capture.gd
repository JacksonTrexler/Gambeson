extends SceneTree

# Action and reaction sample (docs/folk/magic.md "Action and reaction"): a caster's cast and its target's reel side by side in real time, the
# target's FolkFx reel starting at once (before: what a buff's cheer or a heal's relief did, as worked out by the battle) and on the cast's
# release drawing (after: Unit.react_to). Every drawing's cell image and its length, for Util/folk_hold_gif.py:
#   godot --headless --path . -s Util/folk_sync_capture.gd -- out=/tmp/sync [caster=res://...json] [target=res://...json] [cast=invoke_blast] [fx=hit_front]


func _initialize() -> void:
	var out := "/tmp/sync"
	var cp := "res://Assets/uv/folk/figures/h-wizard-fire-ai.json"
	var tp := "res://Assets/uv/folk/figures/a-wanderer-ai.json"
	var cast := "invoke_blast"
	var fxn := "hit_front"
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"out": out = kv[1]
			"caster": cp = kv[1]
			"target": tp = kv[1]
			"cast": cast = kv[1]
			"fx": fxn = kv[1]
	DirAccess.make_dir_recursive_absolute(out)
	var cf := UvFigure.json(cp)
	var c := FolkTree.new()
	c.build(cf)
	c.play(cast)
	var A := UvFolk.played(UvFolk.style_of(cf), UvFolk.weapon_set(cf))
	var subs: Array = []
	for f: Array in c._frames:
		subs.append(f[1])
	var cframes: Array = []
	var t := 0.0
	var t_rel := -1.0
	for i in c.frame_count():
		c._i = i
		c._pose_frame(c._frames[i])
		var sub: Dictionary = c._frames[i][1]
		var st := String((A[String(sub.get("a", cast))]["frames"][int(sub.get("k", 0))] as Dictionary).get("stage", ""))
		if t_rel < 0.0 and st in FolkRate.HIT_STAGES and not sub.has("t"):
			t_rel = t
		var p := "%s/c-%02d.png" % [out, i]
		c.render().save_png(p)
		cframes.append([p, float(c.durs[i]), st])
		t += float(c.durs[i])
	var total := t + 0.6
	cframes.append([cframes[-1][0], 0.6, "settle"])
	var tf := UvFigure.json(tp)
	var e := UvFolk.effect(fxn)
	var steps := FolkFx.scaled(e.get("steps", []), 1.4)
	if FolkCombat.reel_effect(fxn):
		steps = steps.map(func(s: Dictionary) -> Dictionary: return FolkCombat.reeled(s))
	var fps := float(e.get("fps", 12)) * FolkRate.tempo_of(tf, fxn)
	var index := {"sync": [{"label": "caster", "frames": cframes}]}
	for mode: String in ["before", "after"]:
		var start := 0.0 if mode == "before" else t_rel
		var tt := FolkTree.new()
		tt.build(tf)
		tt.play("idle")
		var cuts: Array = [0.0, total]  # the target's drawings: its idle's and its reel's steps
		var s0 := 0.0
		for d: float in tt.durs:
			cuts.append(s0)
			s0 += d
		for j in steps.size() + 1:
			cuts.append(start + j / fps)
		cuts = cuts.filter(func(x: float) -> bool: return x >= 0.0 and x <= total)
		cuts.sort()
		var tfr: Array = []
		for j in cuts.size() - 1:
			var a0: float = cuts[j]
			var a1: float = cuts[j + 1]
			if a1 - a0 < 1e-4:
				continue
			var acc := 0.0
			var ii := 0
			var loop_t := fmod(a0, maxf(s0, 1e-3))
			while ii < tt.durs.size() - 1 and acc + float(tt.durs[ii]) <= loop_t + 1e-6:
				acc += float(tt.durs[ii])
				ii += 1
			tt._i = ii
			var si := floori((a0 - start) * fps + 1e-6)
			var lab := "idle"
			if a0 >= start - 1e-6 and si < steps.size():
				tt.fx = steps[si]
				lab = "reel"
			else:
				tt.fx = {}
			tt._pose_frame(tt._frames[ii])
			var p := "%s/%s-%03d.png" % [out, mode, j]
			tt.render().save_png(p)
			tfr.append([p, a1 - a0, lab])
		tt.free()
		index["sync"].append({"label": "target " + mode, "frames": tfr})
	c.free()
	var f := FileAccess.open(out + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, " "))
	f.close()
	print("release at %.3f s of %.3f" % [t_rel, t])
	quit()
