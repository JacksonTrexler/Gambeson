# wt15-forgebits
Cards: w98-card-persona (?896), w98-item-icon (?898), w97-scenario-icons (?891).

## Calls
- [T1] Card 1: `UnitBuilder.mount_card(box)` (instance unit_card.tscn, _fielded, set_info) shared by Unit, Persona, Look previews; replaces Persona's Title label and Look's Title label (the card names the unit). Look keeps its species/body lines. Previews rebuild on each field change, so the card is live.

## Done
1. card: Tests/unitcard_test.test_persona_and_look_previews_mount_the_card. Mutation: Persona mount_card commented -> fails.
