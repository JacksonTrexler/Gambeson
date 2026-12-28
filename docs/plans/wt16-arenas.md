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
