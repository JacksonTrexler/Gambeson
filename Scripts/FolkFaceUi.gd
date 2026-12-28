class_name FolkFaceUi
extends RefCounted

# The face kit's pickers (docs/folk/face.md "The face kit"; Jackson, 2026-12-27: "players / agents can pick interchangeable options for
# eyes, nose, ears, facial accessories etc.", "especially if eye shape and eye distance are configurable"), shared by the Tavern (under
# Kin) and Bioforge (the Body panel): a "Face" toggle opening a panel of the face's shape, sliders for its anchors (eye distance, eye
# height, the nose's, mouth's and ears' rows), the eye shape, brows, nose and mouth kinds, a box per accessory, and earrings and a
# necklace (a metal each, or none). Each change sets the doll's face (UvDoll.face: only what differs from the defaults), which the
# figure carries in its "face" (FolkFaceKit.spec) and the save keeps.

const SLIDERS := [["eye_distance", "Eye distance", "How far apart the eyes sit (whole steps of a quarter pixel each side)"],
	["eye_height", "Eye height", "The eyes a row up or down on the face"], ["nose_y", "Nose", "The nose a row lower"],
	["mouth_y", "Mouth", "The mouth a row up or down"], ["ear_y", "Ears", "The ears a row up or down"]]
const PICKS := [["shape", "Face shape", "shapes"], ["eyes", "Eyes", "eyes"], ["brows", "Brows", "brows"]]


# [the toggle and its panel in a box, the panel, a sync callable (call it when the doll changes elsewhere)].
static func picker(doll_of: Callable, on_change: Callable) -> Array:
	var box := VBoxContainer.new()
	box.name = "FaceKit"
	var toggle := Button.new()
	toggle.name = "FaceToggle"
	toggle.text = "Face ▸"
	toggle.toggle_mode = true
	toggle.tooltip_text = "The face: its shape, where the eyes, nose, mouth and ears sit, and what it wears"
	box.add_child(toggle)
	var panel := VBoxContainer.new()
	panel.name = "FacePanel"
	panel.visible = false
	box.add_child(panel)
	toggle.toggled.connect(func(on: bool) -> void:
		panel.visible = on
		toggle.text = "Face ▾" if on else "Face ▸")
	var C := FolkFaceKit.conf()
	var D: Dictionary = C.get("defaults", {})
	var R: Dictionary = C.get("ranges", {})
	var ctl := {}
	var grid := GridContainer.new()
	grid.name = "FaceGrid"
	grid.columns = 2
	panel.add_child(grid)
	var opts := func(key: String, label: String, names: PackedStringArray, titles: Callable) -> OptionButton:
		var l := Label.new()
		l.text = label
		l.theme_type_variation = &"Muted"
		grid.add_child(l)
		var o := OptionButton.new()
		o.name = "Face_" + key
		for n: String in names:
			o.add_item(String(titles.call(n)))
			o.set_item_metadata(o.item_count - 1, n)
		grid.add_child(o)
		ctl[key] = o
		return o
	for p: Array in PICKS:
		opts.call(p[0], p[1], FolkFaceKit.names(p[2]), func(n: String) -> String: return FolkFaceKit.title(p[2], n).trim_suffix(" ??"))
	opts.call("nose", "Nose", UvFolkFace.noses(), func(n: String) -> String: return n.capitalize())
	opts.call("mouth", "Mouth", UvFolkFace.mouth_kinds(), func(n: String) -> String: return n.capitalize())
	for s: Array in SLIDERS:
		var l := Label.new()
		l.text = s[1]
		l.theme_type_variation = &"Muted"
		grid.add_child(l)
		var h := HSlider.new()
		h.name = "Face_" + String(s[0])
		var rg: Array = R.get(s[0], [-1, 1])
		h.min_value = int(rg[0])
		h.max_value = int(rg[1])
		h.step = 1
		h.tick_count = int(rg[1]) - int(rg[0]) + 1
		h.ticks_on_borders = true
		h.custom_minimum_size = Vector2(80, 0)
		h.tooltip_text = s[2]
		grid.add_child(h)
		ctl[s[0]] = h
	var al := Label.new()
	al.text = "Accessories"
	al.theme_type_variation = &"Muted"
	panel.add_child(al)
	var flow := HFlowContainer.new()
	flow.name = "FaceAccessories"
	panel.add_child(flow)
	var acc := {}
	var AC: Dictionary = C.get("accessories", {})
	var an: Array = AC.keys()
	an.sort()
	for n: String in an:
		var cb := CheckBox.new()
		cb.name = "Acc_" + n
		cb.text = String((AC[n] as Dictionary).get("title", n)).get_slice(" (", 0).capitalize()
		cb.tooltip_text = String((AC[n] as Dictionary).get("title", n))
		flow.add_child(cb)
		acc[n] = cb
	var jgrid := GridContainer.new()
	jgrid.name = "FaceJewelry"
	jgrid.columns = 3
	panel.add_child(jgrid)
	var metals: Array = (C.get("metals", {}) as Dictionary).keys()
	metals.sort()
	var gems: Array = (C.get("gems", {}) as Dictionary).keys()
	gems.sort()
	var jw := {}
	for piece: String in ["earrings", "necklace"]:
		var l := Label.new()
		l.text = piece.capitalize()
		l.theme_type_variation = &"Muted"
		jgrid.add_child(l)
		var mo := OptionButton.new()
		mo.name = "Jewel_" + piece
		mo.add_item("(none)")
		mo.set_item_metadata(0, "")
		for m: String in metals:
			mo.add_item(m.capitalize())
			mo.set_item_metadata(mo.item_count - 1, m)
		jgrid.add_child(mo)
		var go := OptionButton.new()
		go.name = "Gem_" + piece
		go.add_item("(plain)")
		go.set_item_metadata(0, "")
		for g: String in gems:
			go.add_item(g.capitalize())
			go.set_item_metadata(go.item_count - 1, g)
		jgrid.add_child(go)
		jw[piece] = [mo, go]
	var syncing := [false]
	var apply := func() -> void:
		if syncing[0]:
			return
		var doll: UvDoll = doll_of.call()
		if not doll:
			return
		var f := {}
		for k: String in ctl:
			var c: Control = ctl[k]
			var v: Variant = null
			if c is OptionButton:
				var o := c as OptionButton
				v = String(o.get_item_metadata(o.selected)) if o.selected >= 0 else ""
				if k == "nose" and v == UvFolkFace.conf().get("nose", "button") or k == "mouth" and v == UvFolkFace.conf().get("mouth", "line"):
					v = null
			else:
				v = int((c as HSlider).value)
			var dv: Variant = D.get(k, "")
			var same: bool = (int(v) == int(dv)) if v is int and (dv is int or dv is float) else str(v) == str(dv)
			if v != null and not same and str(v) != "":
				f[k] = v
		var on: Array = []
		for n: String in an:
			if (acc[n] as CheckBox).button_pressed:
				on.append(n)
		if not on.is_empty():
			f["accessories"] = on
		var J := {}
		for piece: String in jw:
			var mo: OptionButton = jw[piece][0]
			var go: OptionButton = jw[piece][1]
			var m := String(mo.get_item_metadata(mo.selected)) if mo.selected >= 0 else ""
			if m != "":
				var g := String(go.get_item_metadata(go.selected)) if go.selected >= 0 else ""
				var pc := {"metal": m}
				if g != "":
					pc["gem"] = g
				else:
					pc[("drop" if piece == "earrings" else "pendant")] = "plain"
				J[piece] = pc
		if not J.is_empty():
			f["jewelry"] = J
		doll.face = f
		on_change.call()
	var sync := func() -> void:
		var doll: UvDoll = doll_of.call()
		if not doll:
			return
		syncing[0] = true
		var fig := doll.spec() if doll.figure != "" else {}
		var S := FolkFaceKit.spec(fig)
		for k: String in ctl:
			var c: Control = ctl[k]
			if c is OptionButton:
				var o := c as OptionButton
				var cur := String(S.get(k, "")) if S.get(k) else (String(fig.get(k, "")) if fig.get(k) else String(UvFolkFace.conf().get(k, "")))
				for i in o.item_count:
					if String(o.get_item_metadata(i)) == cur:
						o.select(i)
			else:
				(c as HSlider).set_value_no_signal(int(S.get(k, 0)))
		for n: String in an:
			(acc[n] as CheckBox).set_pressed_no_signal((S["accessories"] as Array).has(n))
		for piece: String in jw:
			var pc := FolkJewelry.piece(S, piece)
			var mo: OptionButton = jw[piece][0]
			var go: OptionButton = jw[piece][1]
			var m := String(pc.get("metal", "")) if not pc.is_empty() else ""
			var g := String(pc.get("gem", "")) if not pc.is_empty() and String(pc.get("drop" if piece == "earrings" else "pendant", "gem")) == "gem" else ""
			for i in mo.item_count:
				if String(mo.get_item_metadata(i)) == m:
					mo.select(i)
			for i in go.item_count:
				if String(go.get_item_metadata(i)) == g:
					go.select(i)
		syncing[0] = false
	for k: String in ctl:
		var c: Control = ctl[k]
		if c is OptionButton:
			(c as OptionButton).item_selected.connect(func(_i: int) -> void: apply.call())
		else:
			(c as HSlider).value_changed.connect(func(_v: float) -> void: apply.call())
	for n: String in an:
		(acc[n] as CheckBox).toggled.connect(func(_on: bool) -> void: apply.call())
	for piece: String in jw:
		(jw[piece][0] as OptionButton).item_selected.connect(func(_i: int) -> void: apply.call())
		(jw[piece][1] as OptionButton).item_selected.connect(func(_i: int) -> void: apply.call())
	sync.call()
	return [box, panel, sync]
