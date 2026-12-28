# wt16-arenas (w95-catalogue-content, w99-unit-check, w94-place-calls)

## 1. w95-catalogue-content (?878/?885/?889)
Map tab Save -> `Content.user_dir(&"arena")` (user://content/arenas). `Catalogue.of(ArenaSetup)` reads Content.all so it lists.
Calls
- [T1] Old `user://arenas` drafts: read both (Content.dirs already had `legacy`), plus on saving an id, `Content.drop_legacy` removes the old copy so a map lists once (not a bulk one-time move: nothing touches files the player has not re-saved).
- [T1] `ArenaSetup.save_preset` (Arena screen fallback when `res://Arenas` is read-only) joins it: same store, same drop.
- Test: `worldforge_test.test_a_saved_map_goes_to_the_content_store_and_an_old_one_is_replaced` (mutation: no drop_legacy -> 2 fails).
- Help: worldforge.md line on Save.

## 2. w99-unit-check (?899)
Built: `Util/unit_build_check.sh [recipe]` runs `god build unit --recipe docs/recipes/unit-example.json --agent --to <scratch>` (headless, a real forge output) then `python3 Util/unit.py check --scenes <scratch>/Scenes`; exit 0 = built and clean, scratch removed. `unit.py check` gained `--scenes DIR` (default Scenes/).
Found: `unit.py check` keyed its bio rules (faction/look/bio, behaviour, appearance, temper, also, spec) on the text `Bio_` in the scene, the id hand-made scenes give their sub-resource; a forge writes `Resource_xxxx`, so every bio rule skipped forge output. Now keyed on the Bio.gd script ref (`BIO in text`) as well; no new problems on the project's scenes. Mutation: behaviour `zzz` in a built scene -> check fails (before the fix: ok).
Calls
- [T1] A shell tool in `Util/`, no GDScript test: a test cannot write `Scenes/` (the ?899 reason); the tool is the check.
- [T1] `--scenes` option on unit.py check, not a second tool: one rule set.
Propose (host-owned `.claude/skills/coordinate/verify.sh`, and `land.sh` likewise), after the `for t in skill ... help` loop:
```
[ -x Util/unit_build_check.sh ] && { Util/unit_build_check.sh > /dev/null 2>&1 && echo "unit build check ok" || { echo "unit build check FAILED"; Util/unit_build_check.sh 2>&1 | tail -5; }; }
```
(about 10 s: one headless godot run).

## 3. w94-place-calls (?881/?882)
Read: ?881 wanted `forge_place` from the paint cards through `Builder.placed()`; ?882 the Icon tab checked against the real `IconBuilder`.
Found
- Map and Set piece already call `placed()` per recorded verb. The tile and icon cards (PixelCanvas) fired `forge_place` themselves with their own copy of the throttle (`PLACE_GAP` 0.08, `_last_place`): two knobs, and a tile stroke and a map stroke did not share a gap. Now `PixelCanvas._commit` calls `Builder.placed()`; the copy is gone (`ForgeTuning.place_gap` is the one knob).
- Icon tab: a tab with no owner (nothing named, a Look, an Effect with no name) left the last owner's art up, drawable and Save-able under that owner; and a kind-less Save would index `Content.KINDS[&""]` (crash). New `IconBuilder.clear()` (no owner: blank canvas, Save off, note "Name it first"), called by `ForgeShell._open_tool` when `icon_owner()` is empty; `save()` is guarded on an empty kind.
- Fine as is: autosave timer flushes the draft when the tab is left; `embedded` hides Back and Pick; `publish_for` finds the tab by owner.
Calls
- [T1] One throttle (`Builder.placed`), PixelCanvas depends on Builder statically (no signal: the cue is a sound, not state).
- [T2][taste] Note text "Name it first" (short; nothing named is the usual cause).
Tests: `worldforge_test.test_every_paint_card_clicks_place_through_one_entry` (tile, icon, piece, map; mutation: PixelCanvas not calling placed -> 4 fails); `skillforge_test.test_the_icon_tab_draws_the_skills_icon` +2 checks (mutation: no `clear` -> fails). ui_check run after (6 captures; the 2 errors are the window size under macOS, not the change).
