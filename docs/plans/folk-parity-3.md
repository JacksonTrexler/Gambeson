# folk-parity-3: the Python baker and the Godot runtime draw the same pixels

Branch `folk-parity-3` (from origin/folk-review-fixes-2 @ 827e8e4c), for the Duet session (not main).

## Facts (one line each)
- Start: `folk_qa.py check --godot` RUNTIME_DIFF 480 frames, all casts (invoke_blast/raise/coalesce, _charged/_held) on heavy and nimble.
- Poses agree: GD `UvFolk.pose_of` == Python `folk_body.posed(full(armed(anims)))` key for key; Python `folk.frame` on that pose == GD `sub_image` pixel for pixel.
- So the drift was in folk_qa's own arming: `render` patched `folk.anims = armed(an0(style))`, but `folk.anims` recurses for a `like` style (heavy, nimble are `like` steady), so the base was armed too: tweaks applied twice (the `onehand` tweak's al/ar swap undone, energy at the other hand). steady (no `like`) was right.
- The game (GDScript) was right; folk_qa's imitation was the buggy side.
- Weapon sets (`armed`: FolkCompose.tweaked then weapon_sets' frames/arms) were GDScript-only in the baker; only folk_qa imitated them.

## As built
- `Util/folk.py`: `armed(A, wset)` (port of UvFolk.armed, beside compose); `compose` iterates `armed(anims(style), folk_compose.weapon_set(fig))`.
- `addons/paperdoll/uv_folk.gd` `compose`: `armed(anims(style), weapon_set(fig))` (so `folk_test.test_dressed_matches_python` holds on armed strips).
- `Util/folk_qa.py`: its `armed` and the `folk.anims` patch removed; `render` just records `folk.compose` (one implementation).
- `Util/folk_compose.py` `weapon_set`: `"folk_set" in side` as UvFolk's `info.has("folk_set")` (no sidecar has one today).
- Rebaked: `folk.py bake` (body strips unchanged), `folk.py compose Assets/uv/folk/figures/*.json` (9 figure strips change: armed casts and the staff's arms).

## Calls
- [T1] Reference side: the game (GDScript) for cast poses; the defect was the QA harness's double arming through `like`, not folk.py or uv_folk.gd.
- [T1] Arming lives in `folk.compose` (baked figure strips now show what the game plays), so `UvFolk.compose` arms too; not QA-only.
- [T1] `UvFolk.frames()` never applies a spec's baked `fx`: intended. A figure's `fx` bakes sample live effects into its review strip (compose); in play, live effects are laid on at play time (`sub_image(..., fx)` from the doll/HUD). folk_qa keeps comparing runtime frames without fx.
- [T2] No new parity test: `folk_test.test_dressed_matches_python` covers the armed seam (every figure with a weapon, e-robe's staff included). Mutation: GD compose unarmed -> 9 of 11 checks fail; restored -> 0. The `like` double-arm is guarded by `check --godot` RUNTIME_DIFF.

## Results
- RUNTIME_DIFF 480 -> 0.
- folk rig bioforge unit tavern: 1096 checks, 0 failed. folk_qa selftest 33 of 33.
- Full suite: 17908 checks, 0 failed (1775 tests) (start 17908, 0 failed). uv/rig/folk check 0 errors; skill.py check ok (its known_tags "stale" lint predates this branch: no tags touched).
- `folk_qa.py baseline` rewritten (2161 errors, 5571 warnings, 38 figures); `check --gate` 0 new. `check --godot`: no RUNTIME_DIFF (2982 -> 2021 errors; the rest are the label-free checks on runtime frames, not parity).
- Launch log: no ERROR beyond "resources still in use".

## Next / undone
- None for parity. folk_qa still runs `FolkIdiom.with_routines` animations only through `render(..., routines=True)`; runtime-only anims (with_routines names) are not RUNTIME_DIFF-compared unless Python has them.
