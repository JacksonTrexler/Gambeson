# review-14: main onto PR 20 (folk-starnest); review of PR 20; review-11/12/13 carried where they reconcile

Branch `review-14` off origin/folk-starnest 4e94367a (PR 20: PRs 17-19, review-10, folk-smooth, lighter night, Starnest demo).

## Facts (hard first)
- Duet next (docs/agents/duet-asks-2026-12-27.md D1-D5): folk_* addons, uv_folk.gd, FolkDemoDark, folk_demo_dark.tscn, folk.d/7*-*.json,
  Assets/uv/folk/runtime/, Bioforge*.gd (frame-rate control only), Unit.gd (siphon visuals): touch only to fix breaks.
- main 213cceaa merge: clean (known_tags.json, tile_qa.py auto-merged); skill.py/mechanic.py check ok.
- PR 20 rewrote `FolkTreePose.inbetween` (e5c5e1c9: joints walked a pixel at a time; FolkSmooth probe 0 blips). review-11's solver fixes
  (slots, _aim, _settle, body_dy, _head_px, _near) and review-13's in-between memo (569412ce: `cur`, `_key_joints`) are built on the old
  solver: superseded.
- PR 20 did not touch Bioforge*.gd, FolkBuildUi.gd, Util/god, Util/recipe.gd, bioforge tests, folk_materials.gd since review-12's base.

## Calls
- [T1] Carry by cherry-pick, not a merge of review-13: PR 20 rewrote the in-between solver, so review-11's solver fixes and review-13's
  in-between memo (`_keyj`, `key_memo_max`) are superseded; everything else was ported onto PR 20's code (cut, FolkTree.sync_host with its
  fx_next walk). Bioforge commits (review-12 06c83ada 48bd8646 65784767 60ada888, review-13 68fcb3fb) applied clean (`-x`).
- [T1] Budget covers PR 20's fx_next in-between too (the effect-step walk is a cold solve like any in-between); FolkLive knob, D4's
  10 fps throttle can sit beside it (the throttle lowers how often a pose is asked; the budget caps the cold work per frame).
- [T0] FolkLive defaults as review-13: cut_budget_ms 3.0, cut_wait_frames 8, cuts_max 1536, cuts_all_max 12000, skins_max 6000, inbs_max 4096.

## Findings

## Carried from review-11/12/13
- review-12 Bioforge verbs (BioOps/BioDoc, god build bioforge --say/--recipe, table test, Redo): carried.
- review-13 Card 2 (species, body, save/export lines, CLI write_outs): carried.
- review-13 Card 1: bone cache + tex_of, shading unsorted, material tags memo, LRU caps, per-frame budget + test: ported (01b3acf9).
  Identity dump (S/review14/ident-before.txt vs ident-a.txt, 4992 cuts): equal. Mutation: budget off -> 2 fail.
- Not carried: review-13 in-between memo (old solver); review-11 slots/_aim/_settle/body_dy/_head_px/_near (PR 20 folk-smooth covers);
  review-11 night knobs (PR 20 has its own night: unit_tint/pool_tint).

## Checks

## Perf

## Look
