class_name BioOps
extends Ops

# Bioforge's verbs on a BioDoc (docs/plans/review-12.md): the one layer its pickers, a joint's drag, a typed angle, a paint stroke, a recipe
# (`god build bioforge --say "anim walk" --say "frame 3" --say "bend knee_l 20"`) and an agent all go through, the same gates, events and undo.
# A pose verb works on the frame shown; the frame, animation and paint lines each stay in the recipe in order (`each`), so it replays true.
# A drag or a stroke is one event: begin() lets the lines that follow change the doc unrecorded, end(line) puts it back and says the final line.
#
#   var ops := BioOps.new(doc, history)
#   ops.say("anim run")  ops.say("frame 2")  ops.say("bend knee_l 20")  ops.say("alert")   # (an adjective: a nudge of several joints)
#   ops.say("paint torso armor base 6,3 7,3")

const TONES := ["deep", "shadow", "base", "light"]
const DIRS := ["none", "up", "down", "left", "right"]
const NUMERIC := ["lean", "turn", "shift_x", "air", "arm_l_upper", "arm_l_fore", "arm_r_upper", "arm_r_fore", "leg_l_thigh", "leg_l_shin",
		"leg_r_thigh", "leg_r_shin", "tilt", "gaze", "weapon_angle", "roll", "facing", "veil", "squint", "head_x", "head_y", "spin"]
const WHOLE := {"turn": [-1, 1], "tilt": [-1, 15], "gaze": [-1, 15], "roll": [-15, 15], "facing": [-4, 4], "veil": [0, 3], "squint": [0, 2],
		"head_x": [-3, 3], "head_y": [-3, 3], "spin": [0, 3]}  # joints in whole steps, and their range (a move's: docs/folk/moves.md)
const FLAGS := ["two", "own_hand", "palm_off", "over"]  # grip's on/off words (a move's hands on what they hold: docs/folk/moves.md)
const GRIPS := ["two", "own_hand", "palm_off", "over", "hold", "back"]
const RANGE := {"lean": [-45, 45], "shift_x": [-8, 8], "air": [0, 8], "weapon_angle": [-180, 360]}  # the rest: -360 to 360 (the angle fields')
# A joint as a person names it: the bone that turns at it (bend the knee: the shin).
const JOINT_WORDS := {"shoulder_l": "arm_l_upper", "elbow_l": "arm_l_fore", "shoulder_r": "arm_r_upper", "elbow_r": "arm_r_fore",
		"hip_l": "leg_l_thigh", "knee_l": "leg_l_shin", "hip_r": "leg_r_thigh", "knee_r": "leg_r_shin", "weapon": "weapon_angle"}
# Adjectives (expand): a line of them is one nudge of the frame shown, the offsets added up. Tuning knobs, degrees (positive: toward screen right).
const MOODS := {
	"relaxed": {"lean": -1, "arm_l_upper": 5, "arm_l_fore": 6, "arm_r_upper": -5, "arm_r_fore": -8, "leg_l_shin": 2, "leg_r_shin": -2},
	"alert": {"lean": 3, "arm_l_upper": -6, "arm_l_fore": -14, "arm_r_upper": 6, "arm_r_fore": 14, "leg_l_shin": -5, "leg_r_shin": 5},
	"heavy": {"lean": 5, "air": -1, "arm_l_upper": 3, "arm_r_upper": -3, "leg_l_thigh": -4, "leg_l_shin": 6, "leg_r_thigh": 4, "leg_r_shin": -6},
}
const TRANSIENT := [&"effect", &"emote"]  # played over the body, nothing kept: no event
const FILES := [&"save", &"export"]  # file actions (doc.outs): no edit, no event; the screen and the CLI write the same files
const SAVES := ["frame", "anim"]
const EXPORTS := ["anim", "sheet"]

var _live := false
var _held := {}  # path -> its value when begin() was called


func doc() -> BioDoc:
	return target as BioDoc


func verbs() -> Dictionary:
	return {
		&"style": {args = ["style"], each = true, title = "Style", doc = "the posture style whose animations are edited"},
		&"weapon": {args = ["set"], each = true, title = "Weapon", doc = "the weapon set (none: the style's own arms)"},
		&"anim": {args = ["animation"], each = true, title = "Animation", doc = "the animation edited"},
		&"figure": {args = ["figure"], each = true, title = "Figure", doc = "the look posed (a Tavern preset; its style comes too)"},
		&"frame": {args = ["n"], each = true, title = "Frame", doc = "the frame edited, from 1"},
		&"angle": {args = ["joint", "degrees"], key = 1, each = true, title = "Angle", doc = "a joint's angle in this frame"},
		&"bend": {args = ["joint", "degrees"], key = 1, each = true, title = "Bend", doc = "turn a joint by degrees in this frame"},
		&"turn": {args = ["joint", "degrees"], key = 1, each = true, title = "Bend", doc = "bend, said another way"},
		&"nudge": {args = ["joint:degrees"], rest = true, each = true, title = "Nudge", doc = "several joints by degrees at once (an adjective's)"},
		&"eyes": {args = ["eyes"], each = true, title = "Eyes", doc = "the frame's eyes"},
		&"mouth": {args = ["mouth"], each = true, title = "Mouth", doc = "the frame's mouth (own: the head's)"},
		&"nose": {args = ["nose"], each = true, title = "Nose", doc = "the frame's nose"},
		&"hair": {args = ["way", "degree"], min = 1, each = true, title = "Hair", doc = "the way the hair's ends jostle this frame, 1-2"},
		&"tags": {args = ["idiom"], rest = true, each = true, title = "Tags", doc = "the frame's idiom tags (none; default: frame_tags)"},
		&"build": {args = ["name", "idiom"], rest = true, min = 2, each = true, title = "Build", doc = "a new animation from this frame, an idiom a frame"},
		&"modifier": {args = ["modifier", "on"], min = 1, key = 1, title = "Modifier", doc = "a modifier over the pose, on or off"},
		&"material": {args = ["key", "tag", "on"], min = 2, key = 2, title = "Material", doc = "what a slot, part or colour is made of, on or off"},
		&"wind": {args = ["way"], title = "Wind", doc = "wind on the hair (none)"},
		&"effect": {args = ["effect"], title = "Effect", doc = "plays a live effect over the pose (nothing kept)"},
		&"emote": {args = ["emote", "strength"], min = 1, title = "Emote", doc = "plays an emote at a strength (nothing kept)"},
		&"paint": {args = ["slot", "material", "tone", "x,y"], rest = true, each = true, title = "Paint", doc = "texels of a slot in a material's tone"},
		&"erase": {args = ["slot", "x,y"], rest = true, each = true, title = "Erase", doc = "clears texels of a slot"},
		&"piece": {args = ["id"], title = "Piece", doc = "the painted piece's file name"},
		&"species": {args = ["species"], title = "Species", doc = "who it is built as, apart from how it moves (own: the figure's)"},
		&"body": {args = ["key", "value"], key = 1, title = "Body", doc = "a build key: widths in pixels, lengths as times, posture, knees"},
		&"save": {args = ["what"], title = "Save", doc = "frame: the frame shown into the overlay; anim: the frames open as one of the style's animations"},
		# a move every style plays (the rig's moves, docs/folk/moves.md): made, timed, smeared and held by these
		&"move": {args = ["name", "frames", "fps", "loop"], min = 1, each = true, title = "Move", doc = "a move every style plays: open it, or make it anew of n stand frames (fps, loop|once)"},
		&"pose": {args = ["joint:value"], rest = true, each = true, title = "Pose", doc = "several joints set at once in this frame"},
		&"copy": {args = ["n"], each = true, title = "Copy", doc = "frame n's pose onto the frame shown"},
		&"stage": {args = ["stage"], each = true, title = "Stage", doc = "the frame's stage: its timing in the move (none: unset)"},
		&"smear": {args = ["part", "degree"], key = 1, each = true, title = "Smear", doc = "a part smeared on this fast key, 1-3 (0: not)"},
		&"grip": {args = ["key", "value"], key = 1, each = true, title = "Grip", doc = "the hands on what they hold: two, own_hand, palm_off, over on|off; hold x,y|none; back ar|al|both|none"},
		&"mirror": {args = ["on"], min = 0, each = true, title = "Mirror", doc = "the frame drawn mirrored (a spin's back half), on or off"},
		&"export": {args = ["what", "animation"], min = 1, title = "Export", doc = "anim [name]: an Animation keying a FolkBody's joints; sheet: a PNG sheet of the figure"},
	}


# --- Words

func words_for(verb: StringName, arg: int, said: Array = []) -> PackedStringArray:
	match verb:
		&"style":
			return UvFolk.styles()
		&"weapon":
			return PackedStringArray(["none"] + (UvFolk.R().get("weapons", {}) as Dictionary).keys())
		&"anim":
			return PackedStringArray(BioDoc.anims_of(doc().style, doc().wset).keys())
		&"figure":
			return PackedStringArray(["wanderer"] + figures().keys())
		&"frame":
			return PackedStringArray(range(1, doc().poses.size() + 1).map(func(i: int) -> String: return str(i)))
		&"angle", &"bend", &"turn":
			return joint_words() if arg == 0 else PackedStringArray(["-15", "0", "15"])
		&"nudge":
			var out := PackedStringArray()
			for j in joint_words():
				out.append(j + ":5")
			return out
		&"eyes":
			return PackedStringArray(BioforgeFace.EYES)
		&"mouth":
			return PackedStringArray(BioforgeFace.MOUTHS)
		&"nose":
			return PackedStringArray(BioforgeFace.NOSES)
		&"hair":
			return PackedStringArray(DIRS) if arg == 0 else PackedStringArray(["1", "2"])
		&"wind":
			return PackedStringArray(DIRS)
		&"tags":
			return PackedStringArray(["none", "default"]) + FolkIdiom.names()
		&"build":
			return PackedStringArray(["built"]) if arg == 0 else FolkIdiom.names()
		&"modifier":
			return PackedStringArray((UvFolk.R().get("modifiers", {}) as Dictionary).keys()) if arg == 0 else PackedStringArray(["on", "off"])
		&"material":
			match arg:
				0:
					return material_keys()
				1:
					return PackedStringArray(FolkMaterials.names().keys())
			return PackedStringArray(["on", "off"])
		&"effect":
			return PackedStringArray((UvFolk.R().get("effects", {}) as Dictionary).keys())
		&"emote":
			return PackedStringArray((UvFolk.R().get("emotes", {}) as Dictionary).keys()) if arg == 0 else PackedStringArray(["0.5", "1", "2"])
		&"paint", &"erase":
			if arg == 0:
				return PackedStringArray((UvFolk.R()["slots"] as Dictionary).keys())
			if verb == &"paint" and arg == 1:
				return PackedStringArray((UvFolk.R().get("colors", []) as Array).map(func(c: Dictionary) -> String: return String(c["material"])))
			if verb == &"paint" and arg == 2:
				return PackedStringArray(TONES)
			return PackedStringArray(["6,3"])
		&"piece":
			return PackedStringArray(["painted"])
		&"species":
			return PackedStringArray(["own"]) + FolkBuild.species_names()
		&"body":
			if arg == 0:
				return PackedStringArray(FolkBuildUi.KEYS.map(func(k: Array) -> String: return String(k[0])))
			return PackedStringArray(["0", "1", "1.1"])
		&"save":
			return PackedStringArray(SAVES)
		&"move":
			match arg:
				0:
					return PackedStringArray(FolkMoves.names()) if not FolkMoves.names().is_empty() else PackedStringArray(["jump"])
				1:
					return PackedStringArray(["4", "8", "12"])
				2:
					return PackedStringArray(["8", "12", "16"])
			return PackedStringArray(["once", "loop"])
		&"pose":
			var out := PackedStringArray()
			for j in joint_words():
				out.append(j + ":0")
			return out
		&"copy":
			return words_for(&"frame", 0)
		&"stage":
			return stage_words()
		&"smear":
			return PackedStringArray(SMEAR_PARTS) if arg == 0 else PackedStringArray(["0", "1", "2", "3"])
		&"grip":
			if arg == 0:
				return PackedStringArray(GRIPS)
			match String(said[0]) if not said.is_empty() else "":
				"hold":
					return PackedStringArray(["0,0", "2,1", "none"])
				"back":
					return PackedStringArray(["ar", "al", "both", "none"])
			return PackedStringArray(["on", "off"])
		&"mirror":
			return PackedStringArray(["on", "off"])
		&"export":
			return PackedStringArray(EXPORTS) if arg == 0 else PackedStringArray(BioDoc.anims_of(doc().style, doc().wset).keys())
	return PackedStringArray()


func joint_words() -> PackedStringArray:
	return PackedStringArray(NUMERIC + JOINT_WORDS.keys())


const SMEAR_PARTS := ["main", "off", "head", "neck", "torso", "pelvis", "elbow_l", "elbow_r", "wrist_l", "wrist_r", "knee_l", "knee_r",
		"ankle_l", "ankle_r", "shoulder_l", "shoulder_r", "hip_l", "hip_r"]


# The stages a frame may take: the moves' and the attacks' (combat.moves.stages, combat.phase.stages), sorted; none unsets.
static func stage_words() -> PackedStringArray:
	var C := FolkCombat.C()
	var all := {}
	for k: String in ((C.get("phase", {}) as Dictionary).get("stages", {}) as Dictionary):
		all[k] = true
	for k: String in ((C.get("moves", {}) as Dictionary).get("stages", {}) as Dictionary):
		all[k] = true
	var out: Array = all.keys()
	out.sort()
	return PackedStringArray(["none"] + out)


func material_keys() -> PackedStringArray:
	var keys := PackedStringArray(["*"] + (UvFolk.R().get("slots", {}) as Dictionary).keys() + ["head", "hair", "helmet", "weapon"])
	for c: Dictionary in UvFolk.R().get("colors", []):
		if not String(c["material"]) in keys:
			keys.append(String(c["material"]))
	return keys


# name -> a Tavern preset's figure path (the Figure picker's list).
static func figures() -> Dictionary:
	var out := {}
	for f: String in Tavern.presets():
		out[f.get_file().get_basename().trim_suffix("-ai")] = f
	return out


# A line of adjectives (relaxed, alert, heavy) is one nudge of their offsets added up; any other line is itself.
func expand(line: String) -> PackedStringArray:
	var ws := line.strip_edges().to_lower().split(" ", false)
	if ws.is_empty() or not MOODS.has(ws[0]):
		return PackedStringArray([line])
	var sum := {}
	for w in ws:
		if not MOODS.has(w):
			return PackedStringArray([line])  # refused as it stands: the nearest verbs
		for j: String in MOODS[w]:
			sum[j] = float(sum.get(j, 0.0)) + float(MOODS[w][j])
	var parts := PackedStringArray()
	for j: String in sum:
		parts.append("%s:%s" % [j, sum[j]])
	return PackedStringArray(["nudge " + " ".join(parts)])


# --- Live (a drag, a stroke): begin(), lines unrecorded, end(the final line)

func begin() -> void:
	_live = true
	_held = {}


func live() -> bool:
	return _live


# Puts back what the lines since begin() changed, then says `line` (the drag's last angle, the stroke's texels): one event. "" says nothing.
func end(line := "") -> Dictionary:
	if not _live:
		return {ok = true, events = []}
	_live = false
	var keys := _held.keys()
	keys.reverse()
	for p: String in keys:
		ForgeLog.write(target, p, _held[p])
	_held = {}
	return say(line) if line != "" else {ok = true, events = []}


func run(verb: StringName, words: Array) -> Dictionary:
	if verb in TRANSIENT:
		var p := _plan(verb, words)
		if p.why == &"":
			doc().dirty["play"] = [str(words[0]).to_lower(), float(words[1]) if words.size() > 1 else 1.0, verb == &"effect"]
		return {ok = p.why == &"", why = p.why, events = [], near = p.get("near", PackedStringArray()), problems = []}
	if verb in FILES:
		var p := _plan(verb, words)
		if p.why == &"":
			doc().outs.append([String(verb), str(words[0]).to_lower(), str(words[1]).to_lower() if words.size() > 1 else ""])
			doc().dirty["out"] = true
		return {ok = p.why == &"", why = p.why, events = [], near = p.get("near", PackedStringArray()), problems = []}
	if not _live:
		return super(verb, words)
	var p := _plan(verb, words)
	for w: Array in p.get("writes", []):
		if not _held.has(w[0]):
			_held[w[0]] = ForgeLog.copy(ForgeLog.read(target, w[0]))
	var keep := log
	log = null
	var r := super(verb, words)
	log = keep
	return r


# --- The gates and the writes

func plan(verb: StringName, words: Array) -> Dictionary:
	var d := doc()
	var w0 := str(words[0]).to_lower() if not words.is_empty() else ""
	match verb:
		&"style":
			if not UvFolk.styles().has(w0):
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["view", d.view_for(w0, d.wset, d.anim, d.figure)]], shown = [w0]}
		&"weapon":
			var ws := "" if w0 == "none" else w0
			if ws != "" and not (UvFolk.R().get("weapons", {}) as Dictionary).has(ws):
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["view", d.view_for(d.style, ws, d.anim, d.figure)]], shown = [w0]}
		&"anim":
			if not BioDoc.anims_of(d.style, d.wset).has(w0):
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["view", d.view_for(d.style, d.wset, w0, d.figure)]], shown = [w0]}
		&"figure":
			var fig := "" if w0 == "wanderer" else String(figures().get(w0, ""))
			if w0 != "wanderer" and fig == "":
				return refuse(&"bad_word", verb, 0, w0)
			var st := d.style
			var fs := String(UvFigure.json(fig).get("style", "")) if fig != "" else ""
			if fs != "" and UvFolk.styles().has(fs):
				st = fs
			return {writes = [["view", d.view_for(st, d.wset, d.anim, fig)], ["species", ""], ["build", {}]], shown = [w0]}  # (a new look: its own build)
		&"frame":
			if not w0.is_valid_int() or int(w0) < 1 or int(w0) > d.poses.size():
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["frame_k", int(w0) - 1]], shown = [w0]}
		&"angle", &"bend", &"turn":
			var j := joint_of(w0)
			if j == "":
				return refuse(&"bad_word", verb, 0, w0)
			if not str(words[1]).is_valid_float():
				return refuse(&"bad_word", verb, 1, str(words[1]))
			var v := float(words[1])
			if verb != &"angle":
				v += float(d.joint(d.frame_k, j))
			return _pose([[j, v]], [j, str(words[1])])
		&"nudge":
			var js := []
			for w: Variant in words:
				var pr := str(w).split(":")
				var j := joint_of(pr[0].to_lower()) if pr.size() == 2 else ""
				if j == "" or not pr[1].is_valid_float():
					return refuse(&"bad_word", verb, 0, str(w))
				js.append([j, float(d.joint(d.frame_k, j)) + float(pr[1])])
			return _pose(js, words)
		&"eyes", &"mouth", &"nose":
			if not w0 in words_for(verb, 0):
				return refuse(&"bad_word", verb, 0, w0)
			return _pose([[String(verb), w0]], [w0])
		&"hair":
			if not w0 in DIRS:
				return refuse(&"bad_word", verb, 0, w0)
			var deg := 1
			var was: Variant = d.joint(d.frame_k, "hair")
			if words.size() > 1:
				if not str(words[1]) in ["1", "2"]:
					return refuse(&"bad_word", verb, 1, str(words[1]))
				deg = int(words[1])
			elif was is Array and (was as Array).size() > 1 and int(was[1]) > 0:
				deg = int(was[1])
			return _pose([["hair", null if w0 == "none" else [w0, deg]]], words)
		&"tags":
			var tags: Variant = []
			if w0 == "default":
				tags = null
			elif w0 != "none":
				for w: Variant in words:
					var t: Variant = _idiom(str(w))
					if t == null:
						return refuse(&"bad_word", verb, 0, str(w))
					tags.append(t)
			return _pose([["tags", tags]], words)
		&"build":
			var name := w0.to_snake_case()
			var steps: Array = words.slice(1).map(func(x: Variant) -> String: return str(x))
			for s: String in steps:
				for one in s.trim_suffix("~").split("+"):
					if not FolkIdiom.names().has(one.get_slice(":", 0)):
						return refuse(&"bad_word", verb, 1, s)
			if d.poses.is_empty():
				return {why = &"no_room"}
			var frames := FolkIdiom.build(d.poses[d.frame_k], steps, UvFolk.stand(d.style)).map(func(f: Dictionary) -> Dictionary: return UvFolk.full(d.style, f))
			return {writes = [["view", {style = d.style, wset = d.wset, anim = name, figure = d.figure, poses = frames, frame_k = 0}]], shown = [name]}
		&"modifier":
			if not (UvFolk.R().get("modifiers", {}) as Dictionary).has(w0):
				return refuse(&"bad_word", verb, 0, w0)
			var on: Variant = _on(words, 1)
			if on == null:
				return refuse(&"bad_word", verb, 1, str(words[1]))
			var mods := d.modifiers.duplicate()
			if on and not w0 in mods:
				mods.append(w0)
			elif not on:
				mods.erase(w0)
			return {writes = [["modifiers", mods]], shown = [w0, "on" if on else "off"]}
		&"material":
			if not w0 in material_keys():
				return refuse(&"bad_word", verb, 0, w0)
			var tag := str(words[1]).to_lower()
			if not FolkMaterials.names().has(tag):
				return refuse(&"bad_word", verb, 1, tag, words)
			var on: Variant = _on(words, 2)
			if on == null:
				return refuse(&"bad_word", verb, 2, str(words[2]))
			var mt := d.material_tags.duplicate(true)
			var ts: Array = (mt.get(w0, []) as Array).duplicate()
			if on and not tag in ts:
				ts.append(tag)
			elif not on:
				ts.erase(tag)
			if ts.is_empty():
				mt.erase(w0)
			else:
				mt[w0] = ts
			return {writes = [["material_tags", mt]], shown = [w0, tag, "on" if on else "off"]}
		&"wind":
			if not w0 in DIRS:
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["wind", w0]], shown = [w0]}
		&"effect", &"emote":
			var menu := words_for(verb, 0)
			if not w0 in menu:
				return refuse(&"bad_word", verb, 0, w0)
			if words.size() > 1 and not str(words[1]).is_valid_float():
				return refuse(&"bad_word", verb, 1, str(words[1]))
			return {writes = []}
		&"paint", &"erase":
			if not (UvFolk.R()["slots"] as Dictionary).has(w0):
				return refuse(&"bad_word", verb, 0, w0)
			var at := 1
			var c := BioDoc.CLEAR
			if verb == &"paint":
				var mat := str(words[1]).to_lower()
				if not mat in words_for(verb, 1):
					return refuse(&"bad_word", verb, 1, mat)
				var tw := str(words[2]).to_lower()
				var tone := TONES.find(tw) if not tw.is_valid_int() else int(tw)
				if tone < 0 or tone >= TONES.size():
					return refuse(&"bad_word", verb, 2, tw)
				c = colour(mat, tone)
				at = 3
			var writes := [["slot", w0]]
			for w: Variant in words.slice(at):
				var uv := _texel(str(w))
				if uv.x < 0:
					return refuse(&"bad_word", verb, at, str(w))
				if paints(w0, uv):
					writes.append(["px:%d:%d" % [uv.x, uv.y], c])
			if writes.size() == 1:
				return {why = &"no_room"}  # none of them is the slot's
			return {writes = writes, shown = words.slice(0, at)}
		&"species":
			var sp := "" if w0 == "own" else w0
			if sp != "" and not FolkBuild.species_names().has(sp):
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["species", sp]], shown = [w0]}
		&"body":
			var spec: Array = []
			for k: Array in FolkBuildUi.KEYS:
				if String(k[0]) == w0:
					spec = k
			if spec.is_empty():
				return refuse(&"bad_word", verb, 0, w0)
			var vw := str(words[1]) if words.size() > 1 else ""
			if not vw.is_valid_float() or float(vw) < float(spec[2]) or float(vw) > float(spec[3]):
				return refuse(&"bad_word", verb, 1, vw)
			var dflt: Variant = FolkBuild.BUILD[w0]
			var v: Variant = int(float(vw)) if dflt is int else snappedf(float(vw), 0.05)
			var b := d.build.duplicate()
			if is_equal_approx(float(v), float(dflt)):
				b.erase(w0)
			else:
				b[w0] = v
			return {writes = [["build", b]], shown = [w0, str(v)]}
		&"save":
			if not w0 in SAVES:
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = []}
		&"export":
			if not w0 in EXPORTS:
				return refuse(&"bad_word", verb, 0, w0)
			if words.size() > 1 and (w0 != "anim" or not UvFolk.armed(UvFolk.anims(d.style), d.wset).has(str(words[1]).to_lower())):
				return refuse(&"bad_word", verb, 1, str(words[1]))
			return {writes = []}
		&"move":
			var name := w0.to_snake_case()
			if name == "" or not name.replace(".", "_").is_valid_identifier():
				return refuse(&"bad_word", verb, 0, w0)
			if words.size() < 2:  # open it
				if not FolkMoves.is_move(name) and not d.edited.has("%s|%s|%s" % [d.style, d.wset, name]):
					return refuse(&"bad_word", verb, 0, w0)
				var v := d.view_for(d.style, d.wset, name, d.figure)
				if not v.shared and not d.edited.has("%s|%s|%s" % [d.style, d.wset, name]):
					return refuse(&"bad_word", verb, 0, w0)  # a style's own animation: open it with anim
				v["shared"] = true
				return {writes = [["view", v]], shown = [name]}
			var n := str(words[1])
			if not n.is_valid_int() or int(n) < 1 or int(n) > 32:
				return refuse(&"bad_word", verb, 1, n)
			var f := 12.0
			if words.size() > 2:
				if not str(words[2]).is_valid_float() or float(words[2]) <= 0.0:
					return refuse(&"bad_word", verb, 2, str(words[2]))
				f = float(words[2])
			var lp := false
			if words.size() > 3:
				var lw := str(words[3]).to_lower()
				if not lw in ["loop", "once"]:
					return refuse(&"bad_word", verb, 3, lw)
				lp = lw == "loop"
			var frames: Array = []
			for i in int(n):
				frames.append(UvFolk.full(d.style, {}))
			return {writes = [["view", {style = d.style, wset = d.wset, anim = name, figure = d.figure, poses = frames, frame_k = 0, shared = true, fps = f, loop = lp}]],
					shown = [name, n] + ([str(f)] if words.size() > 2 else []) + (["loop" if lp else "once"] if words.size() > 3 else [])}
		&"pose":
			var js := []
			for w: Variant in words:
				var pr := str(w).split(":")
				var j := joint_of(pr[0].to_lower()) if pr.size() == 2 else ""
				if j == "" or not pr[1].is_valid_float():
					return refuse(&"bad_word", verb, 0, str(w))
				js.append([j, float(pr[1])])
			return _pose(js, words)
		&"copy":
			if not w0.is_valid_int() or int(w0) < 1 or int(w0) > d.poses.size():
				return refuse(&"bad_word", verb, 0, w0)
			if d.poses.is_empty():
				return {why = &"no_room"}
			var writes := []
			for j: String in BioDoc.POSE_KEYS:
				var v: Variant = d.raw(int(w0) - 1, j)
				if not ForgeLog.same(v, d.raw(d.frame_k, j)):
					writes.append(["pose:%d:%s" % [d.frame_k, j], ForgeLog.copy(v)])
			return {writes = writes, shown = [w0]}
		&"stage":
			if not w0 in stage_words() and not w0.is_valid_identifier():
				return refuse(&"bad_word", verb, 0, w0)
			return _pose([["stage", "" if w0 == "none" else w0]], [w0])
		&"smear":
			if not w0 in SMEAR_PARTS:
				return refuse(&"bad_word", verb, 0, w0)
			var dw := str(words[1]) if words.size() > 1 else ""
			if not dw in ["0", "1", "2", "3"]:
				return refuse(&"bad_word", verb, 1, dw)
			var sm: Dictionary = (d.joint(d.frame_k, "smear") as Dictionary).duplicate() if d.joint(d.frame_k, "smear") is Dictionary else {}
			if int(dw) == 0:
				sm.erase(w0)
			else:
				sm[w0] = int(dw)
			return _pose([["smear", sm]], words)
		&"grip":
			if not w0 in GRIPS:
				return refuse(&"bad_word", verb, 0, w0)
			var vw := str(words[1]).to_lower() if words.size() > 1 else ""
			if w0 in FLAGS:
				var on: Variant = _on(words, 1)
				if on == null:
					return refuse(&"bad_word", verb, 1, vw)
				return _pose([["weapon_over" if w0 == "over" else w0, bool(on)]], [w0, "on" if on else "off"])
			if w0 == "hold":
				if vw == "none":
					return _pose([["hold", null]], words)
				var t := Vector2i(-99, -99)
				var pr := vw.split(",")
				if pr.size() == 2 and pr[0].is_valid_int() and pr[1].is_valid_int():
					t = Vector2i(int(pr[0]), int(pr[1]))
				if t.x == -99:
					return refuse(&"bad_word", verb, 1, vw)
				return _pose([["hold", [t.x, t.y]]], words)
			var backs := {"ar": ["ar"], "al": ["al"], "both": ["ar", "al"], "none": []}
			if not backs.has(vw):
				return refuse(&"bad_word", verb, 1, vw)
			return _pose([["back", backs[vw]]], words)
		&"mirror":
			var on: Variant = _on(words, 0)
			if on == null:
				return refuse(&"bad_word", verb, 0, w0)
			return _pose([["mirror", bool(on)]], ["on" if on else "off"])
		&"piece":
			var id := w0.to_snake_case().replace("_", "-")
			if id == "" or not id.is_valid_filename():
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["piece", id]], shown = [id]}
	return {why = &"unknown"}


# The joint a word names ("knee_l": the shin; "leg_l_shin" itself), or "".
static func joint_of(w: String) -> String:
	if w in NUMERIC:
		return w
	return String(JOINT_WORDS.get(w, ""))


# Joint writes on the frame shown, each value held to its joint's range (whole steps where the joint has them).
func _pose(js: Array, shown_words: Array) -> Dictionary:
	var d := doc()
	if d.poses.is_empty():
		return {why = &"no_room"}
	var writes := []
	for pair: Array in js:
		var j: String = pair[0]
		var v: Variant = pair[1]
		if j in NUMERIC:
			var r: Array = WHOLE.get(j, RANGE.get(j, [-360, 360]))
			v = clampf(float(v), r[0], r[1])
			if WHOLE.has(j):
				v = int(roundf(v))
		writes.append(["pose:%d:%s" % [d.frame_k, j], v])
	return {writes = writes, shown = shown_words}


func _idiom(w: String) -> Variant:
	var pr := w.split(":")
	if not FolkIdiom.names().has(pr[0]):
		return null
	if pr.size() == 2 and pr[1].is_valid_float():
		return [pr[0], float(pr[1])]
	return pr[0] if pr.size() == 1 else null


static func _on(words: Array, i: int) -> Variant:
	if words.size() <= i:
		return true
	var w := str(words[i]).to_lower()
	return true if w in ["on", "yes", "1"] else (false if w in ["off", "no", "0"] else null)


static func _texel(w: String) -> Vector2i:
	var pr := w.split(",")
	if pr.size() != 2 or not pr[0].is_valid_int() or not pr[1].is_valid_int():
		return Vector2i(-1, -1)
	return Vector2i(int(pr[0]), int(pr[1]))


# Whether slot may paint texel uv of the folk layout.
static func paints(slot: String, uv: Vector2i) -> bool:
	var rest: Array = UvFolk.R()["rest"]
	if uv.y < 0 or uv.y >= rest.size() or uv.x < 0 or uv.x >= String(rest[uv.y]).length():
		return false
	var ch := String(rest[uv.y])[uv.x]
	var letters := String(UvFolk.R()["slots"][slot]["letters"])
	return ch != "." and (letters == "*" or letters.contains(ch))


# Material mat's tone (0 deep to 3 light) as the painting holds it.
static func colour(mat: String, tone: int) -> Color:
	var names := PartData.ramp_names(mat)
	var t := PartData.ramp(mat, names[0]) if not names.is_empty() else []
	return t[clampi(tone, 0, t.size() - 1)] if not t.is_empty() else Color.MAGENTA
