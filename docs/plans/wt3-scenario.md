# wt3-scenario: Scenario tab through ScenarioOps (card in docs/plans/tileparts.md 4 wave 3; 2.7)

## Hard requirements and facts (first)
- The user: "players can use tiles to create their own setpieces, maps, scenarios, campaigns"; "agents should be able to use similarly to humans" (every control a verb call).
- Meets R18 (goal words, no instruction), R19/R20-R25 (verbs = titled events, undo, recipe lines), R80 (`god build scenario --say`), R81 (Journeyforge; no win gate: D3).
- Fact: `god build scenario` (no --say) already opened the Map builder GUI; with `--say`/`--recipe` it now builds a Scenario (ScenarioTab, kind "way"). `god scenario words [verb]` lists verbs.
- Fact: a Scenario plays an arena (`arena`, Scenario.path() = ARENA_MAP, `prepare()` hands it to Arena.chosen) or a scene; "painted map" = an ArenaSetup with `ground`.
- Fact: Journeyforge step = Scenario copy (put_in_journey); `Journey.begin()` -> `ready_step` -> `prepare()`.

## Files
new Scripts/Tiles/ScenarioOps.gd; Scripts/Builders/ScenarioTab.gd (verbs: Map picker, Sides card, goal row via ops/via, Objective marks card, Words box, name verb); Scripts/Scenario.gd (+marks); Util/recipe.gd (kind scenario, --to), Util/god (scenario words, header line); docs/help/journeyforge.md; Tests/journeyforge_test.gd (+2, 1 line changed).

## Calls
- [T1] `Scenario.marks: Array[Vector2i]` is the one field added: no existing field holds cells (ArenaSide.anchor is a side's, Locale rows are ground). Carries no rule (D3 default, tileparts 2.7). Not a Tier 3 ask beyond D3 itself.
- [T1] Verbs: name, map, side, unside, goal, objective, unobjective (card named objective/side/map/goal; `unside`/`unobjective` are the undoes, as TileOps' untag). `side` re-said for a faction changes that side (key = faction); `you` moves the player flag to it.
- [T1] `map` copies an arena preset (never edits the shipped one) and clears marks; a scene word sets scene and clears arena. `arena` = a plain generated ArenaSetup. Map words: arena preset ids, then scene ids (Museum -> museum).
- [T1] Sides and marks only on an arena (a scene brings its own sides): `no_room` otherwise. Marks: cell inside the arena's size; on a scene 0..CELL_MAX (200, T0), its size being unknown here.
- [T1] The `arena` row left the form's LAYOUT: the Map picker (verb) owns it. The event title for the map pick is "Map" (was "Scene": journeyforge_test line updated).
- [T1] Goal does not refuse long text; the tab's check still marks a sentence "too wordy" (R18, as before). Faction words = file ids in Factions/ (or the name).
- [T2][taste] Marks drawn as 2x2 gold blocks (#ffd23f) on the map picture, 4 px a cell in the Marks card; a press toggles.
- [T0] COUNTS/LEVELS chips, defaults count 4 level 5, CELL_PX 4.

## As built
- Test: journeyforge_test +test_a_scenario_on_a_painted_map_plays_and_words_make_the_same_one (clicks == words: state, verb lines, recipe text; Try it from Journeyforge hands the painted arena on with its step's marks and goal) and +test_scenario_verbs_refuse_with_words. Mutations (each failed, reverted): map not clearing marks; mark bounds off.
- CLI: `god build scenario --say "name Hold Fast" --say "map flooded_ruins" --say "side olent 3 7" --say "goal Hold the shrine" --say "objective 12,8" --to <dir> --agent` -> added hold_fast.tres ("Hold Fast ??", marks [(12,8)]); `map duell` -> `map duell: bad_word (duel)`.
- UI journeyforge + journeyforge_scenario, 8 sizes, before/after: 2 errors both (the portrait capture window), warnings 135 -> 137 (the Words box: text-small portrait, the known pattern). Wide shot looked at: Plays/Map, Words, Scenario cards; the Sides and Marks cards show on an arena scenario (not a ui_check state: not looked at).
- Suite: start 18798 checks, 1 failed (skills_test brood gist lint, not mine); final 18811 checks, 0 failed (1845 tests). skill.py/tile.py check ok.
## Undone
- Arena-scenario Sides/Marks cards not eyeballed; no ui_check state for them. Marks carry no rule (D3). Scene maps' sides are not editable.
