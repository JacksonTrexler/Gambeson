# w41-strategies (card A; F188)
Goal: army general election by suitability; generals order their leaders, leaders their reports; strategies are data (Strategies/*.tres) applied to commanded units; one shared exposure estimate.

## Design (calls in "Calls")
- `Strategy` (Scripts/Strategy.gd, Strategies/*.tres): knobs, no per-strategy code. Tile price = engage x dist(goal foe) + anchor leash + standoff + exposure + poke; `suits` (kind / comp / temper -> affinity) and an odds curve make AI generals pick; `tempers`/`lead` lend behaviours (Unit.tempered / temper).
- `Generalship` (Scripts/Generalship.gd): suitability(), elect(), issue() (the one shared "issue strategy" call B's skills use), plan() (general -> leaders -> reports, once per army per side turn), stand() (best tile), want().
- `Exposure` (Scripts/Exposure.gd): foes()/at() = threatened-by count + expected damage on a tile; Anticipation's replies read it too.
- Unit: `army` (key of the army it musters from, Squad.explode), `order` (Dictionary: strategy, weight, by, cell, target, lead, lent).
- AI: act() plans; `_full` stations a unit whose strategy holds (stand()); `_hunted` adds Generalship.want(); `_ordinary`/`_calm` skip shortcuts for an ordered unit.
## Calls
(filled as built)
## As built
