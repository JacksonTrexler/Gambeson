# w85-cast-b4b: cast rework Stage B point 4, continued (layer family, spawners, on-hit riders; follows w84-cast-b4.md)

Goal: fold the layer family, spawners, on-hit riders into parameterised components where they are real families, one commit each.
Texts/gists/prices identical (snapshot); digests unchanged; AI._lay and Suggestion.aim_for keep working for layers.

## Check per fold
`S/w85b/dg.sh <tag>` (combat digest, busy_fight 15v15 n=2 rounds=8 DIGEST + mean unit turn, `S/w82/snap.gd` diff vs base), the rule's
tests, mutations, `skill.py check`, `mechanic.py check` (+ `tile.py check` where a Terrain moved).

## Baseline (base f6aaf475)
- combat 1964445086; busy_fight 200131214 (already the w85-shields number on this base), mean unit turn 32.7 ms. Behaviours 107.
- Suite 15989 / 0 failed (1537 tests).

## Folds
1. layer: fog_bank.gd, well_up.gd -> `Behaviours/layer.gd` (terrain: the ranked ground laid; shape disk/square/line; size (-1: rank range +
   radius_mod's mod); falloff; harm (AI worth per level); term; says ($reach $r $less; empty composes a line); verb, gist). Battle.fog() and
   Battle.flood() were the same code twice: now one `Battle.lay_ranked(c, base, rank, turns, by)` + `ranked(base, rank)` (copy: depth and
   drag x rank, named by rank when it has depth; ground that afflicts gets level = rank and rank-turn afflictions); fog()/flood() stay as
   one-line wrappers (Arena, tests). Terrain/flood.tres depth 1 (x rank). AI._undine's `behaviour(&"well_up")` -> `AI._wells(s)` (a layer of
   Flood). Snapshot identical; digests unchanged; mean 30.9 ms. Behaviours 107 -> 106.
   Tests: fogbank_test.test_layer_data (Fogbank re-shaped to a line of Flood: falloff, douse, re-lay keeps the deeper, bare describe);
   undine_test.test_well_up + its AI wells up under a foe; aquatic_test `b.ranked(Battle.FLOOD, 4)`. Mutations, each failed then reverted:
   base-match off (keeps the deeper), douse off, line falloff off, `_wells` false.

## Not folded (assessed)
- flamewall: fire is `Battle.flames` (a Flame with its caster's wis bonus), not a terrain layer, and its occupant makes a dex-vs-wis contest
  (no ranked ground, no ground_afflicts). Its line shape now exists in layer.gd; the fire payload would be a second code path behind a switch.
- zone (Darkstone): one `Battle.Zone` over the whole level map (concealment read by Perception), the skill's own turns, an `area` target. A
  third path behind a switch. Kept.
- guard (Shields Up!): not a layer at all (the caster faces a tile behind its shield; self effects). Out of the family.

## Calls
- [T1] The layer family is two real members (fog_bank, well_up: a ranked terrain layer, and Battle.fog/flood were duplicates); flamewall
  and zone lay different things by different rules (see above). Shape × payload is data for terrain payloads: a fog wall, a flood ring,
  any new ranked ground is a .tres.
- [T1] layer.gd's occupant rule is general: whoever stands on a tile it lays meets the laid ground (ground_afflicts with the laid copy; was
  Fogbank only, reading the tile's top terrain). Flood afflicts nothing, so Well Up is unchanged; digests unchanged.
- [T1] Re-laying matches by base terrain (`ranked_from` meta), not a hard-coded tag (was "flood"/"brainfog").
- [T1] Footprints drop off-map tiles (Well Up's didn't); no unit stands off the map, digests unchanged.
- [T0] export `harm` (Behaviour already has worth()); `layer`, its exports: code names, no ??.
