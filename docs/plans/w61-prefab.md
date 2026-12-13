# w61-prefab: the code side of the sprite component pipeline

Goal (user, 2026-12-13): set head, boots, skin colour, weapon / animation set of a prefab unit in the editor; skills and scripts make parts at the spec's dimensions; "create and rig a bow in the same style as a sword with no clash". Contract: `docs/sprite-components.md`. No new art (the sample is unapproved); spec numbers live in data.

## Built
- Data (`Assets/parts/`): `bodies.json` (rig points per body from the seam deltas + eye pixels + slot canvases and attach points; `parts.py rig` rewrites it), `ramps.json` (material -> named ramps, `parts.py ramp`), `anims.json` (frame tables: idle, walk, attack.<set>, hurt, cast, celebrate, debuffed; frame count is data; `like` aliases; `unit_states` maps Unit's states to tables), `weapons.json` (classes: hand, rest orientation, attack set, length band; grip + canvas), `spec.json` (checker numbers).
- Parts: PNG + `<same>.json` sidecar (truth: materials as tone lists by ramp position, hands, seams, covers, class, tolerance) + `.tres` SpritePart (to pick in the Inspector). Sample parts adopted (`Assets/parts-sample`, 22 PNGs, 15 .tres; 7 derived sword orientations kept as files, no .tres, sidecar `derived`).
- `addons/paperdoll`: `PartData` (tables), `PartOps` (pixel moves: flip/transpose about a pivot, seam lift, weapon orientations from one drawing, arm poses with the hand carried, ramp recolor), `SpritePart.info()/materials()/hand()` (sidecar), `PrefabDoll` (@tool, extends Paperdoll: exports body/hair/helmet/torso/arms/legs/back/boots/gloves/weapon/offhand/anim_set + dynamic `ramp_<material>`; `frame_image`, `frames()`, `sheet()`, `wearing()`), plugin Inspector preview, `PaperdollSprite` @tool.
- Unit: no change. `Unit.doll` takes a PrefabDoll; `DollLook.frames` works (wearing keeps the type); equipped Item.parts with a sidecar replace a slot (a weapon part brings its class's attack).
- `Util/parts.py` (new, check, adopt, rig, ramp, preview), `Util/parts_preview.gd`, `.claude/skills/new-sprite-part`, `Dolls/prefab_{journeyer,duelist}.tres`, `Scenes/prefab_{journeyer,duelist}.tscn` (via `unit.py`).

## Calls (each for the host to turn into a question)
1. Recolor baked at compose (an Image pass per part, cached per figure signature; no shader): frames are made once per figure (`PrefabDoll._made`), a unit costs nothing per frame. Addon stays generic (PartData/PartOps know no game; DIR is the data folder).
2. A sidecar material lists tones **by position in its ramp** (null for a tone the part lacks), not dark-to-light of what it uses: the Journeyer's arms hold only the two light skin tones, and "tone i -> tone i" must still land on the new ramp's light end. Different tone counts spread (1 tone = base; n to m by proportion). Spec 4 said "index"; this makes it exact across parts.
3. Sidecar JSON is the one truth (python-checkable), the `.tres` only a handle; `SpritePart.sidecar` export overrides it (tests, hand-made parts). Tables are separate JSONs, one `bodies.json` rather than spec section 7's `rig/<body>.json`.
4. `PrefabDoll extends Paperdoll`, so `Unit.doll` and `DollLook` are untouched; the older Paperdoll fields are hidden in its Inspector. A part with no sidecar (the old `Parts/` kind) is ignored by `wearing()`, not drawn badly.
5. Ramp fields are dynamic `ramp_<material>` properties from `ramps.json` (a new material appears with no code). Ramp ids are plain colour words (`tan`, `wine`...), AI-made: `ramps.json` carries `ai: true`; no " ??" in ids or the enum (an enum entry with `??` would break a lookup). Review them.
6. Poses: `up` = flip about the shoulder row then 1 up, `out` = transpose (left arm: transpose then mirror, pixel-faithful; the sample's left `out` was 1 px off, unused). `fwd` stays `down` until a hand-drawn frame exists in `SpritePart.poses` (not built: nothing draws it).
7. Held items: the class's `hand` holds the weapon (bow: left), the offhand the other; a held item is drawn just before its arm, so the hand covers the grip (spec order for a right-hand weapon, differs for a left-hand one). A weapon orientation not made by the 8 ops (a bow's `nne` cast) falls back to rest.
8. Boots and gloves are one part each, mirrored for the other leg / hand (spec says per leg); boots follow a lifted leg's rows.
9. Frame tables for blade/walk are the sample's; heavy, polearm, bow, unarmed, hurt, cast, celebrate, debuffed are drafted from spec section 6 text and untuned (look at `parts.py preview`). `fx` frames are not built.
10. Checker: errors fail (canvas, alpha, colour not a tone, markers left, black off eyes, eyes, grip, naming, .tres, rig = deltas, tables name real poses/orients). Warnings only: tone steps, ramp span, deep share, lone pixels, weapon length band, cut-art tolerance (the user's own sample breaks the step rule; the sword is 11 px, band 9 to 14). Not built: seam-through-diagonal check, body variant = derivation (no variants yet).
11. Cut art keeps its brush noise: `adopt` records a sidecar `tolerance` (<= 10 on the sample); drawn parts default to 1 (`spec.json`).
12. The duelist's "hair" file is a full helm: its sidecar says slot `helmet`, `covers: full` (the duelist has no face part; his head PNG is empty). File names unchanged.
13. Plugin enabled in `project.godot` (`[editor_plugins]`; it was off). Headless can load it (no errors) but I could not open the real Inspector: the sheet it draws (`PrefabDoll.sheet`) was viewed, the dock itself was not.
14. Examples via `unit.py`: `Prefab Journeyer ??`, `Prefab Duelist ??` (unaligned, roles adventurer / fighter, `look` Journeyer / WanderingDuelist as icons).
15. `export_presets.cfg` is not touched: `Assets/parts/*.json` and the sample sidecars need adding to its include filter before a build, or a build draws prefab units as nothing.
16. Sample art notes for the user (not changed): the 16x16 weapon canvas clips the sword (the `nnw` tip loses row 0 against the original), the duelist's feet sit one row above the Journeyer's, and the sample skin ramp breaks the spec's own tone-step rule.
17. `parts.py check` is in `Tests/tooling_test.test_checks`, so the coordinate verify step (the suite) already runs it.

## Tests
`Tests/prefab_test.gd` (5 tests, 11 checks): ramp swap keeps tone index and dark-to-light order; grip stays on the arm's hand point through every pose of attack.blade/cast/celebrate (synthetic parts); derived orientations equal the user's sample files; helmet covers none/hair/full; a prefab unit plays Unit's animations and an equipped weapon part shows and picks the attack set. `tooling_test.test_checks` + `parts`. No existing test changed.
Mutations (each failed the named test, reverted): hand not carried by arm_pose -> grip; recolor always tone 0 -> ramp swap; transpose wrong -> grip + orientations; `covers full` ignored -> helmet; weapon class ignored -> unit wears.
Suite: 15351 checks, 0 failed (1406 tests).

## Seen
Battle frames (`S/shot_w61/`): both prefab units stand in the HUD beside a Demonologist, attack, hit and a recoloured Journeyer (umber skin, wine cloth) read; a bow drawn in 20 lines rigged into the left hand for every frame with `--class bow` and nothing else (scratch, removed).
