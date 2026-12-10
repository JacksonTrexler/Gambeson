# w42-librarium (Card B1, F189)
Goal: new dungeon Librarium behind Gamut's Tower's 4th portal (PORTALS[3], (-3,0)): a seeded maze of shelves, atriums via SetPieces, golems, statues, Golem Exhibit, book loot.
## Calls (guesses, all in Tuning/librarium.tres / Inspector)
- Maze: lattice 16x11 blocks, aisle 2, wind 0.35 (straight-on chance), loops 0.08, 4-6 atriums of 3-4 x 2-3 blocks, 2-3 doors each, tries 80. Rooms are carved out of a randomised DFS tree, so every room has a door into a connected maze (the promise the test holds).
- Atriums: set piece tag drawn from kinds [pillared, stacked] (new SetPieces pieces "Pillared Hall ??", "Stacks ??" in Tuning/setpieces.tres, laid by SetPieces.make with bounds = the atrium); guards 2-4 each (not the landing atrium), scholars 0.35, statues 0.25 of golems, mouth_pair 0.5 (a golem on each of the 2 gate tiles of a door).
- Golems by difficulty: rungs paper(L2) ink(L5) binding(L8) index_colossus(L12); rung = round((d-0.5)/0.5) clamped to size-2 (floor 0.5/1.0/1.5 -> rungs 0/1/2); the top rung exists only for the exhibit's "one rung above".
- Golem Exhibit: hall of 5x2 blocks (14x5 tiles), a door at each short end; statues every 3 tiles along both long walls; 1-3 of them real golems (rung_up 0.5: the rung above, else the floor's), vault loot; shown statues are of rungs 0..rung+1.
- Statues: one scene (golem_statue, tag `statue`, vibe "Perfectly still", stoic, no skills) wearing the golem's look; Librarium.gd keeps meta `depicts`. Same side as the golems (so battle end waits on them). Illusion/disguise read NOT reused: no caster, no skill; a perception read of the vibe tells them apart. Question: reuse Read.deceived later?
- Names (AI-made, ??): Paper Golem, Ink Golem, Binding Golem, Index Colossus, Crazed Scholar, Librarium Wards (faction), Pillared Hall, Stacks, Overdue Folio, Marginalia, Restricted Stacks (books). User's words, no ??: Librarium, Shelf, Statue, Golem Exhibit, Golems.
- Shelf tile (tile.py, human): enter 99 (a wall to walkers, as void sky), tags shelf+brush (it screens sight lines). Art is the placeholder.
- Loot: Loot/librarium_shelf (chance 0.5: folio 3, marginalia 2, 3 existing books 1) on golems and scholars; Loot/librarium_vault (0.9) on exhibit golems. Dungeon rewards by floor: folio 0.5, marginalia 1.0, restricted stacks 1.5. Skill books/Tomes wait for B3.
- Exit: an open portal at the farthest atrium's centre; reaching it wins (Battle.escape). Party lands in the leftmost atrium.
- Tower: Librarium on PORTALS[3]; tower_test updated (sealed portal now the 5th).
## Tests
tests/librarium_test.gd: test_maze (6 seeds: connectivity of every atrium + hall + exit after set pieces; seed 1: statues/golems, exhibit contents, atrium set piece) and test_rung. Mutation: no floor on gates -> test_maze fails on 5 seeds, reverted.
## Done
All of the above; screenshots in scratchpad/shots-w42-librarium (maze-seed.png, golem-exhibit.png).
## Undone
Battlestacks, demonologist (later cards); discovery (silhouettes) is w42-discovery; statues have no trigger to animate; art placeholders.
