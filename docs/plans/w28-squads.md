# w28-squads (Card 15, F132)
Goal: squads: party is one, others by faction; encounters built of them sized by difficulty; off screen one entity, explodes into units on approach or scry. Memories recalls forces by squad.
## As built
- `Scripts/Squad.gd` Resource: name, faction, scenes, offsets, id, cell, members, exploded. `of(formation, difficulty, faction, cell, id)`, `step()`, `near()`, `explode()`, `size()`, `key(u)`/`label(u)` (Memories uses them). `Unit.squad` = id after explode.
- Meadows (only map): `offscreen` export (true) -> `muster(f)` instead of `spawn(f)` on the demons' turn; `advance()` steps squads at the party, explodes when within perception + margin; `alive_demons()` counts squads' heads (cap unchanged); party units get squad `party`. `spawn()` kept (tests).
- `Battle.scried(by, reach)` emitted at `ping()` (Clairvoyance): Meadows explodes foe squads within reach, in plain sight (not unseen).
## Calls (guessed)
- PACE 2 tiles/turn, EXPLODE_MARGIN 1 tile past perception, squad size = Formation.count(difficulty) (luck sizing not built), straight-line move (no pathing), squad ids "<formation name> N" (inherits the formation's ?? name).
- Allied faction squads: Squad takes any faction; only the Meadows' demons are used.
## Tests
Meadows test_squads (one test; mutation: EXPLODE_MARGIN -100 fails it).
## Undone
Luck sizing; Spy/information skills other than Clairvoyance don't emit scried; no HUD for off-screen squads; unexploded squads aren't remembered (no one sees them).
