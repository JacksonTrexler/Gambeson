extends SceneTree

# Run by Util/paperdoll.py (godot --headless -s Util/paperdoll_bake.gd -- <bake|shots> ...).
#   bake <doll.tres> <Name>   writes Units/<Name>.png (neutral), -left, -right, -1, -2 (the poses Util/anim.py makes animations of)
#   shots <dir>               writes the Demonologist and variants (swapped parts) as upscaled PNGs and a sheet
# A throwaway driver: the composing is Paperdoll's own.

const POSE_FILES := {&"neutral": "", &"left": "-left", &"right": "-right", &"idle1": "-1", &"idle2": "-2"}
const SCALE := 8


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	match a[0]:
		"bake":
			var doll: Paperdoll = load(a[1])
			for pose: StringName in POSE_FILES:
				var path := "res://Units/%s%s.png" % [a[2], POSE_FILES[pose]]
				doll.compose(pose).save_png(path)
				print("wrote ", path)
		"shots":
			_shots(a[1])
	quit()


func _part(slot: String, id: String) -> SpritePart:
	return load("res://Parts/%s/%s-ai.tres" % [slot, id])


func _armor(id: String) -> ArmorSet:
	return load("res://Parts/sets/%s-ai.tres" % id)


func _shots(dir: String) -> void:
	var base: Paperdoll = load("res://Dolls/demonologist.tres")
	var mail := Paperdoll.new()  # swapped: soldier's harness, tan human face, the same staff and a cape behind
	mail.armor_set = _armor("soldier")
	mail.head = _part("head", "human_tan")
	mail.parts = [_part("accessory", "staff_ember"), _part("accessory", "cape_red")]
	var small := Paperdoll.new()  # swapped: peasant clothes, a small face (1 px eyes) with its own hair, the cape
	small.armor_set = _armor("peasant")
	small.head = _part("head", "small_tan")
	small.parts = [_part("accessory", "cape_red"), _part("helmet", "hair_small")]
	var dolls := {"demonologist": base, "variant-soldier": mail, "variant-small": small}
	var sheet := Image.create_empty(0, 0, false, Image.FORMAT_RGBA8)
	var rows := {}
	for n: String in dolls:
		var d: Paperdoll = dolls[n]
		var strip := Image.create_empty(Paperdoll.POSES.size() * (d.cell.x + 2), d.cell.y, false, Image.FORMAT_RGBA8)
		for i in Paperdoll.POSES.size():
			var img := d.compose(Paperdoll.POSES[i])
			strip.blit_rect(img, Rect2i(Vector2i.ZERO, d.cell), Vector2i(i * (d.cell.x + 2), 0))
			if Paperdoll.POSES[i] == &"neutral":
				_big(img, "%s/%s.png" % [dir, n], SCALE)
		_big(strip, "%s/%s-poses.png" % [dir, n], 4)
	for n: String in dolls:
		print("layers ", n, ": ", (dolls[n] as Paperdoll).layers().map(func(p: SpritePart): return p.shown()))


func _big(img: Image, path: String, k: int) -> void:
	var out := Image.create_empty(img.get_width() * k + 16, img.get_height() * k + 16, false, Image.FORMAT_RGBA8)
	out.fill(Color("#5c6070"))
	var up := img.duplicate()
	up.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	out.blend_rect(up, Rect2i(Vector2i.ZERO, up.get_size()), Vector2i(8, 8))
	out.save_png(path)
	print("wrote ", path)
