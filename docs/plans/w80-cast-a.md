# w80-cast-a: a cast resolves to a plan, then applies (queue card w-cast-a; review-cast-composition.md Stage A; F281, F282)

Goal: `_cast` builds a pure plan of effect components, then a cheap apply runs it; the forecast reads the same planners (finding 5's drift). Seeded resolution unchanged; clicks unchanged (no input path touched).

## As built
- `Scripts/CastPlan.gd` (class `CastPlan`): ordered `steps` of components `Afflict` (effect, turns, extra, rank, scale), `Mend` (hp, power, per_wound, rounded, tags, restores), `Blow` (power, dice, kept, extra dice, flat bonus, mult, hits, route, carry; `dealt(rolled)` is the one hit formula, `lo/hi/avg` the forecast) and legacy steps (StringNames). Plus the cast's context (rank, rank impact, tags, zeal, req, roll, overage...) and what applying left (`put`, `gross`).
- `Battle.plan_landing()` builds it with no rng draw and no write; `afflict_of()`, `mend_of()`, `blow_of()` are the pure planners. `_apply()` runs the steps; `_apply_blow()` hit by hit; `_apply_legacy()` the one-skill rules as before.
- Forecast: `damage_range()` is `blow_of()` (its Blow's lo/hi/avg); `AI._restores()` HP is `mend_of()`. `Behaviour.bonus_dice()` (new hook): Bludgeon's 1d4 is data, so the forecast sees it and `bonus()` stays pure.
- `_cast` 370 -> 262 lines (the landing tail, 117 lines, moved into plan/apply: plan_landing 62, afflict_of 13, mend_of 12, blow_of 29, _apply 31, _apply_blow 29, _apply_legacy 71).

## Left for Stage B (legacy steps in the plan, and the gates still in `_cast`)
- Legacy steps (`_apply_legacy`, 71 lines): binds (Judgement), respecs (Meditate), investigated (Hide), vanish, land (behaviours' apply), prays, links (Coordinate), lovely, refill (Starblade), smite, dealt, irradiate, breathless (`_choke`), settle (expose, cover, kill, `used`, hurt reactions), recast (Jugular).
- Still inline in `_cast` before the plan (~245 lines): target and payment gates, auto (Sing), posing traitor, friendly fire, Smite mending (Eros), `whole()` behaviours, the drag contest, engulf, Glare, the skill check/save, Level Down and Death landing paths, the Strike chain (`_chain`, 9 named stats), the attack roll and the `&"hit"` reaction swap. They draw rng and fire reactions in order, so they stay ordered code until B turns each into a component (Level Down, Death and the chain first).
- `_cast_at` (area path) has its own damage line (dice x rank when `dice_per_rank`) not yet on `blow_of`.

## Calls
- [T1] Steps whose inputs an earlier step of the same cast can change (Mend after effects and behaviours land; each hit after the last hit's listeners) are planned up front and planned again as they apply. Exact old order kept; the plan's copy is what the forecast and tests read. Afflicts are fully planned up front (their inputs aren't touched by earlier afflicts: Interdict, Rejuvinate are the only `by_mod` users).
- [T1] Determinism: every sweep active (149) cast before and after the refactor gives the same target pool, HP, effect count, caster HP/Energy and rng state (diffed once on the base tree); combat digest 2542604935 unchanged with the old forecast in place.
- [T1] The digest moves with the forecast fix, by exactly one piece: Rake's `betrayal` now in `damage_range()`. Bisected: zeal, behaviours' bonus, discipline, dice scaling, targetless mult each leave it at 2542604935; betrayal alone moves it (a run computing the trust read but not adding it keeps 2542604935, so it is the AI weighing Rake's real damage, not a side effect). New combat digest 1964445086. Resolution unchanged.
- [T2] The forecast now includes zeal (Impassioned), betrayal (Rake), discipline damage, behaviours' bonus (Spike + rank) and bonus dice (Bludgeon), and damage effects on targetless forecasts; the AI's heal fit includes zeal, contingency and impact. These were drift (finding 5).
- [T1] Host-stamped (review): the combat digest move from Rake's betrayal in the forecast is accepted (Stage A fixes forecast drift; resolution unchanged).
- [T1] Host-ordered, fixed: `blow_of()` scales dice by `dice_per_rank` / `dice_scale` (as Pricing: per rank, else the scale), so single-target casts and the forecast roll what Gist shows. Digests: combat 1964445086 and busy_fight 2780140116 unchanged (no such skill in those fights); suite 15704 / 0 failed, soak 15880 / 0 failed; mean AI unit turn 29.9 ms. Test: cast_plan_test.test_dice_per_rank (Crushing Blow, Shadow Bolt at rank III: the Blow's count, the forecast, 30 seeded casts over the unscaled most). Mutations: resolution rolling the tier's dice -> fails; no scaling in blow_of -> fails.
- [T1] (Before the host's call) Found, not fixed (would move resolution): `_cast`'s generic damage never scaled dice by `dice_per_rank` / `dice_scale` (ambush, coalescing, crushing_blow, energy_missile, gank, rake, savage_swing, shadow_bolt...), though Gist, Pricing, `_cast_at` and the old forecast did. The forecast now shows what lands (unscaled). Follow-up: one line in `blow_of()` (`bl.dice.x *= ...`) fixes resolution and forecast together; it moves both digests, so it's the host's call.
- [T1] Intricacy (`striking` on the Volley, via `_strike_hit` in the Blow step) and Long Night (`hurt`, in `taking_hit`) run inside apply unchanged; their forecasts stay where w79-luun put them (AI `forecasting` pool, none in the HUD's damage_range) - a Stage B fold onto the Blow.
- [T0] `CastPlan` is a code class, not a player-facing name: no ` ??`.

## Tests (Tests/cast_plan_test.gd, 2 tests)
- test_plan_is_pure: 12 skills (attacks, heals, afflicts, dice-per-rank): planning draws no roll and writes nothing; a Blow exactly when it deals damage; an Afflict per effect it has the rank for. Mutation: a roll in `afflict_of()` / `plan_landing()` -> fails.
- test_forecast_is_plan: damage_range == the plan's Blow for 6 skills; Spike's + rank and Bludgeon's 1d4 in it; 30 seeded casts, each plain hit within the forecast. Mutations: forecast without behaviours -> fails; +50 in `_apply_blow` outside the Blow -> fails.

## Timings
- Suite: base (main f505b796 before merge d14a5f82) 15552 checks / 0 failed; branch 15698 checks / 0 failed; soak 15874 / 0 failed. Launch: only the known "resources still in use".
- busy_fight 15v15 n=2 rounds=8: DIGEST 2780140116 before and after; mean unit turn 29.7 -> 29.8 ms (noise), with a skill 45.8 -> 45.5 ms.
- combat_test digest 2542604935 -> 1964445086 (the forecast's betrayal fix alone; see Calls).
- Caught on the way: `Blow.carry` typed int truncated Smite's 0.2 x rank carry (astral_test.test_smite); the combat digest didn't catch it, the suite did.
