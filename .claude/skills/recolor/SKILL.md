---
name: recolor
description: Recolor Gambeson sprites by named ramps - a whole hand-made sprite PNG (Util/recolor.py sprite), component parts (recolor.py part), or a prefab figure per style on a side-by-side sheet (recolor.py doll). Ramps keep tone order so the shading survives, and the source is never overwritten. Use to try a sprite in steel, bronze, void, forest, bone or crimson styles, or to make a new style.
---

# Recolor

The contract is `docs/sprite-components.md` section 4: a pixel is (material, tone index), and a recolor moves tone i to tone i of another ramp. `Assets/parts/ramps.json` holds the ramps (material -> name -> 1 to 4 tones, dark to light); `Assets/parts/styles.json` names a style as material -> ramp (`steel`, `bronze`, `void`, `forest`, `bone`, `crimson`). All of it is AI-made: a shown label carries " ??" (the sheets add it), a ramp id and a file name never carry "?".

1. **See what exists.** `python3 Util/recolor.py styles`.
2. **A whole sprite** (the user's own, or any PNG with no sidecar):
   ```
   python3 Util/recolor.py sprite Units/Journeyer.png --list                 # its colour families, dark to light
   python3 Util/recolor.py sprite Units/Journeyer.png --styles void bone --sheet out.png [--out DIR]
   python3 Util/recolor.py sprite X.png --style void --map f3=skin:pale cloth=cloth:slate --keep #c7c000
   ```
   Colours within `--merge` (5) are one tone; tones group by the role `parts.guess_material` gives them (skin, hair, metal, cloth, leather, trim), a role splits where its hues part by 35 degrees, each family sorts by lightness and takes the style's ramp for its role (`--map` overrides a family id or a role). Near-black eye pixels and `--keep` colours stay. A family with no ramp in the style stays as it was.
3. **Component parts** (a sidecar beside the PNG): `python3 Util/recolor.py part Assets/parts-sample/duelist-torso-medium-ai.png --style bronze [--ramp metal:iron]`.
4. **A prefab figure**, every style on one sheet (Godot composes the idle frame): `python3 Util/recolor.py doll Dolls/prefab_duelist.tres --styles steel bronze void --sheet docs/sprite-ref/x.png`. In the editor, the same thing is the `ramp_<material>` fields of a PrefabDoll.
5. **A new ramp or style.** `python3 Util/parts.py ramp <material> <name> --colours #a #b #c` (or `--from material:name --hue H`), keep the tone count of its siblings (3 for metal, cloth and leather, 2 for trim), then add the style to `styles.json`. `python3 Util/parts.py check` verifies every style names a ramp that exists.
6. **Look at the result** (`Read` the PNG). The sample bar: dark, no outline, shadows lean cool; a style that goes bright or muddy is wrong whatever the tool says.

Rules:
- A ramp keeps its tone order: the darkest source tone goes to the darkest place of the target (spread when the tone counts differ), so the shading survives. `Tests/recolor_test.gd` holds it.
- The output is `<name>-<style>-ai.png` in `--out` (default `Assets/recolored/`, which nothing scans). The tool refuses to write over its source. Never recolor the user's art in place; the `-ai` name stays until a person reviews it.
- Recolored whole sprites are looks to try, not parts: to use one as a unit's art, `Util/unit.py` / `Util/icon.py` flows apply.
