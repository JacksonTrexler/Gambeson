# w32-sting (F146; card 7)
Goal: Sting (active, numbs), `sting` tag, Venomous Sting (passive: Sting skills also poison), Blowgun (weapon rank -> Sting range).
## Calls
- Numbed status already exists (Effects/numbed.tres, w28); Sting reuses it as its effect, no new status.
- `sting` tag: user's word, no ??, kind condition, colour #8fc95a.
- Sting: physical pierce dex finesse offensive sting, d4+dex, range 1, 2 AP/1 cost (calculator), Numbed turns = rank. Data only (effect applies on hit).
- Offered outright (Role.options): monster, warlock, druid, cleric, rogue; plus general_specialist tier 1 (the specialist flex tree).
- Sting: radius 1 (melee; Blowgun makes it ranged). Calculator price 3 AP / 2 cost. Effect Numbed turns = rank, information -rank (Numbed is per_rank). No save: a hit numbs (F146 "applies numb").
- Venomous Sting (spelling corrected from "Venemous"): passive, `striking` hook at use end: a use carrying `sting` that landed poisons the target once, Effects/venom.tres (poison 0.04 max HP/turn per rank, name "Venom", from the user's word, no ??) for rank turns. Guess. Prereq sting, tier 2 on general_specialist. Numbers live in venom.tres + rank (no Tuning file: two numbers).
- Blowgun: weapon, common, wood/specialist/light, pierce, dex; effect range +1 per_rank tags=sting (item rank). Loot: alabaster weight 1 (guess).
- Placement: Role.options on monster, warlock, druid, cleric, rogue (their own tab); general_specialist tier 1/2 (specialist flex). Druid/cleric/warlock have no flex tree of their own, options is the fit.
- Side effect: monster NPCs' auto-spec now buys Sting too (monster_test updated: traits plus options; summoned Starmen floaty>=2, hop>=1). Rogue own core is now Spy, Sting, Venomous Sting (specialist_test).
## Tests
- Tests/venomous_sting_test.gd: poison by tag (Strike no), Blowgun range by tag (Strike untouched). Mutation: TAG->strike and blowgun tag->strike both failed it.
