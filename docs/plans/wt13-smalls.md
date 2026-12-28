# wt13-smalls
Four small queue cards, in order. Commit after each.

## Calls
- [T1] ws-party-ui-check (?933): state `party` (entry screen + `open_party()`, three roster members). Shot: scratchpad `shot_wt13-smalls/party-wide.png`.
- [T1] ui_check party result: 0 errors on the Soulforge button; 1 ERROR is portrait window (OS gave 2104 not 2532 high, host screen limit, not layout); WARNs are panel-wide tap-small/text-small on portrait/landscape (Outfit, checkboxes, Done too; existing Party design, not the new button).

## Done
1. party state.
2. w94-icon-reimport (?882): fixed at the reader, `Content.icon`: a res:// path whose PNG exists on disk (a source run) is read as Image/ImageTexture, else the imported load (a built game). Works headless and in-game; no editor hook. [T1] test `pixel_test.test_a_saved_res_icon_shows_without_import` (temp PNG under Icons/Skills, removed). Mutation (always `load`): fails; reverted.
3. w97-beard-tags (?892): seam, not picker. New verb `tag` (SoulOps_unit: list diff in `lines`, `plan` refuses `LookSeam.owns_tag` words, add or drop, with `locked`); Unit tab's `tags` row routed through it (`UnitBuilder.OPS`). [T1] owned = `beard` only (species ids stay free tags: real units carry them). [T2][taste] verb is `tag`, no `??` (plain word). Tests: 3 rows in `soulops_test.test_gates_hold_for_words`. Mutation (`owns_tag` false): 2 fail; reverted.
