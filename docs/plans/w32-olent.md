# w32-olent (card 5): the Olent, a neutral void faction + basic void units
User (answers-2026-12-07): "make void faction neutral by default: watch friendly fire"; "Void faction name is Olent"; "units may be sullen, serious, anxious, composed, reserved, agitated, calm"; "for astral envoy encounter, use new monster-void sprites and create new basic units (1-2 actives, 0-1 passives) for void versions of basic soldiers (bow, soldier, caster etc.)"; "Are there any aspects that should be true of all types of a basic unit? all basic units? all void units? (armor, equipment, trinket, trait, skill, descriptor, tags e.g. 'Dark')?"

## Readings
- `Faction.neutral` = only "not counted toward the battle's end" (Battle.sides_left/order; hypervigilance skips it). Starmen are neutral yet hostile (they hunt). So neutral != peaceful.
- AI targets via `Read.attitude(o)`: ally / foe / avoid / ignore. `ignore` (Passive stance) is never a target (`AI._foe`), but nothing weighed it as collateral.
- AI aims no hostile area skill except channels (`AI._channel`, Metea): it counts foes +1, allies -1, others 0. Fireball/Cone/chain (Strike hits one target) are player-aimed only (`foe_actives` excludes tile skills).
- Provocation exists: `Unit.hit()` records `by.wrongs[victim faction] += 1` (vindictive grudge, cleared per fight). Reused as the provocation source: no new state.
- No faction-level or role-level "basic" layer existed: `Role.items` is a starter's first outfit (Battle._join_companions only); `Unit.has_tag` read tags, role tags, items, skills.

## Calls (each a ?-question)
(filled as built)
