# w63-duelist-rig: the duelist as the full rig sample

Card: S/briefs/w63-duelist-rig.md. Answers: docs/agents/answers-2026-12-14.md (no facings; more emotes/actions; berserker buff = roar).

## Calls
- **Cell overflow (backlog w62):** tune the frames, no overhang margin. The cell is the tile and the texture; a margin would mean bigger textures and an offset on every Unit sprite. The swing is now an overhead chop (wind-up `nw` behind the head, `ne` over it, `se` down the right side). `prefab_test.test_frames_stay_in_the_cell` and `parts.py anims` fail a spill.
- **Blade diagonals (Q6):** `weapons.json` class field `drawn` (blade, dagger: `["ne"]`): extra orientations every weapon of the class draws; nw/se/sw are flips of it (`PartOps.orient_source`, any drawn orientation in a part's `poses` is a base). Missing one: runtime falls back to the nearest; `parts.py check` errors. Drawn: `Assets/parts-sample/duelist-sword-ne-ai.png`.
- **Head poses:** `head: {pose, face, d}`; a head/hair/helmet draws `back`, `down`, `mouth_open`, `back-mouth_open` in `.tres` `poses` (PNG sidecar `pose: <name>`, no .tres). Lookup pose-face, pose, face, rest (`PartOps.pose_key`); undrawn pose = rest moved by `anims.json head_poses` d (back -1, down +1). The duelist's head is hidden by its full helm, so the helm carries the poses; the mouth is 2x2 black (eye material, as the slits) plus a jaw row.
- **Emotes chosen:** roar, alert (startle hop), defeated (kneel/slump, held), taunt (chin up, sword across shoulders, beckon; loops), laugh (head back, mouth flaps, bob; loops). Spec section 6 lists frames.
- **Tag map:** `anims.json actions.rules` (first match; words = tag/kind/posture via `Skill.fits`, `role:<id>`, `!word`), fallback `cast`. Rules: rage→roar (no skill has `rage` yet; the card's example), role:berserker + !offensive→roar (Second Wind, Rally, Bulwark, Enmity), jump→alert (Hop), gossip→laugh (Tea Talk), unease→taunt (Torment), offensive→attacking. Lookup `DollLook.action(u, skill)` (the glue file), called in `Battle._done_casting` where `attacking` was. `Unit.animate` plays an unknown state by name, else `attacking`, so cut-sheet units behave exactly as before; `PrefabDoll.frames()` adds every animation by its own name.
- **Fallback = cast** means a doll unit's heals and buffs now cast instead of striking (card's call); cut-sheet units unchanged.
- **Inspector preview:** `PrefabDoll.preview` (enum of its animations, editor-only, not saved): the plugin plays it at its fps; empty shows the whole sheet.
- Not done: `fx` frames (roar's optional fx), `fwd` arm poses, tuning heavy/polearm/bow/unarmed (no parts). `.claude/skills/new-sprite-part` step 4 still says "a weapon is one drawing": needs a line on class `drawn` orientations and head poses (I may not edit `.claude/`).

## Tests
- `prefab_test`: test_frames_stay_in_the_cell (mutation: wind-up back to nnw → fails), orient_source lines in test_orientations_* (mutation: only rest as base → fails), test_head_poses_fall_back_to_the_rest_drawing (mutations: no combo key / no fallback offset → fail), test_skill_tags_pick_the_action (mutations: fallback forced / negation broken → fail; the Unit.animate attacking fallback isn't distinguishable on villagers, whose frames lack attacking too).
- `parts.py check` drawn-pose rule: mutation (pose renamed in .tres) → error.

## Done
All six items. Sheet `docs/sprite-ref/duelist-anims.png`, GIFs `docs/sprite-ref/duelist-anims/*.gif` (`python3 Util/parts.py anims res://Dolls/prefab_duelist.tres docs/sprite-ref/duelist-anims.png --gifs docs/sprite-ref/duelist-anims`).
