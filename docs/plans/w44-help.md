# w44-help (card B2)
Baseline suite: 14621 checks (1313 tests) with my change (14189 / 1304 at w44-settings).

## Readings
- The user (12-10): "move wiki / game info into a separate help menu"; HTML / local pages for settings and help "easier / better for long term development?"; "in-game help docs double as project documentation: agents should be able to look at the help docs like a player might".
- Godot has no HTML / webview renderer (third-party webviews are heavy, platform-limited), so: Markdown in the repo, converted to BBCode for a RichTextLabel. Settings stay native controls.
- The Guide was 6 hand-written pages in `Scripts/Guide.gd` (`PAGES` const) + 4 pages generated from `Glossary.TERMS` by kind (`GLOSSARY`), shown as a Settings tab.

## As built
- `docs/help/*.md`: `index.md` ("Contents", lists the pages in menu order as `- [Title](id.md)`), `play skills hotbar character persona board` (migrated verbatim from Guide.gd, `[color=..]` words kept as the one BBCode passthrough), `checks conditions ground terms` (stubs holding `<!-- glossary: check damage -->`; generated in game from Glossary.TERMS of those kinds, listed and linked from the index).
- `Scripts/Markdown.gd`: headings, paragraphs, `-` / `1.` lists, `>` quotes, fences, `---`, bold, italic, code, links (`page.md` -> `page:id`, `term:save`, `https`), comments dropped. `#fragment` on a page link is ignored.
- `Scripts/Guide.gd`: reads the files (`Guide.source/ids/title/text/has/resolves/kinds/terms`); `{action}` keys and `{tempers}` still substituted. Generated pages now run each definition through `Glossary.rich`, so terms in them are clickable and no raw `{k:..}` shows (was a bug: Weeds showed `{k:brush}`).
- HUD: new `Help` panel (page buttons left, RichTextLabel right, Back and Close), `HelpIcon` ("?" glyph in `IconButton`) in the dock, `toggle_help()`, `open_guide()` / GuideLink "i"s / clicked terms open it (names kept); `meta_clicked` handles `page:`, `term:`, `http`. Guide tab removed from Settings; Help joins `_close_panels`, `_panel_open`, the turn-clock pause.

## Calls (guesses, for the questions list)
1. Format: Markdown + `Markdown.gd` converter (the host's answer), not HTML.
2. Names: "Help", "Contents" (the index page's title, shown first in the menu), no `??` (the user's word "help", "wiki").
3. Panel 400x240 centred, page list 70 wide, font 6 (as the old tabs). Opens on Contents from the ?; the "i"s open their page.
4. No hotkey for Help (the key map needs a project.godot action); the ? button and each panel's "i" open it.
5. Back keeps a trail of pages since the menu opened.
6. Export: non-resource files need `docs/help/*` in an export preset's include filter (no preset exists yet).
7. Follow-up F-item for the host: agents should read `docs/help/` first, and keep it current when a rule changes (builders can't edit CLAUDE.md).
8. Generated pages are not in the .md: an agent reading `checks.md` sees the note, not the terms (Glossary.gd has them). A `Util` dump could write them out; undone.

## Tests
- `glossary_test.test_guide` (rewritten): every file in docs/help is in the index and each listed page exists; each page converts, parses in a RichTextLabel, has no placeholder or Markdown left; every link in every page resolves; converter spot-checks.
- Updated to the new rule: `hud_test` (the Guide is no longer in Settings: the ?, Help pages, Back, a page link), `ui_small_test.test_settings_reset` (Stats tab for "nothing to reset").
- Mutation: `Guide.resolves` always false -> 10 failures; no bold in the converter -> 1 failure (both reverted).
