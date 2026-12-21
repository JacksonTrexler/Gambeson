# w77-one-bar: one bar, the log as a window, battle-HUD deslop, full screen

Source: the user's 2026-12-21 UI message (`docs/agents/answers-2026-12-21.md`, last section), F291, F292.
Baseline suite: 15816 checks, 0 failed (1439 tests). Final: 15812 checks, 0 failed (1439 tests).

## Calls (each a question for the coordinator)
1. **Left bar layout.** Top to bottom: card, hotbar, traits, Orders (Hold/Prep/Invite/Auto), then the turn foot: one row of turn order + Round, then the dock (two rows: Cog Help Character Party Skills / Book Log End turn).
   The old layout had about 1 px of slack under the "card + five slots fit 270 without a scroll" rule (hud_test.test_left_card_fits), so the foot had to fit in the space the Spellbook button row used to take.
2. **Turn label folded into the turn order.** No "Your turn / X's turn" label. Each side is a chip: its colour swatch and initiative total, with the side whose turn it is lit (gold if yours) and the rest dimmed. The faction name and "(you)" are in the tooltip. The turn band still announces each change, and End turn is greyed when it isn't your turn. Round shows as "Round N" on the same row. The row is hidden in prep, since there's no roll yet.
3. **Spellbook button became a dock icon** (the `book` glyph, `%BookButton` kept). Its key is in the tooltip.
4. **End turn sits in the dock, after the icons**, labelled "End turn" / "Begin" / "Pass" (during your interrupt) / "Ending...". Its key moved to the tooltip (pad_test updated) because "End turn (Space)" doesn't fit beside the icons. Begin keeps its Primary gold.
5. **Dock icons are 13 px** (were 15), with no row gap, to fit the 270 rule.
6. **The bar no longer slides away with nothing selected.** Its unit half (card through Orders) fades and stops taking clicks; the foot stays, since it holds End turn.
7. **The bar is as tall as the design screen (264) or its content**, never past the screen, so on tall screens it is a compact top-left block, not a column with an empty middle (`_fit_left()`).
8. **The log is a window** (`%LogPanel`, the same style as Help), opened by the new `log` list glyph in the dock or the T key, and closed with Esc, Close or the icon. It counts as a window for the scrim, pad focus and cancel. Its history is kept.
9. **Refusal reasons stay**, because they are feedback, not instructions. With no Hint line they show as a short note (gold, Tip-styled) at the bottom middle of the map area, fading after 2.5 s (`_say()` → `note_box`).
10. **Full screen by default** (`window/size/mode=3`). 480x270, canvas_items and expand are kept, and so is `integer` scale_mode, but on its own it letterboxes: Godot keeps the expanded fractional design size and draws it at the floored scale, so 3440x1440 showed 645x270 at 5x with 215 px black bars. New autoload `Scripts/ScreenFit.gd` sets `content_scale_size` = window / floor(min(w/480, h/270)) so whole-pixel scaling fills the screen to within one scale step: 3440x1440 → 688x288 at 5x, portrait 1170x2532 → 585x1266 at 2x. Windows smaller than 480x270 (headless runs) keep 480x270.
11. Help `play.md`: the "click LOG" sentence now describes the log icon and the turn order.

## Removed as slop (battle HUD)
- The prep log line "Look the field over: click up to N allies…" (the phase box already counts studies).
- The `Hint` label and `_hint()`: "Waiting for X." / "X acting..." (the lit chip says it), "Ending: any key cancels" (End turn reads "Ending..."), the pick prompt (the overlay already numbers picks), "Prep: click…" (Prep N button), "The battle is over.", "Asleep." (card chips). The greyed Hold/Invite reasons moved to their tooltips.
- The LOG ▸/▾ title, the LogLine and the LogGap.
- `BookGuide` and `SkillsGuide` (the "i" links). The ones on CharacterSheet and PersonaPanel are left as they were.
- `BookHint` ("Only your own units' hotbars can be changed.").
- `InitFoot` ("Any key skips" / "X goes first"). The first side's row now stays lit and the rest dim.
- The basic-command aim note "X: click the ground (…)".
- The interrupt note "X: one free action, or End turn to pass": a "Free action" float plus End turn reading "Pass".
- The Strategies picker's "Choose up to N (n chosen); none: each squad decides" became an "n/N" chip.
- The Meditate respec "Move up to N points: one down for each up" became an "n/N" chip.
- Kept: the phase box "Study: …" (a count) and the band's "Your turn · Round N" (state, not how-to).

## Tests
Updated: hud_test (corner panels, fade → unit-half fade, tip clears the bar, guide link via group, no Hint), pace_test.test_log (rewritten as the one new rule: the log window keeps its lines across open and shut; mutation-checked by clearing on toggle, which fails 2 checks), autoend_test (countdown on End turn, greyed reason on the tooltip), prep_test, warcry_test (no `_hint()`), pad_test (keys on tooltips), passive_signs_test (one log box).

## Shots
`S/w77-shots/<WxH>-prep.png`, `<WxH>-turn.png` for all 8 sizes, plus `1920x1080-log.png`. Driver `S/w77/shot.gd` (forces a borderless window of the given size after fullscreen settles), runner `S/w77/all.sh`.
Portrait 1170x2532 is usable but small (2x): the map sits mid-screen and the corner panels follow the map's corners.

## Undone
- Turn shots catch End turn greyed while the allies' opening resolves; this is driver timing, not layout.
- The bottom hotbar on portrait (w78-controls).
