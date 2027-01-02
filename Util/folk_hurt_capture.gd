extends SceneTree

# Reels before and after the head tips (docs/folk/combat.md "Reels"): each figure plays hurt (FolkTree.play at its draw rate), then the
# hit_front and hit_back effects at a strength (laid on its first idle key as FolkFx lays them, each step 1/fps), with the reel off
# (before: combat.reel taken out) and on, every drawing's cell and length of time, for Util/folk_attack_gif.py:
#   godot --headless --path . -s Util/folk_hurt_capture.gd -- out=/tmp/hurt figs=res://...json,... k=1.0


func _initialize() -> void:
	var out := "/tmp/hurt"
	var figs: Array = ["res://Assets/uv/folk/runtime/u-fighter-curly-ai.json"]
	var k := 1.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("figs="):
			figs = Array(a.substr(5).split(","))
		elif a.begins_with("k="):
			k = float(a.substr(2))
	DirAccess.make_dir_recursive_absolute(out)
	var reel: Dictionary = (UvFolk.R()["combat"] as Dictionary).get("reel", {})
	var index := {}
	for mode: String in ["before", "after"]:
		if mode == "before":
			(UvFolk.R()["combat"] as Dictionary).erase("reel")
		else:
			UvFolk.R()["combat"]["reel"] = reel
		for fp: String in figs:
			var fig := UvFigure.json(fp)
			fig["held"] = String(FolkSmooth.held_of(fig))
			var t := FolkTree.new()
			t.build(fig)
			var nm := "%s-%s" % [fp.get_file().get_basename(), mode]
			var files: Array = []
			var shot := func(dur: float, what: String) -> void:
				var f := "%s/%s-%03d.png" % [out, nm, files.size()]
				t.render().save_png(f)
				files.append([f, dur, what, "", false])
			t.play("idle")
			t._i = 0
			t._pose_frame(t._frames[0])
			shot.call(0.3, "idle")
			t.play("hurt")
			for i in t.frame_count():
				t._i = i
				t._pose_frame(t._frames[i])
				shot.call(float(t.durs[i]), "hurt")
			for e: String in ["hit_front", "hit_back"]:
				t.play("idle")
				t._i = 0
				t._pose_frame(t._frames[0])
				shot.call(0.3, "idle")
				var E := UvFolk.effect(e)
				var st: Array = FolkFx.scaled(E["steps"], k)
				if FolkCombat.reel_effect(e):
					st = st.map(func(x: Dictionary) -> Dictionary: return FolkCombat.reeled(x))
				for s: Dictionary in st:
					t.set_fx(s)
					shot.call(1.0 / float(E.get("fps", 12)), e)
				t.set_fx({})
			shot.call(0.3, "idle")
			index[nm] = files
			t.free()
	var f := FileAccess.open(out + "/index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(index, " "))
	f.close()
	quit()
