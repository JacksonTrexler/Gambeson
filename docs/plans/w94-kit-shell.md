# w94-kit-shell: the forge shell and the kit's signals (2026-12-23)

Card `w94-kit-shell` of `docs/plans/forges.md` (3: Validation as signals, No instruction sentences, Expanded options, Sound, Tabs, Jump to a tool; 6.2 gate). Branch `w94-kit-shell`.

## Requirements and facts (dense)
- R13 one kit, tabs on a shared shell; Try it the one primary action. R14-R16 controller friendly: tabs by LB/RB, Select+LB/RB stays the section step.
- R18/R19 no instruction text: a problem is a mark on its field + a count, a word or two on hover/focus, never a sentence; status line = count + last action.
- R27/R28/R36 an expanded option is open in a debug build (or with the forge's key); a save with one off its default is Keyed (`Content.mark_keyed`, metadata only).
- R56/R58 buttons sound through UiFeel: the kit adds only its own moments (`forge_save/try/bad/good/place`), no button sound code.
- R62-R64 not touched (Tavern, PR 8 files). R70 `ForgeKeys` owns the keys; R71 `ContentCheck.problems(kind, res, path, others)` is the one rule set.
- Godot facts: a `class_name`d type whose subclass reaches an inner class of the base (`var start: StartButton` as `Builder.StartButton`) fails with "Could not resolve class Builder" when the subclass loads first: inner classes of a base are the wrong place for a type a field names (StartButton is its own file). A Builder typing `ForgeShell` while ForgeShell types `Builder` is a cycle: Builder holds `shell: Control`. `set_anchors_preset` on a child leaves it zero-sized: use `set_anchors_and_offsets_preset`. `Input.parse_input_event` does not press a pad button for `Input.is_joy_button_pressed`: UiFeel has `select_down` for a test. `static var` order is free in GDScript.
- Starting suite (e1dff886): see Suite below.

## Files
`Scripts/Builders/ForgeShell.gd`, `StartButton.gd` (new); `Builder.gd`, `Form.gd`, `SkillBuilder.gd` (+ Unit/Scenario/UiBuilder: `check()`, `forge_id()`); `Scripts/Forge/Expanded.gd`; `Scripts/UiFeel.gd` (Select guard, `select_down`); `Scripts/ForgeTuning.gd` (`place_gap`); `Scripts/Forges/Crucible.gd` (recent row, `kinds` on three FORGES rows); `Cues/forge_*.tres`, `Assets/Audio/forge_*.wav`, `Util/sfx.py`; `Util/ui_check.gd` (state `forge_shell`, `crucible` seeds a draft in `user://forge_uicheck`); `Assets/content/known_tags.json` (regenerated); `Tests/forge_shell_test.gd`, `Tests/forge_shell.tscn`, `Tests/probe_builder.gd`, `Tests/probe_thing.gd`; `Tests/builders_test.gd` (3 lines, below).

## Calls
- [T1] `Builder.check() -> Array[ContentCheck.Problem]` is the one list; `problems()` stays a `PackedStringArray` of the *bad* words (what Try it waits on), so callers and tests keep their shape. A builder names its rules by `check_kind()` ("skill"; "" = only a name is wanted) and adds its own in `check()`. Warns mark and count in the status line, never block.
- [T1] Badges count bad only ("Try it (2)"). Status line: `N bad  M warn  <last action>`. A problem whose prop has no form row (the name, `icon`) marks the name box or shows only in the count.
- [T1] Save needs only a name (a draft may be unfinished, R17 drafts never lost); Add to game and Try it wait on bad. *Was: Save refused while any problem.*
- [T1] SkillBuilder: the old `_clash` / `_names` (shipped names) are ContentCheck's `name taken`; a copy of a shipped skill may keep its name (`_came_from`), as before. `others()` = player skills' names (`Content.all`).
- [T1] Skill expanded props = `scaling`, `no_density` (knobs and the density waiver). The hand price (ap/cost) stays open: the blank builder needs them and the cost profile field arrives with w95-skillforge; `ai` is not in the form.
- [T1] A blank skill with only a name now reads `density unfit` (bad) because it has no effect (`SkillTerms.density_why`: no rank impact): Try it waits until it does something. That is w94-validators' rule, not this card's; shown here because it is the first thing a new player sees.
- [T1] Keyed is sticky: `_keyed()` only marks, never unmarks; the defaults compared are `defaults()` = `blank()` (SkillBuilder keeps `_came_from` across it). Start from a shipped skill that already has `scaling` set marks a copy Keyed; that is the rule as written (R27).
- [T1] `forge_id()` = the shell's `forge` export when named, else the builder's own (`skillforge`, `worldforge`, `soulforge`); `Expanded.open(forge)` reads `Expanded.debug` (injectable) then `owns(forge)` (stub for w96-keys).
- [T1] No `Tuning/feedback.tres` rows: `Feedback.fire` finds `Cues/<name>.tres` by name, so the file is the mapping (the card's "mapped in feedback.tres" has nothing to map).
- [T1] A Form field's jump buttons come from `Form.TOOLS` by field class (`Cue` -> "Lab", `Texture2D` -> "Icon") and `opts.jumps`, which only a shell gives: a standalone builder has none. The shell's `tools()` offers `icon` only when `IconBuilder.gd` exists (ResourceLoader.exists), and mounts it as a tab when the forge doesn't list it; its Back returns to the field (`_away`). Untested against the real IconBuilder (w94-pixel in flight): its contract assumed = a `Builder` subclass.
- [T1] Start from is a `StartButton` (a Button with OptionButton's calls: `item_count`, `get_item_text`, `select`, `item_selected`) that opens the Picker, so no test or builder call changed; the Picker's recents are kept under scope `Start`.
- [T1] In a shell one builder (the first) makes the top and bottom bars; the rest `share()` them; every handler goes through `me()` (the tab up). Hidden tabs ignore keys (`is_visible_in_tree`) and don't touch the bars (`_live()`).
- [T1] The Sound Lab is hosted over the forge as the Crucible hosts it (the forge column hidden, a Back button, `closed`); the work is flushed first.
- [T1] Recent drafts are scanned in `Crucible.recent_drafts()` (the Drafts file is w94-wire's): the autosave folder and every `Catalogue.DRAFTS/<kind>s`, newest by file time, kinds from the FORGES rows' new `kinds`. A saved draft resumed is copied over the autosave (the old one `Drafts.retire`d to `.prev`), so the builder opens on it as "Start from: Draft".
- [T2][taste] Marks are "!" (bad, red) and "?" (warn, amber), the word beside it while the row has the focus and as its tooltip; the lock is the Crucible's drawn padlock (`Crucible.draw_glyph`), gold when open, muted when shut.
- [T2][taste] Cues: save = two rising notes, try = a sweep into a ring, bad = one soft low dip (quieter than `ui_error`, which a refused press already plays), good = a rising ding, place = a tiny tick; same root and sine body as the ui_* family.
- [T2] "Add to game (3)", "Save (3)" show the same bad count; Save stays enabled with a name.
- [T0] `ForgeTuning.place_gap` 0.07 s.
- [T2] Existing tests that encode the old words: `Tests/builders_test.gd` 3 lines (`no name`, `name taken`, `two sides` for "Needs a name", "Strike is taken", "Needs two sides"). The file is w94-wire's; the lines are the only touch.
- [T2] `Tests/forge_shell.tscn` is the test forge scene (probe + skill tabs); no real forge scene was made (w95).

## As built
- `Form`: `mark(prop, level, word)`, `clear_marks()`, `marked()`, `show_word`; options `expanded`, `unlocked`, `jumps`; signal `jump`; `freeze()`; `Form.Lock`.
- `Builder`: `check()`, `problems()`, `check_kind()/check_path()/others()`, `expanded()`, `forge_id()`, `defaults()`, `_judge()` (marks, badges, sounds, status), `_keyed()`, `me()`, `make_bars()`, `share()`, `present()`, `open_starts()`, `placed()` (throttled forge_place for the paint cards), `_jump()`.
- `ForgeShell`: `forge`, `builders`, `back_scene`, `play_scene`; `tabs`, `pages` (made on first show), `current`, `donor`, `lend()`, `select()`, `page()`, `jump()`, `close_lab()`, `back()`, `tools()`, `icon_tab()`.
- `Expanded.open(forge)`, `Expanded.debug`, `Expanded.owns(forge)` (stub).
- `UiFeel`: `select_held(e)`; a shoulder press with Select held is not a tab switch.
- `Crucible`: `recent_drafts()`, `draft_name()`, `list_recent()`, `resume()`, the `Recent` VBox under the tiles.

## Mutation spot-checks (each failed the named test, reverted)
Try it left enabled (marks/count test); gate always open (release test); `_keyed()` not called in `_save` (Keyed test); Select guard removed (tabs test); `_return` not selecting the tab (jump test); six drafts (recent test); `forge_bad` not fired (marks test).

## Shots
`wt-w94-base/.ui-check/before` (skill, unit, scenario builder, crucible at 8 sizes): `UI-CHECK 4 errors, 426 warnings, 8 notes`. `.ui-check/after` (the same plus `forge_shell`): `5 errors, 586 warnings, 16 notes`; the errors are the OS giving 1170x2104 at portrait (one per state, same as before), the extra warnings are the new `forge_shell` state (164 findings, the builder's own classes: tap-small, text-small) and +1 a builder state (the Start from button) and +2 crucible (the recent button at portrait, same class). `after2` is forge_shell alone after the anchors fix: `1 errors, 155 warnings, 8 notes`. Looked at wide and portrait of forge_shell and crucible, wide of skill_builder before and after: the tab strip over one top bar, the red `!` beside the name, `Save (n)`, `Try it (n)`, `3 bad  1 warn` in the status line, Start from as a plain button, the recent button under the tiles.

## Suite
Start (e1dff886) 16406 checks, 0 failed (1636 tests). End 16435+ checks (1642 tests), 0 failed after the builders_test line fix (the full run before it had that one failure: a blank skill also reads `density unfit`). `skill.py check`, `sfx.py check`, `help.py check` ok; launch log only the known 'resources still in use'.

## Undone
- The real forge scenes (w95), key ownership (w96), `docs/help` page for the kit's marks and tabs, `forge_place` calls from the paint cards (`Builder.placed()` is the entry), the Icon tab against the real `IconBuilder` (w94-pixel).
- Hand price as an expanded prop (waits on the cost profile).
