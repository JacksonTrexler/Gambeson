# w54-hud-defaults (track U)

Baseline suite: 14851 checks, 0 failed (1350 tests). Backlog marks: duet-backlog.md `[x] (w54)`.

## Calls
- Item 1 (F267): SKILLS header node removed (BarTitle); turn bullet dropped (active row already colours); moving-through note now "Through <tile unit>: +N MV" (unit name dropped); placeholder abbreviations: SkillSlot.art() returns an icon only when it is coloured art, row slots and cards draw the name alone otherwise (card centres the name). Other Q-defaults: keep as is (host default).

## Done
(see below)

## Next
- Item 2 (F61): right_click disarms when `aim and armed != null` (area/pick skill aimed), anywhere; otherwise focus as before. Test hud_test.test_right_click_disarms (mutation: replacing the branch with false fails 2 checks). Help play.md notes it.
- Item 3 (F103): aimed-tile tip adds "Ctrl: land on void" when the cell fits only with the fall flag (HUD._void_lands, generic over Behaviour.fits_at, not Jump-specific). Test hop_test.test_void_hint (mutation: false -> fails).
- Item 4 (F173): already built in w44 (HUD.left_rect() rests at LEFT_REST, BattleCamera.hud_panels() uses it; test_default_selection_and_reset_key asserts it). No code. Residual: the bar's width differs per unit (a foe has no skills column), which moves only the clamp bounds, not the view; left as is.
- Item 5 (F180): a "Prep N" toggle in the Orders row of the left card (PrepButton), visible while the selected unit is ours to order, in TURNS, rest-eligible and has granted prep uses left (HUD.prep_left; Gossip stays its skill's cast). On: next click on a unit/tile runs Battle.prepare(selected, k) (intent kind `prep`, `_study(c, who)`), the unit stays selected; disarms with the last use, Esc/right click (disarm), select, slot change. Hint line "Prep: click a unit or tile (N left)". Test prep_test.test_hud_prep_button (mutation: select/intent branch removed fails 4).
- Item 6: StatsView.named(kind, id): skills by title() (?? kept), classes and items by their resource name, else the id. Applied to every list. stats_test updated (names capitalised) + one check.
- Item 7: ArenaScreen form in three Card sections (Map, Modifiers, Sides; Add side inside Sides), footer Back left, note, Start right as a new theme Button variation `Primary` (gold fill, ink text; Scenes/UI/theme.tres) - reusable by other screens. No test (layout only).
- Item 8: built, cheap (a paced `hud(v, 0.5)` plus calling `_begin()` by hand; no timers awaited): autoend_test.test_fast_enemy_skips_intro (mutation: dropping the fast_enemy clause fails the unseen check).
- Item 9 (F230 HUD half): already shown three ways, no new HUD: Overlay._lives() draws a numbered heart (LivesChip) = Battle.lives_of() = stack_at(c).size() for a `stacking` unit, a StackEcho jiggle per rider, and the card/tooltip name "Three Stacked X" (Battle.stack_name). A fourth marker would break the one-glanceable-signal rule. Battle half (area skills hit every rider) is w54-ai-and-rules'.
