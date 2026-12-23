# Builders

## The four screens
./gskill builds a skill, ./gunit a unit, ./gscenario an arena and ./gui the game's look (the same four run as `Util/god build skill`, `unit`, `scenario` and `ui`). Each starts blank or from anything that already exists, and its fields are the game's own: every export of the skill, unit or arena, grouped as in its script, each field's tooltip the comment beside it in the code. A new export shows up in its builder with no builder change.

## The top bar
Start from picks what to edit (a copy: the file it came from is not touched), then the name, Save and Add to game. Add to game appears only in a run from the source and writes the game's own folders (Skills, Scenes, Arenas, or the theme and HUD tuning). A name you type is yours, with no ?? after it.

## The bottom bar
Back, a status line (what is stopping it: a missing name, a taken name, no cost) and Try it, which plays the thing in a small arena and returns to the builder, with the work as it was, from the battle's menu button.

## Keys
- Ctrl+S (Cmd+S on a Mac): Save a draft to user://builders (arenas to user://arenas, where the Arena screen lists them).
- Ctrl+Shift+S: Add to game.
- Ctrl+Enter: Try it.
- Esc, or the pad's back button: Back. A draft not saved is not kept.
- Tab, the d-pad and the arrow keys move between fields, scrolling the form to each.

## What each previews
The skill builder shows the skill as the skills screen does, at a rank picked. The unit builder shows its look, stat hexagon, HP, Defense, AP, move and each skill's gist. The scenario builder shows the ground a battle of that seed gets, with each side's anchor. The UI builder shows a gallery or a real screen at any of the eight sizes; it edits the loaded theme in place, so every screen in that run follows, and As shipped reloads it from disk.
