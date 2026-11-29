# w26-druid-pet (card w25-druid-pet): the Druid gets a pet

Goal: Field Training (Sylvan) was inert for Druids (w25-field-dogs F-item). Beastshape stays a form.

## Built
- `Trees/sylvan.tres`: `Pet` (existing skill, Behaviours/pet.gd, unchanged) on Sylvan after First Aid (depth 3); Field Training now after Pet (depth 4).
- `Tests/field_training_test.test_druid_pet`: Sylvan depths (pet 3, field training 4); Druid casts Pet -> kept pet; Field Training makes it coordinated.

## Calls
1. Reuse Pet as is (no Druid-only pet skill, no new content): Pet ignores biomes, tile alone (w25-pet call 1), so Druid needs no extra rule.
2. Pet on Sylvan (not the Druid class tree): Field Training lives there; Sylvan needs the Nature biome pick, so a Druid without Sylvan has no pet.
3. Field Training moved from depth 3 to 4 (behind Pet) so the pet comes first; Ranger placement unchanged.
4. No new names: Pet, Field Training exist (--human); no ?? needed.

## Mutation
- Remove Pet branch from Sylvan -> test_druid_pet fails (depth check, cast). Reverted.
