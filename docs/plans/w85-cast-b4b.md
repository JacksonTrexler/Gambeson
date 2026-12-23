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
2. on_hit: venomous_sting.gd -> `Behaviours/on_hit.gd` (needs: the tag; status; says ($tag $r $pct; empty composes a line); term; gist).
   A one-member generalisation, not a fold (heavy_strike is not an afflict rider: see below): the passive's constants became data, so a
   "your X uses that land put Y" passive is a .tres. Snapshot identical; digests unchanged; mean 31.3 ms. Behaviours 106 (renamed).
   Test: venomous_sting_test.test_on_hit_data (set to `strike` and another status: a landed Strike puts it, not venom). Mutation: the tag
   hard-coded to sting -> fails.

## Not folded (assessed)
- Spawners (request, theseus, illusion, hazard, projection, danger_zone, pet beside summon_per_rank): already one family by inheritance.
  request, theseus and illusion extend summon_per_rank.gd; hazard, projection and danger_zone extend Illusion; the shared count/cap/
  bodies/overflow/make/keeps live once in summon_per_rank and each override is a rule of its own (a drone picker capped by difficulty
  retiring the oldest; a Monster designer by path; illusions' per-viewer reads, an image mirroring its caster, natures cycling, a
  Locale sown with mirages). Pet is its keeper's companion (Unit.keeper, dismiss to Battle.stow(), recall anywhere, kind by ground): no
  count, cap or tether. Folding further = their overrides behind switches. Kept.
- heavy_strike: pools a Strike use's damage into one last roll (hit-stage hold, end-stage roll, its own forecasting()): one of a kind,
  not "afflict on a tagged hit". Kept.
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
- [T1] On-hit riders are one afflict rider (venomous_sting) and one damage-pooling rider (heavy_strike): no family. Generalised
  venomous_sting into on_hit anyway (cheap, finding 6's "new riders as data" unlock); heavy_strike kept.
- [T1] Spawners: already a family by inheritance (above); nothing left to fold without switches.
- [T0] export `harm` (Behaviour already has worth()); `layer`, its exports: code names, no ??.

## Checkpoint (after merging origin/main a4bef8e8: w85-shields)
- Behaviours 107 -> 106 (-fog_bank, -well_up, +layer; venomous_sting -> on_hit).
- Digests: combat 1964445086, busy_fight 200131214 after every fold and after the merge. Mean unit turn 32.7 (base) / 30.9 / 31.3 /
  32.1 ms (merged): noise. Skill snapshot identical after every fold.
- Suite 15994 / 0 failed (1540 tests); reverse 15994 / 0; soak 16170 / 0. skill.py, mechanic.py, tile.py check ok. Launch log: only the
  known "resources still in use" line.

## Next (what's left of Stage B)
- Point 4: every finding-6 family is now folded or assessed kept (evade already one evade.gd). flamewall's fire and zone's concealment
  could join layer.gd only as payload switches: left. Remaining Stage B: point 1 (lift the one-off _cast branches) and point 2 (Strike
  rider on Volley), per review-cast-composition.md.
