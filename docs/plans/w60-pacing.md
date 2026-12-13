# w60-pacing (track G, item 1 only; item 2 doll extras dropped by the coordinator: the user is moving art to a sprite component system)

## Tool
`Tests/sims/flow_watch.gd` gained `envoy` (the astral_envoy scene, camp seeded, every unit by the AI, L = the player's side and friends) and a SPREAD line (median, p90, max rounds). `Field.reset()` split out of `open()`.

## Baseline (w59 tip, seeds 1-n, cap 80 rounds)
| scenario | n | rounds median / p90 / max | stalls | note |
|---|---|---|---|---|
| dogs | 20 | 9 / 10 / 11 | 1.9 | N kite 13 a fight (opportunists), as w54 |
| wolves | 20 | 5 / 6 / 6 | 0.1 | |
| sirens | 20 | 6 / 9 / 10 | 0.3 | |
| mirror | 20 | 5 / 7 / 7 | 0.3 | |
| envoy | 24 | 20 / 27 / 32 | 1.6 | party won 9 (19-32 rounds), lost 15 (9-25) |

The four small scenarios have no tail. F244 is the envoy only.

## F244 findings (envoy)
- **The camp never acts.** The Olent are `neutral` + `aloof`: they leave everyone be until a blow turns them (`Bonds.turned`), and nobody hits them. 6-9 camp units idle (170 of 190 N idle acts a fight) every round. w43's "the camp acts now" put them in the turn order, not into the fight. So camp size/aggression (F244 options b, d) change nothing: the camp is not in the fight.
- **Not stalls.** 1.6 rounds of 20 deal no damage. The fight is slow damage: a level-18 Astral Princess (revives: HP returns to 60 twice in seed 1), Metea channels (the party keeps out of the blast and idles on the turns it holds), Requests of drones every 5-6 rounds, and an Interdictor (28 HP, Obstruct, Interdict cuts AP and damage) kept topped up by a Regeneration Probe's pulse (seed 17: Paladin chips 2 a round for 15+ rounds).
- **A level-1 AI party loses 15 of 24.** Length is the boss's design and the sim's party strength, not a flow defect. Level-1 `Game.level` in the sim; a real player drives Vex, the followers `_drill` after the leader (idle when the AI-driven leader idles: a sim artifact).
- **Kiting tail is short:** skittish Probes ("keeps away") are chased 5-7 rounds in some seeds (1, 9) but the Princess is alive then; after the last real foe falls the fight ends within ~2 rounds.

## Built
- `Battle.can_act(side)` is false for an aloof side that has turned on no one (`_at_peace`). The HUD already skips the band and show of a side that cannot act (`_band_secs`, `nothing_to_order`), so an envoy round shows 3 bands, not 4, with no HUD edit. Test `olent_test.test_aloof_side_has_no_turn` (mutation: `_at_peace` bypassed -> fails). Rounds in the sim are unchanged by it (the camp never acted).

## Calls (for questions)
1. No AI/knob change to shorten envoy: no clear defect found; knobs I could turn (Request limit, pulse, Princess HP) are balance of a boss the user designed. Left to F244 (a): accept, or make the party stronger / Princess weaker.
2. F272 data: of 24 envoy seeds 15 end in a party wipe, 9 in a win; no seed stalls, so a concede rule would end fights early only in the boss's favour. Added to F272's inbox line.
3. `can_act` doubles as the player's auto-end rule; an aloof player side is not a case (the player's side is never aloof).

## Not done
Item 2 (doll extras): dropped by the coordinator.
