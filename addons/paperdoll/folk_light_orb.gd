@tool
class_name FolkLightOrb
extends RefCounted

# Light orbs (docs/folk/magic.md "Light orbs"; Jackson, 2026-12-29: "offhand "weapon" holding magic light / element ball to illuminate
# "magic lightsource""). A small ball of magic light, or of an element (a flame, a crackling spark, a frost light, a radiant mote, a shadow
# light that darkens, an arcane orb, a venom glow), held floating just above the open palm, in either hand, by any unit.
#
# - The item: a catalogue entry per element (Assets/rigs/folk.d/72-items.json, written by Util/folk_items.py): light-orb, light-orb-flame,
#   -spark, -frost, -radiant, -shadow, -arcane, -venom. Tags one_hand, focus, held_up, light, upright (it holds like a focus: the casting
#   gate, the off hand's present hold, carried before the body in the main hand) and "palm" (FolkHold's palm item: the hand opens palm-up
#   under it whenever it's held). Its art file is frame 0.
# - The drawing (cut_hook, FolkTreePose.cut's hook after the hand items): the item's pixels redrawn frame by frame from the element's 5 x 5
#   frames in its four tones (core, light, mid, edge), by the pose's tick (FolkCompose.beat_of: a loop's key), bobbing a pixel (bob) and,
#   on an open palm, floating `float` rows clear of it; the pixels beside it caught by its light (glint: 1 px then 2 px away, toward its
#   light tone; a shadow orb darkens them toward its edge tone), so it lights its palm on any map. A cast's energy at the orb moves with it.
# - The light: the entry's part_tags (glow=<colour>, light_radius, light_power, flicker) on the part holding it, through FolkItems.tagged
#   (FolkTreePose.cut's first step), so FolkLight marks it shining and gives off its light from its pixels' middle: it lights its holder
#   (from that side), the units round it and the ground through the FolkLightRig (shader) and FolkLight.shade (CPU) alike, and moves with
#   the hand. A shadow orb's power is negative: it drinks the light round it.


static func R() -> Dictionary:
	return FolkItems.rules().get("light_orbs", {})


# The element of a light orb item ("" for anything else).
static func element_of(path: Variant) -> String:
	return String(FolkItems.entry(path).get("light_orb", "")) if path != null and String(path) != "" else ""


static func elements() -> Array:
	return (R().get("elements", {}) as Dictionary).keys()


# The catalogue id and part of an element's orb ("light" the plain one).
static func id_of(el: String) -> String:
	return "light-orb" if el == "light" else "light-orb-" + el


static func path_of(el: String) -> String:
	return String(((FolkItems.rules().get("catalogue", {}) as Dictionary).get(id_of(el), {}) as Dictionary).get("part", ""))


# The element a word names (its own name or one of its words: "fire" -> flame, "lightning" -> spark), or "".
static func element_word(w: String) -> String:
	var E: Dictionary = R().get("elements", {})
	var x := w.to_lower().strip_edges()
	if E.has(x):
		return x
	for el: String in E:
		if ((E[el] as Dictionary).get("words", []) as Array).has(x):
			return el
	return ""


# Every word an orb may be called by (SoulOps hold's menu after "light"), its elements first.
static func words() -> PackedStringArray:
	var out := PackedStringArray()
	var E: Dictionary = R().get("elements", {})
	for el: String in E:
		out.append(el)
	for el: String in E:
		for w: Variant in (E[el] as Dictionary).get("words", []):
			if not out.has(String(w)):
				out.append(String(w))
	return out


# Frame f of an element: {offset from the box's centre (Vector2i): Color}.
static func frame_px(el: String, f: int) -> Dictionary:
	var E: Dictionary = (R().get("elements", {}) as Dictionary).get(el, {})
	var F: Array = E.get("frames", [])
	if F.is_empty():
		return {}
	var tones: Array = E.get("tones", ["#ffffff", "#e0e0e0", "#a0a0a0", "#606060"])
	var c: Array = R().get("centre", [2, 2])
	var rows: Array = F[posmod(f, F.size())]
	var out := {}
	for y in rows.size():
		var row := String(rows[y])
		for x in row.length():
			if row[x] != ".":
				out[Vector2i(x - int(c[0]), y - int(c[1]))] = Color(String(tones[clampi(int(row[x]) - 1, 0, tones.size() - 1)]))
	return out


static func frames(el: String) -> int:
	return (((R().get("elements", {}) as Dictionary).get(el, {}) as Dictionary).get("frames", []) as Array).size()


# Rows up the orb rides on frame f (the bob), and the frame a pose shows.
static func bob(f: int) -> int:
	var B: Array = R().get("bob", [0])
	return int(B[posmod(f, B.size())]) if not B.is_empty() else 0


static func frame_of(pose: Dictionary, sub: Dictionary) -> int:
	return FolkCompose.beat_of(pose, sub)


static func _box_min(px: Dictionary) -> Vector2i:
	var lo := Vector2i(1 << 20, 1 << 20)
	for k: Vector2i in px:
		lo = lo.min(k)
	return lo


static func _box_mid(px: Dictionary) -> Vector2i:
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for k: Vector2i in px:
		lo = lo.min(k)
		hi = hi.max(k)
	return Vector2i(floori((lo.x + hi.x) / 2.0), floori((lo.y + hi.y) / 2.0))


# Where an orb item's drawing (its layer's pixels: frame 0 as the cut placed it) has its box centre, in cell px.
static func centre_of(el: String, drawn: Dictionary) -> Vector2i:
	var f0 := frame_px(el, 0)
	if drawn.is_empty() or f0.is_empty():
		return Vector2i.ZERO
	return _box_min(drawn) - _box_min(f0)


# FolkTreePose.cut's hook (after the hand items, before the material and part tags): each light orb's layer redrawn as its frame for the
# pose, floated and bobbed; its glint on what's beside it as an overlay layer ("shine@orb_<item>"); item_d (the item's move, for its
# tip's energy) moved with it.
static func cut_hook(fig: Dictionary, pose: Dictionary, sub: Dictionary, placed: Array, item_d: Dictionary) -> void:
	if R().is_empty():
		return
	var shines: Array = []
	for i in placed.size():
		var L: Dictionary = placed[i]
		if not L.has("item"):
			continue
		var item := String(L["item"])
		var path := FolkItems.main_of(fig) if item == "main" else FolkItems.off_of(fig)
		var el := element_of(path)
		var drawn: Dictionary = L["px"]
		if el == "" or drawn.is_empty():
			continue
		var hand := FolkItems.main_hand(fig) if item == "main" else "hand_l"
		var f := frame_of(pose, sub)
		var a := String(sub.get("a", ""))
		var moving := false  # a walk or run carries the orb with its own bob: the orb's bob would double it
		for m: Variant in R().get("no_bob", []):
			moving = moving or a == String(m) or a.begins_with(String(m) + "_")
		var up := (0 if moving else bob(f)) + (int(R().get("float", 1)) if pose.has("palm_lift_" + hand.substr(5)) else 0)
		var c := centre_of(el, drawn) - Vector2i(0, up)
		var px := {}
		var fp := frame_px(el, f)
		var ks: Array = fp.keys()
		ks.sort()
		for k: Vector2i in ks:
			px[c + k] = fp[k]
		L["px"] = px
		L.erase("tex_of")
		if item_d.has(hand):
			item_d[hand] = (item_d[hand] as Vector2i) - Vector2i(0, up)
		var sh := glint(el, px, placed, i)
		if not sh.is_empty():
			shines.append({"name": "shine@orb_" + item, "node": String(L["node"]), "px": sh, "rank": null})
	placed.append_array(shines)


# The pixels beside an orb (orb: its pixels) caught by its light: what shows there (the top layer of placed but the orb's own, index
# skip) taken toward the orb's light tone (a shadow orb's edge tone) by glint's shares, 1 px then 2 px away (8-connected rings).
static func glint(el: String, orb: Dictionary, placed: Array, skip: int) -> Dictionary:
	var G: Array = R().get("glint", [40, 15])
	var E: Dictionary = (R().get("elements", {}) as Dictionary).get(el, {})
	var tones: Array = E.get("tones", [])
	if tones.size() < 4 or G.is_empty():
		return {}
	var dark := el == "shadow"
	var to := Color(String(tones[3] if dark else tones[1]))
	var ring := {}  # pixel -> its ring (1, 2)
	var ks: Array = orb.keys()
	ks.sort()
	var mid := _box_mid(orb).y
	for k: Vector2i in ks:
		for dy in range(-G.size(), G.size() + 1):
			for dx in range(-G.size(), G.size() + 1):
				var q := k + Vector2i(dx, dy)
				var d := maxi(absi(dx), absi(dy))
				if d == 0 or orb.has(q) or q.y < mid + d - 1:  # (light falling on the palm and what's under it, not over the face above)
					continue
				if not ring.has(q) or int(ring[q]) > d:
					ring[q] = d
	var top := {}
	for j in placed.size():
		if j == skip:
			continue
		var P: Dictionary = placed[j]
		var nm := String(P["name"])
		if nm.begins_with("aura@") or nm.begins_with("shine@orb"):
			continue
		for q: Vector2i in P["px"]:
			if ring.has(q):
				top[q] = P["px"][q]
	var out := {}
	var tk: Array = top.keys()
	tk.sort()
	for q: Vector2i in tk:
		var c: Color = top[q]
		if c.a8 == 0:
			continue
		var s := int(G[clampi(int(ring[q]) - 1, 0, G.size() - 1)])
		var m := Color8((c.r8 * (100 - s) + to.r8 * s) / 100, (c.g8 * (100 - s) + to.g8 * s) / 100, (c.b8 * (100 - s) + to.b8 * s) / 100, c.a8)
		var lm := m.r8 * 299 + m.g8 * 587 + m.b8 * 114
		var lc := c.r8 * 299 + c.g8 * 587 + c.b8 * 114
		if m != c and (lm < lc if dark else lm > lc):  # (a light only lifts what it falls on; a shadow only darkens)
			out[q] = m
	return out
