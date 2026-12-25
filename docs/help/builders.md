# Builders

Every forge is built from one kit, so each works the same way. This page is what they share; each forge's own page says what its tabs make.

## Marks
A red mark beside a field says it is wrong and stops Add to game and Try it; an amber one is a warning and stops nothing. Hover for a word or two. A count badge on Save, Add to game and Try it (and "1 bad" beside them) totals what is marked; fix the marks and it clears.

## Tabs
A forge with more than one tab (Skill, Status, Icon; Tile, Set piece, Map) shows them across the top. **LB** and **RB**, or **Ctrl+Tab**, switch. The tabs edit one thing in one history where they share it.

## Drafts and undo
- A draft is kept as you work, in your own folder; leaving by Back or closing the game loses nothing.
- **Ctrl+S** saves a draft, **Ctrl+Shift+S** adds to the game, **Ctrl+Enter** tries it.
- Every pick is an event in the History card. **Ctrl+Z** and **Ctrl+Y** (or Undo and Redo) walk it, and any event can be gone back to.
- **Start from** copies what already exists; the original is not touched.

## Keys
An option behind a lock glyph is an expanded option: stats and levels, a skill's price and balance knobs, high rarity and ranks, a body type of its own. Each forge has a key item for it (Soulkey, Skillkey, Worldkey, Allkey, Journeykey). With the key held, or in a run from the source, the lock opens. Keys are never used up. A thing saved with an expanded option changed is marked Keyed.

## Try it
Plays the thing in a small arena and returns with the work as it was, from the battle's menu button.

## Recipes
A recipe is a thing's History kept as words: each event is a short title and its value, the last value of each title wins, and replaying it on a blank makes the same thing. Add to game writes one beside the file (`.recipe.json`).

```
"Name": "Hob Warden"
"Class": "Fighter"
"Curly Hair": "Scarlet"
"Temple": "Stone", "Large"
```

`Util/god build <kind> --recipe <file>` replays one with no screen and adds the thing as Add to game does: skill, effect, item, terrain, unit, setpiece or journey. Add `--agent` and the name carries ` ??` until a person reviews it. Examples are in `docs/recipes/`.

## Pad and keyboard
Tab, the arrow keys and the d-pad move between fields and cards. **Esc** or **B** is Back.
