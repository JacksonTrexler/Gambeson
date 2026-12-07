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
- Built: tag `brush` (Glossary, Tags); Terrain/reeds.tres + Tiles/reeds.png, in meadows tile set (source 1; wet_rock as alt 4 of source 0); Tuning/locale.tres (LocaleTuning.gd: lake/brush numbers); SpawnTuning lake_undines/perch_rocks/perch_sirens.
- Battle: `screens` flag, `screened()`, in_range() skips screened eyes; `lie_low()` from end_turn's rested branch (Hide effects, rolled and watched like a cast, free).
- Meadows: lake_of(chunk) pure from seed; ground_at reads lakes of the 3x3 chunks; rocks part of ground_at (order-independent); _found adds Locales (perch first) when the home chunk is made; dwellers queued, placed on the first demon turn (_populate; tests with spawns off see none); residents excluded from alive_demons.
- Extra guesses: lake chance 0.3/chunk, undine_chance 0.6, perch_chance 0.5, radius 2-3.5, shallows 1.6, reed band 1.4, wobble 1.2; locales named "Lake N", "Siren's perch N" (N unique: Memories keys places by name); tile art is a flat placeholder.
- Tests: Tests/reeds_test.gd (rest-conceal, sight screen: both mutation-checked), meadows_test.test_lakes. Suite 12643 -> 12656 checks, 0 failed (1182 -> 1185 tests).
- Undone: Tall grass not brush; HUD/overlay of the sight screen; AI avoiding reeds when hunting.
