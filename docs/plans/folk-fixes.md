# folk-fixes: PR 8/15 code-review fixes

## Facts / hard requirements
- Branch folk-fixes from origin/bioforge-2 6f5e786a; push -u origin folk-fixes only.
- Don't touch Assets/rigs/folk.json, Assets/uv/**, Util/folk*.py art logic; no rebakes.
- Bioforge.gd: only save/cache functions (sibling folk-ui-fixes owns UI functions).
- Baseline `folk rig bioforge unit`: 487 checks, 20 failed (stale reference strips, not ours).

## Fixes (done marks as built)
1. [x] FolkFx: finish() renames the node (FolkFxDone), hides it, stops processing before queue_free, so play()/hold() in the same frame make a fresh one (`_made_on`). Test folk_face_test.test_reactions (wince right after stop). Mutation (no rename): fails; probe alpha stuck 0.
2. [x] Bioforge save (save_frame, BioforgeBody.save_anim) -> Bioforge.save_rig_edit: writes only the edit into overlay Assets/rigs/folk.d/50-bioforge.json (merged with what's there), whole numbers as ints; folk.json never rewritten. forget_rig() clears UvRig._rigs, FolkIdiom._routines, UvFolk._rects, UvDoll._made. Test bioforge_test.test_bioforge asserts overlay content, folk.json unchanged, no X.0, rig reads it, python folk.strip_of bakes. Mutations (merged rig written / no int cast / no cache clear): each fails one check.
3. [x] uv_doll: wearing() and tagged() share copy() (every look field, species and build included). Test folk_materials_test.test_doll_keeps_tags (tagged dwarf spec keeps species/build). Mutation (drop species from copy): fails.
4. [x] rig_test.test_overlays: overlay adds deep key, dicts merge (all styles/anims kept), later file wins. Mutations (merge replaces / reverse order): each fails. Cache key: no change (see Calls).
5. [ ] Perf: live_texture parse cache, held pose stops redraw, recompose once, bounded _made.
6. [x] Unit: new signal took_hit(u, blow) emitted in hit() after taking_hit's listeners (blow.damage final); _winced listens to it. Test folk_face_test.test_hit_flash_and_wince_scale: real u.hit with a taking_hit listener zeroing damage -> no flash/FolkFx/bleed; other checks emit took_hit. Mutation (connect back to taking_hit): fails.
7. [x] uv_folk.gd toes default per side like folk.py (folk.json sets toes 1, so no pixel change). FolkBuildUi species picker keeps ' ??' (capitalized before it). Test folk_body_test.test_tavern_species_and_build (one check over all species). Mutation (old line): fails.

## Calls
- [T1] Save goes to an overlay, not folk.json: the overlay commit's design (one topic per file); folk.json's own float literals (682 like 15.0) can't survive a Godot round trip (JSON reads all numbers as floats), and the cloud builder edits folk.json.
- [T1] rig.py check after a real overlay save: 13 errors = baseline (stale strips), no TypeError.
- [T1] uv_rig.gd derived() cache key `base|P` already varies with body: body only reaches the derivation through P (params(name, body, override)); equal P = equal pixels, so sharing is right. test_canine_rig already checks medium vs large differ. Finding 4a is a false positive; no code change.
- [T1] A generic post-hit signal (took_hit) rather than a direct call: any later reaction (Anxiety.on_hit could move to it) reads the landed blow; Unit stays decoupled.
