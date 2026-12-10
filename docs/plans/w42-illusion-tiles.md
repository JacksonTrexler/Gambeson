# w42-illusion-tiles (F223)
Goal: Danger Zone hazards = general trap-illusion tiles (layers) with per-viewer unmasked state; Danger Zone a set piece Arena configs use.
## Built
- `Scripts/Mirage.gd` (static): level/look/struck/glance/step. `Battle.Layer` + `by`, `seen` (viewer -> 1 unmasked, 2 immune; none = fooled). `Battle.lay_mirage(c, terrain, by, rank, turns)`; layer rank = trickery, turns/faction drain via existing `_drain`.
- `Terrain/illusory_spikes.tres` ("Illusory Spikes ??", tag illusion, passes, 1d6, level 3 = ambient rank). The ground beneath still acts; the layer never springs as a trap, Mirage.step() does damage.
- Rules: fooled step = dice as Illusion Damage (rank rounds), then unmasked; unmasked = Blur save (DC eased unmask_ease ranks), share of dice, aware, pass = immune; caster's side immune. Look = d20+wis vs d20+rank (+immune_hardness from unmasked). Blow through tile (Battle.expose) = attacker look with struck_bonus/edge; turn-start glance at nearest un-noticed illusion (Battle._look_harder); told allies are unmasked (suspicion of the tile).
- DangerZone now lays Mirage layers (export `trap`), hold skill turns, trickery = guile. Hazard (single image) untouched. SetPieces lays illusion terrain via lay_mirage; `danger` piece uses Illusory Spikes.
## Calls (questions)
1. Name "Illusory Spikes ??" (Illusory is the user's adjective).
2. unmask_ease 2, immune_hardness 4, struck_bonus 5 + advantage, glance_reach 3 (+wis mod), one glance per tile per viewer: guesses in IllusionTuning.
3. Immunity = passing the Blur save while unmasked (past the mental block) or a harder look.
4. Ambient (set-piece) illusions use Terrain.level as rank, never expire, no caster side: only checks reveal them.
5. Danger Zone's old unit images and its recast nature cycle dropped (Hazard keeps them).
6. Mimicked-terrain natures (bramble, void pit) not ported as illusion tiles.
## Tests
mirage_test: test_attack_eases_look, test_unmasked_is_not_immune. danger_zone_test and arena_test updated. Mutations: struck bonus 0 -> fails; unmasked share removed -> fails (after tightening to <80%).
## Undone
AI pathing treats the tile's `detrimental` tag for everyone (allies too); no unmasked art tell; no screenshot.
