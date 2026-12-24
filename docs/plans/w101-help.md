# w101-help (cards w100-help-verify, w100-help-numbers; ?903)

## Facts
- `help.py gen` then `check` on f3c6e3f2: generated pages unchanged (4 pages, check ok).
- The four new pages (casting, reticle, clock, adjust) are in index.md; `glossary_test.test_guide` covers listed, links resolve, no leftover `{`/Markdown.
- Markdown.gd drops `<!-- -->`, so an inline marker costs nothing in game.

## Numbers (w100-help-numbers)
- Hand pages mark tuned numbers `<!--n:key-->text<!--/n-->`; `Util/help.gd` `fill()`/`figure()` sets the text from CastFillTuning, FeedbackTuning, HudTuning, CastFill.impact. `help.py gen` rewrites the pages in place; `help.py check` fails (`stale: casting.md`) when a page differs. Keys: fill_base, fill_floor, fill_cap, impact:<charge>, fail_below, opacity_min, amber_at, red_at, tension_span, section_gap.
- Mutation: impact_cap 0.8 -> 0.7 in Tuning/cast_fill.tres: check failed on casting.md; reverted.

## Calls
- [T1] Generate in place with markers (pages stay readable raw as docs/) rather than `{placeholders}` (would show braces to a docs reader) or a drift-only check; one mechanism, `help.py check` already runs it.
- [T1] Also marked adjust.md's UI-opacity floor and default section gap (same cheap path). Left as prose: "two thirds / half" (derived from extra_slow), "1 to 8" (an export_range), Relaxed "halves", Slapdash "half filled" (equals fail_below, prose kept).
- [T0] No new test: `help.py check` is the drift guard; glossary_test.test_guide already renders the pages.

## ui_check (w100-help-verify)
- Help window at wide (480x270): 24 page buttons in a plain VBox made the window 375 px tall, ERROR offscreen x16. Fix: `GuidePages` sits in a `PagesScroll` ScrollContainer (`Scenes/UI/hud.tscn`; `%GuidePages` unchanged). After: 0 offscreen; only the OS-size error for portrait (the display gave 1170x2104) and small-text/tap warnings that predate this.
- [T1] fixed in the scene, not by shortening the list; all four new pages list and link.
- The scroll broke `focus_walk_test.test_hud_windows` (the focus search skips scrolled-out buttons: 9 unreachable). Fix: `HUD.show_guide` chains the page buttons' top/bottom focus neighbours by hand. [T1]
- Full suite: start 16916/0; one run had 5 `forge_editor_test` failures (subprocess recipes under load; pass alone, 40/0).
