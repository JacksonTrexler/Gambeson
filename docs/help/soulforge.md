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
- Figure: its species, its body type (its species' own is free; any other is behind the Soulkey), the kind of figure (pose sheet, prefab doll, UV doll or a folk figure), a folk figure's style (from its class, or steady, nimble, heavy and the class styles) and its facial hair by length.
- Halflings and elves need an unlock: the Soulkey, a class born to the species (the paladin's halfling), or the species' name as a tag on the unit (`Assets/parts/species.json`). Facial hair follows its species' rule and presentation, a `beard` tag, or the Soulkey.
- A folk figure also has Build (arms, legs, torso and the rest of its proportions), Colours (each colour slot, and the robe or hat it wears: its ramps, or any colour by the wheel or a hex code) and Presets (whole looks to start from).
- Dress: a UV or folk figure's slots, each with its choices drawn on the figure (pieces, hair made for its face, hats and robes); a worn hat or robe shows its own choices and colours below.
- A greyed choice with a lock beside it is one the unit can't take yet.

## Words
Every pick in the Look tab, and the Class, Side and Epithet rows, is a verb: a line of words such as `species dwarf`, `figure folk battle-cleric`, `style class`, `build arms 1`, `tint robe crimson`, `tint hair #3a7bd5`, `beard short`, `wear boots boots-tall-ai`, `hair curly ember`, `garb robe cleric-white`, `garb robe cleric-white sleeves long`, `name Brin Ash`. `hold main staff` puts any item in either hand once the game has hand items; until then it is refused `no_room`. The same words build a unit with no screen, with the same locks a player meets (open in a run from the source):
- `Util/god build unit --say "class cleric" --say "species dwarf"` (or `--recipe <file>`, a recipe whose `say` list holds the lines; `--from <scene>` starts from a unit). A word that names nothing is refused with the nearest words, `species dwarff: bad_word (dwarf)`, and nothing is added.
- `Util/god soul words` lists the verbs; `Util/god soul words tint` lists what each word may be.

## Events and recipes
Every pick is an event with a short title and its value ("Class": "Fighter", "Temper": "Brave", "Body": "Stout"); a verb's is one event however much it changes (a species sets the figure's species and body too), and its recipe line is its words (`"say": "species dwarf"`). Undo, Redo and the History card move through them, and any event can be gone back to. Add to game writes the unit's recipe beside it (`<id>.recipe.json`): the last event of each title. Replaying a recipe on a blank unit makes the same unit.

## Add to game
A player's unit is published to `user://content/units` once nothing is marked bad (a count shows on the button). A run from the source writes `Scenes/` instead. A published unit joins the armies and arenas by its tags, and shows under Start from.

## Keys and pad
Ctrl+S saves a draft, Ctrl+Shift+S adds to the game, Ctrl+Enter tries it, Ctrl+Z / Ctrl+Y undo and redo, Esc goes back to the Crucible. On a pad: Select with LB / RB steps through the cards of a tab.
