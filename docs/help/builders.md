# Builders

Every forge is built from one kit, so each works the same way. This page is what they share; each forge's own page says what its tabs make.

## Marks
A red **!** beside a field says it is wrong and stops Add to game and Try it; an amber **?** is a warning and stops nothing. The word for it shows beside the mark while you are on that row, and on hover. A count on Save, Add to game and Try it, and "N bad  M warn" in the status line, total what is marked; fix the marks and it clears. Save needs only a name, so an unfinished draft is never refused.

## Tabs
A forge with more than one tab (Skill, Status, Icon; Tile, Set piece, Map) shows them across the top. **LB** and **RB**, or **Ctrl+Tab**, switch. The tabs edit one thing in one history where they share it.

## Drafts and undo
- A draft is kept as you work, in your own folder; leaving by Back or closing the game loses nothing.
- **Ctrl+S** saves a draft, **Ctrl+Shift+S** adds to the game, **Ctrl+Enter** tries it.
- Every pick is an event in the History card. **Ctrl+Z** and **Ctrl+Y** (or Undo and Redo) walk it, and any event can be gone back to.
- **Start from** (the button beside the name) opens a list of what already exists, a blank first, the ones you took lately next. Type to filter, Enter takes the top row. It copies; the original is not touched. Taking one is one event in the History, so Undo brings the old work back.

## Jump to a tool
A sound field has a **Lab** button and a picture field an **Icon** button. They leave for the Sound Lab or the Icon tab with the work saved, and **Back** (Esc, B) returns to the same tab and field.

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

`Util/god build <kind> --recipe <file>` replays one with no screen and adds the thing as Add to game does: skill, effect, item, terrain, unit, setpiece, journey, scenario, map or icon (a recipe's `say` list is lines of words: `god build map --recipe docs/recipes/map-example.json`; one refused line adds nothing). The icon editor's strokes are verbs too (`pen`, `line`, `fill`; a colour, `mirror` first for the Mirror toggle, cells `x,y`): a stroke you draw and a line you type are the same event, and `god build icon --for skill:hex --say "pen e0705a 1,1 5,1"` (or `--recipe docs/recipes/icon-example.json`) draws on that icon and saves it; `god icon words` lists them. Add `--agent` and the name carries ` ??` until a person reviews it. Examples are in `docs/recipes/`.

## Pad and keyboard
Tab, the arrow keys and the d-pad move between fields and cards. **Esc** or **B** is Back.
