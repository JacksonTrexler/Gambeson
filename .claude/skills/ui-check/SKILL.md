---
name: ui-check
description: See and describe Gambeson's UI yourself. Use after any change a player could see (a .tscn under Scenes/UI, HUD.gd, a Control script, theme.tres, Ui.gd, HudTuning, ScreenFit, InputScheme), when a brief or the user mentions layout, a screen size, phone, portrait or a screenshot, and before asking the user anything about UI.
---

# ui-check

The user doesn't want to be the eyes. You take your own screenshots, read the layout as text, decide what's wrong, fix
what's a fact, and bring the user only a real direction call, with the picture attached.

## Run it
- Before you change anything: `Util/ui_check.sh out=.ui-check/before` (quick: wide, portrait, four_three; entry and turn).
  Add `states=` for the screen you're touching (entry, settings, prep, turn, adjust, docked, log, spellbook, sheet, help).
- After: the same with `out=.ui-check/after`. Before landing a layout change, run `sizes=all states=all` once.
- Quick takes about 25 s, all (8 sizes x 8 screens, 64 shots) about 1 m 40 s (measured on a 4-core Linux box). It needs a
  display: on the Mac a borderless window steps through the sizes; on Linux the script starts Xvfb and the Compatibility
  renderer, no GPU needed. `GODOT=/path/to/godot` if it isn't on the PATH.
- If a capture reports a `window` error, the OS refused the size; the pictures from that run aren't at size.

## Read it, cheapest first
1. `report.md`: one line per problem, worst first, with the region, node and every size it shows at.
2. `<state>-<size>.layout.txt` for the region in question: every visible control with its rect and text. Most layout
   questions are answered here without a picture.
3. Only then the pictures: `sheet-<state>.png` (all sizes side by side) to see the whole, `<state>-<size>.png` to look close.
   Look at every screen your change touched, even with no findings: the checks find facts, not slop.
4. Judge what you see with `docs/direction/ui-design.md` (zones, spacing, composition) and the UI bar in
   `docs/direction/quality-bars.md`, and name places with `docs/ui/regions.md`.

## What to do with a finding
- **ERROR (offscreen, spill, window):** yours to fix before landing. A `window` error means the capture isn't at size, not
  that the game is wrong.
- **WARN (text-cut, overlap, covered, text-small, tap-small):** fix it if your change caused it (compare before and after).
  Otherwise list it as found, don't fix it unasked. Small text and small taps at portrait are known for now: the 480x270
  design draws at 2x there (F292). Record new ones, don't ask.
- **NOTE (prose):** a sentence in a menu is slop by the user's rule. Cut it or turn it into a signal if it's in your
  change; otherwise list it.
- A threshold that's wrong for a screen is a T1 reading: change the const in `Util/ui_check.gd` and say why.
- Ask the user only for T3 direction (`docs/direction/autonomy.md`): what a screen is for, which panel goes, a new screen.
  Then attach the sheet, name the region and size, and give two or three options of one line each.

## Report it
One line per issue in your plan and report, in this shape:
`UI <region> at <sizes>, <state>: <what, with numbers>. <cause: node or script>. <fixed | left: why>. Seen: <png path>`
e.g. `UI dock at portrait, turn: End turn spills 14 px past the left bar. Dock HFlowContainer doesn't wrap. Fixed: wraps to a second row. Seen: .ui-check/after/turn-portrait.png`
In the plan's Shots section, give both folders and the count line from each (`UI-CHECK 3 errors, ... -> before`, `... 0 errors ... -> after`).
Captures stay local (`.ui-check/` is ignored): cite paths, don't commit pictures. The user can still send a screenshot;
when one comes, name the region and size it matches, run the check at that size, and answer from your own capture.
