# w54-hud-defaults (track U)

Baseline suite: 14851 checks, 0 failed (1350 tests). Backlog marks: duet-backlog.md `[x] (w54)`.

## Calls
- Item 1 (F267): SKILLS header node removed (BarTitle); turn bullet dropped (active row already colours); moving-through note now "Through <tile unit>: +N MV" (unit name dropped); placeholder abbreviations: SkillSlot.art() returns an icon only when it is coloured art, row slots and cards draw the name alone otherwise (card centres the name). Other Q-defaults: keep as is (host default).

## Done
(see below)

## Next
- Item 2 (F61): right_click disarms when `aim and armed != null` (area/pick skill aimed), anywhere; otherwise focus as before. Test hud_test.test_right_click_disarms (mutation: replacing the branch with false fails 2 checks). Help play.md notes it.
- Item 3 (F103): aimed-tile tip adds "Ctrl: land on void" when the cell fits only with the fall flag (HUD._void_lands, generic over Behaviour.fits_at, not Jump-specific). Test hop_test.test_void_hint (mutation: false -> fails).
