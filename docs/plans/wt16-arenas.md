# wt16-arenas (w95-catalogue-content, w99-unit-check, w94-place-calls)

## 1. w95-catalogue-content (?878/?885/?889)
Map tab Save -> `Content.user_dir(&"arena")` (user://content/arenas). `Catalogue.of(ArenaSetup)` reads Content.all so it lists.
Calls
- [T1] Old `user://arenas` drafts: read both (Content.dirs already had `legacy`), plus on saving an id, `Content.drop_legacy` removes the old copy so a map lists once (not a bulk one-time move: nothing touches files the player has not re-saved).
- [T1] `ArenaSetup.save_preset` (Arena screen fallback when `res://Arenas` is read-only) joins it: same store, same drop.
- Test: `worldforge_test.test_a_saved_map_goes_to_the_content_store_and_an_old_one_is_replaced` (mutation: no drop_legacy -> 2 fails).
- Help: worldforge.md line on Save.
