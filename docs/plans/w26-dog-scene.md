# w26-dog-scene (card w25-dog-scene): the Dog as a Pet option, in a scene

## Built
- `Behaviours/pet.gd`: PETS + `dog`; `DOG_GROUND` (tile tags) and `kind_for(b, u)`: a Dog where the ground has `tall`, checked before Battle.FORMS; else form_for among PETS. `fits`/`apply` use it. Dog not added to Battle.FORMS (not a Beastshape form).
- `Scenes/meadows.tscn`: a Dog (Scenes/dog.tscn, unaligned, cell 0,2) beside the party.
- `Tests/pet_test.test_dog_pet`: tall grass casts Pet -> Dog kept by caster; Meadows has a Dog.

## Calls
1. Dog thrives on tall grass only (`tall` tag; rabbit keeps plain grass); no new terrain. Dogs take priority over rabbit there.
2. Not a Beastshape form (Druid cannot become a dog); Pet only.
3. Scene: Meadows, unaligned (stray you can recruit by whatever means exist), not party side: lancin placement broke 6 meadows tests (party counts); museum avoided (combat sim seeds). Unaligned dog is inert in battle.
4. No new names (Dog exists, --human); no ??.
5. Pet level = impact rank as for any pet; no dog-only skill (bite, personality variants still F-items).

## Mutation
- DOG_GROUND emptied -> test_dog_pet fails (rabbit, not Dog). Reverted.
