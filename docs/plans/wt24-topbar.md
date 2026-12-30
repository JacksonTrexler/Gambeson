# wt24-topbar (w-icon-topbar-text, ?982)

Goal: the standalone icon_builder's top bar (portrait) had 5 text-small warnings; fit them.

## Cause
Not a missing `Chrome.watch` (it was there). `Chrome._size` cached a control's font size at its first fit (16, before `Ui` theme scaling by window); the theme later gave 7, so `was[0] < font` failed and no override was set, while taps (min size) did grow.

## As built
- `Chrome._size`: with no override standing (ours or its own, `was[1]`), the size is read afresh each fit; a standing override keeps the cached original.
- `forge_shell_test.test_the_icon_tools_and_the_crucible_fit_a_finger`: a lone `IconBuilder`, theme font shrunk after its first fit, mobile fit gives >= 8. Mutation: reverting `_size` fails it.

## Calls
- [T1] Fixed in Chrome (generic), not per-bar: any watched/swept control whose theme scale moves would have gone stale.

## Shots
- before: icon_builder x 8 sizes `UI-CHECK 2 errors, 5 warnings` (errors = `window` OS size, as before); after: `2 errors, 0 warnings`.
- forge set (icon_builder, skillforge, skillforge_icon, allforge, crucible, soulforge, unit_builder): 75 -> 70 warnings (rest tap-small, untouched), same window errors. Seen: icon_builder-portrait.png.
