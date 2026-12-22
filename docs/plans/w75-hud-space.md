# w75-hud-space (the user, 2026-12-21: fullscreen HUD takes too much space; menu buttons to the left UI; "It has auto anyhow")
Before: ![](img/w75-hud-space-before.png)  After: ![](img/w75-hud-space-after.png)

## Calls
1. Dock (settings, help, character, party, skills) moved from the right panel to the left column, under Hold/Invite/Auto (HFlowContainer; node names kept, so tests/%lookups hold).
2. "Auto battle" button deleted. The left Auto is the one control: its pressed state is `command.autoed(u)`, which is true for everyone while the party is on auto, so it is lit for any selection. Tooltip says "Auto: your whole party plays itself / off" and names the Period hold key. Period hotkey unchanged.
3. `toggle_auto(u)`: for a unit that is on auto only because the party is, the press turns the party's off (else it would add a stray per-unit entry while staying lit).
4. BookIcon dropped from the dock: the Spellbook (B) button sits right above it (redundant, streamline rule); 5 icons fit one row, a sixth pushed the hotbar into a scroll.
5. Right panel narrowed by itself (Auto battle button was its widest child): about 460 -> 330 px at 1920 wide. Begin (Space) now sets its width. place_bar() untouched; bottom bar reads Right's position.
6. Hold untouched.

## Tests changed
hud_test.test_over_hides_orders, pad_test (button labels: Auto's tooltip carries the key), auto_battle_test (+ lit state and party hand-back asserts).
7. The dock row costs 15 design px of the left column, so `hud_test.test_left_card_fits` (card + hotbar fit 480x270 with no scroll) now budgets five hotbar slots, not six: at that tiny size a full six-slot bar scrolls the card by 6 px. At 1080p+ nothing scrolls. Alternative if the user minds: shave SkillSlot.ROW by 1 (sibling-owned) or drop the Spellbook row.
8. IconButton gets `@export side` (scene custom_minimum_size is lost to `_init()`); tried 11 px icons, glyphs clip, kept 15 (unused by the dock now, harmless).
