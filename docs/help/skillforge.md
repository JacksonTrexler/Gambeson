# Skillforge

Skillforge makes skills. Open it from the Crucible, or run `./gskill`. Three tabs (LB and RB, or Ctrl+Tab, switch): **Skill**, **Status** and **Icon**.

## Skill
A skill is composed of parts, each a row of chips above the full form:
- **Damage**: the tags that are damage (fire, ice, slash...). Press one to put it on or take it off.
- **Intensity**: how hard it hits, faint to overwhelming. A word sets its rank I dice (strong is 2d6) and the line under it is the price that makes, from the cost calculator: AP and cost at the rank previewed.
- **Pattern**: the shape an area behaviour lays (burst, square, ring, line, wall, cone, cross, chain), its size (-1 is what its rank reaches), falloff and the rest, with the grid it covers drawn live at the rank picked. With no area yet, the buttons make one (Zone, Layer, Cone, Fireball, Flamewall) laid as a burst.
- **Does**: each behaviour the skill has, its hooks beside it. A hook opens the behaviour list with that word typed (find more that react, or strike). **Icon** opens the Icon tab on this skill.

Every press is one event in the History, titled by its part (Damage type, Intensity, Pattern, Behaviour, Status), with the words picked. Undo, redo and rewind walk it, and the recipe it saves (a line per title) rebuilds the same skill.

The rest of the form is every field of the skill, as in Builders. The **hand price** (AP, cost), the **balance knobs** (scaling, no density) and **ai** are expanded options: shown with a lock, open in a run from the source or with the Skillkey. A skill saved with one off what it started from is marked Keyed.

## Status
A status is an effect: a stat it moves, by how much, for which tags. The stat is a search (type a word of its title). **Put on skill** copies it onto the Skill tab's skill. Try it puts it on foes with a one-skill unit.

## Icon
The pixel editor on the icon of what the last Skill or Status tab is making. Save writes the PNG to the game's icon folder (a run from the source) or to your own (a game).

## Add to game
In a run from the source it writes `Skills/<id>.tres` (or `Effects/<id>.tres`). In a game it publishes to your own content folder, where the Arena, Try it and saves find it as `user:<id>`, after the rules pass: a mark on a field and a count on the buttons say what is wrong, a word or two on hover.
