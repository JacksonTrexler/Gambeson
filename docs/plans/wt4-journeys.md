# wt4-journeys: journey picker on Home, shipped journey, saved journey, JourneyOps (tileparts.md wave 4; closes w98-journey-save, w98-journey-picker, w98-journeys-shipped)

## Hard requirements and facts (first)
- The user: "players can use tiles to create their own setpieces, maps, scenarios, campaigns"; "agents should be able to use similarly to humans" (every control a verb call).
- Meets R13/R20-R25 (one event per change, titles kept: "Step", "Move step", "Remove step"), R80 (`god build journey --say`), R81 (no win gate, D3).
- Fact: `Home._go` saves on leaving; `next_or` has already advanced `Journey.step`, so the save holds the NEXT step.
- Fact: only a journey on a file (res:// or user://content) is saved; a Try it copy has none.
- Hands off kept: no folk/Soulforge/GroundLayer/Battle/WorldOps/Bundle/Content files; Tavern row untouched.

## Calls
- [T3 default D4: yes] Save keeps `journey = {path, step}` in the save file (no version bump: an older file has none).
- [T1] Picker = one `Home.features()` row "Journeys" (a noticeboard, front wall (3,3)); panel buttons per journey + "No journey" + Back; a pick is `Journey.start()` (active, step 0, level/party applied); Venture on plays it. `Journey.all()` = game's then player's.
- [T1] Continue: `Entry._enter` goes to `Journey.next_or("")` first (`journey_scene()`), else as before; New game (`Save.erase`) clears it.
- [T1] A journey past its last step, or whose file is gone, is dropped on load.
- [T1] JourneyOps verbs: name, step <id>, unstep <n>, move <n> <to>, party <n> (0 = as is, max 8 T0), level <n> (1..20 T0), carry <tags...>. Step id = file basename; a taken one is prefixed by its kind. Inline steps (Put in journey's copies) have no word, so stay a direct "Step" event.
- [T1] Tab buttons (+ Step, Up/Down, x, party/level/carry rows, name box) all say verbs; titles unchanged so existing recipes read.
- [T2][taste] Shipped journey "Wet Road ??" (duel, flooded ruins, bedlam; party 3, carry pond), made with `god build journey --agent --say ...`. Board label "Journeys", button "No journey".
- [T0] PARTY_MAX 8, LEVEL_MAX 20.

## As built
Scripts/Tiles/JourneyOps.gd; Journey.gd (all, start, pack, unpack); Save.gd; Home.gd (NOTICES row, open_journeys, pick_journey); Entry.gd; JourneyBuilder.gd (verbs); Util/god + Util/recipe.gd (journey block, `god journey words`); Journeys/wet_road.tres; Tests/journeyforge_test.gd (+2 tests).
Tests: pick, Venture on step 1, save, forget, load, Continue lands on step 2; past-last and gone-file dropped; clicks == words (state and recipe); refusals name nearest.
Mutations (each failed, reverted): save not writing journey; unpack step ignored; move inserting at wrong place; Entry ignoring journey.

## Verification
- Suite: start (wt3 landing) 18811 checks, 0 failed; after merge of origin/main 5fa2ee87: 18866 checks, 0 failed (1854 tests). Targeted `crucible journey home save scenario` 303/0. `skill.py check` ok.
- crucible_test.test_door updated to the new rule (6 rows incl. the journeys board).
- ui_check home + journeyforge, 8 sizes: 2 errors (the portrait capture window only), 76 warnings (the known classes). Looked at home-wide: the wagon view is cropped at wide as before; the Journeys label (front wall) sits at the very bottom edge there. No "before" capture taken (no clean base worktree).
