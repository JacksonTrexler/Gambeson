# wt1-verbs: the tile verb layer, Words and the CLI; Tile tab rerouted (card in docs/plans/tileparts.md 4, wave 1; 2.2, 2.3)

## Hard requirements and facts (first, one line each)
- The user, 2026-12-27 (verbatim): "agents should be able to use similarly to humans: use hooks that both ui editor humans and agents can call similarly under same though process (want this tile to be green wet and glowy, apply poison effect on turn end etc.)".
- Meets R20-R25 (every verb one titled ForgeLog event, one undo step, one recipe line; replay from blank), R80 (`god build tile --say`, `god tile`, `--agent` credits ??), R18/R19 (refusals are words + nearest), R11 (looks from the shipped TileParts only), R10 (one tool and process: tile.py `--words` goes through god tile).
- Base: `Scripts/Forge/Ops.gd` instances (not statics: GDScript statics aren't virtual); `expand()` before parse; events carry verb/w/k/g; recipe keeps the last event per slot key (`k`), so many-valued verbs (tag, part, on_*) key on their word.
- Fact: the Tile tab's item is a TileDraft (look = pixels). A verb that changes `art` also writes `look` = `TileCompose.icon(art)` so the canvas, preview and Add to game follow.
- Fact: `Fields.gd` has an inner class `Words`, so the spec's `Words ??` is `TileWords` (class_name clash).
- Fact: no "Start from a recipe" UI existed; the seam is `Builder.open_recipe(text)` and Start from a tile with a words recipe beside it.
- Fact: Effects/venom.tres is the only Effect with stat `poison`.

## Files
new Scripts/Tiles/{TileOps,TileWords}.gd, Assets/tiles/tiles.d/10-words.json, Tests/tileops_test.gd; grown Scripts/Forge/Ops.gd (suggest: near fallback),
Scripts/Builders/ForgeLog.gd (fold_last), Builder.gd (open_recipe), TerrainBuilder.gd (verbs: Words box, Parts card, name, Enter/Exit rows; recipe
sidecar on Add; Start from opens a words recipe), TileCompose.gd + Util/tileforge.py (a `#rrggbb` ramp = dye, internal only), Util/recipe.gd (kind
`tile`, positional words, --on-step/--on-turn-end), Util/god + god.ps1 (`god tile`, `god tile words`), Util/tile.py (`new --words`), docs/help/worldforge.md,
Tests/soulops_test.gd (+1 assertion), Assets/content/known_tags.json (refreshed).

## Calls
- [T1] *TileOps is an instance (`TileOps.new(terrain, log)`), as SoulOps; the spec's static table kept as verbs:* name, ground, part, unpart, tint, glow, edge, over, cost, exit, tag, untag, on_step, on_turn_end, while_on, save. `layer`/`trap`/`conceal`/`pixel` stay the form's rows and the canvas (spec: "Form's generic rows stay"), recorded as fields.
- [T1] Bare-word order is colour, **adjective**, tag, part, effect (spec: colour, tag, adjective...): the adjective table is curated and names tags itself; with tags first "rough" would lose its `cost 2`. Words that are verbs' first word stay verb lines.
- [T1] A bare word that names nothing is refused `bad_word` with the nearest of the whole tile vocabulary (colours, adjectives, chip tags, parts, effects), not the nearest verbs (TileOps.run).
- [T1] Verbs canonicalise their word before recording (`canon`): an effect by its file id, a part by its id. So `--on-turn-end poison` is recorded `on_turn_end venom`, and the picker (which lists effects) says the same line: identical recipes.
- [T1] `wet` (adjective) = `tag wet` + `part sheen`: the visual now; the run-time tag dresser (20-dress.json) is wt2-dress's.
- [T1] A part's tags join the tile's tags when the verb adds it (Sheen: wet, Glow: light); `unpart` leaves tags (they may be said on their own).
- [T1] `tint` colours the `ground` slot only; a hex `#rrggbb` is a ramp name TileCompose/tileforge dye (`PartOps.dye_ramp` / `recolor.dye_ramp`), no new field. Shipped looks unchanged (parity).
- [T1] A tile's first look starts on `default_ground` loam (knob). `glow N` replaces any glow part; level != 1 is an inline copy of glow.tres.
- [T1] Effect verbs: file by id, shown name, then stat (poison -> venom); an unknown-but-real stat makes an inline Effect; an amount makes an inline copy ("while_on regen 0.1"). Refusal near = effects + stats.
- [T1] Name box on the Tile tab says the `name` verb; typing folds into one event (`ForgeLog.fold_last`, opt-in, same merge_ms as a drag). Enter/Exit rows route through `cost`/`exit` (Form `ops`/`via`). Tags and the Effects list rows stay field rows (they also remove).
- [T1] `god tile <name> <words…>` = recipe.gd kind `tile` (terrain) saying `TileOps.lines_for`: "name Bog", "green wet glowy", "on_turn_end poison". `god build tile --say` works as for units. Terrain Add to game now writes `<id>.recipe.json` beside the .tres (add_now skipped two-file paths).
- [T1] Shared base fix (host ask): `Ops.suggest(word, menu)` = nearest, else the first NEAR_MAX of the menu; used by `refuse()` and unknown verbs. `god build unit --say "species gnoll"` now lists races.
- [T1] Start from a tile with a words recipe beside it opens the recipe (its history; the old work goes to the autosave's .prev as New does); its id is kept.
- [T2][taste] Word tables (10-words.json, `ai: true`): green->plant.moss, brown->ground.loam, grey->stone.grey, blue->liquid.deep, teal->liquid.shallow...; glowy->glow 1, bright 2, radiant 3; rocky->ground flagstone; mossy->part tufts; rough->tag rough + cost 2; sticky->tag sticky + exit 1. Tag chips: wet rough sticky water stone grass light beneficial detrimental.
- [T2][taste] Tile tab order Words, Parts, Look; Parts rows Ground, Colour, Parts, Glow, Edge, Tags, On step, On turn end; class name `TileWords ??` (code name).
- [T0] GLOW_MAX 3, over 0-6 and cost 0-4 chip ranges, Ops.NEAR_MAX 4 (unchanged).

## As built
- CLI (run here, `--to S/tilecli`):
  - `god tile Bog green wet glowy --on-turn-end poison --agent` -> `added .../Terrain/bog.tres and .../Tiles/bog.png`; bog.tres: name "Bog ??", art loam+sheen+glow, ramps ground=plant.moss, tags [wet, light], at_end [Effects/venom.tres]. Recipe lines: `name Bog`, `tint green`, `tag wet`, `part sheen`, `glow 1`, `on_turn_end venom`.
  - `god tile Fen greeen glowyy --on-turn-end poisn` -> `greeen: bad_word (green, grey, sheen)` / `glowyy: bad_word (glowy, glow, glowing, yellow)` / `on_turn_end poisn: bad_word (portitis)` -> after the fix `on_turn_end poisn: bad_word (poison, portitis, postpone)`; nothing added.
  - `god tile Fen qqzx` -> `qqzx: bad_word (green, leafy, brown, tan)` (the fallback).
  - `god tile words tint` -> `colour: green leafy brown tan yellow sandy grey gray slate blue teal`; `god build tile --say "name Mire" --say "teal watery"` -> added.
  - `tile.py new bog --words "green wet glowy" --on-turn-end poison --dry-run` -> `Util/god tile Bog green wet glowy --on-turn-end poison --agent`.
- Tests/tileops_test.gd (3): words == Tile tab picks (state + recipe text, venom in at_end); unknown word refused with nearest (ops and the Words box; fallback); recipe opened in the forge undoes/rewinds a verb at a time. soulops_test +1: nothing near -> some allowed words.
- Mutation spot-checks (each failed, reverted): canon of effects off -> recipe differs; bare-word refusal off -> near = verbs (2 fails); effect-by-stat off -> poison not venom (3 fails); open_recipe keeps old history -> undo/rewind (3 fails); Ops.suggest fallback off -> "nothing near" fails (also soulops' assertion, seen against the old Ops in the baseline run).
- Checks: tile.py ok, skill.py ok (known_tags refreshed), mechanic.py ok, tileforge check ok (6 looks).

- Suite: start 18647 checks, 2 failed (1827 tests) (skills_test lint, transient, passed since; soulops' new assertion against the old Ops); final 18665 checks, 0 failed (1830 tests). Launch log: only "11 resources still in use at exit".
- UI worldforge state, 8 sizes, before/after: same finding kinds (window error at ultrawide/portrait is the capture; tap-small at landscape/portrait 22 -> 65 hits, text-small portrait 25 -> 78: the new chips, known 2x portrait F292). Wide shot looked at: Words box, Parts rows wrap, ?? on AI part names, Look card below. Shots: S/uic-wt1-verbs/{before,after}/.

## Undone / next
- `drawn` part: canvas strokes on a tile with `art` change `look` only; battles draw `art` (the strokes as a part is wave 2).
- Recipe lines for art verbs carry the 32x32 icon (base64) in `g`: a 6-line recipe is ~30 KB. Fine for now; a derived look would drop it.
- Tag dresser at run time, `light` reader: wt2-dress. WorldOps: wave 3. TileOps.check() returns [] (the builder's check marks the UI).
- `_chips` duplicated from LookBuilder (no shared chip helper: LookBuilder is ws2-dress's now). Refactor line: lift to Form.
