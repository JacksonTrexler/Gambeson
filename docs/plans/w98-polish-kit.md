# w98-polish-kit

Hard requirements (docs/plans/forges-requirements.md): R30 (a name an AI makes keeps ` ??`), R27/R28 (Keyed measured against origin), R23/R17 (drafts never lost), R4 (Skillforge icon editor), R31 (tool checks).

## Facts
- Forge tests leaked ForgeShell on /root (allforge, skillforge, forge_editor); added under `b.get_parent()` the test scene frees.
- `Builder.blank()` (via `_replays_to`) resets `_came_from`/`_origin`, so the resume ref is restored after it.
- IconBuilder.source is true headless: a test must set it false or it writes res://Icons/Skills.
- Item 5: `godot -s Util/terms.gd` with a missing or stale `.godot/global_script_class_cache.cfg` fails to parse ("Could not find type Skill") and prints no `Skills/` lines, so skill.py check read nothing (silent ok, or a half-read run). Fixed: `terms()` in Util/skill.py runs `--import` once on a Parse Error and retries. Not reproduced exactly as a template-copied cache (stale, not missing); missing cache confirmed.

## Calls
- [T1] Item/SetPiece/Terrain adopt keep a literal ` ??`; set_item_name takes the typed name as is. Item's `_came_from` is the bare name, compared bare, so removing the ?? is not "name taken".
- [T1] Resume ref = `<kind>.ref.json` beside the autosave ({from, came}); Builder gets `draft_ref()`/`resume_ref()` hooks (3 small edits in Builder.gd).
- [T1] Add to game/publish saves the Icon tab's art when it holds this skill, else a placeholder if no file (publish() too).
- [T0] tres.py FLOATS drops strike_ap, keeps blast.

## Done / mutations
All four items + 5. Tests: allforge `adopting_keeps_an_ais_mark...` (3 rows), skillforge `a_resumed_copy_remembers_its_origin`, icon check in `a_composed_skill...` (rewritten: publish now writes an icon). Mutations: Terrain strip restored -> fails; SkillBuilder resume_ref removed -> fails; tab.save() removed -> fails.
Suite 16837 -> 16847 checks, 0 failed (1687 -> 1689 tests).

## Undone
- ItemBuilder has its own placeholder-icon write, not the Icon-tab save.
- forge_editor_test's Try-it test fails when run alone in a subset (passes in the full run; pre-existing).
