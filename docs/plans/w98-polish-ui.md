# w98-polish-ui

Hard requirements (forges-requirements.md, bars): no instruction sentences in menus (how-to in Help); ui_check at eight sizes before/after, shots looked at; lean tests; Picker is the kit's choice widget.
- Own: Scripts/SoundLab/, Util/ui_check.gd, docs/help/*.md, PersonaBuilder.gd, own tests.
- Start suite: see end of file.

## Calls
- [T0] SoundLab WIDE_GRID 560 -> 440 design px: wide is 480, mac 504, mac_big 512 design px, so 560 never fired below ultrawide-ish; 440 gives two columns at all three, Fade out in view (shots).
- [T1] ui_check worldforge/worldforge_piece: the branch lacked `return true` (fell to the final `return false`); added.

## Done
1-2: sound lab two columns; ui_check states capture.
