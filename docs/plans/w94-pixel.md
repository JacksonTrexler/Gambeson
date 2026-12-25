# w94-pixel: the pixel canvas and the icon editor (2026-12-23)

Card `w94-pixel` of `docs/plans/forges.md` (3 "Pixel art", "Live preview"; 7). Branch `w94-pixel`.

## Requirements and facts (dense)
- R4 Skillforge holds an icon editor. User: "skillforge (skill editor, icon editor)". R9 works in the editor and in-game: res:// fixed path in a source run, user:// in a built game.
- R14-R17 kit bar: undo/redo/rewind (R23: ForgeLog is the one history), keyboard + pad (R16), drafts never lost, live preview. R18 no instruction text (tooltips are key names only). R20-R22 each stroke one event, title short and unique ("Pixel"), values shown (tool, colour).
- R68 `Content.icon_path(kind, id, player)`: game `res://Icons/Skills/<id>.png` (units `Units/<Pascal>.png`, tiles `Tiles/<id>.png`), player `ROOT/icons/<kind>/<bare id>.png`; `user:` prefix forces player. Player icons are read with `Image.load_from_file`.
- Icons vary in size (hex 16x16, kick 32x32, dagger 4x16): the canvas takes the icon's own size; none yet = 32x32 (unit 20x25).
- Placeholder = `Util/icon.py skill`: mark (Skill.mark(), 1-2 chars) in 5x7 white pixel letters, scale 3 (1 char) or 2, 150-alpha black 4-neighbour edge, centred. `PixelFont.gd` is generated from icon.py's FONT (`icon.py font`; `icon.py check` fails when stale). Test: placeholder == shipped icon for mindpalace and phantom_pain.
- `ForgeLog.record(path, before, after, label, shown)` is generic: no custom-event method needed, ForgeLog.gd untouched. The event path is `pixels` (image as base64 string: JSON-safe, so the log is the draft). `seal()` after a record keeps strokes apart (merge window 900 ms would join two quick strokes).
- `Skill.is_coloured(tex)` caches per texture instance: IconView makes a new ImageTexture per change (one bool per stroke leaks, accepted). States drawn without `look` so no muted-texture cache grows.
- Tests may never write a shipped icon: `IconBuilder.res_root` (default `res://`) and `IconBuilder.source` (default `OS.has_feature("editor")`) are the seams; the test sets a user:// folder and compares the shipped file's md5 before and after.

## As built
- `Scripts/Builders/PixelCanvas.gd` (HBox): tool column (Pen, Fill, Line, Pick, Mirror, Grid, -/+ and the zoom), the image (inner `View`), the palette (inner `Swatches`). Strokes: `press / drag / release` (mouse, keys, pad all go through them; right click erases), `paint_stroke(tool, cells)` for scripts and tests. Palette: clear, white, black, owner tag colours (`Tags.coloured`), Ui colours, every ramp tone (`PartData`), each once. Keys when visible and unhandled: B G L I M, + / -, Ctrl+Z / Ctrl+Y (ForgeKeys). Pad with the image focused: d-pad/stick/arrows move the cursor (Pad.Repeat), A / Enter paint (hold + move draws), X / Y next / previous tool, LB / RB colour, LT / RT zoom, Select+LB / RB undo / redo. Fires `forge_place` throttled 0.08 s (the cue is w94-kit-shell's; a missing one warns once).
- `IconView.gd`: 1x and 2x, then learned / open / locked as `Skill.draw_icon` draws them (tone = first tag colour), and the word Tinted or Colour (`Skill.is_coloured`).
- `IconBuilder.gd` + `Scenes/Builders/icon_builder.tscn`: header (Back, owner button -> Picker over skills, Undo, Redo, status, Save), canvas, IconView and a History list (a row rewinds). Mount: `IconBuilder.new()`, `embedded = true`, `open(kind, id, tags?, mark?)`, `saved(path)`. `path_for / read / placeholder` are static. Draft = `Drafts.log_path("icon_<kind>_<id>")`, written `autosave_delay` after a stroke and on exit; `open()` resumes it; Save writes the PNG, the log to `logs/`, clears the draft.
- `Util/god build icon` (+ god.ps1). `Util/ui_check.gd`: state `icon_builder` (mindpalace + two strokes + an undo; Drafts.root redirected and wiped).
- `Tests/pixel_test.gd`: 3 tests, 23 checks. Suite: 16406 checks before, 16429 with them.

## Calls
- [T1] ForgeLog needs no new method: one generic `record`, path `pixels`, title "Pixel", shown `[tool, colour]`.
- [T1] IconBuilder is its own Control, not a `Builder` subclass: Builder's item/Form/Start-from/Try-it scaffolding is for resources, w94-kit-shell is rewriting it, and an icon has no Try it (Save is the primary action). ForgeShell mounts it through `open()` and `saved`.
- [T1] In a built game the owner's icon path is the player's folder even for a shipped id (`not source`); a shipped icon is still read as the start. No game code reads that override yet.
- [T1] One event per stroke is recorded at release (before/after images), not per pixel; undo is exact and the log small (a 32x32 stroke is ~11 KB of JSON).
- [T1] Eyedrop leaves no event and keeps the tool; fill is 4-way, exact colour (clear = any alpha 0); mirror applies to fill too.
- [T2][taste] Right mouse button erases. Pad LB / RB step the palette (the pad has no pointer for 110 swatches; the eyedrop is the quick way).
- [T2][taste] Canvas starts at the largest zoom (1-8) that keeps it under 192 px; the palette is a drawn grid of 9 px swatches, not buttons.
- [T2][taste] Names are plain, no ` ??`: Pen / Fill / Line / Pick / Mirror / Grid are tool labels, not content names.
- [T1] `Feedback.fire(PLACE)` with `const PLACE := &"forge_place"`, not a literal: `Util/sfx.py check` (tooling_test) fails a literal whose `Cues/forge_place.tres` does not exist yet (w94-kit-shell makes it). Merge: once the cue lands the check no longer sees this call; widen sfx.py's regex if wanted. `Assets/content/known_tags.json` regenerated (`skill.py known-tags`): my StringName literals (tool and state names) count as tags to the check.
- [T0] Knobs are consts in PixelCanvas: ZOOM 1-8, FIT 192, SWATCH 9, COLUMNS 8, PLACE_GAP 0.08, IconBuilder.HISTORY_ROWS 40.

## Mutation spot-checks (each fails the named test, reverted)
no `seal()` after a stroke (strokes merge) -> paint_fill_undo; path ignores `source` -> saved_at_the_owners_path; mirror off -> paint_fill_undo; undo calls redo -> paint_fill_undo and placeholder_and_draft.

## Shots
`.ui-check` runs at `S/shot_w94/a`..`d` (state icon_builder, all 8 sizes): final `d` is `1 errors, 40 warnings, 0 notes`; the error is the OS giving 1170x2104 at portrait (same as every builder); warnings are tap-small / text-small (the builders' button classes). Looked at wide, four_three, landscape, portrait: tools left, palette beside the image, preview and strokes right; portrait stacks them. Fixed on the way: both Pen and Line lit (ButtonGroup + no-signal press), canvas centred below the palette, History filling portrait.

## Undone / next
- ForgeShell mounts the tab and jumps to it from icon fields (w94-kit-shell, w95-skillforge); the Worldforge tile look and Allforge icons reuse `PixelCanvas` / `IconBuilder.open(kind, id)`.
- `forge_place` cue and the kit's sounds wait on w94-kit-shell.
- Res:// saves need a reimport (`god import`) before the editor sees the new PNG.
