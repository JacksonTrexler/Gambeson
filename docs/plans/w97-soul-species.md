# w97-soul-species: species, body type, animation style, facial hair (forges.md 6.1, 7; branch w97-soul-species)

## Requirements and facts
- R44 pick the animation style (figure kind: pose sheet, prefab doll, UV doll). R45 pick the body type. R46 pick the species (a Race).
- R47 stout is shared by short stocky humans and dwarves. R48 dwarf: regular head, medium (size 3). R49 female dwarves: facial hair, no unlock. R50 halflings and elves need an unlock. R51 facial hair is a data table read through the `beard` tag.
- R52/R53 the Tonic's `beard` tag (Properties/bearded.tres); `Expanded.open(&"soulforge")` = debug or the Soulkey (R36).
- R62-R66: PR 8 (`modular-units`) not on main; never its files (`uv_*.gd`, `Util/uv.py`, `rig.py`, `figure.py`, `Assets/uv/`, `Tavern.gd`). `prefab_doll.gd`: not touched. R77: pickers are over `LookSeam`.
- Facts: bodies.json = small, medium, stout, lanky, large. Pose sheets (`Units/<look>.tres`, anim.py) hold 5 of 13 `unit_states`; `DollLook.resolve` falls back for the rest. A scene's doll is shared: a unit owns a copy (`settable`). No beard part art or `beard` slot exists (L14 undone). Dolls/ pairs: `prefab_X.tres` and `uv_X.tres` (duelist, journeyer).
- Start: about 16654 checks (end 16690 less my 36); not run before the change.

## Files
New: `Races/dwarf.tres`, `Races/elf.tres` (names as the user gave them, no ` ??`), `Assets/parts/facial_hair.json`, `Tests/species_test.gd`.
Grown: `Scripts/Race.gd` (`body`, `beards`), `Scripts/Builders/LookSeam.gd`, `LookBuilder.gd`, `UnitBuilder.gd` (`_keyed` only), `Assets/content/known_tags.json` (tags `&"..."` the seam names), `Util/ui_check.gd` (soulforge_look only, if touched).

## Calls
- [T1] `Race.body` (StringName, empty = by size) and `Race.beards` ("free"/"unlock", empty = the table): the table is the data, `beards` is a per-Race override for a species a player makes, so a new species needs no JSON edit. Elf: size 3, no `body` (the user named nothing; `lanky` is not his word) so medium by size.
- [T1] facial_hair.json rows: dwarf free x3 (R49); human masculine free, femme and neutral unlock (reading, plan 6.1); halfling, elf, `*` unlock x3. A species is its Race file's name; a Race with no file, its name lowercased. *Human femme/neutral rows are a reading; edit the file.*
- [T1] Presentation = a sprite tag (`masculine`, `femme`, `neutral`) the unit carries in `tags`, else its UV figure's `tags`, else `neutral` (the table's `default`). No unit has one yet, so an unmarked human is locked; a data edit (`default`) changes that.
- [T1] Wearing a beard = the `beard` tag, the same tag the Tonic's property gives (bearded.tres: "Wears a beard, whatever it was born to") and the seam's unlock. The Facial hair picker ("None", "Beard") adds or erases it as one event "Facial hair"; Beard is greyed with a lock when `LookSeam.beard` is locked. No beard art exists yet, so it draws nothing (L14, prefab_doll `beard` slot: undone, PR 8's figure files).
- [T1] A hand edit of the `tags` field in the Unit tab can add `beard` past the table: the Unit tab's tags field is free text (as it was).
- [T1] Animation style: a style is on offer when a figure of that kind exists for the unit's art and every `unit_states` resolves (`DollLook.resolve`, so a pose sheet that falls back counts) on it. Current kind: its own; other doll kinds: `Dolls/<kind>_<stem>.tres`, the stem from the scene the unit was started from (`prefab_duelist.tscn` -> duelist), so a blank or published unit has only its own; pose: its look's `.tres` frames. A pick gives the unit a copy of that doll on its current body, or no doll for a pose sheet. One event "Animation": "UV doll". Greyed = disabled chip with a `Form.Lock`, no sentence (R18).
- [T1] Species pick = event "Species": "Dwarf"; when the unit owns a doll, the species' default body goes on it as a second event "Body": "Stout". The body picker stays an expanded option (w95: any body for a species); `UnitBuilder._keyed` no longer Keys a body equal to the species' default (else picking Dwarf would Key the unit).
- [T2][taste] Chips (toggle buttons in a flow row) for species, style and facial hair; one "Figure" card holds them with the body row. The preview lines: "Dwarf, Stout" and "Bearded" only when worn.
- [T0] none new.
- Race lore: not written (`Race` has no text); dwarf/elf have no description.

## As built
- `Race.body`, `Race.beards`; `Races/dwarf.tres` (stout, size 3), `elf.tres`; `facial_hair.json`; `LookSeam`: `rule`, `presentation`, `species_id`, `beard` (tag, table, Soulkey/debug), `bearded`, `style_of`, `figure_for`, `stem_of`, `STYLES`; `LookBuilder` "Figure" card (first on the tab): Species, Body, Animation, Facial hair chips, a lock beside a greyed one. `prefab_doll.gd` untouched.
- `Tests/species_test.gd`: 4 tests, 36 checks (table + unlocks; dwarf stout/medium; style greyed; picks as events + undo).
- Existing tests changed: none.
- Mutations (each failed the named test, reverted): dwarf femme row unlock (facial hair table); seam ignoring the `beard` tag (halfling with tag); dwarf `body` removed (stout, species pick); frame check dropped (pose sheet greyed).
- UI: `S/shot_w97/after2` (8 sizes, soulforge_look from Prefab Duelist): 1 error (portrait: OS gave 1170x2104, as before), 96 warnings (tap-small, text-small at portrait/landscape, the builders' known classes), 0 notes. Looked at wide, four_three, portrait: Figure card first, chips wrap, Pose sheet greyed with a lock.
- Suite: 16690 checks, 0 failed (1667 tests). unit.py, skill.py, parts.py check ok; launch log only "11 resources still in use".

## Undone
- No beard art or `beard` part slot (L14): the pick sets the `beard` tag and draws nothing until PR 8's figure files or art land.
- No unit carries a presentation tag yet, so every unmarked unit is `neutral` (a data default).
- Pose sheets are only on offer where `Units/<look>.tres` exists; nothing in the game's prefab or UV units has one.
