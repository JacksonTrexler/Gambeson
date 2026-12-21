# w76-trickery-rank (card 2 of docs/plans/w76-consolidate.md)

Goal: `Perception.trick_rank(t, viewer, b, r, doubt)` = cha mod + trickery + clout + Conspire's share + psychopathic term; `defeated()` one count; deceived and doubt() by rank. Behaviour-neutral: three flags in Tuning/perception.tres (PerceptionTuning), all false; card 5 flips them with a balance pass.

## As built
- Flags: `cha_in_trick` (rank carries cha mod), `rank_deceives` (deceived = trick_rank >= recon_rank, replaces fronts_to()/conspires_with(); doubt() rolls the ranks, no persona branch), `one_defeat` (defeated() counts all five for both readers).
- Perception.gd: `defeated(t, viewer, b, doubt, reader)` (reader &"cover" = _levels, &"trick" = trickery; off: each keeps its old subset, so same floats in the same order); `lies(t)` (fronts or any trickery); `_trick_sum` (the old trickery() body, unfloored); `trickery()` = max(_trick_sum, 0); `trick_rank()` held per stretch (Unit.hold, key viewer/b/doubt/sense). unit() and fools() branch on rank_deceives; fronts_to/conspires_with/trickery stay (flag-off path; conspires_with also gives the Conspire reach inside trick_rank).
- Battle.doubt(): flag on: `lie` = trick_rank(t, o, self, null, false) (clout inside it), o's side gets recon+insight (rank minus wis mod) as `bonus`, t's side rolls cha only while cha_in_trick is off (else &"", the mod is in the rank).
- Unit.candid() unchanged: trick_rank is 0 toward allies while Conspire is off.

## Calls
1. Flag-off keeps today's defeater subsets (concealment: exposure, ire, suspicion; trickery: ire, suspicion, dissonance, memories) so seeds hold; `one_defeat` on gives both all five.
2. trick_rank floors at 0. deceived additionally needs `lies(t)` (a floor of 0 would otherwise "deceive" a plain unit against recon 0). Deceived compares against `recon_rank(o, sizing(t)) + extra` (unclamped), not net_recon: a recon penalty makes a lie easier.
3. Clout: _trick_sum lends foes' clout as today; trick_rank adds an ally viewer's too (persona used to carry it).
4. Conspire's share = today's (rank-1) per ally in reach (inside _trick_sum, any viewer) + its rank toward an ally in reach (new, only in trick_rank). Invented; card 5 tunes.
5. The psychopathic term stays viewer-only. In doubt() the rank is taken with doubt false and a viewer, so clout, psychopathic and Conspire reach count there (the legacy lie took no viewer: no psychopathic term). Dissonance still counted twice (defeated + dissonance_penalty), as before for foes.
6. Held key includes the viewer; Conspire reach depends on ally cells, which a stretch holds still. Not touching the cache (sibling w76-dirty-cache).
7. Allies with persona only and trickery 0 are deceived by a viewer of recon rank <= their cha rank; a card 5 balance matter (the "Personify III 3 to 1" risk).

## Tests
- perception_test.test_trick_rank_table (9 rows x flag off/on), test_deceived_by_rank, test_defeated_one_count. Mutations: cha mod dropped with flag on -> 5 fail; defeated() skipping memories in all-mode -> 1 fail. No existing test changed.
- Dissonance is not in the defeated test (illusion_test.test_dissonance pins its reader; the helper's line is the same expression).

## Results
Start (origin/main): full 15775 checks, 0 failed (1435 tests); soak 15951, 0 failed. After: full 15803, 0 failed (1438 tests); soak 15979 (+28 new checks), 0 failed, all other soak lines identical. One soak run died on a HUD.gd:3265 deferred-lambda "Bad address index" (tomes_test, unrelated: HUD._on_taking_hit); a rerun was clean.
mechanic.py check and skill.py check ok; launch log: only the known "resources still in use".
Undone: HUD/CharacterSheet wording (card 4); the Effect.gd conspire doc still names conspires_with(); flipping the flags is card 5.
