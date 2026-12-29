extends SceneTree

# Runs the live tree's layering audit (Util/folk_audit.gd, docs/folk/audit.md) and writes its results:
#   godot --headless --path . -s Util/folk_audit_run.gd -- out=/tmp/audit [figs=u-wizard-classic-ai,...] [anims=cast,idle] [keep=24]
#       [baseline=Util/folk_audit_baseline.json] [before=1]
# out/audit.json: drawings, counts by kind, flags by figure|animation|kind, the worst drawings (figure, animation, drawing, score, kinds);
# out/worst_NN.png (the drawing, 1x) and out/worst_NN_marks.png (the flagged pixels). baseline=: also writes the gate's baseline there.
# Then: python3 Util/folk_audit_report.py out [before_dir] (the ranked report and the contact sheet).


func _initialize() -> void:
	var out := "/tmp/folk_audit"
	var figs: Array = []
	var anims: Array = []
	var keep := 24
	var base := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("figs="):
			figs = Array(a.substr(5).split(","))
		elif a.begins_with("anims="):
			anims = Array(a.substr(6).split(","))
		elif a.begins_with("keep="):
			keep = int(a.substr(5))
		elif a.begins_with("baseline="):
			base = a.substr(9)
		elif a == "before=1":  # round 16's rules off (FolkDepth, palms clear of the face, a staff beside the body): the fixed order as it was
			FolkDepth.enabled = false
			FolkHold.clear_face = false
			FolkHold.staff_beside = false
	DirAccess.make_dir_recursive_absolute(out)
	var paths := FolkAudit.figure_paths()
	if not figs.is_empty():
		paths = paths.filter(func(p: String) -> bool: return figs.has(p.get_file().get_basename()))
	var t0 := Time.get_ticks_msec()
	var R := FolkAudit.run(paths, anims, keep, true)
	var worst: Array = []
	var i := 0
	for w: Dictionary in R["worst"]:
		var img: Image = w["img"]
		img.save_png(out.path_join("worst_%02d.png" % i))
		var mk := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
		for k: Vector2i in w["marks"]:
			if k.x >= 0 and k.y >= 0 and k.x < 32 and k.y < 32:
				var kind := String(w["marks"][k])
				mk.set_pixelv(k, Color(1, 0.1, 0.1) if kind == "face_cover" else (Color(1, 0.8, 0.1) if kind == "held_hidden" else Color(1, 0.2, 1)))
		mk.save_png(out.path_join("worst_%02d_marks.png" % i))
		var d := w.duplicate()
		d.erase("img")
		d.erase("marks")
		worst.append(d)
		i += 1
	var J := {"drawings": R["drawings"], "counts": R["counts"], "by": R["by"], "figures": R["figures"], "worst": worst,
		"figure_count": paths.size(), "anims": anims, "seconds": (Time.get_ticks_msec() - t0) / 1000.0}
	var f := FileAccess.open(out.path_join("audit.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(J, " ", true))
	f.close()
	if base != "":
		var b := FileAccess.open(base, FileAccess.WRITE)
		b.store_string(JSON.stringify({"_about": "The live tree audit's baseline (Util/folk_audit.gd, docs/folk/audit.md): flags by figure|animation|kind. Tests/folk_audit_test.gd fails on any above these. Rewrite with Util/folk_audit_run.gd baseline=. ??", "by": R["by"], "counts": R["counts"], "drawings": R["drawings"]}, " ", true))
		b.close()
	print("AUDIT %d figures %d drawings %s in %.1f s" % [paths.size(), R["drawings"], R["counts"], J["seconds"]])
	quit()
