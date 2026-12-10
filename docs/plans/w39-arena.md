# w39-arena (Card D)
Goal: scenario Arena (user 2026-12-10): player + 1-2 opponents / more factions fight in a configurable arena of combatants + modifier tags, floodable to a level; a playground for set-piece / procedural generation by tags.
## Calls (guesses; Tuning/arena.tres, Arenas/*.tres editable in the Inspector)
- w38 B1 (Danger Zone / PoI Locales) had NOT landed in the tree: reused the existing Locale (rows/key set pieces, Battle.locales) and Terrain tags; no parallel Danger Zone code. Revisit once it lands (a piece's Locale may then carry PoI tags).
- Data: ArenaSetup (name, sides, modifiers tags, size, seed, flood_level), ArenaSide (faction, tags, count, level, scenes, player), ArenaPiece (tags answered, Locale set piece x count, and/or terrain scatter x share), ArenaTuning (heights, clear, spread, gap, pieces). Names are generic, no ?? added (the user's words: Arena, modifiers, flood); piece tags (pond, ruin, islet, shrine, bramble, reeds, trap, rough...) are existing terrain words; ArenaPiece/ArenaSide/ArenaTuning are plain code names.
- Generator = static `Arena.generate(battle, setup, rng)`: heights (noise 0..6, hill_gain 1.8, hill_scale 0.09), grass, scatters, set pieces (60 placement tries, clear of anchors and each other), then flood. Returns {heights, anchors, pieces, scatters}. Any scenario with a Battle and Map can call it.
- Flood: tiles with height < flood_level get Battle.flood(depth = level - height, capped max_depth 5, turns 0 = never drains). Anchors (clear 5) raised to dry. Flood layers had no drawing at all: Overlay._stack now washes `flood` layers blue by rank (benefits Well Up too).
- Modifier tags are matched to pieces by tag; an unanswered tag does nothing (open for later content: add a piece, no code).
- Sides: ring round the middle, two face each other along x; combatants = named scenes, then pool units by faction + tags (Army.pick), else class units (Bedlam.class_unit, lifted static from Bedlam, same tuning). Aloof/neutral factions (Olent) fight as a stance copy. Player side flag overrides Game.starter faction; joins behind the line.
- Entry scenario "Arena" opens Scenes/arena_setup.tscn (ArenaScreen, built in code), edits a copy, Save preset writes Arenas/<id>.tres (else user://arenas), Start sets Arena.chosen. Presets: Duel, Flooded Ruins (flood 3), Three Way Brawl (Lancin/Nemes/Olent, flood 1).
- Locale.footprint() added (size from rows).
## Tests
Tests/arena_test.gd: test_flood_level (depth = gap, anchors dry, level 0 dry), test_modifier_pieces (ruin piece as Locale with rows laid, scatter, unanswered tag none, sides' counts). Mutations: flood `depth > 1` fails flood test; piece placement off fails the pieces test.
Shots: scratchpad/shots-w39-arena/{setup,flooded}.png
## Undone
Heights not shown on dry ground (only through water); no per-side gear/army (Army.muster) integration; setup screen not exposed to gamepad polish.
