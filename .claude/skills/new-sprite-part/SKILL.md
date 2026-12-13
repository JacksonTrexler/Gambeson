---
name: new-sprite-part
description: Add a unit sprite component to Gambeson (head, hair, helmet, torso, arms, legs, boots, gloves, back, weapon, offhand) - stub it at the spec's canvas with anchors marked (Util/parts.py new), draw it from the declared ramps, check it against docs/sprite-components.md, and preview it on a prefab figure. A weapon rigs from its class, so a new bow matches every other bow. Use for any new composable sprite part or recolor ramp.
---

# Adding a sprite part

The contract is `docs/sprite-components.md` (canvases, anchors, ramps, frame tables, what the checker holds); read sections 2 to 4 first. The user's own pixels (`Units/Journeyer.png`, the duelist, `Assets/parts-sample/`) are the style: no outline, 1 to 4 tones a material, light on top, shadow on the lower and outer edges, no dither, no mouths or noses. Match them; don't improve on them. Everything you name gets " ??" and the file name `-ai` until a person signs it off.

1. **Pick the slot and body.** Slots: `head hair helmet torso arm_l arm_r leg_l leg_r boots gloves back weapon offhand fx` (`python3 Util/parts.py new` lists them). Bodies: `small medium stout lanky large` (`Assets/parts/bodies.json`). A part is drawn for one body; other bodies come from seams, not scaling (spec section 5).
2. **Pick its materials from the ramps.** `Assets/parts/ramps.json` is material -> named ramps (`skin: tan pale umber ...`, `cloth`, `metal`, `leather`, `hair`, `trim`, `eye`). Draw only in those tones. A new ramp: `python3 Util/parts.py ramp metal brass --from metal:iron --hue 45 --sat 3 --val 1.4` (or `--colours #a #b #c`), which keeps the tone count and value steps and moves the hue.
3. **Stub it** (a script makes the base, you don't measure canvases):
   ```
   python3 Util/parts.py new <slot> <name> [--body medium] [--class blade] [--material skin:tan cloth:moss] [--covers none|hair|full]
   ```
   It writes `Assets/parts/<slot>/<name>-<body>-ai.png` at the right canvas with the anchors in magenta (the neck, the shoulder, the hip, the grip pixel) and, for a weapon, cyan ticks at its class's length band; plus the sidecar `.json` (materials as tone lists dark to light, hands, seams, covers, class) and the `.tres` to pick in the Inspector. A head comes with its eyes already placed (1x2 at the spec's pixels; small folk 1x1). Print out of the tool: each material's tones as hex, to paint with.
4. **Draw or cut.** Paint over the stub with exactly those colours, then clear every magenta and cyan pixel (the checker rejects a marker left). Cut art that must keep brush noise: `python3 Util/parts.py adopt <png> --slot <s> --ramp skin:tan ...` writes the sidecar from the pixels (it records a `tolerance`, which the checker warns about).
   - **A weapon is one drawing**: the rest orientation on the 16x16 canvas with the grip at (8,8), in the class's rest direction (`blade`/`staff` tip up-right `nne`, `bow` upright `n`). The other seven orientations are flips and a transpose about the grip, made at runtime (`PartOps.orient_ops`), and the class (`Assets/parts/weapons.json`: hand, rest, attack animation, length band) picks its hand and attack. A new bow is one drawing plus `--class bow`: it uses the same frames as every other bow, so nothing clashes. Keep it inside the class's length band.
   - **An arm** has its hand point in the sidecar (`hands.down`, canvas coordinates); the `up` and `out` poses and the hand point's moves are derived.
   - **A leg** has its knee seam (`seams.knee`, a canvas row): `lift` removes rows there so a foot rises without the hip moving. **A helmet** says what it `covers`.
5. **Check:** `python3 Util/parts.py check` (errors fail: canvas size, alpha 0/255, every colour a tone of a declared material, caps of 4 materials and 12 colours, no black off an eye, the head's eyes exactly where the spec puts them, the weapon's grip opaque, naming, `.tres` present, and the tables: rig points equal the seam deltas, every frame names a pose and orientation that exists). Warnings (tone steps, shares, length band) are the style rules the spec states; fix what you can, and say what you left.
6. **Preview it on a figure.** Put it on a prefab doll (`Dolls/prefab_*.tres`: set the slot in the Inspector, or copy `Dolls/prefab_duelist.tres` and edit the ext_resource), then
   ```
   python3 Util/parts.py preview Dolls/<doll>.tres [out.png] [--scale 6]
   ```
   which writes every animation (idle, walk, attack set, hurt, cast, celebrate, debuffed) on grass. Look at it next to the sample (`docs/sprite-ref/sample-review.png`): is it as dark, as detailed, the same shape language? A part that reads brighter, busier or outlined than the user's is wrong, whatever the checker says. In the editor, with the plugin on (it is), selecting a PrefabDoll shows the same frames live above its fields; ramps are `ramp_<material>` fields.
7. **Wire it.** A prefab unit: a `PrefabDoll` in its scene's `doll` (`Dolls/prefab_journeyer.tres` and `Scenes/prefab_journeyer.tscn` are the example). An item that dresses a unit: `Item.parts = [the .tres]` (a part replaces the doll's own for its slot; a weapon part brings its class's attack). Frame tables are data (`Assets/parts/anims.json`), the same for every body and every weapon of a class; a new animation or class is a table entry, never a code branch.
8. **Tests:** none for a new part (the checker covers it). A new rule (a slot, a pose, a class behaviour) gets one test in `Tests/prefab_test.gd`. Run `python3 Util/parts.py check`, `python3 Util/unit.py check` if a unit uses it, then the suite.
