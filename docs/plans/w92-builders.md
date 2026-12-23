# w92-builders: land PR #5 (builder screens + kit) to the bars

Goal: `claude/builders` (./gskill ./gunit ./gscenario ./gui, `Scripts/Builders/` Fields/Form/Catalogue/Builder, Arena.plan(), ArenaSetup presets, ScreenFit.design_size()) merged with main, reviewed against the forge bars (no slop, shortcuts, focus, UI check), landed clean as the forge kit's start.

## Done
- Merged `origin/main` (textually clean). Suite: main alone `16163 checks, 0 failed (1587 tests)`; merged `16189, 0 failed (1596)` (+26 = the PR's builders_test). Nothing the merge broke.
- Fixed: Ctrl/Cmd+S Save, Ctrl+Shift+S Add to game, Ctrl+Enter Try it (`Builder._shortcut_input`, in the buttons' tooltips); form and preview scrolls `follow_focus` (Tab/pad no longer walks a field out of view); caption sentence "A new map each battle: one of them" moved to the map's tooltip; status line "...: skill names are unique" cut to "X is taken (file)"; UI builder theme row labels shortened ("Font hover pressed color" -> "Hover pressed", cut at 58 px, now 74 px); Help page `docs/help/builders.md` (in index); `help.py gen` (main's `generated/checks.md` was stale: Guard ?? term).
- `Util/ui_check.gd`: four builder states (`skill_builder unit_builder scenario_builder ui_builder`), SubViewport pictures not walked (the UI builder's preview gave false covered/overlap), a disabled button judged by its own stylebox (false "Try it spills").
- Test: `builders_test.test_shortcuts` (Ctrl+S saves a draft, Ctrl+Enter tries it, bare S/Enter do nothing). Mutation: dropped the Ctrl check, the test failed on "S and Enter alone do nothing"; reverted.
- Final: `16195 checks, 0 failed (1597 tests)`. All Util `check`s ok; `skill.py check` ok; launch log only "11 resources still in use"; ./gskill ./gunit ./gscenario ./gui and the four scenes launch with no script errors.

## UI check (8 sizes x 4 builder states)
- before: `UI-CHECK 4 errors, 585 warnings, 24 notes -> .ui-check/before` ; after: `4 errors, 471 warnings, 8 notes -> .ui-check/after`.
- The 4 errors are one finding per state: portrait window capped by this Mac's screen (1170x2104, not 2532): capture not at size, not a game fault.
- Remaining warnings: tap-small and text-small at landscape/portrait (known, F292: 8 design px at 2x).
- Seen (looked at wide, four_three, landscape, ultrawide, portrait): UI builder at four_three: labels fit; scenario at landscape: no caption under the map; skill at ultrawide: form/preview/Try it laid out, Try it dimmed with "Needs a name" in red. UI check seen: UI builder preview texture is centred with a blank band above it (left: TextureRect has no top alignment); portrait unit builder preview is a third of the height, mostly empty.
- NOTE prose that remains: the skill preview's own description text (the skill's content, not menu copy) and the gallery's sample skill card.

## Calls
- [T1] Shortcuts are Ctrl/Cmd+S, +Shift+S, +Enter via `_shortcut_input` (not input-map actions: project.godot belongs to w92-ui-sound); pad shortcuts wait for actions.
- [T1] One Help page for all four builders (`builders.md`), listed after Terms.
- [T1] `ui_check.gd` changes are checker fixes (a threshold/walk reading), not game changes.
- [T1] Regenerated `docs/help/generated/checks.md` (stale on main; `help.py check` failed before my change).
- [T2][taste] Theme row labels drop "Font" and "color" (the card and the swatch say it).

## Gaps for the forge kit (not built)
- Undo/redo (Ctrl+Z/Y) over `Fields` edits: no history exists.
- Drafts never lost: Back (Esc) with unsaved edits silently drops them; no autosave, no restore-last-session, no "unsaved" mark.
- Search/filter: Start from, every Add dropdown (effects, behaviours, skills, sides) and the Ground toggles have no filter; the form has no field search; Start from is not grouped (draft / shipped / class).
- Pad: no pad button for Save / Try it / Add to game (needs input-map actions), no shoulder-button tab or section switching, no pad focus ring audit of the form.
- Sounds: no UI/Feedback cues on save, add, try, error, toggle (w92-ui-sound/sound-lab).
- GuideLink ("i") on each builder: it calls the `guide` group, which only the HUD joins; builders can't open Help.
- Skill form: ungrouped first card has no heading; effect/behaviour rows are a flat list, no reorder/duplicate/delete confirm.
- Preview: ui_builder texture not top-aligned; portrait preview third-height is mostly empty; no live "Try it" without leaving the screen.
- Unit builder: no per-slot skill picker with icons; appearance is a texture field (Soulforge: paperdoll parts).
- Tile / map / setpiece / item / icon / persona / campaign forges have no builder; `Catalogue` covers Skill, Role, ArenaSetup, units only.
- Validation: builders run their own `problems()`, not `skill.py`/`unit.py check` (Add to game still wants the tool check); no `??` policy for imported AI names beyond Skill.
- Editor mode: no `EditorPlugin` hosting the scenes; user:// vs res:// save rules are `Catalogue.source_run()` only.
- Checkboxes read as dark squares when off (no off-state outline); tap targets under 44 pt on touch sizes.
