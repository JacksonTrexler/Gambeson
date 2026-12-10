# w41-command-skills (card B; F188 + 2026-12-10 ranger note)
Goal: command skills over Generalship.issue(): Order, Compel, Release (caster), Marshal, Muster (martial), Heel, Sic ??, Stay ?? (ranger beasts); strategy picker in the HUD.

## Design
- One behaviour `Behaviours/command.gd` (exports = the skill's parameters): who it commands (army / summons / companions / allies), strategies offered (ids or Strategy.groups), count = rank + stat mods, weight = base + per rank + per mod (x species factor), unease per rank. Skill = data + params.
- Strategy gains: `groups` (army, aggressive, summon, release...), anchor "by" (the orderer), `spacing`/`spread_pull`/`roam` (Roam), `directional` + `locked` (Unleash), `release` (Release). New files: wrangle, roam, haunt, unleash, release, heel, muster, stay. AI generals pick from group army only (Strategy.armies()).
- Picks reuse Behaviour.picks()/allies(): n allies (units) + 1 foe when a strategy needs a target (mission, haunt, unleash direction). Chosen strategies reach the cast through Cast.chose (ids joined ","); Behaviour.strategies(c) lists the offers for the HUD picker.
## Calls
## As built
