# ws3-starter: Starter tab, Starter.begin, `starter` recipe kind (card in docs/plans/soulforge-2.md 3, wave 3; R6, R62, R79)

User, 2026-12-27: "soulforge is high priority"; "agents should be able to use similarly to humans". R6 "existing unit creator is rolled into soulforge".

## Hard requirements / facts
- Begin from the Starter tab gives Entry's Game (`starter/hero/outfit/level/xp/hearts/equipped/roster/party/stash`) for the same picks, plus the starter's figure and temper in `roster[0]` (Unit.to_dict keys `figure`, `bio`).
- Every control calls a StarterOps verb (side, class, name, level, species, figure, style, temper); stats have no row and no verb.
- A `starter` words recipe (`god build starter --say ...`) replays to the same Game as the tab.
- Entry keeps Continue, Party, Home, Settings; New game opens Soulforge on the Starter tab.
- Fact: Entry's lineup (sides, classes, default side/class/name) lives in entry.tscn exports (role.py wires new classes there): `Starter.lineup()` reads them, nothing run.
- Fact: a roster entry keeps only `figure` and `bio.kept()` (temper, also, prefers, favours) of a persona, so persona chips = temper.

## Files
new Scripts/Starter.gd, Scripts/Builders/StarterBuilder.gd, Scripts/Forge/SoulOps_starter.gd (`StarterOps`); Entry.gd (Play -> Starter.begin; New game), Scenes/Forges/soulforge.tscn (4th builder), Util/recipe.gd + god (kind starter), Util/ui_check.gd (`soulforge_starter`), Tests/soulforge_test.gd, Tests/save_test.gd, UnitBuilder.gd (one line in `_others`, see Calls).

## Calls
- [T1] StarterBuilder extends LookBuilder (chip helpers), is its own lead and history (`lead()` self, no draft, `_others()` empty): a starter is no draft of the Unit tab's unit. One line in `UnitBuilder._others` (`p.lead() == lead()`) so the Unit tab never hands its unit to it.
- [T1] `StarterOps extends SoulOps`: keeps name side class species body figure style build tint beard wear hair garb hold temper also level; `level` free 1..MAX_LEVEL (Entry's rule, writes unit.level); side and class limited to the lineup.
- [T1] Level is the unit's `level`; Begin = `Starter.begin(unit, unit.level)`. Class stats are not re-applied on a class change (a starter's stats are its class's; the preview shows name, class, level, figure).
- [T1] Name = the bar's name box, routed to the `name` verb (blank = lineup default, as Entry); one control, not two.
- [T1] Entry's form (Side/Class/Scenario/Name/Level/Play) stays as the quick start: Enter alone still starts the demo, and the scenario picker lives there (`Starter.scenario` carries it into Begin). New game: asks while a save exists, then erases and opens Soulforge on Starter; always visible now (was only with a save).
- [T1] `Starter.open(tree)`: instances soulforge, Back = Entry, builds the Unit tab first (Persona and Look find it), then selects Starter.
- [T1] Begin sits first in the preview (stays in view under a tall stage, portrait); Add to game hidden on this tab.
- [T3] ASK (default: keep): retire Entry's quick form so New game is the only way in? It rewrites 6 tests that call `e._play()` and drops Enter-starts-the-demo.
- [T0] none new.

## Tests
- `soulforge_test.test_the_starter_tab_begins_the_game_entry_played_and_a_words_recipe_begins_it_too`: oracle `_old_play` (Entry's old Play) vs the tab's chips, name box, level spin, Begin over 6 (class, side, level) rows (3+ classes x both sides); words recipe == tab picks incl. folk dwarf figure + temper; refusals (class mage, side nowhere, level 21, stat, learn); `Starter.open`.
- updated `prep_test.test_entry_prepares` (reads Starter.gd: Begin sets prep), `save_test.test_new_game` (New game stays visible after the clear).
- Mutations (failed, reverted): figure dropped from roster[0] -> fails; lineup filter on class removed -> "class mage is refused" fails.

## Done
- baseline (bf105745): 18702 checks, 0 failed (1835 tests).
- final (merged origin/main wt2-tileqa): 18752 checks, 0 failed (1836 tests); launch log clean; unit.py, skill.py check ok.
- ui_check entry + soulforge_starter, 8 sizes: only the known `window` errors (portrait), shots S/uic-ws3/{before,after,after2}; looked at wide/portrait; Begin moved up after the first look.
