# Hooks for bf6-pelvis (lower armour, docs/folk/armor.md)

One hook, in both runtimes: a skirt piece's sidecar may carry its own `skirt_cut` (per cloth column, how many rows up from the hem
are left out), and `skirt_of` hands it to the skirt the way it already hands a tattered hem's. `skin` already leaves those texels out
(and the hem-row pixel left hanging), so the legs and hips show under a fauld's cut and beside a tabard tail. Without it the cut rows
draw nothing (see-through). A tattered garb hem still sets its own cut after this (it comes later in the function).

The lower-armour figures (`Assets/uv/folk/figures/m-armor-*-ai.png`) and `Util/folk_armor.py`'s samples were made with this hook (the
module patches `folk_garb.skirt_of` for its own commands until it is merged: `folk_armor.hooked()`, a no-op afterwards). Before the
hook is in, `Util/uv.py check` calls those three strips stale and `Tests/folk_test.gd` / `Tests/folk_armor_test.gd` see the cut rows
differ; after it, all pass (checked here with the hook applied by hand, then reverted).

## 1. Util/folk_garb.py, `skirt_of(ctx, side)`, after `ctx["skirt_w"] = int(side.get("skirt_w", 0))`

```python
    if side.get("skirt_cut"):  # a skirt's own cut (folk_armor: a fauld stops above the knee, a tabard tail's sides): rows left out per column
        ctx["skirt_cut"] = [int(c) for c in side["skirt_cut"]]
```

## 2. addons/paperdoll/folk_garb.gd, `static func skirt_of(ctx, side)`, after `ctx["skirt_w"] = int(side.get("skirt_w", 0))`

```gdscript
	if side.get("skirt_cut") is Array:  # a skirt's own cut (FolkArmor: a fauld stops above the knee, a tabard tail's sides)
		ctx["skirt_cut"] = (side["skirt_cut"] as Array).map(func(c: Variant) -> int: return int(c))
```

After applying: `python3 Util/folk.py compose Assets/uv/folk/figures/m-armor-*-ai.json` changes nothing (the strips were made with it).
