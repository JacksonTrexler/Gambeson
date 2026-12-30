# unit-judgement: character in the AI's choices, hunches on situational skills, orders units doubt

The user, 2026-12-28 (relayed): "ai should not always be 'best move to win' unless it's an intelligent unit maintaining their composure: what does a
spiteful warlock or fanatic cultist do to someone they don't like or don't want to be hit by? if direct confrontation seems suicidal, would such a person
opt to support their allies / own egress through a support spell instead?"; "prayer decision should be more common if a pious behavior is present";
"units should have some level of awareness when a situational skill is a good or bad choice" (hint with the preferred target in the same colour; mute a
bad idea; dense units misjudge: false positives and negatives); "if a unit is told to use a skill they think is a bad idea to use, commander must convince
them to use it anyways or waste the order (emote: no: unit shakes their head and closes their eyes)"; "implement only for situational skills (skills with
if condition) in a manner where if a new skill would be eligible it'll get picked up by system automatically"; "commanded units have limits in general:
you cant tell most units to take a leap of faith to death if they don't see the vision / have high trust. That's why companions can be nice: high trust";
"mortal affairs are more interesting if everyone has a chance". Cloud thread, Godot 4.8-stable headless.

## What was built
- **Tempers pious, spiteful, fanatic** (the user's words, no ??): Bio.BEHAVIOURS and TEMPERS, Glossary, Tags colours, Util/unit.py, SocialTuning tags
  (spiteful anti-social and reactive, fanatic heroic).
- **Disposition** (`Scripts/Disposition.gd`): one multiplier on any skill's worth, read where the AI weighs a skill (`_pick`, `_blast`, `_lay`,
  `_radiate`). A skill's groups come from its fields (divine, hinder, blow, support, escape); a temper leans on a group by TemperTuning.modifiers rows
  (`lean_<group>`, and `spite_<group>` toward a foe it dislikes: one whose side struck its own, one its grudges name, the one that last struck it, or the
  foe it fears most). A composed unit (sharp int and wis, little unease) sets most of its lean aside: it plays to win. A hopeless fight (the blows it
  expects where it would stand meet its HP, it is outnumbered there, and it is at half HP or less) daunts any unit but a fanatic or a composed one: plain
  blows weigh 40%, support and escape double, and it walks no closer but backs off (a "Falls Back" sign the first time). Faith adds HP-worth to a prayer.
- **Hunches** (`Scripts/Hunch.gd`, `Tuning/hunch.tres`): a skill is situational when what it does hangs on a test of the moment: a contingency, a bane,
  wounds it clears, an opening-only use, or a behaviour overriding a hook that reads the moment (fits, fits_at, edge, guard, bonus, bonus_dice, rebate;
  `Behaviour.overrides()`). 46 skills qualify today, found by the rule, not a list (Poach, Gank, Spike, Resuscitate, First Aid, Wildfire, Jam, the
  command skills...). The truth on each unit in reach (a payoff makes it good on the unit it pays most on; a refusal or cost on every one makes it bad)
  is read through the unit's odds (70% at int+wis mod 0, 7% a point, 35% to 97%), by a die keyed to the unit, skill and turn so it never flickers; a
  misread flips good and bad, and a dense unit (int mod < 0) may imagine an opening or a trap.
- **HUD**: a hunch of the leader or of an ally it could order shows on its slot: good, a soft breathing rim in SkillSlot.HUNCH (#7fd8c8) and the
  preferred unit ringed with a dashed ring in the same colour; bad, the slot muted (55% brightness, still usable). The tooltip says which.
- **Orders it doubts** (`Command.convince()`): told to use a skill it reads as a bad idea there, the leader must convince it: d20 + Command rank + trust
  against 10 + its wis mod (+2 for a sharp reader). Lost, the order is wasted (`lock()`), the log says so, and it shakes its head with its eyes shut
  (Emotes "no": "-_-", shaking). Battle.unconvinced carries it.
- **Trust** (`Command.trust()`): companions (keeper and pet) +3, a party member +1, devoted +1, a temper's control modifier x4 (loyal +1, defiant -1);
  the bond's rungs were already in Command rank. Certain Death's wis check to act toward a death it believes in now counts an order's trust less a leap
  of 2 (`CertainDeath.ordered()`, `Command.carrying`): a stranger balks more under orders than on its own; a companion follows.
- `Tests/sims/duel.gd`: temper=, god=, count= and temper_tune= (a temper modifier row overridden for one run).

## Calls
- [T1] Groups: a hostile skill that lays effects or disables is a hinder even if it deals damage (what a spiteful unit wants); blow is damage only.
- [T1] "Someone they don't want to be hit by" = the located foe whose best blow on it reads largest (`AI._blow`).
- [T1] Composure = (int mod + wis mod) / 4, less unease / 3, 0 to 1; composed past 0.75 is never daunted, and damps 75% of its lean.
- [T1] Hopeless = expected loss where it would stand >= its HP, outnumbered there (allies within 3 tiles count), and at half HP or less. A first cut
  without the last two made units back away from ordinary fights (cleric duels drew 60% of the time); with them, control duels play as on main.
- [T1] A daunted unit backs off with `_keep_away` (the skittish walk) instead of approaching; it still strikes what is in reach, its blows weighed down.
- [T1] Numbers (all guesses, AiTuning, TemperTuning, HunchTuning): pious lean_divine 1.0 and faith 2.0; fanatic 0.5 and 1.0, spite_blow 0.5; spiteful
  spite_hinder 1.0, spite_blow -0.3, lean_blow -0.2; vindictive spite_hinder 0.25.
- [T1] Hunch payoffs in one scale: a point of hit, damage, turns or bonus 1, an edge 3, a bane 4, a contingency's strength 4, a whole rebate 3.
- [T1] Hunches show only for the leader and allies it could order (what its leader would hear), in battle, on skills made out in full.
- [T1] Convincing is a fixed-DC check of Command rank + trust (rolled on Battle.rng); a wasted order locks the unit for the turn, as a wasted intent does.
- [T2] Leap of faith: an order toward a death it believes in costs 2 on its check before trust (so trust 2 breaks even, a companion's 3 helps).
- [T1] Not done: no unit scene was given the new tempers (content is the user's call); the AI's own skill choice has no random misjudgment (hunches do).

## Results
See the PR body (duel sims, suite).
