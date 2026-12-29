extends SceneTree

# Light orb samples (docs/folk/magic.md "Light orbs"): each element's orb held in the off hand by a unit walking across a dark floor past
# an unlit neighbour, shaded on the CPU exactly as the shader shades the demo (FolkLight.shade: the units directional, the floor with the
# pools' tint), each light flickered as the rig flickers it. Writes numbered frames and index.json for Util/folk_lightorb_gif.py:
#   godot --headless --path . -s Util/folk_lightorb_capture.gd -- out=/tmp/lightorb [fig=res://...json] [frames=96] [fps=24]

const PANEL := Vector2i(112, 44)
const COLS := 2


func _initialize() -> void:
	var out := "/tmp/lightorb"
	var fig_path := "res://Assets/uv/folk/runtime/u-rogue-hooded-ai.json"
	var n := 96
	var fps := 24.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("fig="):
			fig_path = a.substr(4)
		elif a.begins_with("frames="):
			n = int(a.substr(7))
		elif a.begins_with("fps="):
			fps = float(a.substr(4))
	DirAccess.make_dir_recursive_absolute(out)
	var els := FolkLightOrb.elements()
	var rows := (els.size() + COLS - 1) / COLS
	var W := PANEL.x * COLS
	var H := PANEL.y * rows
	var floor_img := _floor(W, H)
	var amb := Color(String(FolkLight.C().get("ambient", "#6a7096")))
	var tint := int(FolkLight.C().get("pool_tint", 0))
	var walkers: Array = []
	var others: Array = []
	for i in els.size():
		var fig := UvFigure.json(fig_path)
		fig["offhand"] = FolkLightOrb.path_of(String(els[i]))
		var t := FolkTree.new()
		root.add_child(t)
		t.build(fig)
		t.play("walk", fps)
		t.playing = false
		t.set_process(false)
		walkers.append(t)
		var o := FolkTree.new()
		root.add_child(o)
		o.build(UvFigure.json("res://Assets/uv/folk/runtime/u-villager-tired-ai.json"))
		o.play("idle", fps)
		o.playing = false
		o.set_process(false)
		others.append(o)
	var files: Array = []
	for f in n:
		var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
		var lights: Array = []
		var at_w: Array = []
		var at_o: Array = []
		for i in els.size():
			var base := Vector2((i % COLS) * PANEL.x, (i / COLS) * PANEL.y)
			var x := fposmod(float(f) / n * (PANEL.x + 24) - 24.0, float(PANEL.x + 24)) - 8.0
			var aw := base + Vector2(floorf(x), 8)
			var ao := base + Vector2(60, 6)
			at_w.append(aw)
			at_o.append(ao)
			var t: FolkTree = walkers[i]
			if f > 0:
				t.advance(1.0 / fps)
				(others[i] as FolkTree).advance(1.0 / fps)
			for l: Dictionary in t.current.get("lights", []):
				var w := l.duplicate()
				w["at"] = aw + (l["at"] as Vector2)
				w["owner"] = i
				w["power"] = int(w["power"]) * FolkLight.flicker(int(w.get("flicker", 0)), f * 8 / int(fps), lights.size()) / 100
				lights.append(w)
		img.blit_rect(FolkLight.shade(floor_img, Vector2.ZERO, lights, amb, {}, 0, 0, -2, tint), Rect2i(0, 0, W, H), Vector2i.ZERO)
		for i in els.size():
			for pair: Array in [[others[i], at_o[i], -1], [walkers[i], at_w[i], i]]:
				var t: FolkTree = pair[0]
				var cell := t.render()
				var sh := FolkLight.shade(cell, pair[1], lights, amb, FolkLight.glow_px(t.current), -1, -1, int(pair[2]))
				var clip := Rect2i(Vector2i((i % COLS) * PANEL.x, (i / COLS) * PANEL.y), PANEL)
				var at := Vector2i(pair[1])
				for y in cell.get_height():
					for xx in cell.get_width():
						var q := at + Vector2i(xx, y)
						if clip.has_point(q) and sh.get_pixel(xx, y).a8 > 0:
							img.set_pixelv(q, sh.get_pixel(xx, y))
		var path := "%s/f%03d.png" % [out, f]
		img.save_png(path)
		files.append(path)
	var fi := FileAccess.open(out + "/index.json", FileAccess.WRITE)
	fi.store_string(JSON.stringify({"frames": files, "fps": fps, "labels": els, "panel": [PANEL.x, PANEL.y], "cols": COLS}, " "))
	fi.close()
	quit()


# A dark stone floor: the Starnest's plain purple rock in 16 px flagstones (its ground ramp), seeded, never smooth.
func _floor(W: int, H: int) -> Image:
	var tones := [Color8(58, 48, 78), Color8(66, 55, 88), Color8(74, 62, 98), Color8(48, 40, 66)]
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var sx := x / 16
			var sy := y / 12
			var off := 8 if sy % 2 == 1 else 0
			var cx := (x + off) / 16
			var c: Color = tones[(cx * 7 + sy * 13 + (cx * sy) % 5) % 3]
			if (x + off) % 16 == 0 or y % 12 == 0:
				c = tones[3]
			elif ((x * 31 + y * 17 + sx) % 23) == 0:
				c = tones[2]
			img.set_pixel(x, y, c)
	return img
