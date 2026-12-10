# w42-orders-cost (card G; F224, F225)
Goal: parametize Turtle rotation, Unleash reach, Release XP; Marshal = temporary behaviour with relaxed leader cap, anxiety like a wasted skill; every order costs small unease + exhaustion.
## Calls (all guesses, tune in Tuning/strategy.tres or the skill's resource)
1. Turtle rotation stays approximate (no swap) but is now knobs: StrategyTuning retreat_pull 1.0 (min back-off of a unit below `fallback`, was hardcoded 1), fresh_poke 1.0 / hurt_poke 0.5 (x poke for units with fallback: hurt ones want the front less, fresh neighbours rotate in). Strategy.fallback stays on the .tres.
2. Unleash reach: new Strategy.ray (tiles; 0 = StrategyTuning.ray_tiles 20); unleash.tres ray = 20.
3. Release XP: StrategyTuning.release_xp 0.0 (share of the released unit's xp_worth paid to its releaser, min 1 XP when > 0). Default 0 = as before (summons of your own would be farmable).
4. Every Command skill: Anxiety.unsettle(order_unease 0.25) + Exhaustion.strain(skill, order_strain 0.25 uses of the ordering skill) per ordered unit. New Exhaustion.strain().
5. Marshal: unease_per_rank removed; new Command.shakes (each ordered unit makes an Anxiety.note composure check, the same as a wasted skill) and leader_cost 0.5 (leader-tagged picks count half against the cap; reports still free). Marshal's weight_per_rank stays 0.3 (already above Order's 0.1).
6. "Party leaders" read as units tagged leader.
## As built
Files: Scripts/{StrategyTuning,Strategy,Generalship,Battle,Exhaustion}.gd, Behaviours/command.gd, Strategies/unleash.tres, Skills/marshal.tres, Tests/orders_test.gd (+test_orders_cost_the_ordered; mutation: strain removed fails it).
