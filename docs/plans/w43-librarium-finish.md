# w43-librarium-finish (card C)
## Calls (guesses; questions for the host)
- Summon Demon draws from `Formations/summoned_demons.tres` ("Demons ??": Meadows Dog, Meadows Dog, Bellows) via new `summon_per_rank.pool` + `reach_per_rank` 2: rank r reaches the first 2r scenes (rank 1 dogs only, rank 2 a Bellows too). Units come on the caster's side (not the Demons faction's side); all are tagged demon so aficionado reads them. Open Meadow Portal's gate unit (Demons faction) carries the same skill. Tome loot already lists Summon Demon and Open Meadow Portal (the demon-summoning skills).
- AI Pop: `AI._pop` on its own turn (before summons), when `hp <= StackTuning.pop_below * max_hp` and Battle.pop finds a smaller stack; no chance roll (the choice is deliberate). Same threshold as the hit-time Pop.
- Stack badge: `Overlay._stack_badges()`, a TickCounter in the top right of the top unit's tile, ink pale violet, `HudTuning.stack_ring` 4.4 px; only stacks of 2+.
- Brave Face: already built in w42-self-social (partial front, net -1 with persona at tier 2, sets Brave Face; test `illusion_damage_test.test_partial_front_is_brave_face`); verified passing, nothing to wire.
## Tests
tomes_test.test_demon_pool (new), battlestack_test.test_ai_pop_and_badge (new). Full suite: 14496 checks, 0 failed (1299 tests).
