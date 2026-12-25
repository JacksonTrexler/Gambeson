# HOOKS.md (bf5-polish): patches for files this branch doesn't own

Three hooks, each in both runtimes. Verified together in a scratch copy: with them in, `folk_test`, `folk_garb`, `folk_magic`,
`folk_materials`, `folk_body`, `folk_tree` and `bioforge` pass (figure strips recomposed with the hooked folk.py). After applying:
`for f in Assets/uv/folk/figures/*.json; do python3 Util/folk.py compose $f; done` (non-casters' strips drop to 148 frames).
Then in Tests/folk_magic_test.gd fold FX_PY_HOOKED into FX_PY and drop FX_PY_HOOKED (both values pass meanwhile).

## 1. Whole skirt rows (Util/folk.py skin texel, addons/paperdoll/uv_folk.gd _texel)
Why: `floor((1.0 - tt) * abs(dy))` hits 3.9999 for 4.0, so a long robe's skirt skips cloth rows (rows 7 and 9 of 12 on a medium idle:
the hem band and the sigil band show garbled, and rows come and go between frames). 1e-6 keeps whole rows.

## 2. Torn hem (Util/folk.py frame + skin, addons/paperdoll/uv_folk.gd frame + skin)
Why: a tattered robe's skirt cloth now keeps its torn texels (deepest tone) so nothing shows through without the hook; with it the skirt
leaves them out (`ctx["skirt_cut"]`, each cloth column's torn rows, set by FolkGarb.skirt_of) and drops hem-row pixels left with nothing
above, so the notches cut the outline and the legs behind show. Before this branch the torn texels were transparent, which made holes.

## 3. Composed casts only for casters (Util/folk.py compose + armed, addons/paperdoll/uv_folk.gd weapon_set + armed)
Why: load time. `FolkCompose.casting_set` marks a non-caster's weapon set; `tweaked` drops the composed animations for a marked set;
`plain_set` takes the mark off before the weapon's own animations are looked up. UvFolk.played caches per marked set, so units load 148
frames instead of 467 unless they cast (staff, element, a caster's tag, or `"casts": true`).

## Python (Util/folk.py)
Replace:
```python
    for n, a in armed(anims(style), folk_compose.weapon_set(fig)).items():
```
with:
```python
    for n, a in armed(anims(style), folk_compose.casting_set(fig)).items():  # only casters get the composed casts (folk_compose gate)
```

Replace:
```python
    A = folk_compose.tweaked(A, wset)
```
with:
```python
    A = folk_compose.tweaked(A, wset)
    wset = folk_compose.plain_set(wset)  # the gate's mark off (folk_compose.casting_set)
```

Replace:
```python
                v = H - 1 - min(int(math.floor((1.0 - tt) * abs(dy))), H - 1)
```
with:
```python
                v = H - 1 - min(int(math.floor((1.0 - tt) * abs(dy) + 1e-6)), H - 1)  # whole rows up from the hem (1e-6: 4.0 never floors to 3)
```

Replace:
```python
            pose["skirt_tex"] = list(ctx["skirt_size"])
```
with:
```python
            pose["skirt_tex"] = list(ctx["skirt_size"]) + list(ctx.get("skirt_cut", []))  # + a torn hem's depth per column (folk_garb)
```

Replace:
```python
        out.update(mine)
```
with:
```python
        if fl & SKIRT and sk_tex and len(sk_tex) > 2:  # a torn hem (folk_garb skirt_cut): its torn texels left out, what hangs behind shows
            mine = {k: t3 for k, t3 in mine.items() if t3[1] < int(sk_tex[1]) - int(sk_tex[2 + t3[0]])}
            for k in sorted(mine, key=lambda q: (q[1], q[0])):  # and no torn texel left hanging: in the hem rows each needs one above
                if mine[k][1] >= int(sk_tex[1]) - 3 and (k[0], k[1] - 1) not in mine:
                    del mine[k]
        out.update(mine)
```

## Godot (addons/paperdoll/uv_folk.gd)
Replace:
```gdscript
static func weapon_set(fig: Dictionary, held: StringName = &"") -> String:
```
with:
```gdscript
static func weapon_set(fig: Dictionary, held: StringName = &"") -> String:
	return FolkCompose.casting_set(fig, _weapon_set(fig, held))  # marked unless the figure casts: only casters get the composed casts


# The set itself (weapon_set before the gate).
static func _weapon_set(fig: Dictionary, held: StringName = &"") -> String:
```

Replace:
```gdscript
	A = FolkCompose.tweaked(A, wset)  # composed animations fitted to the weapon without a set of their own (docs/folk/magic.md)
```
with:
```gdscript
	A = FolkCompose.tweaked(A, wset)  # composed animations fitted to the weapon without a set of their own (docs/folk/magic.md)
	wset = FolkCompose.plain_set(wset)  # the gate's mark off (FolkCompose.casting_set)
```

Replace:
```gdscript
		v = skv.y - 1 - mini(int(floor((1.0 - tt) * ady)), skv.y - 1)
```
with:
```gdscript
		v = skv.y - 1 - mini(int(floor((1.0 - tt) * ady + 1e-6)), skv.y - 1)  # whole rows up from the hem (1e-6: 4.0 never floors to 3)
```

Replace:
```gdscript
			pose["skirt_tex"] = [ctx["skirt_size"].x, ctx["skirt_size"].y]
```
with:
```gdscript
			pose["skirt_tex"] = [ctx["skirt_size"].x, ctx["skirt_size"].y] + (ctx.get("skirt_cut", []) as Array)  # + a torn hem's depth per column (FolkGarb)
```

Replace:
```gdscript
		out.merge(mine, true)
	var gy := int(R()["origin"][1])```
with:
```gdscript
		if (fl & SKIRT) != 0 and skt is Array and (skt as Array).size() > 2:  # a torn hem (FolkGarb skirt_cut): its torn texels left out
			for k: Vector2i in mine.keys():
				var t3: Vector3i = mine[k]
				if t3.y >= int(skt[1]) - int(skt[2 + t3.x]):
					mine.erase(k)
			var ks: Array = mine.keys()
			ks.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
			for k: Vector2i in ks:  # and no torn texel left hanging: in the hem rows each needs one above
				if (mine[k] as Vector3i).y >= int(skt[1]) - 3 and not mine.has(k + Vector2i(0, -1)):
					mine.erase(k)
		out.merge(mine, true)
	var gy := int(R()["origin"][1])```
