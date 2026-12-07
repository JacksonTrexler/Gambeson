# w32-meadow-locales (card 6, F139)

Goal: Meadows locales: Lake (pond blob, shallows, reed patches; Undines 1-2), Siren's perch (2-5 rocks off shore, Sirens 1-3), Reeds tile as `brush`.

## Readings
- `brush` was only a Meadows tile key (tall grass) and a squirrel-form ground word; no tag. Made it a tag (mechanic.py, --human, ground): rules read it, not the tile id.
- No line of sight exists (Perception is distance only: Battle.in_range()). Added the one generic seam there: `Battle.screened(a, b)` counts `brush` tiles strictly between; flag `Battle.screens` keeps the walk off maps with none.
- Siren already lures (bio behaviour `lure`, Sing's entrance draw, Drown): no new lure hook.
- Locale = rect + tags; Memories keys a place by name, so each lake/perch gets a numbered name.

## Calls (all guesses unless said)
- Reeds: tags water,wet,shallow,shrubbery,brush; enter 3 (shallows 2 + 1), depth 1, douses, passive concealment +1 (as Tall grass). Name "Reeds" (user's, no ??).
- Tall grass is NOT tagged brush (user said reeds only); one tag would make it block sight too.
- Rest-conceal: a unit ending a resting turn on brush tries Hide (Skills/hide.tres, via Tuning/locale.tres) at max(its Hide rank, `lie_low_rank` 1), free, rolled and watched like a cast.
- Lakes per 12x12 chunk: chance, radius, ring widths, wobble, sight-block count: Tuning/locale.tres. Counts (undines 1-2, perch rocks 2-5, perch sirens 1-3) in Tuning/spawn.tres as the brief said.
- Residents (lake/perch dwellers) are demons but don't count against the spawn cap; they count as kills.
- Lake water is `pond`; perch rocks are Wet Rock tiles on water next to shore.

## Done / next
