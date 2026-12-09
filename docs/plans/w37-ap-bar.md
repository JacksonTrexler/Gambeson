# w37-ap-bar: the AP bar reworked (Card C)

The user, 2026-12-08: "adjust ap bar: base to the left, dex ap and wis ap are layered over oneanother top to bottom, with whichever is about to be used having precedence (planning skill / movement?) but otherwise splitting top and bottom of right of bar 50 50. bar max width is base ap + higher of wis or dex ap, the other doesn't reach as far and has a subtle border indicator showing that it goes no further. when not covered wis/dex ap takes up full verticality of bar". Con AP white-yellow (w37-athlete). Planned consumption dex/wis first, then base; unused pools get no drain.

## As built
- `SegmentedBar` (the w35 one, reworked, still generic): plain segments side by side from the left; segments with `layer = true` share the part to their right, all starting together. Width = sum of plain max + the longest layer. Where n layers reach, each takes 1/n of the height in the order given (dex above wis above Con); where one reaches alone it takes all. A layer shorter than the longest gets an outline (`border` opacity) round the lane it ends in. `lanes(i)` is the one place the geometry lives (`rects()` unchanged for plain bars).
- Front (the pool a plan draws on, `HUD.ap_front()`): drawn last, full strength, full height over the other layers (they draw soft 0.5); a layered front fades its colour 25% into the base beside it, which draws at 0.8 (shared). Plain front keeps the w35 look.
- `HUD.ap_bar()`: rows base (plain), dex, wis, Con (layers); wis shows as "Wis AP" (id `skill`). Drain unchanged in logic: skill via `pays_with`, walks via `move_draw()` (dex, Con if Endurance Runner, base), skill/dex rest spills into base. A pool the plan doesn't draw on has drain 0 so no flashing part.
- `HudTuning`: `ap_border` 0.7, `ap_height` 6 (the card's bar was 4 px; two lanes of 2 px read badly).
- Screenshots: scratchpad `shots-w37-ap-bar/` (1-idle, 2-move, 3-skill, 5-con-idle, 6-con-move, 7/8/9 wide wis; `crops.png`, `crops2.png` the AP row at 4x).

## Calls (guesses, for ?-questions)
1. Con AP is a third layer (not a segment beyond the bar), so the width is base + the longest of dex, wis and Con (the user named only wis/dex).
2. "Precedence" = the front pool draws over the other layer(s) at full height, others soft; the user said only "having precedence".
3. Order top to bottom dex, wis, Con.
4. Border = a 1 px outline of the shorter layer's last lane at 0.7 alpha; bar height 6 px.
5. Planned Con drain shows only when Con may walk (Endurance Runner), as `move_draw()` decides; the front stays dex for a walk.

## Tests
- `skills_bar_test`: test_segmented_bar +2 checks (layers start together, width = plain + longest; lane heights split / full; front full height); test_ap_bar +3 (base left, dex/wis layers; unused pool no drain; Con is a layer). Mutations: lanes never splitting height fails test_segmented_bar; dropping `layer` from the HUD rows fails test_ap_bar.

## Undone
- Guide/Glossary text untouched. Con AP has no own "front" (walking with Endurance Runner keeps dex in front).
