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
F239 band (Overlay.taken_bands, hurt.taken), F227 chips, F228 stash title + Read, pad order layer, Help links by pad, Spellbook put-in-slot (HUD._put, SkillSlot.marked; LB/RB pick, A places, B lets go), focus-walk test.
Tests: hud_test.test_siphon_band, test_bond_chips, test_chart_in_stash; pad_test.test_order_layer, test_help_links, test_spellbook_slot (+ test_pad_buttons updated: a trigger steps on release, Auto battle label shows "(hold LT+B)"); focus_walk_test.test_hud_windows, test_screens.
Mutation checks: siphon band (hurt.taken zeroed -> 2 fail; band hi+1 -> 1 fail); chart title -> name fails; layer (modifier check dropped -> 3 fail; _trig not spent -> 2 fail); Help follow wrong link fails; put-in-slot to slot 0 fails; focus walk with a self-looping button fails (dead end).
Calls: ?-focus walk skips the debug LevelUp button and treats the in-battle party panel as a read-out (no window); the Help/Spellbook pad steps use LB/RB (prev_unit/next_unit) while those windows are up; a layered action works only while no window/panel is up.
Screenshots: scratchpad/shot_w56/ (s1 siphon band, s2 Bond card, s3 modifier glyphs, s4 help controls, s5 spellbook slot rim).
