# w63-duelist-rig: the duelist as the full rig sample

Card: S/briefs/w63-duelist-rig.md. Answers: docs/agents/answers-2026-12-14.md (no facings; more emotes/actions; berserker buff = roar).

## Calls
- **Cell overflow (backlog w62):** tune the frames, no overhang margin. The cell is the tile and the texture; a margin would mean bigger textures and an offset on every Unit sprite. The swing is rebuilt as an overhead chop (nw behind the head, ne over it, se down the right side) that fits by construction. A test holds every frame of the prefab duelist inside its cell.
- **Blade diagonals:** `weapons.json` class field `drawn` (blade, dagger: `["ne"]`) lists the extra orientations every weapon of the class must draw; the other diagonals (nw, se, sw) come from flips of that drawing, as the 22.5° ones come from the rest. One place, every blade gets them; a weapon missing one falls back to the nearest orientation it can make. `parts.py check` errors on a class weapon without its drawn orientations.

## Done
(see below)

## Next
1 tune set + diagonals; 2 head poses; 3 emotes; 4 tag map; 5 sheet + GIFs + inspector preview; 6 spec.
