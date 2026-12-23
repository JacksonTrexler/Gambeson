# w93-pattern: targeting patterns as one atom (forges plan L3, 2.1)

The user (verbatim): "emphasis on composable atomic and confugurable (damage type, targeting patterns, tile, size / intensity) parts
used to create skills, maps, units". Plan: `docs/plans/forges.md` (w92-forges-plan branch) 1, 2 L3, 2.1, 7, 8. No forges-requirements.md
existed when built (no R ids to name).

## Hard requirements and facts
- `Scripts/Pattern.gd` (Resource): kind burst/square/ring/line/wall/cone/cross/chain, size (-1 = behaviour's rank reach), width, falloff,
  hops, from_caster, caster_in; pure `levels(from, at, rank, reach, on_map)`; `terms()`, `describe(rank)`.
- Footprints of layer, zone, cone, fireball, flamewall and Blast call it; layer `shape` -> `pattern` (fogbank: burst, well_up: square).
- No Battle.gd edit: `zone_levels` (Overlay.gd:241 still calls it) and `in_cone` stay.
- Acceptance: fixture of the 7 area skills (darkstone, fireball, flamewall, fogbank, solar, well_up, wildfire), ranks I-V, caster (2,3),
  aims (5,3) and (4,5), dumped before the change, equal after; soak combat digest unchanged; skill.py check ok; suite 0 failed, count up.
- Shown kind labels "Burst ??" etc. (forges T2); ids plain.
- Footprint orders that matter (lay order, expose order): burst/square/cone dx outer dy inner ascending; wall: cell, +1, -1, +2, -2.
- Baseline: soak digest 1155142943 (245 checks); full suite: see Done.

## Files
Scripts/Pattern.gd, Scripts/Builders/PatternView.gd, Behaviours/{layer,zone,cone,fireball,flamewall}.gd, Scripts/Blast.gd,
Skills/{fogbank,well_up}.tres, Tests/pattern_test.gd, Tests/pattern_fixture.json, Tests/fogbank_test.gd (layer data test: shape -> pattern).

## Calls
- [T1] The footprint is one atom: layer.gd's `size` and `falloff` moved into its `pattern` with `shape` (not only shape).
- [T1] Migration: Fogbank (default disk) -> explicit `burst`; Well Up was `square` (no shipped skill used `line`), carried as `square`,
  size 1, falloff 1. disk -> burst, line -> wall as the plan says.
- [T1] All five behaviours take `@export var pattern: Pattern`; none = their built-in (layer burst; zone burst falloff 1; cone from
  `degrees`/`evadable`; fireball Blast's burst; flamewall wall), so any area payload takes any pattern (.tres only).
- [T1] Beyond the plan's fields: `widen` (cone degrees a rank past I: Solar's 15), levels() trailing `wide` (the rank a cone widens by:
  rank range through modifiers) and `occupied` (chain's hops); `width` is cone-only, a wall's half-width is its reach (no skill needs a
  wall length yet). line and cone always start at the caster; `from_caster` moves the centred kinds onto the caster.
- [T1] size -1 means what its behaviour's rank reaches: layer rank range + radius_mod's mod (Pattern.reach()), zone rank impact,
  cone area_reach, fireball Blast.size(range rank), flamewall range rank.
- [T1] zone keeps "a tile left at 0 isn't in it" in zone.gd (layer keeps level-0 tiles in its footprint, as before).
- [T1] cone lands on units by footprint membership (was Battle.in_cone): a rider sharing the caster's tile no longer depends on the
  atan2(0,0) angle; its expose walks the footprint, not map.get_used_cells() (cells_near's house rule). Blast.blow likewise (was
  units_in exact distance: the same set). Digest unchanged.
- [T2][taste] Kind labels "Burst ??", "Square ??", "Ring ??", "Line ??", "Wall ??", "Cone ??", "Cross ??", "Chain ??" (Pattern.label());
  ids plain. PatternView: caster Ui.MOVE outline, aim Ui.GOLD outline, cells Ui.FOE with alpha by level (level-0 tiles dim, shown).
- [T0] PatternView 11x11, 12 px a cell, caster (2,5), aim (6,5), click to aim; Pattern.EPS 0.0001.

## Done (as built)
- Scripts/Pattern.gd: fields above, `of()`, `label()`, `valid()`, pure `levels()`, `reach(c)`, `cells(c, cell, how_far, wide)`,
  `terms(t, term)`, `describe(rank)` (layer's bare lines moved here, identical for burst/square/wall).
- Behaviours: layer (`shape()`, levels via pattern), zone (`levels()`; no zone_levels), cone (`shape()`, `area()`; no in_cone),
  fireball and Blast (`tiles`/`blow` take a pattern), flamewall. No Battle.gd edit.
- Scripts/Builders/PatternView.gd: grid + rank I-V picker, `preview()`, `changed`; shot `S/shot_w93-pattern/views.png` (looked: ok).
- Tests: `pattern_test` test_footprints (fixture `Tests/pattern_fixture.json`, 7 skills x 2 aims x ranks I-V, dumped before),
  test_kinds, test_behaviour_pattern, test_view. `fogbank_test.test_layer_data` updated (shape/falloff -> `Pattern.of(&"wall", -1, 1)`).
- Mutation spot-checks (each failed, reverted): burst edge strict (`d < n`) -> fixture, kinds, behaviour; ring 2 thick -> kinds; cone
  hits by its own in_cone -> behaviour_pattern; flamewall reach + 1 -> fixture (flamewall); PatternView rank setter without refresh -> view.
- Digest 1155142943 before and after (soak combat_test 245 checks). Suite 16244 checks, 1 failed (base: skills_test.test_wiring brood
  gist lint, not this card) -> 16262, 0 failed (1611 tests). skill.py check ok; launch clean.

## Next / undone
- star_place.gd's footprint (plan L3 list) not lifted: not in this card's five.
- Overlay.gd:241 previews a zone through Battle.zone_levels: a zone given its own pattern would preview wrong until a Battle/Overlay card
  calls the behaviour's footprint; Battle.zone_levels/in_cone can then go.
- PatternView is mounted only in a test; Skillforge mounts it later (pass `reach` per behaviour: fireball's is Blast.size).
