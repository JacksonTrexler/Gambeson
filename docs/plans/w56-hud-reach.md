# w56-hud-reach (track U)

Baseline: (see below)

## Readings
- F239: Battle.foresee().taken {lo,hi} exists; HUD._hurt() zeroes d when taken present and drops it; Overlay.draw_top draws hurt on hp_bar only.
- F227: Unit.bond_points(); UnitCard rows/chips from HUD._card_rows (pet loyalty chip?).
- F228: stash rows (CharacterSheet) show it.name; Item.title() has place; chart use is "Use" via _on_used_up -> battle.use_item (no read verb).
- Pad: Pad.glyph(action) reads InputMap; hint() hides the hint if no glyph. Triggers = slot_prev/slot_next (axis 4/5, step on press).

## Calls
## Done
## Next
