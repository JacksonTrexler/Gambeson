# wt22-preview (w-picker-ui-check, w-forge-preview-taps, ?978)

Goal: (1) the Picker popup in ui_check, opened from a forge, at all 8 sizes; (2) the forge Preview card's text, hand-built rows and SpinBox taps sized on the mobile scheme. Builds on `wt21-bodytaps.md` (`Chrome.body`/`keep`, `HudTuning.body_tap_pt`).

## Task 1: Picker state
- `Util/ui_check.gd`: state `skillforge_picker` (Skillforge, Ember Ring, the tag Picker opened from the Damage tags `+ tag`); `POPUPS` (picker, picker_tags, skillforge_picker): the popup is closed and opened again after each resize, since it sizes itself when it opens (before: opened once at 480x270, then the window resized under it, so the old `picker` states showed a desktop-sized popup at every size).
- Found at portrait (1170 wide, 3x): the card kept CARD_H 240 design px, so with 66 px rows and a 66 px filter it showed 2 rows. Fix: `Picker.TOUCH_H` 0.8 (a knob): on the mobile scheme the card's height may reach 0.8 of the screen (portrait 842 design px: 10 rows); landscape unchanged (0.8 x 292 < 240). `Chrome.touch(node)` public accessor.
- No offscreen, spill, overlap, cut text from the popup at any size.

## Task 2: Preview text, hand-built rows, SpinBox taps
- `Chrome.keep(card)` (the Preview) now means "text only": every Label, Button, LineEdit, RichTextLabel (each face) under it, hand-built or a helper's, grows to the chrome's 8 pt text; taps keep design sizes. Rows drawn later are fitted too (`Chrome` listens to `node_added`, fits what arrived under a marked container at the frame's end).
- `Chrome.sweep(container)` (new; `Builder.form_scroll`): every control under it, hand-built or not, gets the text and `body_tap_pt` tap, as the helpers' controls do. One mark, no per-tab edits.
- SpinBox (`Chrome._one`): the box's height is the tap (each arrow button is half of it), `buttons_width` 0.6 x tap (`Chrome.BUTTONS`), its width grows by the arrows so the field keeps its width; text grown through the box's own font size and the field's override (the inner LineEdit reads 16 and draws 7: reading it grew nothing before).
- `_size` records a control's font only once it is in the tree (measured out of it, a type-variation font reads the engine's 16 and nothing grew: the form's "+ History" heading).

## Calls
- [T0] `Picker.TOUCH_H` 0.8: the card's most height on touch.
- [T0] `Chrome.BUTTONS` 0.6: arrow button width as a share of the tap.
- [T1] The Preview card keeps design taps (text only). Tried full taps there: the skill builder's description scroll shrank to two lines at portrait and landscape (rank chips 66 px, Try-it-with rows 66 px in a card a third of the height), the same push-out as ?978. So the rank chips, "Try it with" pickers, SpinBoxes and Learned-by rows in Previews stay small: left, crowded.
- [T1] Landscape Preview at 8 pt: the skill description's own inner scroll shows about 4 of its 6 lines (scrolls); at design size it fit whole. The trade for readable text; left.
- [T1] Sweep covers `Builder.form_scroll` only. Not swept (left, recorded): the Icon tab (IconBuilder canvas, palette), Bioforge, Tavern, Crucible (their own scenes, not Builder tabs).
- [T2][taste] The Picker's popup is reopened per size in ui_check (`POPUPS`): a device that size opens it at that size; the old `picker` states had been showing a desktop-sized popup at every size.

## Shots (`.ui-check/before`, `.ui-check/after`; 27 forge states x 8 sizes = 216 captures; local)
- before: `UI-CHECK 27 errors, 3098 warnings (2176 tap-small, 922 text-small), 40 notes`
- after: `UI-CHECK 27 errors, 1540 warnings (1167 tap-small, 373 text-small), 40 notes`. The 27 errors are `window` (Mac gives portrait 1170x2104), as before. Nothing else new or gone: no offscreen, spill, overlap, covered, text-cut.
- UI Preview card at portrait, skillforge: text 8 pt (was 4 to 5), all of it fits, nothing cut. Fixed. Seen: .ui-check/after/skillforge-portrait.png
- UI Preview card at landscape, skillforge: text 8 pt, description scrolls inside (4 of 6 lines). Left (above). Seen: .ui-check/after/skillforge-landscape.png
- UI Preview card at portrait and landscape, soulforge: the stage and anim chips at 8 pt, no cut; chips' taps small, left. Seen: .ui-check/after/soulforge-portrait.png, soulforge-landscape.png
- UI Form at portrait, skillforge: hand-built Damage, Intensity, Zone chips 44 pt (66 px), SpinBox 66 px tall with arrow halves 33 px; the form is longer and scrolls. Fixed. Seen: .ui-check/after/skillforge-portrait.png
- UI Tile builder parts at portrait, worldforge: sliders' SpinBoxes 66 px with arrows; cards flow; no spill. Fixed. Seen: .ui-check/after/worldforge-portrait.png
- UI Picker (tag list from the skillforge) at portrait: card 842 px (0.8 of the screen) holds 10 finger-sized rows (was 2), at landscape unchanged (5 rows). Fixed. Seen: .ui-check/p2/skillforge_picker-portrait.png (before: .ui-check/pbefore/skillforge_picker-portrait.png)
- Left: Preview taps (about 15 per forge at portrait), the Icon tab's buttons (8 taps, 9 texts), Bioforge, Tavern, Crucible.

## Test
`forge_shell_test.test_the_chrome_fits_a_finger_on_the_mobile_scheme` extended: the Preview's helper button and a hand-built Label at 8 pt with the design tap; a hand-built form Button 44 pt tap; a SpinBox 44 tall with arrows; a control outside both untouched; desktop puts all back. Mutations: `Chrome.sweep(form_scroll)` commented out fails; SpinBox height forced to its own fails.
