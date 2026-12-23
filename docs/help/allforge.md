# Allforge

Allforge makes equipment and items. Open it from the Crucible. Three tabs (LB and RB, or Ctrl+Tab, switch): **Item**, **Appearance** and **Icon**. All three edit one item in one History.

## Item
Chips above the form, each press one event titled by its part (Slot, Rarity, Rank, Effect, Lends, Emblem, Scope), with the words picked:
- **Slot**: armor, weapon, trinket or consumable. Armor lends the skill that sets its Defense; the form below shows only the cards that slot uses.
- **Rarity** and **Rank**: how often it drops and what its effects scale by.
- **Does**: **+ Effect** picks a status (or a blank one) to put on its wearer, **+ Lends** a skill its wearer has while it is worn, **Emblem** a symbol or a tag for the wearer's skills, with a scope (insignia, sigil, crest, badge).

Legendary and mythic rarity, a rank past III and the key slot are expanded options: greyed behind a lock, open in a run from the source or with the Allkey. The key slot is a debug build's alone. An item saved with one off what it started from is marked Keyed.

The preview is the item's own description and icon. Try it puts a unit of the class picked wearing it, in the doll the Appearance tab shows, against foes.

## Appearance
What the item shows on a unit that wears a doll:
- **Armor set** fills a set's slots at once.
- A row a slot: pick its part, or None. Parts come from `Parts/` and the component parts in `Assets/parts-sample/`.
- **Ramps**: a ramp for each material the parts have (metal, cloth, leather, trim). It recolors the part's pixels as the doll does; **Original** puts the colours back.

The preview is the doll wearing the item, animated; the buttons under it change its body type (a preview's choice, not the item's). New pixel art for parts is made with `Util/parts.py`, not here.

## Icon
The pixel editor on the item's icon. Save writes the PNG to the game's icon folder (a run from the source) or to your own (a game).

## Add to game
In a run from the source it writes `Items/<id>.tres`. In a game it publishes to your own content folder (`user:<id>`), after the rules pass: a mark on a field and a count on the buttons say what is wrong, a word or two on hover. A warning for no icon waits for the Icon tab.
