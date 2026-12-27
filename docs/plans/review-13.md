# review-13: review-12 + main on review-11; the live tree's cold start; the rest of Bioforge on verbs

Branch `review-13` off origin/review-11 b7e8281a. Merged origin/review-12 (60ada888) and origin/main (60a0fdad): both clean. Suite after
the merges: 19400 checks, 0 failed (1913 tests).

## Facts (hard first)
- Goal (host, 2026-12-27): "fairly busy fights": 20 units with wounds and emotes under ~4 ms/frame on the M3 (16 ms target) after a
  short warm-up; the first seconds stop spiking. Pixels identical where review-11's rules hold.
- Driver: S/review13/perf_driver.gd (review-10's plus `mode` 1 emotes+wounds / 2 emotes / 3 wounds, knobs budget/wait as args 6-7, a
  "late" share: unit-frames whose wanted drawing waits). Identity dump: S/review13/ident.gd (13 runtime looks x 6 anims, every key and
  in-between at 1/3 2/3, an emote step and injuries over keys: in-between pose JSON + each layer's pixels + composite): 4992 cuts.
- Where a busy frame went (20 units, emotes, before): cuts 12.6 of 14 ms; ~5.5 new cuts/frame at 2.2 ms (materials 0.55, skin 0.52,
  shading 0.44, offhand 0.17, hair+weapon 0.11, head 0.11, fx 0.1, bones 0.07); in-betweens ~1 ms each (cold only).
- New cuts in 20 s (emotes+wounds): key+emote 3639, in-between+emote 2010, key 1667, in-between 839: keys under an emote dominate, so
  in-betweens first/keys later alone can't meet the goal; an emote step x a key is a genuinely new body (lean, arms), not an overlay.
- Wounds are a transient (a blow re-cuts every pose of that unit once); emotes are the steady load (mode 2: 14 ms warm before).
- 20 units x ~10 new drawings/s x 1.6 ms = 5.3 ms/frame: the goal under constant emotes needs either far cheaper cuts or a budget.
- Found: the cut cache held a texture per layer for up to 4096 cuts per look: a 20 s busy run hit Godot's RID element limit ("Element
  limit reached", headless); now capped (cuts_max, cuts_all_max) and dressed bones share one texture.
- Baked units with emotes cost 6.1 ms/frame (FolkFx drawing on baked frames, review-10 F8): the live tree with the budget is cheaper.

## Card 1 as built
- In-between solve (folk_tree_pose.gd `inbetween`): the limbs' joints carried from each aim's trial instead of re-solving the rig per
  step (`cur`), key poses' joints and head pixel kept per look (`_key_joints`, memo = FolkTree `_keyj`). 1.65 -> 0.99 ms (bench, 2974).
- Cut: a look keeps each dressed bone by its exact ends/widths/flags + turn + skirt (`ctx._skins`, hash + equality); its texture is made
  once (`tex_of`). Shading's two key sorts dropped (each pixel reads only its neighbours' ranks). Material tags memoised per (source,
  colour) (`st.tags_by`). Bioforge's paint erases `_skins` with `_lut`.
- FolkTree: one per-frame budget for cold work across all trees (`_budget_ok`, Engine process frames): the frame's first cut always goes,
  then while under `cut_budget_ms`, then one cut a frame for a drawing that has waited `cut_wait_frames`. Waiting: an in-between shows its
  key if that's drawn, else the drawing on show stays; a retry while the budget's spent costs nothing (`_denied`). Only `follow` (battle
  units) is budgeted; `pose`/`play` (demo, tests, tools) draw at once. Cuts kept least-recently-shown (`used`), halved past `cuts_max` per
  look or `cuts_all_max` overall (was: clear all at 4096 per look).
- Knobs: Tuning/folk_live.tres (`FolkLive`, addons/paperdoll/folk_live.gd; defaults in the script when a game has no file).
- Tests/run.gd sets cut_budget_ms 0 (as AiTuning's ms are): a test's poses never wait on wall-clock time. `test_cold_cuts_wait_on_the_budget`
  sets it. Mutations: no one-slot limit -> fails; no budget -> 3 fail.

## Calls
- [T1] Pixels: every cache is keyed by its whole input (identity dump equal before/after each step); the budget changes only *when* a
  drawing shows (late by frames), never what it is. A late drawing is the brief's own idea ("showing the nearest cached pose meanwhile").
- [T1] Wounds/emotes as overlays not built: blood and dirt insert layers that shading and material tags read (not pixel-identical as an
  overlay), and an emote moves the body. The bone cache gives the overlay's win where it's exact (an emote's lean leaves the legs' own).
- [T0] cut_budget_ms 2.0, cut_wait_frames 8, cuts_max 1536, cuts_all_max 12000, skins_max 6000, inbs_max 4096, key_memo_max 1024.
- [T2][taste] Past the budget an in-between falls back to its key (keys-only motion while cold) rather than freezing.

## Perf
(tables below)

## Card 2
(below)

## Checks
(below)

## For the Duet
(below)
