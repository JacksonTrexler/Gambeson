# Journeyforge

Journeyforge makes journeys: battles played one after another. Open it from the Crucible. Two tabs (LB and RB, or Ctrl+Tab, switch): **Journey** and **Scenario**.

## Journey
- **Steps**, in order. **+ Step** picks a scenario, an arena or Worldforge map, or a dungeon (search by name, or by the words scenario, arena, dungeon). **Up** and **Down** move a step, **x** takes it out. Each change is one event in the History ("Step": "Museum").
- **Party**: most units fielded, the leader counted; 0 keeps the party as it is.
- **Start level**: the starter is lifted to at least this level when the journey begins. Past 1 is an expanded option, open in a run from the source or with the Journeykey.
- **Carried**: modifier tags every arena step lays besides its own (a pond, a shrine).

Each step is won by its own objectives; journeys add no new rules.

**Try it** begins the journey: step 1 opens. After it, Home's **Venture on** plays the next step; after the last, Venture on goes back to the scenario picked on the start screen.

## Scenario
A way to play as the start screen lists it: its name, the **Scene** it plays (a map, or a screen like the arena setup; Arena means it plays its **Arena** setup on generated ground), an **Icon** and its **Objective**. An objective is a few goal words ("Defeat every foe"); a sentence is marked.

**Put in journey** adds the scenario, as it is now, as the Journey tab's next step. **Try it** plays it.

## Add to game
In a run from the source it writes `Journeys/<id>.tres` or `Scenarios/<id>.tres`. In a game it publishes to your own content folder, after the marks are clear: a published scenario joins the start screen's list and the steps you can pick.
