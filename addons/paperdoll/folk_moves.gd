@tool
class_name FolkMoves
extends RefCounted

# Moves every folk unit can play whatever its style (docs/folk/moves.md; Jackson, 2026-12-29: "using bioforge animation system, bootstrap
# animation data for unsmeared jump / - martial / Athletic flex skill Jump: upgrade move / guard /w shield, weapon, arms / smeared
# backflip / pirouette / duck and roll / duck / duck and cover (block with shield, weapon, or arms while crouched) / sneak (crouch walk) /
# sneak attack (backstab with 1h out of crouch) / smeared twirl").
#
# - The key poses are Bioforge's: the rig's `moves` ({name: {fps, loop, frames: [whole pose]}}), written into the overlay
#   Assets/rigs/folk.d/50-bioforge.json by Bioforge's Save or a recipe of its verbs replayed (`god build bioforge --recipe
#   docs/recipes/folk-moves/<move>.json`: move, stage, pose, smear, grip, mirror, spin ... BioOps). A frame's `stage` names its timing.
# - The rest is composition (Assets/rigs/folk.d/90-moves.json, combat.moves): played() gains every move (with_moves: the near arm poses
#   itself so an off-hand item stays in hand, own_hand; both hands on a weapon held in two), tables() picks a move's variant by what the
#   hands hold (choose: guard and duck_cover by a shield, a weapon or bare arms) and times each one-shot move as an attack is
#   (FolkCombat.phased with the moves' stages: slow in, fast or quick keys, slow out, the settle into the idle's first key), a fast key
#   smearing the parts its frame names (pose "smear"), a quick one smearing nothing (the unsmeared jump).


static func R() -> Dictionary:
	var m: Variant = UvFolk.R().get("moves", {})
	return m if m is Dictionary else {}


static func C() -> Dictionary:
	return FolkCombat.C().get("moves", {})


# The moves the rig has (names, sorted; "_" keys are notes).
static func names() -> Array:
	var out: Array = []
	for n: String in R():
		if not n.begins_with("_") and R()[n] is Dictionary:
			out.append(n)
	out.sort()
	return out


static func is_move(n: String) -> bool:
	return R().has(n) and not n.begins_with("_") and R()[n] is Dictionary


# The moves' names as a unit plays them: each variant's base once (guard for guard.shield ...), the rest as they are.
static func played_names() -> Array:
	var out: Array = []
	for n: String in names():
		var b := n.get_slice(".", 0) if (C().get("choose", {}) as Dictionary).has(n.get_slice(".", 0)) else n
		if not out.has(b):
			out.append(b)
	return out


# ---- played() (UvFolk.played's hook): every move for the weapon set in use ----
# A move's keys are whole poses for any style. Composition on each key, unless it says otherwise: the near arm poses itself (own_hand,
# palm_off), so a shield, lantern, orb or tome stays in that hand; for a set held in two hands (grips.sets: a claymore, a maul, a bastard
# sword taken in both) both hands on the grip (two) and the near arm left to the grip's solve.
static func with_moves(A: Dictionary, wset: String) -> Dictionary:
	var M := R()
	if M.is_empty():
		return A
	var two := FolkCombat.jump_two(wset) and not ((C().get("one_sets", []) as Array).has(FolkCompose.plain_set(wset)))
	var own: bool = C().get("own_hand", true)
	var out := A.duplicate()
	for n: String in names():
		if out.has(n):
			continue  # a style's own animation of that name wins
		var a: Dictionary = (M[n] as Dictionary).duplicate(true)
		var frs: Array = []
		var thrown: Array = (C().get("thrown", {}) as Dictionary).get(n, [])  # the keys a throw's item is already gone from the hand (combat.moves.thrown)
		for i in (a.get("frames", []) as Array).size():
			var f: Dictionary = a["frames"][i]
			var g := f.duplicate(true)
			if thrown.has(i) or thrown.has(float(i)):
				g["thrown"] = true
			if two and not g.has("two"):
				g["two"] = true
				g.erase("own_hand")
				g.erase("palm_off")
			elif own and not g.has("own_hand") and not g.get("two", false):
				g["own_hand"] = true
				g["palm_off"] = true
			frs.append(g)
		a["frames"] = frs
		a["title"] = String(a.get("title", n.replace("_", " ") + " ??"))
		out[n] = a
	return out


# ---- choosing by what the hands hold ----
# The variant of move `base` a figure plays: the first of combat.moves.choose[base] whose words all hold ("off:<tag>" its off-hand item
# has the tag and is drawn, "main:<tag>" its main item has it, "main" / "off" it holds one there, "!<word>" not), else "" (and "" for a
# rule whose variant is "own": the style's own animation plays).
static func choose(fig: Dictionary, base: String) -> String:
	for r: Array in (C().get("choose", {}) as Dictionary).get(base, []):
		var ok := true
		for w: Variant in r[0]:
			ok = ok and holds(fig, String(w))
		if ok and String(r[1]) == "own":
			return ""  # the style's own animation of that name (a staff or focus guards its own way: a ward)
		if ok and is_move(String(r[1])):
			return String(r[1])
	return ""


static func holds(fig: Dictionary, w: String) -> bool:
	if w.begins_with("!"):
		return not holds(fig, w.substr(1))
	var m := FolkItems.main_of(fig)
	var o := FolkItems.off_of(fig)
	if w == "main":
		return m != ""
	if w == "off":
		return o != ""
	if w.begins_with("support:"):  # how much the unit leans on its ground item (FolkHold.support_of) at least
		return FolkHold.support_of(fig) >= int(w.substr(8))
	if w.begins_with("main:"):
		return m != "" and FolkItems.has(m, w.substr(5))
	if w.begins_with("off:"):
		return o != "" and FolkItems.has(o, w.substr(4))
	return false


# ---- tables() (UvFolk.tables' hook, after FolkCombat.tables) ----
# Each base the figure plays its variant of (guard: guard.shield, guard.weapon or guard.arms), and every one-shot move timed in phases,
# led in from and settled back into the idle's first key (FolkCombat.phased with combat.moves.stages), its fast keys' smears.
static func tables(out: Dictionary, fig: Dictionary, held: StringName) -> void:
	if R().is_empty():
		return
	var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig, held))
	var rest: Dictionary = out.get("idle", out.get("waiting", {}))
	var end: Dictionary = ((rest.get("frames", []) as Array)[0] as Dictionary).duplicate() if not (rest.get("frames", []) as Array).is_empty() else {"a": "idle", "k": 0}
	var ST: Dictionary = C().get("stages", {})
	for n: String in names():
		if not out.has(n) or not A.has(n) or A[n].get("loop", false) or n.ends_with("_in") or n.ends_with("_out"):
			continue
		if (out[n]["frames"] as Array).is_empty() or not String((out[n]["frames"][0] as Dictionary).get("a", "")) == n:
			continue
		var from := String((C().get("rest", {}) as Dictionary).get(n, ""))  # a move that starts and ends in another's pose (sneak_attack: the sneak's crouch)
		var e := {"a": from, "k": 0} if from != "" and A.has(from) else end
		var b := FolkCombat.phased(out[n], A, e, fig, ST)
		for sub: Dictionary in b["frames"]:
			if String(sub.get("phase", "")) == "fast":
				var sm: Variant = FolkCombat._sub_frame(A, sub).get("smear")
				sub["smears"] = (sm as Dictionary).duplicate() if sm is Dictionary else {}
		out[n] = b
	for base: String in C().get("choose", {}):
		var pick := choose(fig, base)
		if pick != "" and out.has(pick):
			out[base] = out[pick]
	if FolkImpact.warded(fig) and out.has("guard"):  # a ward: the guard's keys with the open hand raised behind a magic barrier (layer ward)
		out["guard"] = warded_guard(out["guard"])
	if out.has("guard") and not out.has(FolkImpact.NAME):  # the guard impact at its everyday numbers (any others: FolkImpact.ensure)
		out[FolkImpact.NAME] = FolkImpact.table(fig, out, FolkImpact.NAME)


# The ground row a figure stands on (its idle's first drawing's lowest row), for the tests and samples.
static func ground_row(fig: Dictionary) -> int:
	var t := FolkTree.new()
	t.build(fig)
	t.pose(UvFolk.pose_of(fig, {"a": "idle", "k": 0}))
	var lo := FolkTreePose._lowest(t.current["layers"])
	t.free()
	return lo


# A guard warded (Jackson, 2026-12-31: "active magic barrier samples (blocking with open hand with magic light blue barrier)"): each key of
# the guard with the ward layer (the near hand open toward the foe, a light blue barrier before it), raised with the guard and let go as it
# lowers (the lead and the settle without it).
static func warded_guard(g: Dictionary) -> Dictionary:
	var out := g.duplicate(true)
	var subs: Array = out.get("frames", [])
	for i in subs.size():
		var sub: Dictionary = subs[i]
		var ph := String(sub.get("phase", ""))
		if sub.get("lead", false) or (ph == "settle" and i == subs.size() - 1):
			continue
		var lay: Array = sub.get("lay", [])
		lay.append(["ward", 1.0])
		sub["lay"] = lay
	return out
