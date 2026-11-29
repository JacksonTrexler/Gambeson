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
  start of a coordinated turn (rank = coordinates), with a `regain` of rank dex (move) AP; `Unit.unheel()` takes it off and
  the unspent granted move AP: on Command.order(u) (ordered) and when it ends its moves beyond range (separated).
- AI: coordinated turn `_coordinate()`: keeper's aim (meta aim) -> approach + strike it; else keep up (_keep_up: keeper as lead)
  and strike what's in reach. `_orders` counts coordinated and loyal like compliant; loyal adds whoever last hit its leader.
  Loyal with no foe: keeps up with its leader. `in_groups`: a kept unit right after its keeper; `kin`: keeper->pet no pause.
- Dog (unit.py new, --human): beast, Loyal, Perceptive trait (check +1/rank tags inquire, survey).

## Calls
(filled as built)
