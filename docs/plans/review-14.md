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
- [T1] review-11's grips.elbow_tie (1.5 px) not carried: probe (S/review14/elbow.gd: two-handed looks' idle/walk/run keys, elbow side of
  the shoulder-wrist line, >1 px off it; sign flips key to key) on PR 20: 8 flips (death knight walk/run, caster halberd idle); with
  elbow_tie 1.5 and the 7 strips regenerated: 21 (claymore, bastard, symbol, cleric-bastard walks newly flip). PR 20's bodies tie the
  other way; the knob made it worse. Left as F-elbow (low) for the Duet.
- [T0] FolkLive defaults as review-13: cut_budget_ms 3.0, cut_wait_frames 8, cuts_max 1536, cuts_all_max 12000, skins_max 6000, inbs_max 4096.

## Findings
| # | sev | what | where | status |
|---|---|---|---|---|
| F1 | low | two-handed elbows flip front/back key to key: death knight walk r [1,1,1,1,-1,1,-1,-1], run; caster halberd idle (8 flips) | FolkGrip.solve tie (0.5 px) | note (elbow_tie tried: worse) |
| F2 | taste | random_3's radiant axe: a lone warm spark pixel 3 px off the blade at idle (ptags@wrist_r, radiant sparkle): reads as a floating speck at 1x | radiant part tag | note (S/review14/inj-random3.png) |
| F3 | info | the capture leaks 4751 texture RIDs at exit (static FolkTree._shared cuts; exit only) | FolkTree._shared | note |

## Carried from review-11/12/13
- review-12 Bioforge verbs (BioOps/BioDoc, god build bioforge --say/--recipe, table test, Redo): carried.
- review-13 Card 2 (species, body, save/export lines, CLI write_outs): carried.
- review-13 Card 1: bone cache + tex_of, shading unsorted, material tags memo, LRU caps, per-frame budget + test: ported (01b3acf9).
  Identity dump (S/review14/ident-before.txt vs ident-a.txt, 4992 cuts): equal. Mutation: budget off -> 2 fail.
- Not carried: review-13 in-between memo (old solver); review-11 slots/_aim/_settle/body_dy/_head_px/_near (PR 20 folk-smooth covers);
  review-11 night knobs (PR 20 has its own night: unit_tint/pool_tint).

## Checks
- Regenerate twice (S/review10/regen.sh): clean. FOLK_JITTER +-1e-12 bake + compose: clean.
- uv, rig, folk, parts, folk_grip, folk_tables, folk_cleric, folk_tome: 0 errors; tile ok; skill ok (S/review14/checks.log).
- folk_qa gate 0 new (3025 baseline); --godot 0 RUNTIME_DIFF; selftest 34/34 (S/review14/qa.log).
- Suite after main merge: 19562 checks, 0 failed (1925 tests). Targeted folk_runtime folk_tree folk_smooth bioforge forge_editor recipe
  after the carry: 449/0. folk grip: 2020/0.

## Perf

## Look
- S/review14/demo.gif (960x540, 24 fps, 8 s), still-0/62/130.png (3x), crops-all.png (12 units x 12 frames, 4x), crop-orc-damage.png.
- Starnest reads: void with sparse stars, seven tiles' pools in their colours, nest glow, starmen yellow crowns, sigils by each tile.
  No cut weapons, covered faces or cell-edge clipping seen in the crops. The rogue on the dark west edge is barely visible (night; taste).
