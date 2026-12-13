# Battle flow: a design review (w50-flow)

The user, 2026-12-12: "any ways to simplify and improve battle flow from design perspective?" Read off the code as it stands (HUD `_act_alone`, `end_turn`, `_hand_over`, `Command.idle`, Battle `turn`/`end_turn`/interrupts, `docs/plans/pace.md`). HUD.gd is track U's file this wave, so wins that live there are specified, not built.

## What already works
- The enemy side acts together (`HUD.together`): every unit plans in a frame, walks overlap, the turn ends when the last walk lands; kin (herd, pack, pet and keeper) never wait on one another when `together` is off.
- The player's side: a spent unit hands the focus on (`hand_over`), unordered allies act on their own as the turn ends (`Command.idle()`), a hurry key runs paced shows x4, a turn clock ends the turn.
- Free actions (reactions, interrupts) are queued and open one after another (`Battle.grant_interrupt`): one beat per cause.

## Friction, ranked by payoff

| # | Friction | Where | Fix | Built |
|---|---|---|---|---|
| 1 | **End-turn friction.** When every unit is spent (`Command.can_order` false for all) the player still presses Space; the turn clock runs on. Most common dead click, every turn. | HUD `_hand_over`/`end_turn` | After an order, if no party unit can order and no interrupt is open: a short "End turn?" prompt-less auto-end after a knob delay (`Settings.auto_end`, default on, 0.6 s, cancelled by any input, never while an interrupt is open or a preview is armed); the clock shows "done". | no (HUD): backlog, Q |
| 2 | **Turn-change band waits.** `TRANSITION` 1.0 s on every side change, 2-4 sides a round, plus `pace` 0.45 s end-of-turn wait; the player cannot act during none of it but also cannot skip it except by holding F. | HUD consts | Move `TRANSITION`, `SIGN_HOLD(S)`, end wait into `Tuning/hud.tres` (`HudTuning`) so they are knobs, and shorten the band to 0.6 s when the side did nothing visible (no walk, no blow). Any click or key skips it. | no (HUD): backlog |
| 3 | **Unreadable enemy phase.** Followers' blows (Pack Hunt, Opportunist, Chaser) and group moves come in one burst. | Overlay/log | One signed beat per cause: the cause's passive already signs (`Battle.passive`); next, a camera nudge or a shared "beat" line grouping a cause's blows. | partly: a pack is one beat (below); grouping line: backlog |
| 4 | **Idle units.** A unit with no foe in sight or in plan still costs a paced wait when `together` is off, and a frame when on. | HUD `_act_alone` | Skip the wait for a unit whose `AI.act` produced no log and no walk (`AI.act` returns a log: empty = nothing to show). | no (HUD): backlog |
| 5 | **Clicks per attack.** select unit, pick skill slot, click foe = 3; `keep_slot` and the primary-attack click on a foe (`_primary`) already cut it to 1-2. | HUD | Fine. Next: after a kill, auto-advance to the next foe in reach when the slot is kept. | no |
| 6 | **Confirmation steps.** The forecast "confirm" ring (`Prediction.confirm`) gates a new guess by hover time. Intended (a rule, not friction); but it also gates the AI-sides' preview. | HUD | Leave. | no |
| 7 | **Interrupt pauses.** The player's own interrupt (Final Act, Chaser) blocks the AI's `_interrupted()` frame loop. | HUD | Fine. | no |
| 8 | **Coordinated groups walk one at a time in the code's order.** A pack/pet/assault should read as one beat. | AI | A pack (shared `pack` tag), a keeper and its pets, and two pets of one keeper are kin (`AI.kin`/`in_groups`): adjacent in order, no wait between; Pack Hunt's followers strike as free actions inside the cause's cast. | yes |

## Built
- Pack Hunt (new reaction moment `&"struck"`, Battle `_struck()`): a pack's blows land in sequence inside one cast; every delay it has is a knob (`Tuning/pack.tres`).
- `AI.kin()` / `in_groups()` generalised: kin = same kind, a pack (tag from `PackTuning.tags`, knob `as_one`), a keeper and its pet (both ways), or two pets of one keeper. Previously a keeper's pet only followed its keeper, and packs not of one class were not grouped.
- `Battle.free_strike(u, foe)`: one rule for "first active, hostile, reaches, payable" (Opportunist and Pack Hunt used two copies).

## Bigger redesigns (questions)
1. **Auto-end the turn** when nothing is left to order (#1): default on, or opt-in? It removes the commonest dead click but takes "wait, I want to rest/hold" moments away unless the delay is cancellable.
2. **One group beat per cause** (#3): a single "Pack Hunt: 3 blows" log line and one camera framing instead of per-blow floating numbers. Needs the UI track's log/Overlay.
3. **Simultaneous player turns for allies:** the player's non-leader allies could resolve their orders in one beat at turn end (not one at a time) - a flow change for `Command.idle()` and the order-of-blows rules (an ally's kill opening a path for another).
4. **Skippable enemy phase:** a Settings "Fast enemy turns" that sets `pace` to 0 and `TRANSITION` to 0.3 (the hurry key held for you).

## Round 2 (w52-compose, track G)
Re-read against the tree after w51 (auto-end, knobs, idle skip, the grouped beat, close-in, the AI's Pack Hunt opening all built). Every remaining win that lives in HUD.gd stays specified in the table above or the backlog; the non-HUD ones:
- **Built, w52:** a packmate closing in now takes the foe's rear or flank tile over the nearest (`PackTuning.flank`, `Battle.closing(... pull)`), so the pack's beat lands backstabs without a second action; `Battle.once_a_turn(u, key)` is the one "once per side turn" rule for any follow-up cause (Pack Hunt's HUNTED meta was its only user); Smite and Chant moved out of Battle (a god's Smite is a resource, a waiting skill primes any tagged skill), so those flow moments no longer need Battle edits to grow.
- **Found, not built (M):** the AI's Pack Hunt forecast (`PackHunt.forecasting()`) prices each follower's blow from the tile it stands on now; a follower that will step to a flank tile deals a rear attack's edge (`Battle.hit_tags()`), so the opening is slightly undervalued. Fix: price from `closing()`'s end tile (`Battle.standing()` as the planner does for other steps).
- **Found, not built (S):** a side whose every unit is stopped, asleep or without AP still gets its turn band and `end_turn` work; a `Battle.can_act(side)` predicate (members not `stopped()`/`asleep()` with AP or a channel to hold) would let the HUD skip the band, and the auto-end read the same rule for the player's side (HUD owns both reads).
- **Found, not built (design, no code):** simultaneous allies at the player's turn end (`Command.idle()`, bigger-flow item 3): safe only if each unit's plan is made before any resolves; the AI plans one unit at a time against the live field today, so a batch would need a plan-then-resolve pass in `AI.act` (blows that open a path for another would change). Leave until the user asks.

## Round 3 (w53-flow-and-compose): watching battles
Scratch sim (S/watch53.gd: a level-1 Fighter/Cleric/Ranger/Mage party on auto vs a wolf pack, a dog pack, the Undine and Sirens and a mirror squad; 3-4 seeds each on a 30 x 16 field; every act logged with AP and cell).
- **Wolves:** 4-5 rounds, no stall; the pack walks in as one (hunts, then Pack Hunt blows). At level 1 the pack wins every seed (4 vs 3-5 wolves): a balance note, not flow. One-turn idles only after a target fell.
- **Sirens, mirror squads:** 5-9 rounds, an idle only on a turn when nothing was left in sight; no dithering found. The level-1 Mage (4 AP, 2 tiles a turn) is the slowest unit to reach a fight: not touched.
- **Dogs (Opportunistic temper): the one clear drag.** They keep out of reach (`keeps away`), the party chases them across the field for 6-8 rounds, up to 13 rounds a battle, 3-7 idle turns of dogs holding beyond reach. By design (boldness 0.25 + 0.1 a turn lived, 1 = ordinary), but long once the outcome is plain.
  - Built (knob): `TemperTuning.opportunist_grow` 0.1 -> 0.15, so an opportunist is ordinary by its 5th turn, not its 8th: dog fights 10-13 rounds -> 9-10, idle turns 7 -> 2 a fight. Opportunist, temper, bio tests unchanged (103 checks, 0 failed).
- No repeated no-op action found (an unspendable AP with a Pass-less turn is the auto-end's work, w52); no battle outlived a clear outcome except the dog chase.
- **Question (not built):** a "concede, or the foe flees, when hopeless" rule: a side whose every member reads the fight as lost (outnumbered, no kill in reach for N rounds) breaks and flees the map (or yields), ending the battle early instead of kiting. It changes win conditions and loot, so it is the user's call.
- **Found, not built:** the party's chase of a kiting unit is the player's side on auto (`Command.idle` AI): when the only foes left are opportunists out of reach for N rounds the Auto party could hold and let the turn clock end; a rule change (question).

## Round 4 (w54-ai-and-rules): the flow watcher
`Tests/sims/flow_watch.gd` (not in the suite; `godot --headless --path . -s Tests/sims/flow_watch.gd -- [wolves|dogs|sirens|mirror] [n=4] [seed=1] [rounds=40] [debug]`) replaces the scratch watcher: a level-1 Fighter/Cleric/Ranger/Mage party on auto against the scenario's squad on a 30 x 16 field, N seeds. Per seed and as a mean it prints, for L (the party) and N (the foes): **idle** acts (no AP spent, no step), **kite** acts (stepped away from the nearest foe with no skill used), the fight's **rounds**, **stalls** (rounds with no damage to anyone after first contact) and the end (`cap` when still going at the round cap). `debug` logs every act.

Baseline, w53 tree plus w54 (opportunist_grow 0.15), seeds 1-4:
| scenario | rounds | stalls | L idle | L kite | N idle | N kite | ending |
|---|---|---|---|---|---|---|---|
| dogs | 9.8 (9-10) | 2.5 | 0.8 | 0.2 | 1.5 | 14.5 | party won 4/4 |
| wolves | 5.2 (4-6) | 0.2 | 0.0 | 0.0 | 1.5 | 0.0 | pack won 4/4 (level-1 balance) |
| sirens | 6.5 (5-9) | 0.0 | 1.8 | 0.8 | 0.0 | 0.0 | party won 4/4 |
| mirror | 6.0 (5-7) | 0.8 | 0.2 | 0.0 | 1.2 | 0.0 | party won 1/4 |

The dogs' fight (the w53 drag, 13 rounds before `opportunist_grow` 0.15) is the one with kite acts (14.5 a fight, all the dogs'): the chase now ends in 9-10 rounds. Re-run it after any change to `_opportunist`, boldness or the concede rule.

## Round 5 (w58-together): simultaneous allies, plan then resolve
Built (docs/plans/w58-together.md). The "bigger redesign 3" / round 2 note said a batch needs a plan-then-resolve pass in `AI.act`; act cannot be split by phase (it decides and does in one pass, re-reading after each step), but what one ally's blow changes for the next is its choice of foe, so the plan is the aim: `AI.plan(b, units)` (from `Command.idle()` through `Battle.together_begin(batch)`, Settings `allies_together`) fixes each ally's foe from one board before any blow lands (what it would strike from where it stands, else the foe it would walk at), in the order the HUD acts (`in_groups`: kin back to back, Pack Hunt leaders first). `act` holds it while the foe lives (`_pick(only)`, `_best_target`); a fallen aim sends the unit to its ordinary choice. Kin (a pack, a keeper and its pet, a kind) go for their run's first's aim when they can strike it from where they stand, so Pack Hunt's reaction blows and the followers' own turns land on one foe with no branch per group. Off: byte-identical (busy_fight DIGEST 2800718563 before and after).
- Not built (HUD): the window for AI sides (`_act_alone` for `battle.members(now)`), a Help/tooltip line, one beat while a batch resolves.
- Test-order leak found: a shared `PackTuning` knob left at `close_in = 0` by pack_hunt_test; the runner now restores listed knob resources before each test.

## Round 6 (w60-pacing): the envoy sweep (F244)
`flow_watch envoy` (the astral_envoy scene, seeded, all by the AI) joins the watcher, with a SPREAD line (median, p90, max). Baseline, 20-24 seeds: dogs 9/10/11, wolves 5/6/6, sirens 6/9/10, mirror 5/7/7, envoy 20/27/32 rounds. Only the envoy has a tail, and it is not a stall (1.6 no-damage rounds a fight): the aloof Olent camp never acts; the fight is a level-18 Princess with revivals, Metea, drones and a regenerating Interdictor against a level-1 party (15 of 24 seeds end in a party wipe). Built: `Battle.can_act` is false for an aloof side at peace, so its band is skipped (the HUD already reads it). No AI change found warranted; numbers in docs/plans/w60-pacing.md and F272/F244's inbox lines.
