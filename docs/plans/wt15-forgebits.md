# wt15-forgebits
Cards: w98-card-persona (?896), w98-item-icon (?898), w97-scenario-icons (?891).

## Calls
- [T1] Card 1: `UnitBuilder.mount_card(box)` (instance unit_card.tscn, _fielded, set_info) shared by Unit, Persona, Look previews; replaces Persona's Title label and Look's Title label (the card names the unit). Look keeps its species/body lines. Previews rebuild on each field change, so the card is live.

## Done
1. card: Tests/unitcard_test.test_persona_and_look_previews_mount_the_card. Mutation: Persona mount_card commented -> fails.
2. item icon: already done in main (ItemBuilder._publish_icon -> IconBuilder.publish_for, ?899; no own write left; icon_of only reads). Existing test allforge_test (publish writes icon, Icon tab drawing saved) covers it; mutation: _publish_icon no-op -> fails 2 checks. No code change.
3. scenario icons: `icon.py scenario [id]` draws Icons/Scenarios/<id>.png (coloured square, name initials) and wires `icon` on Scenarios/<id>.tres; `icon.py check` now fails a Scenario without one. Entry's list already shows `s.icon` (Choice.add). Test journeyforge_test.test_every_scenario_has_an_icon_and_the_list_shows_it; mutation: icon line removed from bedlam -> 2 fails, icon.py check fails.
- [T2][taste] Placeholder colour = hash of id, 2 initials; real art replaces the PNG. No Content icon kind for scenarios (player scenarios keep icon null/own).
