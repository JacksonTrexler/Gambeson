# review-12: Bioforge on verbs

Branch `review-12` off folk-demo 4b67fcdc, main 3fa28bbd merged (clean; known_tags.json regenerated).

## Hard requirements / facts
- The user, 2026-12-27: "continue work on ... bioforge enhancemnts"; agents and humans use the same hooks "under same though process".
- One layer: every Bioforge control, a typed line, a recipe and an agent go through `BioOps` (extends `Ops`): same gates, events, undo.
- A drag or a paint stroke is ONE ForgeLog event (its final line), not one per mouse move.
- `god build bioforge --say ... [--to dir]`, `god bioforge words [verb]`, `--recipe`: replays into `Assets/rigs/folk.d/50-bioforge.json` as Save does (`BioDoc.anim_edit`, shared with `save_frame`).
- Stay out of FolkTreeDemo.gd, the folk solver, Scripts/Tiles, Assets/tiles, Effects. addons/paperdoll untouched.

## Built
- `Scripts/Forge/BioDoc.gd`: what Bioforge edits, apart from the screen. Paths: `view` ({style, wset, anim, figure, poses, frame_k} set as one: an undo puts the old frames back with the old animation), `frame_k`, `pose:<k>:<joint>`, `px:<x>:<y>`, `modifiers`, `material_tags`, `wind`, `slot`, `piece`. `edited` keeps every animation's frames as last left (switching away and back keeps unsaved edits); `edits()` = the rig edit for every frame differing from the rig. `dirty` batches the screen's refresh.
- `Scripts/Forge/BioOps.gd` verbs: style, weapon, anim, figure, frame, angle (absolute), bend/turn (relative), nudge (several joints), eyes, mouth, nose, hair, tags, build (idioms), modifier, material, wind, effect, emote (transient: no event), paint, erase, piece. Adjectives relaxed / alert / heavy via `expand()` -> one `nudge` (MOODS table). `begin()` / `end(line)`: live, unrecorded changes, then one event.
- `Scripts/Bioforge.gd`: style/wset/anim/frame_k/poses/paint_img forward to the doc; `say(line)` is every control's way in; `undo()`/`redo()` on ForgeLog (old image undo stack gone); Ctrl+Z / Ctrl+Shift+Z anywhere; Undo/Redo buttons on both tabs; Play previews frames without changing the frame edited; Save frame also writes the session's recipe to `user://builders/bioforge.recipe.json`.
- `BioforgeFace.gd`: eyes/mouth/nose pickers and emote buttons say lines. `BioforgeBody.gd`: tags and Build from idioms say lines.
- `Util/recipe.gd` kind `bioforge` (`_bio`), `Util/god` (`god bioforge words`, `god build bioforge` opens the scene without --say), `docs/recipes/bioforge-example.json`.

## Calls
- [T1] A joint word names the bone that turns at it: `knee_l` = the shin, `elbow_l` = the forearm, `hip_l` = thigh, `shoulder_l` = upper arm ("bend the knee"). The drag handles keep their own mapping (handle at the knee turns the thigh) but always say bone names (`angle leg_l_thigh 23.5`), so nothing is ambiguous in a recipe.
- [T1] Frame, animation, pose and paint verbs are `each` (every line kept in the recipe, in order): pose verbs act on the frame shown, so compacting `frame` lines would replay bends onto the wrong frame.
- [T1] Paint lines carry their brush (`paint torso armor base 6,3 7,3`): a recipe replays without hidden brush state; slot/material/tone pickers stay screen state.
- [T1] One history for both tabs: Undo on the Paint tab can take back a bend (was paint-only).
- [T1] Live effects and emotes are verbs that record nothing (Ops: a verb that changes nothing records nothing).
- [T1] Build from idioms is the `build` verb (name, idiom steps); "Save animation" and Export stay file actions, not verbs.
- [T0] MOODS offsets (degrees): relaxed, alert, heavy in BioOps.MOODS.
- [T0] Typed angles held in the spin box fold into one undo step (ForgeLog.fold_last, merge_ms).
- [T1] The CLI writes every changed frame of every animation the lines opened, and a painted piece (`piece <id>`, default "painted") if any texel was painted; nothing changed = exit 1.
- [T2][taste] Undo/Redo as a row of two small buttons above Save frame; on Paint, a row replacing the lone Undo.
- Fixes found on the way: Bioforge kept a frame's missing lean/turn/x/air from the frame before (now 0, as the game reads it); frame tag strengths used `%.2g`, which Godot's `%` lacks (printed format errors); the old material-tag tick dropped the painting from the preview (the doll re-set cleared it; now repainted).

## Not done
- Species and build boxes (FolkBuildUi) are not verbs yet: they edit the doll directly, outside the history.
- Save animation / Export animation / Export sheet / Copy pose stay buttons (file outputs).

## Tests
- `Tests/bioforge_test.gd::test_controls_and_lines_are_one` (table): 13 rows, each control vs its line on two Bioforges -> same view, overlay (`edits()`), pixels, body pose; one event; undo restores; redo matches. Drag of 5 moves = 1 event; stroke = 1 event, texels outside the slot dropped; the session's recipe replays to the same overlay and pixels headless; bad words (`anim wlk`, `bnd`, `kne_l`) change nothing and offer near words; adjectives = one nudge.
- `Tests/forge_editor_test.gd` every-example test includes `bioforge`.
- Mutation spot-checks (each failed the test, reverted): no `ops.begin()` on drag; view setter not restoring poses; anim refusal without near; hair picker setting the body directly.
