extends SceneTree
# Dumps every terrain's art as the game composes it (TileCompose, the runtime path) for `Util/tile_qa.py check --godot`:
#   godot --headless --path . -s Util/tile_qa_dump.gd -- <out dir>
# Writes <out>/<terrain>.png in Util/tileforge.py's ref_sheet layout (4x4 full windows | 16 transitions over the base look |
# 16 height masks | animation frames) and <out>/done.json (the terrain ids written).


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://tile_qa"
	DirAccess.make_dir_recursive_absolute(out)
	var looks := {}
	for f in DirAccess.get_files_at("res://Terrain"):
		if f.ends_with(".tres"):
			var t: Terrain = load("res://Terrain/" + f)
			if t.art:
				looks[f.get_basename()] = t.art
	var T := TileCompose.TILE
	var M := TileCompose.macro_size()
	var W := M * T
	var done: Array = []
	for id: String in looks:
		var lk: TileLook = looks[id]
		var base: TileLook = looks.get("water" if id == "grass" else "grass", lk)
		var n := TileCompose.frames(lk)
		var sheet := Image.create_empty(3 * W + n * T, W, false, Image.FORMAT_RGBA8)
		for i in 16:
			var w := Vector2i(i % 4, i / 4)
			var corners := []
			for k in 4:
				corners.append(lk if i >> k & 1 else base)
			_put(sheet, TileCompose.full(lk, w, i), w * T)
			_put(sheet, TileCompose.compose(corners, w, i), Vector2i(W, 0) + w * T)
			_put(sheet, TileCompose.compose([lk, lk, lk, lk], w, i, i), Vector2i(2 * W, 0) + w * T)
		for f in n:
			_put(sheet, TileCompose.full(lk, Vector2i.ZERO, 0, f), Vector2i(3 * W + f * T, 0))
		sheet.save_png("%s/%s.png" % [out, id])
		done.append(id)
	var fh := FileAccess.open("%s/done.json" % out, FileAccess.WRITE)
	fh.store_string(JSON.stringify(done))
	fh.close()
	quit()


func _put(sheet: Image, im: Image, at: Vector2i) -> void:
	im.convert(Image.FORMAT_RGBA8)
	sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), at)
