# Journeyforge

Journeyforge makes journeys: battles played one after another. Open it from the Crucible. Two tabs (LB and RB, or Ctrl+Tab, switch): **Journey** and **Scenario**.

## Journey
- **Start from** lists every saved journey, the game's and yours, or blank.
- **Steps**, in order. **+ Step** picks a scenario, an arena or Worldforge map, or a dungeon (search by name, or by the words scenario, arena, dungeon). **Up** and **Down** move a step, **x** takes it out. Each change is one event in the History ("Step": "Museum").
- **Party**: most units fielded, the leader counted; 0 keeps the party as it is.
- **Start level**: the starter is lifted to at least this level when the journey begins. Past 1 is an expanded option, open in a run from the source or with the Journeykey.
- **Carried**: modifier tags every arena step lays besides its own (a pond, a shrine).

Each step is won by its own objectives; journeys add no new rules.

Every control says a verb, so a click and a line of words make the same journey and the same recipe. `god build journey --say "name Two Roads" --say "step museum" --say "step duel" --say "party 3" --say "level 2" --say "carry pond"` builds one headless and adds it to the game (`god journey words` lists the verbs):
- `step museum` appends a step by name (a scenario, an arena or map, a dungeon); `unstep 2` takes step 2 out; `move 3 1` puts step 3 first.
- `party 3`, `level 2` and `carry pond shrine` set the three fields; `carry` alone clears them.
- A word that names nothing is refused with the nearest ones, and nothing is changed.

**Try it** begins the journey: step 1 opens. After it, Home's **Venture on** plays the next step; after the last, Venture on goes back to the scenario picked on the start screen.

## Scenario
A way to play as the start screen lists it: its name, the **Map** it plays (an arena, such as one painted in Worldforge's Map tab, or a map scene like the Museum), its **Sides**, an **Icon** and its **Objective**. An objective is a few goal words ("Defeat every foe"); a sentence is marked.

Every control says a verb, so a click and a line of words make the same scenario and the same recipe. The **Words** box, and `god build scenario --say "..."`, take them (`god scenario words` lists them; `god build scenario --recipe docs/recipes/scenario-example.json` replays a saved list):
- `map duel` picks an arena (a copy: the preset is left alone) or a map scene (`museum`); a new map clears the marks.
- `side olent 3 7` adds or changes a side: faction, how many, what level; `side lancin 5 4 you` makes it yours. `unside olent` takes it away. Only an arena has sides.
- `goal Hold the shrine` sets the goal words. `name Hold Fast` sets the name.
- `objective 12,8` marks a cell, and `unobjective 12,8` takes the mark off. On an arena, press a cell of the picture to mark or unmark it. A mark is drawn on the map and carries no rule yet: nothing wins or loses by it.

A word that names nothing is refused with the nearest ones.

**Put in journey** adds the scenario, as it is now, as the Journey tab's next step. **Try it** plays it.

## Add to game
In a run from the source it writes `Journeys/<id>.tres` or `Scenarios/<id>.tres`. A saved journey is listed on Home's journey picker and under **Start from**. In a game it publishes to your own content folder, after the marks are clear: a published scenario joins the start screen's list and the steps you can pick.
