# w38-illusion-spells (B1; F182, F183)

## Built
- Sing: Subtle tag (the tag existed: Grievance), noun "Songstress" (was Healer ??), no Heal. A look-carrying active skill presents as itself (Unit._take_looks: shows_skills + the skill), so Sing reads as Sing.
- Tip-off rule, generic: Perception.tips_off() / Battle._tip_off() (on `used`): a caster presenting a kit (shows_skills) using a non-hostile skill outside it that isn't Subtle gives each fooled foe that sees it IllusionTuning.tip_stacks suspicion.
- Names: Siren Illusion/Distraction/Decoy scenes (nick Siren, Distraction, Decoy; files siren_illusion, distraction, decoy); adjective Illusory: Illusion.named() prefixes the shown name for viewers who see through (caster's side always); Effects/illusory name "Illusory" (no ??).
- Rank: spells last rank rounds (turns removed, turns_per_rank 1). Detection was already rank + cast mod (guile).
- Projection (ProjectionSpell, class_name avoids Godot's Projection): image of caster (look, nick, stats) rank tiles off toward the aim; Battle._mirror() on `traveled` moves it by the caster's delta; one image per caster. Illusion.dissonance(b, u) (footing, submerged) is the generic hook; Perception.trickery takes IllusionTuning.dissonance_ease per point. Battle.doubt gives vibe_edge when t is in a projection pair; Illusion.named adds "?" to both names once the viewer suspects either.
- Hazard: illusion image (Scenes/hazard_image) with placate lure; nature = Battle.hazard_nature (new export) else Pitfall; cast on its own image: all of the caster's hazard images go to the next nature (Pitfall, then `natures`: Spike Trap, Bramble, Void Pit).
- Danger Zone: fills the Locale at the aim by danger_density x rank (cap danger_cap); outside one makes a Point of Interest (Locale, tag poi, danger_reach).
- All on Trees/illusion.tres. All numbers in Tuning (IllusionTuning), editable in the Inspector.

## Calls (for questions)
1. Subtle already existed (Grievance: few notice it); reused, glossary extended. Tip-off rule is new (none existed beyond hostile _caught): guess non-hostile skills outside the shown kit, 1 stack.
2. Names: Lure Siren ?? to Siren, Cherub ?? to Distraction, Perfect Person ?? to Decoy (host's reading). "Convincing ??" left as is (Effects/convincing, persona 2): a question. Illusory ?? effect lost its ??.
3. Projection offset = rank tiles toward the aimed tile (own tile: east); "mirrors" read as same displacement, not a reflection; stays put when blocked. Image has the caster's stats and HP (guess). Replaces its old image.
4. Dissonance = off footing (void) or under deep water; ease 2 trickery each; vibe edge 1; mark "?".
5. Hazard recast = cast on own image (instead of a free tile); natures list guess; Battle.hazard_nature is the one default hook (no biome/tileset field yet).
6. Danger Zone: 5% of tiles a rank, cap 24, PoI 7x7 about the aim; images are Hazard images, last rank rounds.
7. Spells use int (Projection, Hazard, Danger Zone), cost even, radius 3, no prerequisite.

## Tests
- illusion_test.test_dissonance (mirror over void eases the check, Illusory/"?" names), danger_zone_test (PoI made outside a Locale, fills, recast changes nature). Mutations: dissonance term zeroed (fails), PoI creation off (fails).
- Updated: aquatic_test (Sing shows Sing, Songstress), hud_test (same).
- Embellish is Subtle too (a front's own skill; persona_test.test_embellish tipped a fooled viewer off otherwise).
