# folk-code-3: code-review leftovers on the folk paper-doll system

Branch folk-code-3 off folk-review-fixes-3 @ 6fbe9a6f; goes to the Duet session (not main). Source: pr15-code-review/report.md.

## Hard requirements / facts
- Not one pixel changes: baked strips (`folk.py bake` leaves git clean) and runtime frames (dump of every figure x looks, 58549 lines) equal before/after.
- Don't edit Assets/rigs/folk.json numbers or art PNGs. Don't delete uncalled look_toward/hold_pose/wet (Duet's API).
- Rig loaders glob `Assets/rigs/*.json` (rig.py:41, uv_rig.gd:41) and `<rig>.d/` overlays: tables live in the subfolder `Assets/rigs/tables/`, which neither reads.
- Start: 17910 checks, 0 failed. `godot --import` first in a fresh worktree (folk_qa --godot needs the class cache).
- Pre-existing, not mine: `folk_hair.py gen` rewrites 15 gen-hair/beard PNGs and `folk_garb.py samples|figures` 10+ gen-hat PNGs vs committed (stale art); identical bytes with and without my change.

## Calls
- [T1] One file Assets/rigs/tables/folk.json (sections limbs, idiom, build, compose, face, hair, garb, materials, skin); Util/folk_tables.py (Python) and addons/paperdoll/folk_tables.gd (FolkTables) read it. GDScript `const` becomes `static var X: Type = FolkTables...` (a const cannot be read from JSON); every use site compiled unchanged.
- [T1] JSON ints parse as floats in Godot: FolkTables.fix() makes whole floats ints; BUILD rows carry a kind (i/f) because `arm_len 1.0` must stay float (uv_doll.gd:482 tests `is int`).
- [T1] Tables moved: LIMBS, NUMS, MIRROR, DROP, BUILD, WEIGHTS (body/idiom/build), SWAP (compose), DEPTH, LIFT, mouths (face), BioforgeFace MOUTHS/NOSES, hair DIRS/N4/LENGTHS/BEARDS/STYLES/DROOP, garb PATTERNS/SIN/glyphs/HAT/ROBE, material owner ids/COMPONENT/MOTION, UvFolk flag bits/REST_W/ADD/CAPPED/GLEAM/JOSTLE/LEGS/TRUNK/ARMS. Left: folk_compose.py NUMS (6 keys, differs from idiom's 4), TW/TH/SKIRT_W/SKIRT_H, uv_figure GLEAM (humanoid, another table), paths.
- [T1] `@export_enum` on FolkBody mouth/nose needs literals: kept, and `folk.py check` (folk_tables.check) fails if they drift from the table (mutation: add a nose to the JSON -> check errors).
- [T2][taste] Tests need no new file: the existing folk/rig/bioforge parity tests exercise every table; the dump diff was the proof.

## As built
1. Tables: see Calls. Checks: folk.py bake clean; dump before == after; folk folk_qa --gate and --godot 0 RUNTIME_DIFF.
2. Coupling: Battle.cleanse emits `Unit.cleansed(u, ranks)`; the unit connects it to `_felt_relief` (was public `relieved(ranks)`, only Battle called it; removed, replaced by the signal's handler). Same emote, same strength. Covered by folk_face_test.test_reactions ("cleansing its debuffs plays relief").
   - [T1] Battle emits a Unit signal (like the other Battle-driven hooks); Unit.gd's `recovered.connect(_felt_heal)` is the pattern.
3. FolkReact AFRAID/SHAKEN: left as written. [T1] They are not a copy of a stat list: they sort Effect stats by which emote they bring on (looks policy), and no existing source classifies stats that way (Effect.HARMFUL is good/bad, Battle.SELF_DRIVEN/DRIVES are forced movement: different sets). What can drift is a typo or a renamed stat, so folk_face_test.test_reactions now checks each name against Effect's stat enum (hint_string). Mutation: AFRAID "fear" -> "feer" fails it.
4. Parity at pad 8: `Util/folk.py compose --pad N` and `UvFolk.compose(fig, pad)` (both just pass the existing frame() pad); folk_test.test_dressed_matches_python now loops pads [0, UvDoll.PAD]: pad 0 vs the committed figure strips, pad 8 vs a strip Python renders as the test runs (OS.execute python3, as uv_walk_test does; skips if no python3). 10 figures x 2 pads. [T1] Rendering at test time, not a committed digest: art edits (a cloud builder) would stale a digest. Cost ~13 s, so listed in Tests/slow.txt (the quick tier skips it). `folk_qa check --godot` already compares pad 8 over every style x body; this puts it in the suite.
5. save_piece: Bioforge.save_piece wrote the .tres with ResourceSaver after `load(png) if ResourceLoader.exists(png) else ImageTexture`: a PNG just written is not imported yet, so every first save embedded the whole image (5.3 KB of pixels, a copy that stops following the file). Now it writes the .tres as text linking the PNG (the shape of every hand-made piece's .tres: script + Texture2D ext_resources, slot, texture, title, ai). [T1] Always links: the piece only exists once its PNG is written (`travels` off writes nothing, so there is no unsaved-paint .tres to embed). It loads after the reimport the status line already asks for. bioforge_test now saves a probe piece (travels on), checks the .tres links `probe-ai.png` and is < 600 bytes, the PNG and sidecar are written, then deletes them; mutation (old ResourceSaver code) fails it (5337 bytes). Also covers report item 10 for pieces.
   - Recorded, not fixed ([T3]-flavoured design, not small): (a) a roster member's saved look (Unit.to_dict -> `figure`) always replaces its scene's doll on load (Unit.gd ~4495): that is "it comes back with its look as built", changing it means deciding when a scene's newer doll wins (version stamp or "is the saved look still the scene's?"); (b) UvDoll.to_dict keeps only pieces with a resource_path, so sub-resource pieces (embedded in a .tscn or a .tres) drop on save: fixing needs a way to serialize an embedded SpritePart (image + sidecar) into the save, not a one-liner.

## Final
Suite 17935 checks, 0 failed (start 17910; +12 FolkReact stat names, +pad-8 rows, +save_piece checks). uv/rig/folk/folk_qa --gate/--godot (0 RUNTIME_DIFF)/skill.py checks ok; launch log: only "11 resources still in use".
