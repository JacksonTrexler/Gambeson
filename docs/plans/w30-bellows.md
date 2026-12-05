# w30-bellows: Bellows (Meadows demon), Dark Form, Surge, Lurch
User words: docs/agents/answers-2026-12-04.md. Calls (guesses) below; "as built" at the end.

## Plan / calls
- Effect fields/stats (generic): `first_use` condition (only before holder's first skill use this turn; Unit.uses_turn), stat `cost_efficiency` (Skill Cost Efficiency: rungs, Pricing), stat `exhaust` (uses a skill adds x this), stat `boon` (rank added to beneficial skills used ON the holder, tag-filtered), stat `armor_dex_off`? (Lurch status).
- Surge (Slayer, passive): first_use effects: rank +1/rank, cost_efficiency -1/rank, exhaust x rank.
- Dark Form (trait): tags dark, gaseous, floating; mitigate -0.5 light; boon +1/rank tagged dark.
- Strikes: Heavy Strike (the "powerful strike": pools hits into one big blow) + Strike rank 3.
- Lurch: Skirmisher tree + Ruffianism tab; wis save, fail = armor_dex lost for turns.

## As built
- Effect: field `first_use` (Unit.uses_turn, bumped as a use closes in Battle, reset in refresh; passives never count); stats `cost_efficiency` (Skill Cost Efficiency, user's name), `exhaust` (Exhaustion.weight), `boon` (Battle.cast_of, rank on a beneficial skill used ON the holder, tag-filtered), `dex_lost` (Unit.armor_defense/armor_dex via dex_lost_by). Pricing.TABLE `rung` 0.5 per rung of efficiency (x(1 + 0.5 x rungs lost) on AP and cost). Tag `gaseous` (user's word, no rule reads it yet).
- Surge (Slayer, passive, martial): per rank on the first skill of a turn: rank +1, cost_efficiency -1, exhaust x rank (a use counts as rank uses; rank I = x1).
- Dark Form (trait, Demon tree): tags dark, gaseous, floating; mitigate -0.25/rank on light; boon +1/rank on dark. Reads "gets up to rank floating" as the floating tag, not Floaty's jump/movement effects.
- Lurch (Skirmisher tree; Ruffianism tab now offers knave + skirmisher): wis save, Lurched (dex_lost 1) 2 turns; hand-priced AP 4, cost 1 (profile "very high ap" only reached 2-3 AP).
- Demon tree + "Demon" Path tab on Monster (user's word, no ??). Side effect: Thesis of Theseus offers it; its AI now picks Demon (equip_test and thesis tests updated).
- Bellows (Scenes/bellows.tscn, Units/Bellows.png, demons faction): lvl 6, hp 40, energy 14, move 4, str 16 con 18 wis 8 int 8 cha 12 dex 12 (very high 16, great 18, low 8, medium 12). Strike III, Heavy Strike (the "powerful strike": hits pool into one blow), Surge I, Lurch I, Dark Form II. Aggressive, Brute, Horrific.
- Spawn: Formations/bellows.tres "A Bellows" weight 0.5, 1 to 2, added to meadows.tscn.
- Tests: Tests/bellows_test.gd (4 tests), mutation check on first_use failed it as it should; equip_test and thesis_of_theseus_test lists updated.
