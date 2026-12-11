# w48-halo-transmit (F250 halo, F251 Transmit, F247 export presets, F249 answer)

## Readings
- F250: Resolve shows as a radiant yellow halo; colour in a unit's bio (`Bio.divinity`) or its god (`God.tint`), default holy gold (`AnxietyTuning.halo_gold`).
- F251: Transmit = monster > automaton skill, shares all the holder's reads with its side within rank tiles; the Scanner holds it, its AI casts it after its turn's looking.
- F247: real macOS + Windows presets with include filter `docs/help/*`. F249: answer only.

## As built
- Addon (generic, no game names): `shaders/halo.gdshader` (aura + ring, breathes by TIME; uniforms tint/strength/breath/rate), `effects/halo.tres` (SpriteFXShader), README row.
- `Unit.set_halo(stacks, tint)` / `halo_tint()`: a plain Sprite2D "Halo" behind the sprite, effect played once, strength = halo_base + halo_per_stack*(n-1), capped (AnxietyTuning). HUD._apply_look calls it with `Resolve.stacks(u)` for known units only.
- Effect stat `transmit` (mechanic.py stat). Skill `transmit` (human name, data-only: self_only, effect transmit 1/rank, turns 1, hand price 5 AP 1 cost, tags magical astral int). Tree `monster_automata` "Automata ??" (role.py tree + tab on Monster's Path choice). Scanner learns it at rank 4.
- `Battle.synergized(o)`: p is included when p transmits to o (`_transmits`: stat > 0 and tiles <= it); one way. `read()` already fills gaps from synergized.
- `AI._transmit` (after strikes, before replenish): a foe in sight, an ally within rank tiles, not transmitting already.
- Test: `Tests/transmit_test.gd` (range, one way, no foes, AI casts once). Mutation: reach check removed -> "one 4 tiles off does not" fails.
- Presets: macOS (universal, `build/Gambeson.app`) and Windows (`build/Gambeson.exe`), each include_filter `docs/help/*`, replacing the placeholder; `build/` ignored.
- Export result: NO export templates installed (`~/Library/Application Support/Godot/export_templates/` empty); headless `--export-debug macOS` stopped at "No export template found .../4.7.2.stable/macos.zip". It also says macOS universal/arm64 needs `rendering/textures/vram_compression/import_etc2_astc=true` (not changed here: it reimports every texture).
- F249 answer: yes, agents can read `Glossary.TERMS` (it is code); since w45 `Util/help.py gen` also writes it to `docs/help/generated/*.md`, and the help articles are already Markdown (`docs/help/*.md`). Nothing to build.
- F247 answer: Godot exports only imported resource types, `.md` is not one, so the include filter is the standard cross-platform fix (macOS, Windows, iOS, Android, Linux alike).

## Calls (guesses; questions)
1. "Automaton" tree did not exist: made `monster_automata` "Automata ??" as a new Path tab on Monster; Transmit its first skill.
2. Transmit reach = rank in tiles (Scanner rank 4), not party reach; one way (holder gives, never takes).
3. "Full turn channel": a hand price of 5 AP, 1 cost and `turns = 1` (holds through the foe's turn); not a literal channel (Skill.channel is for tile casts).
4. AI casts it at the end of its turn (after scans), needing a foe in sight and an ally in reach.
5. Halo numbers: strength 0.8 at 1 stack, +0.15 each, max 1.6; ring above head plus aura; shown only for units the viewer knows.
6. Divinity colour fields: `Bio.divinity` and `God.tint` (clear alpha = unset), chain unit > god > gold; no god given a tint yet.
7. macOS bundle id `com.gambeson.game`, version 0.1, unsigned; presets write under `build/`.
