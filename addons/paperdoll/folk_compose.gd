@tool
class_name FolkCompose
extends RefCounted

# Composed folk animations (docs/folk/magic.md; Util/folk_compose.py is the reference, pixel for pixel): animations built from a base
# plus variants (extend, interject, over, loop, anim) and weapon tweaks, instead of separate sets. The rules: the rig's "compose" block
# (Assets/rigs/folk.d/50-magic.json). composed() adds them to a style's animations (UvFolk.anims's hook), tweaked() fits them to the
# held weapon (UvFolk.armed's hook), energy() draws a pose's energy over a frame (UvFolk.frame's hook).

static var LIMBS: Array = FolkTables.strings("limbs")  # Assets/rigs/tables/folk.json (FolkTables), shared with Util/folk_compose.py
static var SWAP: Dictionary = FolkTables.at("compose.swap")
const TONES := "1234"
const BEHIND := "abcd"


static func R() -> Dictionary:
	return UvFolk.R()


static func rules() -> Dictionary:
	return R().get("compose", {})


static func has_rules() -> bool:
	return not (rules().get("anims", {}) as Dictionary).is_empty()


static func _copy(v: Variant) -> Variant:
	if v is Dictionary:
		return (v as Dictionary).duplicate(true)
	if v is Array:
		return (v as Array).duplicate(true)
	return v


static func _energies(e: Variant) -> Array:
	if e == null:
		return []
	return e if e is Array else [e]


# ---- frames ----
# A written frame: its gestures merged in order, then its own keys over them.
static func resolved(f: Dictionary) -> Dictionary:
	var G: Dictionary = rules().get("gestures", {})
	var out := {}
	for g: Variant in f.get("use", []):
		var gd: Dictionary = G.get(String(g), {})
		for k: String in gd:
			if not k.begins_with("_"):
				out[k] = _copy(gd[k])
	for k: String in f:
		if k != "use":
			out[k] = _copy(f[k])
	return out


# The frame with keys (kind, tint, phase, at ...) laid into each of its energies.
static func _energy_merged(f: Dictionary, keys: Dictionary) -> Dictionary:
	var es: Array = []
	for e: Dictionary in _energies(f.get("energy")):
		var e2 := e.duplicate(true)
		e2.merge(keys.duplicate(true), true)
		es.append(e2)
	if not es.is_empty():
		f["energy"] = es if f.get("energy") is Array else es[0]
	return f


# A frame from another by a delta (folk_compose.derive): use, set, add, energy_one, energy {keys}, drop, stage.
static func derive(src: Dictionary, delta: Dictionary, st: Dictionary) -> Dictionary:
	var out: Dictionary = src.duplicate(true)
	var G: Dictionary = rules().get("gestures", {})
	for g: Variant in delta.get("use", []):
		var gd: Dictionary = G.get(String(g), {})
		for k: String in gd:
			if not k.begins_with("_"):
				out[k] = _copy(gd[k])
	var sets: Dictionary = delta.get("set", {})
	for k: String in sets:
		out[k] = _copy(sets[k])
	var adds: Dictionary = delta.get("add", {})
	for k: String in adds:
		var v: Variant = adds[k]
		if k == "energy":
			var es: Array = []
			for e: Dictionary in _energies(out.get("energy")):
				var e2 := e.duplicate()
				e2["size"] = clampi(int(e.get("size", 1)) + int(v), 0, 4)
				es.append(e2)
			if not es.is_empty():
				out["energy"] = es if out.get("energy") is Array else es[0]
		elif k in LIMBS:
			var base: Array = (out.get(k, st.get(k, [0, 0])) as Array).duplicate()
			for i in mini(base.size(), (v as Array).size()):
				base[i] = float(base[i]) + float(v[i])
			out[k] = base
		elif k == "head":
			var h: Array = out.get("head", [0, 0])
			out[k] = [float(h[0]) + float(v[0]), float(h[1]) + float(v[1])]
		else:
			out[k] = float(out.get(k, 0)) + float(v)
	if delta.get("energy_one", false) and out.get("energy") is Array and not (out["energy"] as Array).is_empty():
		out["energy"] = out["energy"][0]  # only the first energy goes on (a flash in place of all of them)
	if delta.get("energy") is Dictionary:
		out = _energy_merged(out, delta["energy"])
	for k: Variant in delta.get("drop", []):
		out.erase(String(k))
	if delta.has("stage"):
		out["stage"] = delta["stage"]
	return out


static func _at(frames: Array, at: String, last: bool) -> int:
	var found := -1
	for i in frames.size():
		if String((frames[i] as Dictionary).get("stage", "")) == at:
			found = i
			if not last:
				return i
	return found


# One variant step on an animation {fps, loop, frames}: a new animation (the old one untouched).
static func apply_op(anim: Dictionary, op: Dictionary, st: Dictionary) -> Dictionary:
	var a := anim.duplicate()
	var frs: Array = (a["frames"] as Array).duplicate()
	var kind := String(op.get("op", "over"))
	if kind == "anim":
		var sets: Dictionary = op.get("set", {})
		for k: String in sets:
			a[k] = _copy(sets[k])
		return a
	if kind == "over":
		var at: Variant = op.get("at", "*")
		var ats: Array = at if at is Array else [at]
		for i in frs.size():
			if "*" in ats or ats.has((frs[i] as Dictionary).get("stage", null)):
				frs[i] = derive(frs[i], op, st)
	elif kind == "extend" or kind == "interject":
		var i := _at(frs, String(op.get("at", "")), kind == "extend")
		if i >= 0:
			var k := i  # from: the stage whose frame the new ones are made from ("prev": the frame before)
			if String(op.get("from", "")) == "prev":
				k = i - 1
			elif op.get("from"):
				k = _at(frs, String(op["from"]), true)
			var src: Dictionary = frs[k] if k >= 0 else frs[i]
			var made: Array = []
			for d: Dictionary in op.get("frames", []):
				made.append(derive(src, d, st))
			var j := i + 1 if kind == "extend" else i
			frs = frs.slice(0, j) + made + frs.slice(j)
	elif kind == "loop":
		var i := _at(frs, String(op.get("at", "")), true)
		if i >= 0:
			var made: Array = []
			for d: Dictionary in op.get("frames", []):
				made.append(derive(frs[i], d, st))
			frs = made
			a["loop"] = true
	a["frames"] = frs
	return a


# An animation with variants applied in order: each's own ops, then the animation's variant_ops for it.
static func variant(anim: Dictionary, names: Array, st: Dictionary, spec := {}) -> Dictionary:
	var V: Dictionary = rules().get("variants", {})
	var out := anim
	for v: Variant in names:
		var ops: Array = ((V.get(String(v), {}) as Dictionary).get("ops", []) as Array) + \
				((spec.get("variant_ops", {}) as Dictionary).get(String(v), []) as Array)
		for op: Dictionary in ops:
			out = apply_op(out, op, st)
	return out


# compose.anims.<name> as an animation: its frames resolved (every limb written out), marked composed, with the tweaks it allows.
static func built(name: String, st: Dictionary) -> Dictionary:
	var spec: Dictionary = rules()["anims"][name]
	var frs: Array = []
	for f: Dictionary in spec.get("frames", []):
		var g := resolved(f)
		for k: String in LIMBS:
			if not g.has(k):
				g[k] = (st.get(k, [0, 0]) as Array).duplicate()
		frs.append(g)
	var a := {"fps": spec.get("fps", 12), "loop": spec.get("loop", false), "composed": true,
		"tweaks": (spec.get("tweaks", []) as Array).duplicate(), "frames": frs}
	for k: String in ["needs", "replaces", "tweak_keys"]:  # a mark it needs (a tome), the animation it takes the place of, per-tweak keys
		if spec.has(k):
			a[k] = _copy(spec[k])
	if spec.get("from"):  # another composed animation with variants laid in
		a = built(String(spec["from"]), st).duplicate()
		a = variant(a, spec.get("with", []), st, rules()["anims"][String(spec["from"])])
		for k: String in ["fps", "loop"]:
			if spec.has(k):
				a[k] = spec[k]
	return a


# The animation with each frame's index as its "beat" (what a pulsing energy and a cast's effect tags move by).
static func numbered(a: Dictionary) -> Dictionary:
	var b := a.duplicate()
	var frs: Array = []
	var i := 0
	for f: Dictionary in a["frames"]:
		var g := f.duplicate()
		g["beat"] = i
		frs.append(g)
		i += 1
	b["frames"] = frs
	return b


# The style's animations (UvFolk.anims's result) with the composed ones after them, each then its variants. A style that is `like`
# another already has them, scaled (only names it lacks are added).
static func composed(style: String, A: Dictionary) -> Dictionary:
	var C: Dictionary = rules().get("anims", {})
	if C.is_empty():
		return A
	var st: Dictionary = (R()["styles"][style]["stand"] as Dictionary).duplicate(true)
	var out := A.duplicate()
	for name: String in C:
		if name.begins_with("_") or out.has(name):
			continue
		var spec: Dictionary = C[name]
		if spec.get("styles") and not (spec["styles"] as Array).has(style):
			continue
		var base := built(name, st)
		out[name] = numbered(base)
		for v: Variant in spec.get("variants", []):
			var vs: Array = v if v is Array else [v]
			var n2 := name + "_" + "_".join(PackedStringArray(vs))
			if not out.has(n2):
				out[n2] = numbered(variant(base, vs, st, spec))
	return out


# One composed animation with any variants, in any combination (one the rules don't list, made at run time: curse then charged).
static func make(style: String, name: String, names: Array) -> Dictionary:
	var st: Dictionary = (R()["styles"][style]["stand"] as Dictionary).duplicate(true)
	return numbered(variant(built(name, st), names, st, rules()["anims"][name]))


# ---- weapon tweaks ----
static func tweak_of(wset: String) -> String:
	return String((rules().get("tweak_of", {}) as Dictionary).get(wset, ""))


static func tweak_frame(f: Dictionary, T: Dictionary) -> Dictionary:
	var g := f.duplicate(true)
	if T.get("swap", false):
		var al: Variant = g.get("al")
		var ar: Variant = g.get("ar")
		if al == null:
			g.erase("ar")
		else:
			g["ar"] = al
		if ar == null:
			g.erase("al")
		else:
			g["al"] = ar
		var es: Array = []
		for e: Dictionary in _energies(g.get("energy")):
			var e2 := e.duplicate()
			e2["at"] = SWAP.get(String(e.get("at", "")), String(e.get("at", "")))
			es.append(e2)
		if not es.is_empty():
			g["energy"] = es if g.get("energy") is Array else es[0]
	var sets: Dictionary = T.get("set", {})
	for k: String in sets:
		if k == "energy" and sets[k] is Dictionary:
			g = _energy_merged(g, sets[k])
		else:
			g[k] = _copy(sets[k])
	return g


# The frame with its own tw for tweak t (or the first of the tweaks t it has one for) laid over it; "drop": keys taken off.
static func _own_tw(f: Dictionary, t: Variant) -> Dictionary:
	var keys: Array = t if t is Array else [t]
	var all: Dictionary = f.get("tw", {})
	var tw := {}
	var found := false
	for k: String in keys:
		if all.has(k):
			tw = all[k]
			found = true
			break
	if not found or tw.is_empty():
		return f
	var g := f.duplicate(true)
	for k: String in tw:
		if k == "energy" and tw[k] is Dictionary:
			g = _energy_merged(g, tw[k])
		elif k == "drop":
			for kk: String in tw[k]:
				g.erase(kk)
		else:
			g[k] = _copy(tw[k])
	return g


# Does the figure cast (compose.gate): its own "casts" key, else a weapon of a casting set (a staff), an element, or a caster's tag.
# Only casters get the composed casts: the rest keep the plain set (load time). wset: its weapon set (UvFolk.weapon_set's).
static func casts(fig: Dictionary, wset: String) -> bool:
	if fig.has("casts"):
		return bool(fig["casts"])
	if FolkItems.focus(fig):  # a focus in either hand (a wand, an orb, a symbol, a staff: docs/folk/runtime.md)
		return true
	var G: Dictionary = rules().get("gate", {})
	if (G.get("sets", []) as Array).has(wset) or fig.get("element"):
		return true
	var tags: Array = G.get("tags", [])
	var own: Array = fig["tags"] if fig.get("tags") is Array else []
	for t: Variant in own:
		if tags.has(str(t)):
			return true
	return false


# The figure's marks on its weapon set (docs/folk/tome.md): "+tome" while an off-hand tome it reads from is held (the item's sidecar
# "reads"), "+half" while a hand-and-a-half weapon is held in one hand with nothing in the other.
static func marks_of(fig: Dictionary) -> String:
	var out := ""
	if FolkGrip.offhand_drawn(fig) and FolkGrip.side(fig["offhand"]).get("reads", false):
		out += "+tome"
	if fig.get("weapon") and FolkGrip.allowed(fig).size() == 2 and FolkGrip.grip_of(fig) == "one" and not FolkGrip.offhand_drawn(fig):
		out += "+half"
	return out


# The figure's weapon set as armed takes it (UvFolk.weapon_set's hook): its set and its marks (marks_of), marked again
# (compose.gate.mark) when it doesn't cast, so armed (tweaked) leaves the composed casts out.
static func casting_set(fig: Dictionary, wset: String) -> String:
	if (rules().get("anims", {}) as Dictionary).is_empty():
		return wset
	if casts(fig, wset):
		return wset + marks_of(fig)
	return wset + String((rules().get("gate", {}) as Dictionary).get("mark", "/plain"))


static func _ungated(wset: String) -> String:
	var m := String((rules().get("gate", {}) as Dictionary).get("mark", "/plain"))
	return wset.substr(0, wset.length() - m.length()) if wset.ends_with(m) else wset


# A weapon set without the gate's mark or its marks (what armed looks its weapon's animations up by).
static func plain_set(wset: String) -> String:
	var w := _ungated(wset)
	var i := w.find("+")
	return w if i < 0 else w.substr(0, i)


# The marks on a weapon set ("staff+tome": ["tome"]).
static func marks(wset: String) -> Array:
	var w := _ungated(wset)
	var i := w.find("+")
	if i < 0:
		return []
	return Array(w.substr(i + 1).split("+"))


# The tweak a (marked) weapon set plays: compose.tweak_of's entry for the set and its marks, else for a mark alone, else for the set.
static func tweak_for(wset: String) -> String:
	var TO: Dictionary = rules().get("tweak_of", {})
	var w := _ungated(wset)
	if TO.has(w):
		return String(TO[w])
	for k: String in marks(wset):
		if TO.has("+" + k):
			return String(TO["+" + k])
	return String(TO.get(plain_set(wset), ""))


# The composed animations that allow it, tweaked for the held weapon's set (UvFolk.armed's hook): swap, set, ops, then each frame's tw
# (its own for the tweak, else for the first of the tweak's tw_from it has), then the set's own idle arms at the tweak's guard stages.
# A set marked by the gate has the composed animations left out; one that "needs" a mark is kept only with it; one that "replaces"
# another takes its place (Util/folk_compose.py tweaked).
static func tweaked(A: Dictionary, wset: String) -> Dictionary:
	var m := String((rules().get("gate", {}) as Dictionary).get("mark", "/plain"))
	if wset.ends_with(m):
		var kept := {}
		for n: String in A:
			if not (A[n] as Dictionary).get("composed", false):
				kept[n] = A[n]
		return kept
	var ms := marks(wset)
	var A2 := {}
	for n: String in A:
		var a0: Dictionary = A[n]
		if a0.get("composed", false) and a0.get("needs") and not ms.has(String(a0["needs"])):
			continue
		A2[n] = a0
	A = A2
	var t := tweak_for(wset)
	var T: Dictionary = (rules().get("tweaks", {}) as Dictionary).get(t, {})
	var out := A.duplicate()
	if not T.is_empty():
		var fors: Array = [t] + (T.get("for", []) as Array)
		var chain: Array = [t] + (T.get("tw_from", []) as Array)
		var guard: Variant = null
		if T.get("guard"):
			var ia: Dictionary = ((R().get("weapons", {}) as Dictionary).get(plain_set(wset), {}) as Dictionary).get("anims", {}).get("idle", {})
			if ia.get("arms"):
				guard = ia["arms"][0]
		for n: String in A:
			var a: Dictionary = A[n]
			if not a.get("composed", false):
				continue
			var hit := false
			for x: String in fors:
				if (a.get("tweaks", []) as Array).has(x):
					hit = true
			if not hit:
				continue
			var T2 := T.duplicate()
			T2.merge((a.get("tweak_keys", {}) as Dictionary).get(t, {}), true)
			var b := a.duplicate()
			var frs: Array = []
			for f: Dictionary in a["frames"]:
				frs.append(tweak_frame(f, T2))
			b["frames"] = frs
			for op: Dictionary in T2.get("ops", []):
				b = apply_op(b, op, {})
			var own: Array = []
			for f: Dictionary in b["frames"]:
				var g := _own_tw(f, chain)
				if guard != null and (T["guard"] as Array).has(String(g.get("stage", ""))):
					g = g.duplicate(true)
					g.erase("plant")
					for k: String in guard:
						g[k] = _copy(guard[k])
				own.append(g)
			b["frames"] = own
			out[n] = numbered(b)
	var rep: Array = []
	for n: String in out:
		if (out[n] as Dictionary).get("composed", false) and (out[n] as Dictionary).get("replaces"):
			rep.append(n)
	for n: String in rep:
		var r := String(out[n]["replaces"])
		if out.has(r):
			out[r] = out[n]
		out.erase(n)
	return out


# ---- energy ----
static func _hex(h: String) -> Array:
	var c := Color.html(h)
	return [c.r8, c.g8, c.b8]


# The stamp for a kind, size and phase: the phase's own, else the size's; a size with none drawn takes the largest below it.
static func stamp(kind: String, size: int, phase: Variant) -> Array:
	var S: Dictionary = rules().get("stamps", {})
	for z in range(size, -1, -1):
		var base := "%s%d" % [kind, z]
		if phase != null and S.has("%s_%d" % [base, int(phase)]):
			return S["%s_%d" % [base, int(phase)]]
		if S.has(base):
			return S[base]
	return []


# The frame a pose is on: its tick, else the sub-frame's index, else its beat (numbered), else 0.
static func beat_of(pose: Dictionary, sub := {}) -> int:
	if pose.has("tick"):
		return int(pose["tick"])
	if sub.has("k"):
		return int(sub["k"])
	return int(pose.get("beat", 0))


static func _split(t: Variant) -> Array:
	var s := String(t)
	var i := s.find("=")
	return [s if i < 0 else s.substr(0, i), "" if i < 0 else s.substr(i + 1)]


# [[tag, arg, anchor, seed]]: the magic effect tags a frame lays on its casting hand or staff head: a pose's own "fx" [{at, tags}], then,
# at the stages compose.fx names, each energy's element's tags (compose.fx.elements: a list, or {stage: list}) at its anchor.
static func fx_jobs(fig: Dictionary, pose: Dictionary, es: Array) -> Array:
	var C := rules()
	var F: Dictionary = C.get("fx", {})
	var out: Array = []
	var i := 0
	var own: Variant = pose.get("fx", [])
	for f: Dictionary in (own if own is Array else []):
		for t: Variant in f.get("tags", []):
			var nt := _split(t)
			out.append([nt[0], nt[1], String(f.get("at", "hand_r")), 300 + i])
		i += 1
	var stage := String(pose.get("stage", ""))
	var ats: Array = F.get("at", [])
	if (F.get("stages", []) as Array).has(stage):
		var seen := {}
		for e: Dictionary in es:
			var at := String(e.get("at", "hand_l"))
			if not ats.has(at):
				continue
			var el := String(e.get("tint", "")) if e.get("tint") else (String(fig.get("element", "")) if fig.get("element") else String(C.get("element", "arcane")))
			var tags: Variant = (F.get("elements", {}) as Dictionary).get(el, [])
			if tags is Dictionary:
				tags = (tags as Dictionary).get(stage, [])
			for t: Variant in tags:
				var nt := _split(t)
				var key := "%s|%s" % [nt[0], at]
				if not seen.has(key):
					seen[key] = true
					out.append([nt[0], nt[1], at, 200 + ats.find(at)])
	var sorted: Array = []
	for n: String in FolkMaterials.FX:
		for j: Array in out:
			if j[0] == n:
				sorted.append(j)
	return sorted


# The least whole-pixel move of a stamp (rows of tone letters, its top-left at at) that takes it off the pixels in avoid (the face): forward
# (fwd, the way the unit faces) and down, at most clear.forward and clear.down (folk_compose rules: fx.clear) pixels, the fewest covered
# first, then the shortest move (forward before down); none when it covers nothing.
static func clear_of(st: Array, at: Vector2i, avoid: Dictionary, fwd: int) -> Vector2i:
	var CL: Dictionary = (rules().get("fx", {}) as Dictionary).get("clear", {})
	var mf := int(CL.get("forward", 3))
	var md := int(CL.get("down", 2))
	var f := fwd if fwd != 0 else 1
	var best := Vector2i.ZERO
	var bv := [1 << 20, 1 << 20]
	for dy in md + 1:
		for dx in mf + 1:
			var n := 0
			for yy in st.size():
				var row := String(st[yy])
				for xx in row.length():
					if row[xx] != "." and avoid.has(at + Vector2i(xx + dx * f, yy + dy)):
						n += 1
			var v := [n, dx + dy * 2]
			if v[0] < bv[0] or (v[0] == bv[0] and v[1] < bv[1]):
				bv = v
				best = Vector2i(dx * f, dy)
			if n == 0 and dx == 0 and dy == 0:
				return Vector2i.ZERO
	return best


# The drawn pixels within r (each way) of a: [Vector2i] by row, then column.
static func region(img: Image, a: Vector2i, r: int) -> Array:
	var out: Array = []
	for Y in range(a.y - r, a.y + r + 1):
		for X in range(a.x - r, a.x + r + 1):
			if X >= 0 and Y >= 0 and X < img.get_width() and Y < img.get_height() and img.get_pixel(X, Y).a8 != 0:
				out.append(Vector2i(X, Y))
	return out


# The held weapon's farthest pixel from the hand (gleam's tip), else the right hand.
static func tip_of(fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, pose := {}) -> Vector2i:
	var t := o + Vector2i(int(fr["hand_r"][0]), int(fr["hand_r"][1]))
	var w: Dictionary = ctx.get("weapon", {})
	if fig.get("weapon") and w.has("hand"):
		var hand: Array = fr[String(w["hand"])]
		var md: Variant = pose.get("item_d_" + String(w["hand"]).substr(5))  # the item moved from the hand (the live tree: folk_hold.gd)
		if md is Array:
			o = o + Vector2i(int(md[0]), int(md[1]))
		var wpx: Dictionary = w.get(posmod(int(hand[2]), 16), {})
		var sk: Variant = FolkStaff.socket(fig["weapon"], posmod(int(hand[2]), 16)) if FolkStaff.core_is_spell(fig["weapon"]) else null
		if sk != null and not wpx.is_empty():  # a staff with a socket (a crescent's centre): its energy there (folk_staff.gd)
			return o + Vector2i(int(hand[0]), int(hand[1])) + (sk as Vector2i)
		if not wpx.is_empty():
			var far := Vector2i.ZERO
			var best := -1
			for k: Vector2i in wpx:
				var l2 := k.x * k.x + k.y * k.y
				if l2 > best or (l2 == best and (k.x > far.x or (k.x == far.x and k.y > far.y))):
					best = l2
					far = k
			t = o + Vector2i(int(hand[0]), int(hand[1])) + far
	return t


static func anchor(fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, at: String, pose := {}) -> Vector2i:
	var hl := o + Vector2i(int(fr["hand_l"][0]), int(fr["hand_l"][1]))
	var hr := o + Vector2i(int(fr["hand_r"][0]), int(fr["hand_r"][1]))
	if at == "hand_l" or at == "hand_r":
		var tp: Variant = FolkItems.tip_of_hand(fig, at)  # a focus with a tip of its own (an orb's glass): its energy there
		var md: Variant = pose.get("item_d_" + at.substr(5)) if tp != null else null  # moved with its item (the live tree: folk_hold.gd)
		if md is Array:
			tp = (tp as Vector2i) + Vector2i(int(md[0]), int(md[1]))
		return (hl if at == "hand_l" else hr) + (tp if tp != null else Vector2i.ZERO)
	if at == "between":
		return Vector2i(floori((hl.x + hr.x) / 2.0), floori((hl.y + hr.y) / 2.0))
	if at == "tip" or at == "between_tip":
		var t := tip_of(fig, ctx, fr, o, pose)
		if at == "tip":
			return t
		return Vector2i(floori((hl.x + t.x) / 2.0), floori((hl.y + t.y) / 2.0))
	var n := o + Vector2i(int(fr["neck"][0]), int(fr["neck"][1]))
	if at == "head":
		return n + Vector2i(0, -4)
	return n + Vector2i(0, 7)  # body: the middle of the torso


# The pose's energy drawn over the frame (in place; folk_compose.energy): each stamp in the element's tones (a-d only where nothing
# is drawn), then the drawn pixels beside it lit toward the element's light tone, the nearer the more (as radiating does).
static func energy(img: Image, fig: Dictionary, ctx: Dictionary, fr: Dictionary, o: Vector2i, pose: Dictionary, sub := {}, stamped := {}, avoid := {}, fwd := 1) -> void:  # stamped: filled with the stamps' own pixels (the light on what's beside them left out); avoid, fwd: clear_of
	var es := _energies(pose.get("energy"))
	if es.is_empty() and not pose.get("fx"):
		return
	var C := rules()
	var W := img.get_width()
	var H := img.get_height()
	var tick := beat_of(pose, sub)
	var rad := int((C.get("fx", {}) as Dictionary).get("radius", 2))
	var airy: Array = (C.get("fx", {}) as Dictionary).get("on_energy", [])  # anchors in the air (between the hands): tags on the energy there
	var jobs: Array = []  # the hand or staff head as drawn, before the energy goes over it
	for j: Array in fx_jobs(fig, pose, es):
		var ps: Variant = null if airy.has(String(j[2])) else region(img, anchor(fig, ctx, fr, o, String(j[2]), pose), rad)
		jobs.append([j[0], j[1], ps, j[3], String(j[2])])
	var lit := {}
	var near := {}  # Vector2i -> [k, rgb]
	for e: Dictionary in es:
		var el := String(e.get("tint", "")) if e.get("tint") else (String(fig.get("element", "")) if fig.get("element") else String(C.get("element", "arcane")))
		var hexes: Array = (C.get("elements", {}) as Dictionary).get(el, ["#ffffff", "#d0e0ff", "#8090ff", "#4040a0"])
		var ramp: Array = []
		for h: Variant in hexes:
			ramp.append(_hex(String(h)))
		var glow: Array = _hex(String(C["glow"][el])) if (C.get("glow", {}) as Dictionary).has(el) else ramp[1]  # darkness: a near-black
		var size := int(e.get("size", 1))
		var kind := String(e.get("kind", "orb"))
		var L: Array = (C.get("light", {}) as Dictionary).get(str(size), [40, 16])
		var phase: Variant = e.get("phase")
		if (C.get("pulse", {}) as Dictionary).has(kind):  # a pulsing kind: its phase from the frame, its light from its phase
			var seq: Array = C["pulse"][kind]
			phase = int(seq[tick % seq.size()])
			var lo: Variant = ((C.get("light_of", {}) as Dictionary).get(kind, {}) as Dictionary).get(str(phase))
			if lo != null:
				L = []
				for k: Variant in lo:
					L.append(mini(160, int(k) + 8 * maxi(0, size - 1)))
		var s := stamp(kind, size, phase)
		if s.is_empty():
			continue
		var a := anchor(fig, ctx, fr, o, String(e.get("at", "hand_l")), pose)
		var h := s.size()
		var w := String(s[0]).length()
		var x0 := a.x + int(e.get("dx", 0)) - w / 2
		var y0 := a.y + int(e.get("dy", 0)) - h / 2
		if not avoid.is_empty():  # kept off the face (the live tree's cut: its face and eyes)
			var dd := clear_of(s, Vector2i(x0, y0), avoid, fwd)
			x0 += dd.x
			y0 += dd.y
		for yy in h:
			var row := String(s[yy])
			for xx in w:
				var ch := row[xx]
				if ch == ".":
					continue
				var X := x0 + xx
				var Y := y0 + yy
				if X < 0 or Y < 0 or X >= W or Y >= H:
					continue
				var t := 0
				if BEHIND.contains(ch):
					if img.get_pixel(X, Y).a8 != 0:
						continue
					t = BEHIND.find(ch)
				else:
					t = TONES.find(ch)
				var c: Array = ramp[t]
				img.set_pixel(X, Y, Color8(c[0], c[1], c[2], 255))
				lit[Vector2i(X, Y)] = true
				stamped[Vector2i(X, Y)] = true
				for dy in range(-L.size(), L.size() + 1):
					for dx in range(-L.size(), L.size() + 1):
						var q := Vector2i(X + dx, Y + dy)
						var d := maxi(absi(dx), absi(dy))
						if d != 0 and q.x >= 0 and q.y >= 0 and q.x < W and q.y < H:
							var k := int(L[d - 1])
							if not near.has(q) or k > int(near[q][0]):
								near[q] = [k, glow]
	for q: Vector2i in near:
		if lit.has(q):
			continue
		var c := img.get_pixel(q.x, q.y)
		if c.a8 == 0:
			continue
		var k := int(near[q][0])
		var gc: Array = near[q][1]
		img.set_pixel(q.x, q.y, Color8((c.r8 * (256 - k) + int(gc[0]) * k) >> 8, (c.g8 * (256 - k) + int(gc[1]) * k) >> 8,
				(c.b8 * (256 - k) + int(gc[2]) * k) >> 8, c.a8))
	for j: Array in jobs:  # the cast's effect tags on its hand or staff head (FolkMaterials.fx), or on the energy between the hands
		var ps: Variant = j[2] if j[2] != null else region(img, anchor(fig, ctx, fr, o, String(j[4]), pose), rad)
		FolkMaterials.fx(img, String(j[0]), ps, int(j[3]), String(j[1]), tick)
