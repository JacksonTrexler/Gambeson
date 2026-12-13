# w52-hud-legibility (track U, wave 52)
Card U (see S/briefs/w52-hud-legibility.md). Words: docs/agents/answers-2026-12-12b.md. Baseline: 14812 checks, 0 failed (1338 tests) on 4af23fd.

## Readings
- Auto-end counted AP-tapped units only; now a unit that `command.can_order` but has no skill it affords (may_use + can_afford, not rest-tapped) and no neighbour tile `battle.walk(.., true)` reaches counts done (`HUD.could_spend`).
- w51's 3-autoend shot was Nemes's turn (the driver never waited for the player's): the shot needs the player's turn.
- Subtitle "Lv 8 Human Adventurer" is 66 px in ~52: Lv goes to a chip, the kind shrinks to Ui.SIZE_SMALL before it scrolls.
- The left card on a six-slot leader scrolled pixel-wise, cutting the hexagon: VScroll `rows` mode snaps the pane to whole rows.
- Theme has Display (14) and Small (6) variations; hud.tscn literal sizes move onto them.

## Calls
(each a ?-question; the floater numbers them)

## Done
1. Auto-end unspendable AP (HUD.could_spend; Tests/autoend_test.gd test_unspendable_ap_is_done; mutation-checked: always-true walk, skills ignored).

## Next
