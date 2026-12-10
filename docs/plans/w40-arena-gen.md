# w40-arena-gen (Card B)
Goal: Arena modifiers and Danger Zone's PoI share one "set piece by tags" generator; heights visible in the arena.
## Readings
w38 B1 is on main only as Behaviours/danger_zone.gd (its own poi() building a Locale by hand: a parallel path to the Arena's _set_piece). Meadows' lake locales are noise-made terrain, left alone.
## Calls (guesses, all in Inspector resources)
- `SetPieces` (Scripts/SetPieces.gd, Tuning/setpieces.tres): `make(battle, tags, rng, where)` -> {pieces, scatters}. Pieces table moved out of Tuning/arena.tres (ArenaPiece renamed SetPiece). Knobs: tries 60, spacing 1.
- Pieces `poi` (bare 7x7 Locale "Point of Interest", count 1-2) and `danger` (7x7 Locale "Danger Zone" + Spike Trap over 20% of its tiles). Rule: a piece with locale AND terrain sows the terrain over that place's tiles; terrain alone scatters map-wide.
- Danger Zone's poi() = make(.., [poi], {at}); IllusionTuning.danger_reach and poi_name removed (size and name now live in the piece). danger_zone_test updated (name literal).
- Names "Danger Zone", "Point of Interest" are the user's words, no ??. Tags `danger`, `dangerous`... no new vocab beyond `poi`/`danger` piece tags.
- Heights: Battle.heights (set by Arena.generate); Overlay._heights shades by LookTuning height_flat 3, height_step 0.07 (white above, black below), cliff lines cliff_shade 0.45 x drop (max 0.8) on edges that drop.
## Tests
arena_test: + test_shared_generator (poi via modifier, danger sows traps, direct at/size), + test_heights_shown. Mutation: no scatter -> both fail.
Suite: 15319 checks, 0 failed (1269 tests). Shot: scratchpad/shot_w40-arena-gen/m00000200.png.
## Undone
Danger Zone's hazards stay skill-side (need a caster); Meadows lakes not routed through SetPieces; no height rule (just display).
