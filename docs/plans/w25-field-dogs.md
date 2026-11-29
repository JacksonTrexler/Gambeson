# w25-field-dogs (card E2): Field Training, coordinated, Dogs, Perceptive, Loyal

User (follow-up.md, 23317a8): "ranger, druid, specialist tamer t3: Field Training: Pets stick close to their owner by default,
mirroring movement / moving near simultaniously when possible. Pet behaviors are suppressed within rank tiles in favor of
behavior: coordinated (attack same unit partner attacks, follow closely). Triggers within rank tiles before pet is stranded and
needs orders / will act in own alignment. While following closely, gain rank movement, allowing more ground to be covered
spending less dex ap / regular ap (lost if ordered or separated)"; "dogs: good wisdom, decent dex, good con, better strength.
good charisma, very low intelligence. trait: perceptive: adds rank to checks made to observe and scrutinize. may have a variety
of behaviors depending on its personality, but most often it'll have Loyal included"; "Loyal: Leader's " (cut off).

## Plan
- Effect stat `coordinates` (mechanic.py stat): tiles within which a kept unit coordinates with its keeper. Field Training
  (passive, `Behaviours/field_training.gd` for describe) carries `coordinates` +1 per rank.
- `Unit.partner()`: its keeper, alive, within keeper.stat(coordinates) tiles; else null. `Unit.temper()` -> `coordinated`
  then (suppresses its own temper and `also`, via tempered()).
- Status `Effects/following_closely.tres` (movement +1 per rank, name Following Closely, user's words): put on by AI at the
  start of a coordinated turn (rank = coordinates), with rank more move-only AP (regain only refunds spent AP); `Unit.unheel()` takes it off and
  the unspent granted move AP: on Command.order(u) (ordered) and when it ends its moves beyond range (separated).
- AI: coordinated turn `_coordinate()`: keeper's aim (meta aim) -> approach + strike it; else keep up (_keep_up: keeper as lead)
  and strike what's in reach. `_orders` counts coordinated and loyal like compliant; loyal adds whoever last hit its leader.
  Loyal with no foe: keeps up with its leader. `in_groups`: a kept unit right after its keeper; `kin`: keeper->pet no pause.
- Dog (unit.py new, --human): beast, Loyal, Perceptive trait (check +1/rank tags inquire, survey).

## As built
- Effect stat `coordinates` (mechanic.py, --human). `Skills/field_training.tres` (Field Training, --human, passive, specialist/nature/wis):
  data only, `coordinates` +1 per rank; described by Effect's stat line. Ranger Forester (prereq Field Experience, beside Pet: t3),
  Druid `Trees/sylvan.tres` (after First Aid: depth 3), `Trees/general_specialist.tres` tier 3.
- `Unit.partner()`: keeper alive, both on the map, within keeper.stat(coordinates) tiles. `temper()` -> `coordinated` then;
  `tempered()` ignores `Bio.also` while coordinated (all its tempers suppressed).
- `Effects/following_closely.tres` (Following Closely, --human: user's "following closely"): movement +1 per rank. `Unit.heel()`
  (AI at the start of a coordinated turn): the status for 1 turn at rank = coordinates, plus a move-only AP pool of rank.
  `Unit.unheel()`: status off, that pool's remainder zeroed. Called from `Command.order()` (ordered) and `Unit.strays()`, run by
  `Battle.travel()` after a walk for the walker and its pet (separated: either one walked apart).
- AI: `_coordinate()` (from `_full` when temper coordinated and a partner): heel; target = foe its partner struck last
  (`last_hit_by`, nearest) else partner's `aim` meta; walks to it and strikes; none: strikes what's in reach, keeps up (`_keep_up`
  now falls back to keeper). `_leader()` (follows else keeper). `_orders`: compliant/coordinated/loyal; coordinated and loyal also
  want a foe the leader struck last; loyal also whoever last struck the leader. Loyal with no target in sight: keeps up.
  `in_groups()` puts a kept unit right after its keeper; `kin()` true keeper->pet (no HUD pause between).
- Bio: `coordinated`, `loyal` in BEHAVIOURS/TEMPERS/header; Util/unit.py BEHAVIOURS.
- `Skills/perceptive.tres` (Perceptive, --human, trait): `check` +1 per rank tagged inquire, survey (Glossary: Inquire = checks
  against trickery, scrutinize; Survey = checks learning of tiles, observe).
- `Scenes/dog.tscn` (Dog, --human; unit.py): unaligned, level 2, beast, Loyal, appearance Beast, Strike 1, Perceptive I innate;
  str 15, dex 12, con 14, int 3, wis 14, cha 13, hp 10; placeholder Units/Dog.png.

## Calls (for questions)
1. "Loyal: Leader's" is cut off. Built conservative: Loyal = goes for whom its leader (party leader, else keeper) struck last or
   goes for (as compliant), plus whoever last struck its leader (defends); with no foe in sight keeps up with it. No other rule.
2. `coordinated`, `loyal` without ?? (user's words). Note `Unit.tends` already has a value "loyal" (healing priority): a different
   field, same word; left as is.
3. Field Training data-only (stat `coordinates` + Effect description), no Behaviours/*.gd: the rule is a temper (AI) like the others.
4. "Specialist tamer" tree doesn't exist: put Field Training on the general Specialist tree (tier 3) - cheap, every specialist can
   take it (it does nothing without a pet). No tamer class/tree invented.
5. Druid placement: Sylvan (the Nature biome), after First Aid (depth 3). Druids have no Pet yet: useless to them until one exists.
6. "Attack same unit partner attacks": the foe its keeper struck last (`last_hit_by`, which a player's blows set) beats the keeper's
   AI aim; not limited to this turn (last_hit_by persists). It walks to that foe even past others in reach.
7. +rank movement: Following Closely status (movement +rank) and a fresh move-only AP pool of rank, so the extra tiles cost no
   general/dex AP; granted only on its own coordinated turn (a player-side pet acts alone after the player's units); lasts 1 turn.
   "Lost if ordered or separated": Command.order and any walk ending apart (pet's or keeper's) remove it and the unspent AP.
8. Separation = beyond `coordinates` tiles (the same range that triggers coordinated); forced moves (shoves) don't check.
9. "Mirroring movement / near simultaneously": pets act right after their keeper in a side's AI order (in_groups) with no pace
   pause; the player's own keeper still moves first, its pet at the turn's end (acts alone). No true simultaneous move.
10. Dog stats from the user's words ("good" 14, "decent" 12, "better" 15, "very low" 3; cha 13); level 2, 10 HP, Strike only;
    unaligned, not placed in any scene, not a Pet option (the Pet's tile list unchanged).
11. Perceptive's "observe and scrutinize" read as the `survey` and `inquire` check tags; rank I on the Dog.

## F-items (floater)
- Loyal's full answer ("Loyal: Leader's ...") missing: ask the user to finish it.
- Dogs as a Pet option / in a scene / bites, personality variants ("a variety of behaviours"): not built.
- Druid has no pet: Field Training on Sylvan inert until Druid gets one (Beastshape is a form, not a pet).

## Tests
- `Tests/field_training_test.gd` (one test): coordinated within rank / own temper beyond; acts right after keeper; heel +2 move,
  lost on order and on walking apart; its turn follows closely; goes for the keeper's struck foe past a nearer one.
- `bio_test.test_dog_loyal`: dog beast/Loyal/Perceptive, +1 inquire/survey only, Loyal _orders, keeps up.
- `equip_test.test_traits` table: + perceptive (rule unchanged: list of traits).
- Mutations (each failed, reverted): M1 no coordinated temper -> 3 fail; M2 no unheel on order -> 1; M3 no strays in travel -> 1;
  M4 no struck-foe orders -> bio 1; M5 pet not after keeper -> 1.
- Suite 12086 -> 12107 checks, 0 failed (1120 tests); reverse 0 failed. skill/unit/mechanic check ok; launch log clean.
