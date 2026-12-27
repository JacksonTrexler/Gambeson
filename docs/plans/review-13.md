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
  then each job that should still fit (the jobs' running mean); while a drawing has waited `cut_wait_frames`, only such a one goes (no
  unit starves behind the others' new drawings). Waiting: an in-between shows its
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
- [T0] cut_budget_ms 3.0, cut_wait_frames 8, cuts_max 1536, cuts_all_max 12000, skins_max 6000, inbs_max 4096, key_memo_max 1024.
- [T2][taste] Past the budget an in-between falls back to its key (keys-only motion while cold) rather than freezing.

## Perf (M3, headless, foreground, S/review13/perf.sh: base = 2b7a8489 (the merges) in S/wt-r13-base, run beside after in one window;
## the sibling builder's suite was running too, so absolute numbers are loaded; 20 s runs; ms/frame avg / p95)
| case | build | first 3 s | last 4 s | late (last 4 s) |
|---|---|---|---|---|
| 20 warm (no wounds/emotes) | base | 16.6 / 28.1 | 0.87 / 1.22 | - |
| | after, budget 3 ms | 5.3 / 8.0 | 2.02 / 4.82 (still warming) | 0.5 % |
| | after, no budget | 12.7 / 21.8 | 0.85 / 1.23 | - |
| 20 wounds + emotes | base | 20.9 / 33.0 | 19.1 / 41.9 | - |
| | after, budget 3 ms | 5.3 / 8.7 | 3.04 / 4.67 | 80 % |
| | after, no budget | 15.5 / 24.8 | 12.5 / 20.4 | - |
| 40 warm | base | 32.2 / 55.2 | 1.98 / 2.63 | - |
| | after, budget 3 ms | 7.1 / 10.6 | 4.16 / 7.62 (warming) | 30 % |
| | after, no budget | 24.3 / 36.6 | 1.82 / 2.38 | - |
| 40 wounds + emotes | base | 39.4 / 57.1 | 65.0 / 91.2 (cache thrash) | - |
| | after, budget 3 ms | 7.4 / 11.0 | 3.55 / 5.11 | 90 % |
| | after, no budget | 31.1 / 43.3 | 25.3 / 46.9 | - |
- "late": unit-frames whose wanted drawing waits (an in-between waiting shows its key: keys-only motion; a key waiting keeps the last
  drawing). Under the driver's constant emotes every unit wants ~10 new bodies a second: 20 units need ~5 cuts a frame, the budget
  draws ~2. The frame time is met by drawing late, not by drawing less work per pose; per pose the work fell ~30 % (2.2 -> ~1.6 ms).
- In-between bench (S/review11/bench.gd with memo): 1.65 -> 0.99 ms.
- Budget-off numbers are the solver and cache work alone (pixels and timing exactly review-11's).

## Card 2 as built (Bioforge, the rest of review-12's not-done)
- BioDoc `species`, `build` (dirty "body"), `outs` (file actions), `doll()` (the screen's body and the CLI's exports wear the same doll),
  `apply_body`, `fig()`, `anim_save()` (shared by Save animation and the CLI).
- BioOps verbs: `species <name|own>`, `body <key> <value>` (FolkBuildUi.KEYS and ranges; the default drops the key; key = 1 compacts per key),
  `save frame|anim`, `export anim [animation]|sheet`. File verbs change no doc and record no event (as effect/emote): they go to
  `doc.outs`; the screen does them in `_flush` (`_file`), the CLI in `Bioforge.write_outs` (anim_path, write_animation, sheet_path: the
  same writers and paths as the buttons). `--to dir` puts all of it under dir (sheets too; else user://exports). The figure verb resets
  species and build (a new look, as picking one made a new doll).
- FolkBuildUi pickers take an optional `say` (Bioforge passes its verbs; the Tavern still writes its doll).
- Buttons Save frame, Save animation, Export animation, Export sheet say their lines.
- Tests: table rows `species <2nd>`, `body arm_w 1`, `body leg_len 1.2` (control vs line: same doc, doll fig and pixels, one event, undo,
  redo); `test_file_lines` (export anim <name> no event + nearest words; the button says the same; the CLI lines write three files under
  the dir). Mutation: build boxes without say -> 2 rows fail.
- Calls: [T1] save/export are verbs but not edits (no event, not in the session recipe: replaying a recipe never re-exports unasked).
  [T1] verb name `body` for the build keys (`build` is taken: build from idioms). [T1] "save frame" in the CLI is its edits already.
- CLI tried: `god build bioforge --say "export anim attack" --say "export sheet" --to S/review13/cli` wrote steady_attack.tres and the sheet.

## Checks
- Identity dump equal to the merge's after every Card 1 step (4992 cuts, in-betweens, layers, joints).
- Tool checks uv, rig, folk, parts, folk_grip, folk_tables, folk_cleric, folk_tome: 0 errors; tile ok; skill ok (known_tags.json refreshed).
- folk_qa: gate 0 new (3025 errors baseline); --godot 0 RUNTIME_DIFF; selftest 34/34.
- Regenerate twice (S/review10/regen.sh) and FOLK_JITTER +-1e-12 bake+compose: git clean.
- Full suite: 19408 checks, 0 failed (1915 tests); `reverse folk` 1912 checks, 0 failed; launch log: only the known resources line.

## For the Duet
- The budget trades lateness for frame time: under constant emotes most unit-frames wait (80 % at 20 units). Real fights emote less
  than the driver; if late drawings show, raise cut_budget_ms (Tuning/folk_live.tres) or make cuts cheaper: per pose the cost is now
  material tags ~0.5 ms (FolkMaterials.apply + its composite/diff), dressed bones ~0.35, shading ~0.27, off hand ~0.2.
- Next wins (not done): a cut's material pass and shading on the bones that changed only (the bone cache's keys say which); wounds as
  overlays where no material tag or shading reads them; the FolkLive knobs per platform (the target is ~4x slower: 3 ms here is ~12 ms there,
  so the target wants ~0.75 ms, one cut a frame).
- The warm-up of a fight of distinct looks now takes longer (40 looks: >20 s to finish warming) but never spikes: a prewarm of each
  look's idle/walk keys at load (sliced) would shorten it.
- docs/folk/tree.md wants the cache and budget (FolkLive), the in-between memo; docs/folk/bioforge (or forges docs) the new verbs.
- Folk units play on the live tree by default (FolkRuntime.live), so the budget is on in battles; the suite sets it to 0 (Tests/run.gd).
