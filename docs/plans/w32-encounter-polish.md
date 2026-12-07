# w32-encounter-polish (card 10): are encounters using the new systems?
User: "are encounters using / testing out features to the extent that they should?"

## Audit (Y used, - not used, F = F-item)
| System | Museum | Astral Envoy | Gamut's Tower | Meadows | Astral Nexus |
|---|---|---|---|---|---|
| Hybrid checks | - (any skill roll) | - | n/a | Y (demons) | Y (starmen) |
| Fog looks / fog of war | - (no dark) | - | n/a | - | - |
| Brainfog | - F | - F | n/a | - F | - |
| Evasion, Rest | Y (default) | Y | n/a | Y (rest, lie low on reeds) | Y |
| Memories / Locales | Y NEW (Shrine yard, Siren's pond) | Y NEW (Olent camp, Starpane lattice) | n/a | Y (lakes, perches) | Y NEW (Generator N) |
| Squads | - | - | n/a | Y (formations) | - F |
| Bellows | - | - | n/a | Y (formation) | - |
| Scout | - | Y (Olent scout) | n/a | - F | - |
| Sting (Venomous) | Y (Siren, monster) | Y NEW (Olent brute, jelly) | n/a | Y (demons) | - |
| Olent (aloof void) | - | Y (9 of 9 built, now placed) | n/a | - F | - F |
| Darkness / light | - F | - F | n/a | - | - |
| Reeds / brush screen | - | - | n/a | Y | - |

## Built (cheap gaps)
- Museum: Locales "Shrine yard" (4,1,3x3, shrine) and "Siren's pond" (6,6,4x2, perch/siren/water) around the shrine and the Siren's pool.
- Envoy: Locales "Olent camp" (5,3,3x4; camp, void) and "Starpane lattice" (4,0,9x10; lattice, star); Olent Brute (7,7) and Jelly (4,6) placed (were built, unplaced).
- Nexus: AstralNexus._lay adds a Locale "Generator N" (platform, 5x5; generator, star) per generator.
- Tests: one check each in tower_test.test_nexus and astral_test.test_envoy.

## Calls (guesses; names are AI-made, shown names get ?? only where a person would see them as new content: Locale names are plain place words, user may rename)
1. Locale names and rects above; tags `camp`, `lattice`, `generator`, `perch` reused or plain words, none new in Glossary.
2. Brute at (7,7), jelly at (4,6): placed beside the camp, not in it.

## F-items (not built)
- Brainfog patches (tile in each tile set: needs a tile-set source edit) in Museum/Meadows/Envoy.
- Darkness/light: no encounter has dark zones or darkvision/lightvision users; a Wraith/Seraph encounter or a dark map `gloom` setting.
- Olent as neutral wanderers in Meadows and the Nexus (outside the Envoy).
- A scout unit with a squad in Meadows (Scout is Olent-only); Squads in the Nexus.
- Museum has no area_tags (indoors).

Tags `camp`, `lattice`, `perch` dropped from the scene Locales: mechanic.py check wants a colour per tag, and a new tag is a F-item (user call).
