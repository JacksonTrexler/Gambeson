# w25-pet (card E1): Pet + command stats

User (follow-up.md, 23317a8): "ranger t3 Pet ... selects a pet of rank level based on their current tile ... recast to dismiss ...
dismissed pets can be resummoned without the needed tile. Commanding a pet / beasts requires wisdom instead of cha"; "pets only take
orders from their owner, you can order an owner to give a pet an order though"; "commanding summons like skeletons requires int instead of cha".

## Built
- `Skills/pet.tres` (Pet, --human, specialist/nature/wis, self, 2 AP no cost flat rank) + `Behaviours/pet.gd`. Ranger, Forester root,
  after Field Experience (depth 3 = t3).
- Pet picks `Battle.form_for(u, among)` (new `among` arg: those forms only, biomes not asked) over `pet.gd PETS`: rabbit, squirrel, mole,
  wisp, pike. New units `Scenes/rabbit|squirrel|mole|wisp.tscn` (unit.py, `--human`: the Druid's form names from the user's spec;
  tag `beast`, temper `compliant`, placeholder PNGs); Pike reused. Pet level = impact rank; `Unit.keeper` = caster, `Unit.pet` = the pet.
- Recast with it out: `Battle.stow(u)` (off `units` and `$Units`, signals kept, state kept). Recast with one stowed: `Battle.bring()` it
  beside the caster (bring skips `_listen` if already connected). A dead pet: next cast calls a new one by the tile.
- Command: `stat_for(u)` (wisdom: beast tag or keeper; intelligence: summon tag; else charisma); `cha_of(l, u)`, `reach_of(l, u)`,
  `party_reach_of(l, u)` take whom; `cha_for(u)` by it (stand-ins compared to the leader's mod of that stat); `basis(bonus, u)` names the
  stat ("wisdom +3"). `via(u)`: a kept unit's keeper when it isn't the leader: `could_order` needs the keeper orderable too, `in_range` =
  leader reaches keeper and keeper reaches pet, `order()` charges the keeper an order too, `cha_for` = keeper's mod.
- HUD `_why_no_orders`: "Takes orders only from <keeper>". AI `_orders`: compliant falls back to `keeper` when no `follows` (E2 hook).

## Calls (for questions)
1. Pet ignores biomes (tile alone); the Druid's Beastshape still needs a picked biome. A Ranger's Nature/Biome picks don't narrow it.
2. Mote not a pet (no unit; it's an elemental-ground shape): ground that suits only a mote gives no pet.
3. Placed on Forester after Field Experience: Wildcaller (capstone, needs 1) moves from depth 3 to 4.
4. Beast names Rabbit/Squirrel/Mole/Wisp without ?? (user's Druid forms); stats invented (rabbit 5hp dex15, squirrel 4hp dex16,
   mole 7hp con13, wisp 4hp wis13); form traits (haste, climber, tunneler...) not given to the units.
5. A pet arrives with its AP spent (no same-turn act); a recalled pet keeps its level even if Pet ranked up since.
6. Relaying costs the keeper an order (counts toward the ally cap); the relayed pet's caps/slots go by the keeper's wisdom.
7. Stat swap is generic: any `beast`-tagged unit (Pike) is commanded by wisdom, any `summon` by intelligence; a beast summon -> wisdom.
   Applies to AI hearing (`Command.hears`) too. `Command.skilled()`, ally cap, party size stay charisma.
8. Pet ownership doesn't survive the battle (no roster persistence); a fallen keeper leaves its pet orderless (acts on its own).

## F-items
- Pet persistence between battles / camp? Pet on the Party screen?
- Pet sprite per form only placeholders.

## Tests
- `Tests/pet_test.gd` (summon, dismiss, resummon, owner-only, relay cost, keeper by wis); `command_test.test_commanding_stat` table.
- Mutations (each failed, reverted): M1 drop via() in could_order/in_range -> owner-only check fails; M2 stat_for always charisma ->
  table fails 3; M3 no stow on recast -> dismiss check fails; M4 no relay charge -> keeper-order check fails.
- Suite 12060 -> 12086 checks, 0 failed (1118 tests). skill/unit/mechanic check ok; launch log clean (8 resources at exit only).
