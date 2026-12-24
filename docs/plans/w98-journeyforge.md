# w98-journeyforge: Journeyforge v1 (forges.md 6 Journeyforge row, 7; L6 UI)

Branch `w98-journeyforge` from d05c2fb6. Start suite: 16770 checks, 1 failed (1676 tests; skills_test brood gist lint, pre-existing on main).

## Requirements and facts (dense)
- R7 journeys = campaigns / ways to play; new win/loss rules are D3 (default not yet): a step is won by its own objectives, `Battle.objectives` untouched.
- R9/R29 saves through Content: `user://content/journeys` (kind `journey`, already in Content.KINDS) in a game, `res://Journeys/` from source; scenarios to `user://content/scenarios` / `res://Scenarios`.
- R13 one ForgeShell, tabs Journey + Scenario, Try it the one primary action. R18 objectives are goal words; no instruction text in the forge. R19 problems are marks + counts.
- R20-R25 each step change is one ForgeLog event via `Form.atom` ("Step": "Museum", "Move step", "Remove step"; Scenario tab "Scene"); recipe replays on blank.
- R27/R36 start level past 1 is the expanded option (forges.md 6.2 list): `expanded() = [start_level]`.
- R66 Home.gd: one line in `venture()` (reached from the Venture on row's open callable `open_bench`).
- R69 Crucible row: kinds added; `back_scene` = hub (crucible_test.test_back covers it now the scene exists).
- Facts: ScenarioBuilder (Worldforge Map tab) already uses draft kind `scenario` -> Drafts autosave would collide: ScenarioTab's kind is `way`. `Catalogue.source_run()` is true in tests (editor binary): tests call `publish()`. Scenario.objective had no reader in game code.

## Built
- `Scripts/Journey.gd`: name, `steps: Array[Resource]` (Scenario | ArenaSetup | Dungeon), party_size, start_level, carry; `begin()`, static `active`/`step`, `next_or(fallback)`, `ready_step()`, `step_name/step_goal`.
- `Scripts/Builders/JourneyBuilder.gd` (Journey tab), `ScenarioTab.gd` (Scenario tab), `Scenes/Forges/journeyforge.tscn`.
- `Home.venture()`: `_go(Journey.next_or(next_scene), ...)`.
- Crucible FORGES Journeyforge row: `kinds = ["journey", "way"]` (scene path was right).
- `Scenarios/*.tres` objectives -> goal words: Custom battle; Defeat the Stellar Order; Last side standing; Win beyond a portal; Defeat every foe; Break the army, escape.
- `docs/help/journeyforge.md` + one index line. `Util/ui_check.gd` states `journeyforge`, `journeyforge_scenario`.

## Calls
- [T1] A step is a Scenario, an ArenaSetup or a Dungeon (`Array[Resource]`): "arena preset" and "map" are both ArenaSetups (Worldforge maps are ArenaSetups with painted ground); a hand-made map scene goes in as a Scenario (Scenario tab, Put in journey). No new Scenario field.
- [T1] Venture on is not gated on winning (D3 default: no new rules); after the last step the journey ends and Venture on falls back to `Home.next_scene`.
- [T1] Active journey is a static (`Journey.active`, `Journey.step`), not saved: a restart drops it. Persisting it is the Save file's, left.
- [T1] start_level is a floor on `Game.level` at begin (lifts, never lowers); party_size cuts `Game.party` at begin; carry is appended to a copy of each arena step's modifiers (map scenes have no modifier seam without Battle edits).
- [T1] Try it plays a deep copy, sets the starter out when there is a hero, and comes back to the forge through `Builder._menu_back` (as `play()`).
- [T1] ScenarioTab draft kind `way` (collision above); Crucible kinds `["journey", "way"]`.
- [T1] Objective rule: a warn "too wordy" past `GOAL_WORDS` (T0 5) words or ending in "."; "no goal" warn when empty; "nothing to play" bad. Scenario tab name rule: "name taken" against Scenario.all() unless copied from it.
- [T1] `Scenario.gd` objective comment rewritten (it is the form row's tooltip): one line outside my list.
- [T2][taste] Words: tabs "Journey", "Scenario"; "Steps", "+ Step", "Up", "Down", "x", "Party", "Start level", "Carried", "Plays", "Scene", "Put in journey"; Arena objective "Custom battle". No ` ??` names (all plain words or the user's).
- [T0] `ScenarioTab.GOAL_WORDS` 5.

## Tests (`Tests/journeyforge_test.gd`, 4 tests, 25 checks)
two-step journey (Try it plays step 1, Venture on step 2 with carry on a copy, then falls back; events; undo); recipe replay + publish + Start from + start-level gate; Scenario tab (marks, goal words incl. shipped, Put in journey, publish joins Scenario.all); hub row + back.
Mutations (each failed, reverted): Home without next_or (2 fails); carry not appended (1); steps change not recorded (recipe 2 + crash); row kinds dropped (hub); Bedlam objective back to a sentence (shipped check); period rule off (short sentence check, added after it survived).

## Shots
`.ui-check/after` (local): `UI-CHECK 2 errors, 135 warnings, 0 notes in 16 captures` (8 sizes x 2 states). Errors = the OS giving 1170x2104 at portrait (every forge). Warnings tap-small/text-small at landscape/portrait, the kit's classes as every forge. Looked at wide, portrait, sheet: tabs, steps rows with Up/Down/x, + Step, Journey card with the lock on Start level, preview with goals; Scenario tab with Plays/Scene, Put in journey.

## Suite
Start 16770 checks, 1 failed (1676 tests; brood lint). End 16798 checks, 0 failed (1680 tests); one earlier full run had ideas_test budget (timing) fail, passed alone and on rerun. skill.py check ok (known_tags regenerated), help.py check ok, launch log only "11 resources still in use".

## Undone
- No saved active journey; no journey picker on Home (Try it sets the active one); no win gate between steps (D3).
- Map scenes not offered directly in + Step (via the Scenario tab only). No shipped `Journeys/*.tres`.
