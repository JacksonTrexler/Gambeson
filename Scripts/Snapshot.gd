class_name Snapshot
extends RefCounted

# A battle's whole state at one moment, restorable in place (Battle.undo_last(); Journal, docs/plans/w79-replay.md).
# Generic, by reflection, so state added later is kept without anyone listing it: from the Battle it walks every
# script variable, and every object they reach that is battle state - a Unit (or another STATE_NODES node), or a
# scripted object no file defines (an AP pool, a timed effect's Applied, a Layer, an Item copy, Bonds...) - and
# keeps each variable's value, containers copied deep. Shared definitions (a resource with a path: a Skill, an
# Effect, a tuning file) and other nodes (sprites, the HUD) are kept by reference, never walked. Besides: the
# rng's state, the map's tiles, unit nodes' place on screen and metadata, and which state nodes are in the tree.
#
# restore() writes it all back into the same objects (so every reference anyone holds stays good), with
# Snapshot.restoring set: setters that have side effects (Unit.hp's falls, Battle.turn's refresh) only store.
# Objects made since are dropped with what referenced them; state nodes added since (a summon) leave the tree.
# A state node freed since (an illusion that faded) can't come back: restore() then refuses, changing nothing.

const STATE_NODES: Array[StringName] = [&"Unit", &"PortalMark"]  # nodes that are battle state (walked, put back in or out of the tree)
const NODE_PROPS: Array[StringName] = [&"position", &"visible", &"modulate"]  # a state node's own (non-script) properties kept
# Variables never walked: the Battle's log of snapshots (it must not snapshot itself), Mindpalace's uses and strain (a step taken back must not give them back), and a unit's effect caches, found
# afresh after a restore (Unit.invalidate() moves the stretch on and the key they were found at), and Command's auto toggles (the player's setting, not a step: undoing a blow leaves them as set).
const SKIP: Array[StringName] = [&"journal", &"mind", &"_fx", &"_fx_old", &"_fx_keep", &"_fx_epoch", &"_fx_stamp", &"_key_kept", &"_key_epoch", &"_lend", &"_lend_keep", &"_lend_epoch", &"_tweaks", &"_tweaks_key", &"_tweaks_epoch", &"_tweaks_at", &"auto_units", &"auto_party"]

static var restoring := false  # inside restore(): side-effecting setters store and return (Unit.hp, Battle.phase...)
static var _vars := {}  # Script -> {variable: true}, its instance variables kept (_names()) (cached: get_property_list() is slow)

var objs: Array[Object] = []
var vals: Array[Dictionary] = []
var _seen := {}  # Object -> its index in objs, while capturing
var rng_state := 0
var tiles := PackedByteArray()
var nodes: Array = []  # [node, parent, index] for every state node in the tree
var ms := 0.0  # how long capture() took


static func capture(b: Battle) -> Snapshot:
	var t := Time.get_ticks_usec()
	var s := Snapshot.new()
	s._visit(b)
	var i := 0
	while i < s.objs.size():  # breadth-first: _visit() queues what a value reaches, _read() records it
		s._read(s.objs[i])
		i += 1
	s.rng_state = b.rng.state
	s.tiles = b.map.tile_map_data
	for o in s.objs:
		if o is Node and o != b and o.is_inside_tree():
			s.nodes.append([o, o.get_parent(), o.get_index()])
	s._seen = {}
	s.ms = (Time.get_ticks_usec() - t) / 1000.0
	return s


# Whether every state node it holds still exists (restore() can bring it back).
func whole() -> bool:
	for o in objs:
		if not is_instance_valid(o):
			return false
	return true


# Puts b back as it was. False (nothing changed) if a state node it holds has been freed since.
func restore(b: Battle) -> bool:
	if not whole():
		return false
	var kept := {}
	for o in objs:
		kept[o] = true
	restoring = true
	for parent: Node in [b, b.get_node("Units")]:  # state nodes made since: out of the tree, freed
		for n in parent.get_children():
			if not kept.has(n) and _state_node(n):
				parent.remove_child(n)
				n.queue_free()
	for e in nodes:  # back in the tree where it was (a unit stowed since)
		var n: Node = e[0]
		if n.get_parent() != e[1]:
			if n.get_parent():
				n.get_parent().remove_child(n)
			e[1].add_child(n)
	for e in nodes:
		e[1].move_child(e[0], mini(e[2], e[1].get_child_count() - 1))
	for i in objs.size():
		var o := objs[i]
		var d: Dictionary = vals[i]
		for k: StringName in d:
			if k == &"__meta":
				for m in o.get_meta_list():
					if not d[k].has(m):
						o.remove_meta(m)
				for m in d[k]:
					o.set_meta(m, d[k][m])
				continue
			var v: Variant = d[k]
			var now: Variant = o.get(k)
			if typeof(now) != typeof(v) or now != v or (v is Object and not is_same(now, v)):
				o.set(k, v)
	restoring = false
	b.rng.state = rng_state
	if b.map.tile_map_data != tiles:
		b.map.tile_map_data = tiles
	Unit.invalidate()
	for o in objs:
		if o.has_method(&"restored"):
			o.restored()  # what it shows, redrawn from what it holds (setters were quiet: Unit.restored())
	return true


func _state_node(n: Node) -> bool:
	var sc: Script = n.get_script()
	return sc != null and sc.get_global_name() in STATE_NODES


# Queues o to be read if it is battle state and not yet queued.
func _visit(o: Object) -> void:
	if o == null or _seen.has(o) or not is_instance_valid(o):
		return
	var sc: Script = o.get_script()
	if sc == null:
		return
	if o is Node:
		if not (o is Battle or _state_node(o)):
			return
	elif o is Resource and o.resource_path != "":
		return
	_seen[o] = objs.size()
	objs.append(o)


func _read(o: Object) -> void:
	var d := {}
	var sc: Script = o.get_script()
	if not _vars.has(sc):
		_names(sc, o)
	var keep: Dictionary = _vars[sc]
	var all: Dictionary = inst_to_dict(o) if not keep.is_empty() and sc.resource_path != "" else {}  # every variable at once, natively (o.get() each is 14x slower)
	if all.is_empty():
		for k: StringName in keep:
			all[k] = o.get(k)
	for k in all:
		if keep.has(k):
			var x: Variant = all[k]
			var t := typeof(x)
			d[k] = x if t < TYPE_OBJECT or t == TYPE_CALLABLE or t == TYPE_SIGNAL else _copy(x)  # plain values as they are
	if o is Node:
		for k in NODE_PROPS:
			d[k] = o.get(k)
	var metas := o.get_meta_list()
	if not metas.is_empty():
		metas.sort_custom(func(a: StringName, c: StringName): return String(a) < String(c))
		var m := {}
		for k in metas:
			m[k] = _copy(o.get_meta(k))
		d[&"__meta"] = m
	vals.append(d)


# The variables of sc that are kept, as the keys inst_to_dict() gives them (o: an instance): instance variables, not statics, not SKIP.
static func _names(sc: Script, o: Object) -> void:
	var names := {}
	for p in sc.get_script_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not StringName(p.name) in SKIP:
			names[StringName(p.name)] = true
	var keep := {}
	if sc.resource_path != "":
		for k in inst_to_dict(o):
			if names.has(StringName(k)):
				keep[k] = true
	else:
		keep = names
	_vars[sc] = keep


# v, with its containers copied deep; objects stay themselves (queued to be read).
func _copy(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			_visit(v)
			return v
		TYPE_ARRAY:
			var a: Array = v
			if a.is_typed() and a.get_typed_builtin() != TYPE_OBJECT and a.get_typed_builtin() != TYPE_ARRAY and a.get_typed_builtin() != TYPE_DICTIONARY:
				return a.duplicate()
			var out := a.duplicate()
			for i in a.size():
				var x: Variant = a[i]
				var t := typeof(x)
				if t == TYPE_OBJECT or t == TYPE_ARRAY or t == TYPE_DICTIONARY:
					out[i] = _copy(x)
			return out
		TYPE_DICTIONARY:
			var dict: Dictionary = v
			var out := dict.duplicate()
			var kt := dict.get_typed_key_builtin()
			var vt := dict.get_typed_value_builtin()
			var keys_plain := kt != TYPE_NIL and kt != TYPE_OBJECT and kt != TYPE_ARRAY and kt != TYPE_DICTIONARY
			var vals_plain := vt != TYPE_NIL and vt != TYPE_OBJECT and vt != TYPE_ARRAY and vt != TYPE_DICTIONARY
			if keys_plain and vals_plain:
				return out
			for k in dict:
				if not keys_plain and typeof(k) == TYPE_OBJECT:
					_visit(k)
				if not vals_plain:
					var x: Variant = dict[k]
					var t := typeof(x)
					if t == TYPE_OBJECT or t == TYPE_ARRAY or t == TYPE_DICTIONARY:
						out[k] = _copy(x)
			return out
	if typeof(v) >= TYPE_PACKED_BYTE_ARRAY:
		return v.duplicate()
	return v


# The whole state as plain lines, one per variable ("Unit Villager1.hp = 7"): objects it walked by their place in
# the walk, shared definitions by their file, other nodes by name. Two snapshots of the same state give the same
# lines (instance ids never show), so a restore can be checked against the state it came from (diff(), digest()).
func lines() -> PackedStringArray:
	var out := PackedStringArray()
	var idx := {}
	for i in objs.size():
		idx[objs[i]] = i
	for i in objs.size():
		var o := objs[i]
		var who := "%s %s" % [o.get_script().get_global_name(), o.name if o is Node else "#%d" % i]
		for k in vals[i]:
			out.append("%s.%s = %s" % [who, k, _plain(vals[i][k], idx)])
	out.append("rng = %d" % rng_state)
	out.append("tiles = %d" % hash(tiles))
	for e in nodes:
		out.append("node %s in %s at %d" % [e[0].name, e[1].name, e[2]])
	return out


static func digest(b: Battle) -> int:
	return hash(capture(b).lines())


# The first `n` lines that differ from another snapshot's (a failed check's message).
func diff(other: Snapshot, n := 8) -> Array[String]:
	var a := lines()
	var c := other.lines()
	var out: Array[String] = []
	for i in maxi(a.size(), c.size()):
		var x := a[i] if i < a.size() else "(none)"
		var y := c[i] if i < c.size() else "(none)"
		if x != y:
			out.append("%s  |  %s" % [x, y])
			if out.size() >= n:
				break
	return out


static func _plain(v: Variant, idx: Dictionary) -> String:
	match typeof(v):
		TYPE_OBJECT:
			if v == null or not is_instance_valid(v):
				return "null"
			if idx.has(v):
				return "#%d" % idx[v]
			if v is Resource and v.resource_path != "":
				return v.resource_path
			if v is Node:
				return "<%s>" % v.name
			return "<%s>" % v.get_class()
		TYPE_ARRAY:
			return "[%s]" % ", ".join(v.map(func(x): return _plain(x, idx)))
		TYPE_DICTIONARY:
			var parts := PackedStringArray()
			for k in v:
				parts.append("%s: %s" % [_plain(k, idx), _plain(v[k], idx)])
			return "{%s}" % ", ".join(parts)
		TYPE_CALLABLE:
			return "<callable %s>" % (v as Callable).get_method()
		TYPE_FLOAT:
			return "%.6f" % v
	return var_to_str(v)
