# w52-hud-legibility (track U, wave 52)
Card U (see S/briefs/w52-hud-legibility.md). Words: docs/agents/answers-2026-12-12b.md. Baseline: 14812 checks, 0 failed (1338 tests) on 4af23fd.

## Readings
- Auto-end counted AP-tapped units only; now a unit that `command.can_order` but has no skill it affords (may_use + can_afford, not rest-tapped) and no neighbour tile `battle.walk(.., true)` reaches counts done (`HUD.could_spend`).
- w51's 3-autoend shot was Nemes's turn (the driver never waited for the player's): the shot needs the player's turn.
- Subtitle "Lv 8 Human Adventurer" is 66 px in ~52: Lv goes to a chip, the kind shrinks to Ui.SIZE_SMALL before it scrolls.
- The left card on a six-slot leader scrolled pixel-wise, cutting the hexagon: VScroll `rows` mode snaps the pane to whole rows.
- Theme has Display (14) and Small (6) variations; hud.tscn literal sizes move onto them.

## Calls (each a ?-question; the floater numbers them)
1. **"Nothing to spend AP on"** = no skill `Command.may_use` and `Unit.can_afford` (not rest-tapped), whatever its target, and no neighbouring tile `Battle.walk(.., expected)` reaches. A skill with no foe in reach still counts as spendable (the player may walk toward one); only the AP/slot/walk facts decide.
2. **Level a chip, kind full width.** "Lv N" is the first chip on every unit it is known for; the kind ("Human Adventurer", 56 px at 6) moved out of the Names column (52 px) to a row of its own under the head, the card's whole 81 px, so it rests uncut: one row (7 px) taller. A MarqueeLabel shrink was tried and dropped (the subtitle is already the 6 px floor).
3. **Left pane in whole rows** (`VScroll.rows`, the card pane only): as tall as the whole rows that fit from the first showing, one wheel/pan step moves a row, the pixels left over go to the column's Spacer; an up chevron joins the down one (more above). A row = a child of the card, a VBox inside it (Rows) counts by its own children.
4. **hud.tscn sizes**: Banner and OverTitle onto the theme's Display (14); BandTitle 16 to Display 14 (no 16 on the scale: the turn band's name is 2 px smaller); BandSub and TipLabel onto Small (6); SkillPoints already Chip (6).
5. **Floor**: card names, keys, ranks, "empty" and "(cont.)" and the TickCounter digit at `Ui.SIZE_SMALL` (6). The card is 3 px taller (`HudTuning.card_height` 34 to 37, icon unchanged at 17 px) so the name has a line above the key's; TickCounter `radius` and `guess_ring` 3.6 to 4.0 to hold a 6 px digit.
6. **Fast enemy turns, unseen side**: no band at all (was the shorter quiet one); the opening Initiative roll is skipped when an unseen side goes first (when the player or a seen side opens it still plays: it shows the player's own dice).
7. **Follows beat**: a packmate's free step is a "X follows" item in the beat line, before its blow ("↳ Wolf follows · Wolf Strike I -> Foe -3 · ..."); no distance in it.
8. **Tooltips (HUD.gd, audited)**: strategy picker: what each strategy means is now a muted line under its button (it was hover-only; Blitz/Haunt/Quash say little); greyed End turn loses its tip ("Not your turn" repeats the turn label and the hint line); open party slots lose the party help (the title's "(?)" carries it). Kept as explaining a number or symbol: clock, initiative, roster HP, party help, End turn/Hold tips (what the button does), greyed Hold/Invite reasons (backlog: hint line), slot lock/suppressed, hover unit line.
9. **Plurals**: 21 sites in HUD.gd and SkillSlot.gd (none in UnitCard) to `Prep.s(n)`; the y/ies ones left (Prep.plural covers other shapes).

## Done
1. Auto-end unspendable AP (HUD.could_spend; autoend_test test_unspendable_ap_is_done; mutated: walk branch always true, skills ignored).
2. Unit card: Lv chip, kind under the head; rows pane (VScroll rows; ui_small_test test_rows_pane, mutated: window height = room); sizes (hud.tscn, SkillSlot, TickCounter).
3. Fast enemy: `_band_secs`/`_side_seen`, intro skip (autoend_test test_fast_enemy_unseen, mutated); follows beat (test_one_beat extended, mutated).
4. Plurals; tooltip audit (ui_small_test test_strategy_picker_says_what, mutated); hud_test chips[0] reads updated for the Lv chip.
Shots: S/shot_w52/{a,b,c}: b/3-playerturn, b/5-card-row2 (six-slot leader, left pane), c/4-autoend, c/7-fast-enemy-a (no band, concealed side), b/9-bottom (cards at 6 px).
