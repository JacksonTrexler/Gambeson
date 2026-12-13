# w56-hud-reach (track U)

Baseline: 15184 checks, 0 failed (1371 tests)

## Readings
- F239: Battle.foresee().taken {lo,hi} exists; HUD._hurt() zeroes d when taken present and drops it; Overlay.draw_top draws hurt on hp_bar only.
- F227: Unit.bond_points(); UnitCard rows/chips from HUD._card_rows (pet loyalty chip?).
- F228: stash rows (CharacterSheet) show it.name; Item.title() has place; chart use is "Use" via _on_used_up -> battle.use_item (no read verb).
- Pad: Pad.glyph(action) reads InputMap; hint() hides the hint if no glyph. Triggers = slot_prev/slot_next (axis 4/5, step on press).

## Calls
- F239: band on the map Energy bar only (Overlay.taken_bands(): sure part lo, then lo..hi lighter), white pulsing; HUD.hurt.taken carries foresee's {lo,hi}. Reserves share the figure (taken covers both) but only Energy gets a band.
- F227: chips "Bond N" (keeper) and "Loyalty r/cap" (pet, Partners.cap) via HUD._bond_chips on own-side cards.
- F228: stash rows use Item.title() (place first); chart button says Read (Item.is_chart()).
- Pad layer: hold either trigger + X Hold, Y Invite, A Hurry (held), B Auto battle (held). Glyph "LT+X". A trigger tapped alone steps the bar on RELEASE now (so a held trigger is a modifier). Layer ignored while a window/panel is up. Hold wording in hud.tscn replaced; tooltips set in _refresh_buttons.
- Help links: LB/RB step a page's links (bgcolor-tinted, scroll), A follows, focus change lets go. Pad only (keyboard Tab untouched).
- ?-calls: modifier = triggers (not LB+RB: their own actions fire on press); Hurry/Auto held semantics kept.

## Done
F239, F227, F228, order layer, Help links (tests: hud_test siphon_band/bond_chips/chart_in_stash, pad_test order_layer/help_links; mutations checked).

## Next
Spellbook put in slot N (LB/RB mark a slot, A places), focus-walk sim, screenshots, suite, launch check, backlog.
