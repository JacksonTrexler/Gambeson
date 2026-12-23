# Soulforge

Soulforge makes units. Open it from the Crucible, or run `./gunit` (`Util/god run --scene res://Scenes/Forges/soulforge.tscn`). One unit is edited across three tabs, and LB / RB (or Ctrl+Tab) switch between them. The bars above and below belong to the unit: Start from, its name, Save, Add to game, Undo, Redo and Try it.

## Unit
- Who it is (side, class, species, level, tags, god), its stats, its skills (a slot each: a skill and a rank), its gear, how it acts and what it shows.
- Start from a blank unit, a class at level 1, or any unit in the game or of your own.
- Stats and level are behind a lock: they open with the Soulkey, and always in a run from the source. A unit saved with one changed is marked Keyed.

## Persona
- Persona gives the unit a bio: how it seems (what it looks like at a glance, its adjectives, what it is made of), its temper and any beside it, whom it holds a grudge against or fancies, which gods it favours, and a line of text.
- Beside the form, the persona line shows as it is, as a foe that makes it out reads it, and as a foe it fools reads it. A unit with a bio needs a look, a side, a temper and an appearance.

## Look
- Its sprite and figure, its impression (vibe, aura), its body type by name (a figure of its own: behind the Soulkey) and whether facial hair is allowed (its species' rule, a `beard` tag, the Soulkey).
- Dressing the figure is the Tavern's work, not Soulforge's.

## Events and recipes
Every pick is an event with a short title and its value ("Class": "Fighter", "Temper": "Brave", "Body": "Stout"). Undo, Redo and the History card move through them, and any event can be gone back to. Add to game writes the unit's recipe beside it (`<id>.recipe.json`): the last event of each title. Replaying a recipe on a blank unit makes the same unit.

## Add to game
A player's unit is published to `user://content/units` once nothing is marked bad (a count shows on the button). A run from the source writes `Scenes/` instead. A published unit joins the armies and arenas by its tags, and shows under Start from.

## Keys and pad
Ctrl+S saves a draft, Ctrl+Shift+S adds to the game, Ctrl+Enter tries it, Ctrl+Z / Ctrl+Y undo and redo, Esc goes back to the Crucible. On a pad: Select with LB / RB steps through the cards of a tab.
