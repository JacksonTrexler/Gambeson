@tool
class_name FolkParty
extends RefCounted

# Randomized adventurers from the catalogue (docs/folk/demo.md; Jackson, 2026-12-27: "a randomized adventuring party"): every pick
# seeded (the same seed gives the same party), every result a valid look: items by the hand rules (nothing beside a two-handed item,
# no two-handed item in the off hand), a lighting tag only on an item that can carry it, colours from the pools. Pools:
# Assets/rigs/folk.d/78-demo.json "demo.party" (Util/folk_demo.py build).

static func pools() -> Dictionary:
	return (UvFolk.R().get("demo", {}) as Dictionary).get("party", {})


static func _pick(rng: RandomNumberGenerator, l: Array) -> Variant:
	return l[rng.randi() % l.size()] if not l.is_empty() else null


static func part_of(id: String) -> String:
	var C: Dictionary = FolkItems.rules().get("catalogue", {})
	return String((C.get(id, {}) as Dictionary).get("part", "")) if id != "" else ""


# One adventurer for (seed, i): a figure dictionary.
static func member(seed: int, i: int) -> Dictionary:
	var P := pools()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, i, "folk-party"])
	var species := String(_pick(rng, P.get("species", ["human"])))
	var body := String(_pick(rng, P.get("bodies", ["medium"])))
	if species == "halfling" or species == "dwarf":
		body = "small" if species == "halfling" else "stout"
	var hair_ramp := String(_pick(rng, P.get("hair_colours", ["#6a4a2a"])))
	var fig := {
		"title": "random adventurer %d/%d ??" % [seed, i], "ai": true, "rig": "folk",
		"style": String(_pick(rng, P.get("styles", ["steady"]))), "species": species, "body": body,
		"textures": (_pick(rng, P.get("outfits", [[]])) as Array).duplicate(),
		"head": "Assets/uv/parts/folk/smooth-face-ai.png", "eyes": "open",
		"hair_spec": {"style": String(_pick(rng, P.get("hair_styles", ["straight"]))), "ramp": hair_ramp, "seed": rng.randi() % 64},
		"ramps": {"skin": String(_pick(rng, P.get("skins", ["#c49a74"]))), "eye": String(_pick(rng, P.get("eye_colours", ["black"]))),
			"hair": hair_ramp},
	}
	var R: Dictionary = P.get("ramps", {})
	for k: String in R:
		fig["ramps"][k] = String(_pick(rng, R[k]))
	var main := String(_pick(rng, P.get("mains", ["duelist-sword"])))
	fig["weapon"] = part_of(main)
	var off := String(_pick(rng, P.get("offs", [""])))
	var op := part_of(off)
	if op != "" and FolkItems.fits(fig, "offhand", op) and not FolkItems.has(op, "two_hand") and not FolkItems.has(fig["weapon"], "two_hand"):
		fig["offhand"] = op
	var tags := {}
	var glow := String(_pick(rng, P.get("glows", [""])))
	if glow != "":
		var on := "main"
		if fig.has("offhand") and (FolkItems.has(fig["offhand"], "focus") or FolkItems.has(fig["offhand"], "hang")):
			on = "off"
		tags[on] = [glow]
	var reach := FolkItems.has(fig["weapon"], "two_hand") or FolkItems.has(fig["weapon"], "light")
	if reach or rng.randi() % 2 == 0:
		tags["arm_r"] = ["fast_motion=%d" % (2 + rng.randi() % 2)]
	if not tags.is_empty():
		fig["part_tags"] = tags
	var mood := String(_pick(rng, P.get("moods", [""])))
	if mood != "":
		fig["modifiers"] = [mood]
	return fig


static func party(seed: int, n := 4) -> Array:
	var out: Array = []
	for i in n:
		out.append(member(seed, i))
	return out


# What's wrong with a look ([] when nothing): files that don't exist, a species, body or style the rig doesn't know, the hand rules.
static func problems(fig: Dictionary) -> Array:
	var out: Array = []
	var Rg := UvFolk.R()
	if not (Rg.get("species", {}) as Dictionary).has(String(fig.get("species", "human"))):
		out.append("species %s" % fig.get("species"))
	if not (Rg.get("bodies", {}) as Dictionary).has(String(fig.get("body", "medium"))):
		out.append("body %s" % fig.get("body"))
	for t: Variant in fig.get("textures", []):
		if not ResourceLoader.exists("res://" + String(t)):
			out.append("missing " + String(t))
	for k: String in ["head", "weapon", "offhand"]:
		if fig.get(k) and not ResourceLoader.exists("res://" + String(fig[k])):
			out.append("missing %s %s" % [k, fig[k]])
	if fig.get("offhand"):
		if FolkItems.has(fig["offhand"], "two_hand"):
			out.append("two-handed item in the off hand")
		if fig.get("weapon") and FolkItems.has(fig["weapon"], "two_hand"):
			out.append("an off-hand item beside a two-handed one")
	return out
