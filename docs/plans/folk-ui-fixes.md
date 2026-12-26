# folk-ui-fixes (PR 15 UI review; branch off bioforge-2 6f5e786a)

## Facts
- Tavern/Bioforge fit every design size from 480x270 (ui_check sizes=all: 0 offscreen); only the portrait `window` error (Mac limit).
- Focus driver: every focusable control, focused in turn, must be visible (viewport and scroll rects): Tavern 40/27 -> 0, Bioforge 67/65 -> 0 not visible (wide/landscape).

## Done
1. Tavern: `_fit()` picks the preview zoom (2..4) from the room; figure column scrolls; grid is an HFlowContainer; Kin build boxes in a 2-col grid; unit dropdown clips.
2. Bioforge: Back (Esc/B) to the Crucible (`back_scene`), debug-only Crucible tile "Bioforge" (`FORGES`, drawn glyph).
3. Bioforge Animate: columns 150 px, scrollbar clear, frames wrap.
4. follow_focus on every scroll; `Pad.watch`; Pad.FIRST on slot list / Style / Slot; tab bar Down -> tab's first picker.
5. Paint: preview at start and on tab open; painted texels framed, open ones dotted; Erase toggle; Undo (button, Ctrl+Z); canvas cursor by arrows/d-pad (edge passes focus on), Enter/A paints, Space the opposite.
6. Tavern: hair/head/helmet cells crop the head at 2x.
7. Slop: Presets heading, "Hair: hair", per-row "#rrggbb"/"x" (hex shown only for a picked colour; "Own"), repeating tooltips (swatches, wheel and cells name themselves on the status line); live-effect buttons use the effect ids (Spike, Hit Left, Hit Right, Flinch) instead of Flinch/Mirror.

## Calls
- [T2][taste] Bioforge tile is debug-only (like the UI builder): it writes folk.json and the dev tools.
- [T2][taste] Tavern zoom max 4, min 2: 3x at 480 px wide cannot fit; the column scrolls where it must.
- [T1] "Hit Left"/"Hit Right" are the effect ids' own names, so no ?? (not AI-made).

## Left
- Tone swatches and fill for Paint; joint handles by pad/keys (20); Modifiers as chips (21); Tavern slot list 2-col at short heights (16); portrait uses its width poorly (known F292); Home camera (19); folk sampler (17, 18).
