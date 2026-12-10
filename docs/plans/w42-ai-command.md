# w42-ai-command (card E; F222)
Goal: AI casts command skills on purpose; Glossary for strategies; leaders' 200 ms plan budget; WorkerThreadPool spike.
## Calls (all guesses unless the user gave them)
1. `Behaviour.orders(c)` (new generic hook, default none); Command implements it (each strategy it could choose: units not already so ordered, weight). Not Release, locked (Unleash), strategies with parts (Tactical), or targeted with no foe.
2. `Strategy.stance()`: aggressive if engage > 0 or mission, else defensive (no new field).
3. `AI._command` (full turn, after heal/support, before strike; only with a located foe): net = new units x weight x `command_worth` (6.0) x fit - AP/cost/wear. fit: aggressive = (1 if the unit could strike now else 0.5) x (1 - hurt share); defensive = hurt share (units under `command_hurt` 0.5 HP). Casts the best net > 0 via Cast.chose. Order/Marshal cost ~9-12 so 3 healthy units pay it. Orders from skills are ai=false (as before), so an AI general never overwrites them; not saved across battles (unchanged, per the user).
4. Budget: `AiTuning.leader_ms` 200 (the user's), `unit_ms` 50 (M3 guess of the 200 ms target, 0 = none). Only enforced on `_claimed` (optional retreat lookahead): wall-clock gating anything else made decisions depend on a cold cache (the command check flaked at 50 ms). Tests/run.gd zeroes both so the suite is deterministic.
5. Glossary: `strategy` + each strategy id (17) as kind `target`, one shared colour #c9b8e8 (tag-colour test needs one). **Stay ?? has no term**: tag_colors_test requires every `??` term to be a tag; Stay is a strategy, not a tag.
## Spike (threads): branch `w42-ai-command-spike` (c6c101b), not merged
`AI.score_all(jobs, threaded)` = AI.score() over WorkerThreadPool.add_group_task; `Tests/sims/threads.gd` (20 v 20 mixed classes, 580 strike scores, 12 cores).
- Serial ~160 ms; parallel ~577 ms (x0.28, 3.5x SLOWER) and ~9k script errors a seed (`mods()` returned Nil inside `attack_odds`).
- Risks: score() runs on shared mutable state - `Unit.begin_read` stretch caches (static `reading`/`_epoch`, per-unit caches), `Battle` read/tile caches, `Perception`, metas, lazily-loaded static Resources, RNG; `Unit`/`Battle` are Nodes (not thread-safe for reads that touch the tree). Making it safe means snapshotting inputs per job, i.e. a refactor, not a flag. Per-score work (~0.3 ms) is also too small for pool dispatch to pay.
- Verdict: do not merge. If revisited: parallelise whole coarse jobs (a leader's plan, a unit's whole turn on a cloned Battle snapshot), not scores.
## Tests
orders_test.test_ai_commands_by_what_it_means_to_do (aggressive on healthy army, defensive on hurt, none with no foe). Mutation (defensive fit zeroed): 2 checks failed, reverted. Tests/run.gd: budgets zeroed.
