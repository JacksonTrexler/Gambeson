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
