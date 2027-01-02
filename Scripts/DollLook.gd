class_name DollLook
extends RefCounted

# Where a unit meets its doll (Unit.doll, addons/paperdoll): the parts what it has equipped shows (Item.parts)
# put on its figure, and the frames that makes. The addon knows no unit or item; this is the whole of the glue.
# It is also the animation manager: which animation a unit's state plays (state(), resolve(); anims.json unit_states and
# fallbacks), for every kind of figure alike (Util/anim.py poses, a Paperdoll, a PrefabDoll, a UvDoll).


# What a unit shows: the parts of whatever it wears in its armor, weapon and trinket slots and in the armor slots
# its skills give (Unit.plating), in that order (a later one beats an earlier for a slot).
static func worn(u: Unit) -> Array[SpritePart]:
	var out: Array[SpritePart] = []
	var items: Array = [u.armor, u.weapon, u.trinket] + u.plating.values()
	for it: Item in items:
		if it:
			out.append_array(it.parts.filter(func(p: SpritePart) -> bool: return p != null))
	return out


# Its doll dressed in those it takes (Paperdoll.takes: a UV figure takes texture pieces and its rig's parts, the older dolls the rest).
static func dressed(u: Unit) -> Paperdoll:
	var mine: Array[SpritePart] = []
	for p: SpritePart in worn(u):
		if u.doll.takes(p):
			mine.append(p)
	var d := u.doll.wearing(mine)
	if d is UvDoll and not u.material_fx.is_empty():  # its live wounds and wetness (Unit.wound, Unit.wet)
		d = (d as UvDoll).tagged(u.live_tags())
	if d is UvDoll and u.has_method("charge_tags"):  # its buffs' ranks, for a reactive trim (docs/folk/materials.md "Reactive trim")
		var ch: Array = u.charge_tags()
		if not ch.is_empty():
			d = (d as UvDoll).tagged({"charge": ch})
	if d is UvDoll and (d as UvDoll).style == &"" and u.role != null:  # no style of its own: its class's (UvFolk.style_for), else the figure's
		var st := UvFolk.style_for(u.role.resource_path.get_file().get_basename())
		if st != "" and (d as UvDoll).rig_name() == UvFolk.RIG:
			d = (d as UvDoll).copy()
			(d as UvDoll).style = StringName(st)
	return ability_dressed(u, FolkCombat.dressed(u, d))  # its live effects as hold modifiers (wary: alert ...; docs/folk/combat.md)


# Its doll with its ability states (Assets/rigs/folk.d/86-ability.json `ability.unit`: very weak, weak, exhausted, drained, stunned,
# dozing ...) among its modifiers, so its arms have as much will as it has (FolkArms.control; docs/folk/magic.md "Ability").
static func ability_dressed(u: Object, d: Object) -> Object:
	if not d is UvDoll or not u is Unit:
		return d
	var add: Array[StringName] = []
	for m: StringName in ability_states(u as Unit):
		if not (d as UvDoll).modifiers.has(m):
			add.append(m)
	if add.is_empty():
		return d
	var c := (d as UvDoll).copy()
	for m: StringName in add:
		c.modifiers.append(m)
	return c


# The ability states that hold for u now: by its health share (the first threshold it is at or under), drained of health and energy both,
# and the first-matching words of each rule (effect:<id> an effect it has, as well as DollLook's tag:, bears:, stat:).
static func ability_states(u: Unit) -> Array[StringName]:
	var out: Array[StringName] = []
	var U: Dictionary = (UvFolk.R().get("ability", {}) as Dictionary).get("unit", {})
	if U.is_empty() or not u.is_alive():
		return out
	var hs := float(u.hp) / maxf(float(u.max_hp), 1.0)
	var es := float(u.energy) / maxf(float(u.max_energy), 1.0) if u.max_energy > 0 else 1.0
	for row: Array in U.get("health", []):
		if hs <= float(row[0]):
			out.append(StringName(String(row[1])))
			break
	var D: Dictionary = U.get("drained", {})
	if not D.is_empty() and hs <= float(D["health"]) and es <= float(D["energy"]):
		var dry: Dictionary = D.get("dry", {})
		out.append(StringName(String(dry["state"]) if not dry.is_empty() and hs <= float(dry["health"]) else String(D["state"])))
	var ids := {}
	for e: Variant in u.timed.keys():
		if e is Resource:
			ids[(e as Resource).resource_path.get_file().get_basename()] = true
	for r: Dictionary in U.get("rules", []):
		var st := StringName(String(r.get("state", "")))
		if out.has(st):
			continue
		if (r.get("when", []) as Array).all(func(w: String) -> bool: return ids.has(w.trim_prefix("effect:")) if w.begins_with("effect:") else _holds(u, null, w)):
			out.append(st)
	return out


# Its doll dressed, as the frames Unit plays (Paperdoll.frames()). showing: the animations it shows now; given, a folk figure composes
# only those (and its portrait frame) now and the rest as they play (UvDoll.showing; the sprite showing them is watch()ed).
static func frames(u: Unit, showing: Array = []) -> SpriteFrames:
	var d := dressed(u)
	if d is UvDoll and u.live_tree() and UvFolk.is_folk((d as UvDoll).spec()):  # on the live tree: a timing track, nothing baked (FolkRuntime)
		return FolkRuntime.clock((d as UvDoll).spec(), (d as UvDoll).held_class(), UvDoll.PAD)
	return (d as UvDoll).showing(showing) if d is UvDoll and not showing.is_empty() else d.frames()


# A sprite whose frames may hold frames left for later (UvFolk.frames first): whatever it comes to play is composed before it shows.
static func watch(s: AnimatedSprite2D) -> void:
	if not s.has_meta(&"watched"):
		s.set_meta(&"watched", true)
		s.animation_changed.connect(_shown.bind(s))
		s.sprite_frames_changed.connect(_shown.bind(s))


static func _shown(s: AnimatedSprite2D) -> void:
	UvFolk.ensure(s.sprite_frames, s.animation)


# The action a unit plays for a skill it used: the first of anims.json's `actions.rules` whose words all hold, else its fallback.
# A word is a tag, kind or posture the skill fits (Skill.fits: offensive, supportive...), "role:<id>" for the user's class, or
# "!<word>" for one that doesn't hold. Content joins by its tags; a figure without the action plays attacking (Unit.animate).
static func action(u: Unit, skill: Skill) -> StringName:
	var acts: Dictionary = PartData.table("anims").get("actions", {})
	if skill:
		for r: Dictionary in acts.get("rules", []):
			if (r.get("when", []) as Array).all(func(w: String) -> bool: return _holds(u, skill, w)):
				return StringName(r["action"])
	return StringName(acts.get("fallback", "attacking"))


static func _holds(u: Unit, skill: Skill, word: String) -> bool:
	if word.begins_with("!"):
		return not _holds(u, skill, word.substr(1))
	if word.begins_with("role:"):
		return u.role != null and u.role.resource_path.get_file().get_basename() == word.trim_prefix("role:")
	if word.begins_with("ap>="):
		return skill != null and skill.ap >= word.trim_prefix("ap>=").to_float()
	if word.begins_with("class:"):
		return held(u) == StringName(word.trim_prefix("class:"))
	if word == "armed":
		return held(u) != &"unarmed"
	if word.begins_with("tag:"):
		return u.has_tag(StringName(word.trim_prefix("tag:")))
	if word.begins_with("knows:"):  # a skill it knows carries the tag (anims.json moves: a jump skill upgrades its step over a ledge)
		var t := StringName(word.trim_prefix("knows:"))
		return u.learned.any(func(sl: Slot) -> bool: return sl != null and sl.skill != null and t in sl.skill.tags)
	if word.begins_with("bears:"):
		return not u.afflicted(StringName(word.trim_prefix("bears:"))).is_empty()
	if word.begins_with("stat:"):
		var st := word.trim_prefix("stat:")
		return u.timed.keys().any(func(e: Effect) -> bool: return e.stat == st)
	return skill != null and skill.fits(StringName(word), u)


# The first rule of a table (anims.json: {rules: [{when, <key>}], fallback}) whose words all hold for u (and skill), else its fallback.
static func _first(table: String, key: String, u: Unit, skill: Skill = null) -> String:
	var t: Dictionary = PartData.table("anims").get(table, {})
	for r: Dictionary in t.get("rules", []):
		if (r.get("when", []) as Array).all(func(w: String) -> bool: return _holds(u, skill, w)):
			return r[key]
	return t.get("fallback", "")


# The weapon class a unit's figure holds: a UV figure's own weapon, else its wielded item's (an item with a weapon part: its class), else
# unarmed. Picks its downed pose (downed_poses: class:<c>, armed).
static func held(u: Unit) -> StringName:
	if u.doll is UvDoll:
		return (dressed(u) as UvDoll).held_class()  # a weapon it equipped shows in its hand, so it plays that weapon's style
	var w: Item = u.wielding()
	if not w:
		return &"unarmed"
	for p: SpritePart in w.parts:
		if p and p.slot == &"weapon":
			return StringName(p.info().get("class", "blade"))
	return &"blade"


# What it walks with (anims.json moves.walk): sneak while hidden (a concealment status), else walk (docs/folk/moves.md).
static func walk_anim(u: Unit) -> StringName:
	var m := String((PartData.table("anims").get("moves", {}) as Dictionary).get("walk", {}).get("fallback", "walk"))
	var t: Dictionary = (PartData.table("anims").get("moves", {}) as Dictionary).get("walk", {})
	for r: Dictionary in t.get("rules", []):
		if (r.get("when", []) as Array).all(func(w: String) -> bool: return _holds(u, null, w)):
			return StringName(r["move"])
	return StringName(m)


# The move it plays for a step up or down a ledge (anims.json moves.over): jump when it knows a skill tagged jump, else &"" (it walks).
static func over_anim(u: Unit) -> StringName:
	var t: Dictionary = (PartData.table("anims").get("moves", {}) as Dictionary).get("over", {})
	for r: Dictionary in t.get("rules", []):
		if (r.get("when", []) as Array).all(func(w: String) -> bool: return _holds(u, null, w)):
			return StringName(r["move"])
	return StringName(String(t.get("fallback", "")))


# The downed pose it takes (anims.json downed_poses): sword, staff, berserker, performer or unarmed.
static func pose(u: Unit) -> String:
	return _first("downed_poses", "pose", u)


# What a unit shows of how it fares: at rest while Downed, downed.<pose> (its pose: pose()); falling, defeated.<pose>; at rest otherwise,
# the first of anims.json idle_states that holds (dazed: zombies, thralls, drowsy, a potent stun; twitchy: enraged, unstable). Any other
# state is itself (walk, attacking, cast, an action...). A figure without the pose falls back to its stem (DollLook.resolve).
static func state(u: Unit, want: StringName) -> StringName:
	if want == &"defeated":
		return StringName("defeated." + pose(u))
	if want != &"waiting":
		return want
	if u.dbno != null:
		return StringName("downed." + pose(u))
	var idle := _first("idle_states", "state", u)
	return StringName(idle) if idle else want


# Whether an attack plays flourished (anims.json flourish): on a critical, a hit that was unlikely (`blow.chance` below chance_below), or a
# big rare skill (blow.skill of ap_at_least AP or more, or tagged one of its tags). `blow` is what Battle passes as the cast resolves
# (Unit.animate): crit, chance, skill.
static func flourish(blow: Dictionary) -> bool:
	if blow.is_empty():
		return false
	var f: Dictionary = PartData.table("anims").get("flourish", {})
	if f.get("crit", true) and blow.get("crit", false):
		return true
	if float(blow.get("chance", 1.0)) < float(f.get("chance_below", 0.0)):
		return true
	var s: Skill = blow.get("skill")
	if s and float(f.get("ap_at_least", 0)) > 0 and s.ap >= float(f.get("ap_at_least", 0)):
		return true
	return s != null and (f.get("tags", []) as Array).any(func(t: String) -> bool: return StringName(t) in s.tags)


# The animation `frames` plays for a state or action: its own; a flourished one (name!) unflourished; a name with parts (downed.sword) its
# stems (downed); then the first of anims.json `fallbacks` it has (`*` for a name not listed), else waiting, else default. &"" when it has
# none of them (no frames): the caller keeps what it plays, so nothing errors.
static func resolve(frames: SpriteFrames, name: StringName) -> StringName:
	if not frames:
		return &""
	var fb: Dictionary = PartData.table("anims").get("fallbacks", {})
	var n := String(name)
	var chain: Array = [n]
	if n.ends_with("!"):
		n = n.trim_suffix("!")
		chain.append(n)
	while n.contains("."):
		n = n.get_slice(".", 0) if n.count(".") == 1 else n.substr(0, n.rfind("."))
		chain.append(n)
	var then: Variant = fb.get(n, fb.get("*", []))
	chain += (then if then is Array else []) + ["waiting", "default"]
	for x: String in chain:
		if frames.has_animation(x):
			return StringName(x)
	return &""
