# folk-fixes: PR 8/15 code-review fixes

## Facts / hard requirements
- Branch folk-fixes from origin/bioforge-2 6f5e786a; push -u origin folk-fixes only.
- Don't touch Assets/rigs/folk.json, Assets/uv/**, Util/folk*.py art logic; no rebakes.
- Bioforge.gd: only save/cache functions (sibling folk-ui-fixes owns UI functions).
- Baseline `folk rig bioforge unit`: 487 checks, 20 failed (stale reference strips, not ours).

## Fixes (done marks as built)
1. [x] FolkFx: finish() renames the node (FolkFxDone), hides it, stops processing before queue_free, so play()/hold() in the same frame make a fresh one (`_made_on`). Test folk_face_test.test_reactions (wince right after stop). Mutation (no rename): fails; probe alpha stuck 0.
2. [ ] Bioforge save: base rig keys only, ints stay ints, all caches cleared.
3. [ ] uv_doll.tagged keeps species/build.
4. [ ] uv_rig cache key includes body; overlay merge test.
5. [ ] Perf: live_texture parse cache, held pose stops redraw, recompose once, bounded _made.
6. [ ] Unit wince after outcome final.
7. [ ] toes default; FolkBuildUi keeps ' ??'.

## Calls
