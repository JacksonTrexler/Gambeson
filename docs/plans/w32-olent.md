# w32-olent (card 5): the Olent, a neutral void faction + basic void units
User (answers-2026-12-07): "make void faction neutral by default: watch friendly fire"; "Void faction name is Olent"; "units may be sullen, serious, anxious, composed, reserved, agitated, calm"; "for astral envoy encounter, use new monster-void sprites and create new basic units (1-2 actives, 0-1 passives) for void versions of basic soldiers (bow, soldier, caster etc.)"; "Are there any aspects that should be true of all types of a basic unit? all basic units? all void units? (armor, equipment, trinket, trait, skill, descriptor, tags e.g. 'Dark')?"

## Readings
- `Faction.neutral` = only "not counted toward the battle's end" (Battle.sides_left/order; hypervigilance skips it). Starmen are neutral yet hostile (they hunt). So neutral != peaceful.
- AI targets via `Read.attitude(o)`: ally / foe / avoid / ignore. `ignore` (Passive stance) is never a target (`AI._foe`), but nothing weighed it as collateral.
- AI aims no hostile area skill except channels (`AI._channel`, Metea): it counts foes +1, allies -1, others 0. Fireball/Cone/chain (Strike hits one target) are player-aimed only (`foe_actives` excludes tile skills).
- Provocation exists: `Unit.hit()` records `by.wrongs[victim faction] += 1` (vindictive grudge, cleared per fight). Reused as the provocation source: no new state.
- No faction-level or role-level "basic" layer existed: `Role.items` is a starter's first outfit (Battle._join_companions only); `Unit.has_tag` read tags, role tags, items, skills.

## Calls (each a ?-question for the user)
1. `Faction.aloof` (new, beside `neutral`): neutral stayed "not in the fight's end count" (Starmen are neutral yet hunt); aloof = peaceable. Olent: neutral + aloof. QUESTION: should every neutral side be aloof (Starmen then hold fire)?
2. Provocation reuses `Unit.wrongs` (a blow that dealt damage, per attacker unit, per side struck): `Battle.grudge(o, t)`, set on `Read.grudge` in `_read`. The striker and every Olent are then mutual foes (`attitude` foe both ways); everyone else stays `ignore`. No decay. QUESTIONS: should the striker's whole side count? may a grudge be soothed (Sing, bond, time)? hypervigilance still reads Olent as foes (existing rule).
3. Not a target: `Read.attitude` returns `ignore` (the Passive stance's word) for an aloof pair with no grudge, so every AI skips it with no per-skill branch.
4. Area weighing: `AI._spill(u, r)`: foe +1, ally -`AreaTuning.ally_cost` (1.0), ignore -`AreaTuning.neutral_cost` (1.0; Tuning/area.tres). Only `_channel` (Metea) is AI-aimed area today; Fireball, Cone and the like are not (foe_actives excludes tile skills) and Strike's chain hits one target, so nothing else to weigh. `foresee_drive` slam spill counts an aloof neutral as an ally. Passive-stance units (also `ignore`) now cost too. GUESS: 1.0 each.
5. Faction-level layer (one hook, `Battle.issue()` from `_listen`, once per unit): `Faction.tags` (Unit.has_tag reads them: Olent `void`, the existing tag, Glossary line extended), `Faction.temperaments` (word -> Bio temper; drawn by `luck([name, cell, faction])`, not the rng, so seeded fights stay the same; word appended to a per-unit Bio copy's adjectives, temper = the unit's lead if it has none else beside it), `Faction.wears` (items worn in an empty slot: Olent gambeson). Host's guess taken: all Olent: void + temperament; all basic units: one weapon for the role (per scene), light armor (faction), no trinket.
6. Temperaments, no new tempers: sullen=vindictive, serious=brave, anxious=timid, composed=opportunistic, reserved=stoic, agitated=aggressive, calm=compliant. QUESTION: the user's words as tempers' flavour; swap any mapping.
7. A unit scene whose side hands out its temper has no bio behaviour (`unit.py check` allows it when the faction has `temperaments`).
8. Items (AI-named ??): Void Bow (weapon, pierce, dex attacks, +3 range to `strike`-tagged skills; composable: any weapon can add a tagged range), Void Spear (+1 range to strike), Void Hammer (blunt, heavy). Numbers guessed. Mage: existing Staff; Scout: Dagger.
9. Units (all "Olent X ??", ids olent_*, sprites = the void sheet: archer, knight-shield-hammer, robed-mage, shade-spear, shade-shield, halfling, floater-med, brute-winged, jelly-purple): Archer (ranger L3: Strike+bow, Hide, Wary), Knight (fighter L4: Shields Up!, Tenacity, hammer), Mage (mage L3: Energy Missile, staff), Spearman (fighter L3: Interdict, spear), Shieldbearer (fighter L3: Shields Up!, Bulwark, Obstruct), Scout (rogue L2: Hide, Ambush, dagger), Floater (monster L2: Floaty trait), Brute (monster L5: Kick), Jelly (monster-class L2: Hardy). Stats/HP/levels guessed (basic: 10-14 stats, hp 8-22). Faction icon = knight.
10. Astral Envoy: seven placed mid-map (knight 5,4; shieldbearer 5,5; spearman 6,4; archer 6,5; mage 6,6; floater 7,3; scout 9,5). Brute and jelly built, unplaced (envoy_play instances the same scene).
11. Tool: `unit.py faction --neutral --aloof --tags --temper --wears`, `unit.py new --weapon --armor`; check validates temperament values.

## Open design questions (for the keeper's F-items)
- Do Olent do anything on their own turn (they idle: no foe)? wander, face, rest?
- Should the Olent draw a temperament per battle or per unit scene (now per unit, stable by name+cell)?
- Per-role "basic" template (weapon/armor by role) not built: gear is per scene, armor per faction.
- Hearing: should an attack on a neutral be witnessed (sight) before it provokes? now automatic.
- The remaining void sprites (floater-sm/lg, knight-sword, purple-shield, mage-staff, shade-blue) are unused.
- In the Envoy sim most Olent die (Metea/Starmen splash and provoked fights): is that the intended pressure?

## As built
Scripts: Faction.gd (aloof, tags, temperaments, wears), Read.gd (grudge, attitude), Battle.gd (grudge(), issue(), slam spill), Unit.gd (has_tag), AI.gd (_spill), AreaTuning.gd (ally_cost, neutral_cost), Glossary.gd. Content: Factions/olent.tres, Items/void_{bow,spear,hammer}.tres, Scenes/olent_*.tscn (9), Units/Olent*.png, Scenes/astral_envoy.tscn. Tool: Util/unit.py. Test: Tests/olent_test.gd (2 tests, 26 checks): aloof until a blow (read both ways, third side, spill, AI turn leaves it be, blow flips only that pair); issue (tag, armor, no trinket, temperament maps, pool varies).
Mutations (each failed its test, reverted): grudge off; ignore spill 0; no adjective appended.
Suite: start 12643 checks (1182 tests); end 12998 checks, 0 failed (1184 tests). unit/skill/item/mechanic check ok; launch log clean (only the 9 resources note).
