# w35-gossip-rest: leaders' reach, Tea Talk / Gossip, `rest` skills

User text: docs/agents/answers-2026-12-08.md (lines 47-65). Base: origin/main 5f07a47. B (w35-skills-bar) not landed at start: charge badge LEFT.

## Readings and calls
1. "Pre-combat observation skills" = Surveyor, Evaluator, Inquisitor (the preparation uses, w7-prep) plus the actives Observe and Scout. All get tag `rest` (user's word: --human). "Observation skills usable in the same circumstances": in battle the granted prep uses (Prep.granted) may be spent while rest-eligible, as in preparation.
2. Rest eligibility = Unit.idle() (no AP spent, no walking beyond `still()`): "not moving, not attacking". Loosening: Effect stat `rest_move` (tiles walked still counted as resting); `still()` = steps <= max(meander, rest_move). Meander is the same loosening already, so this joins it, not a second rule.
3. Tapped: a `rest` skill is tapped (Unit.rest_tapped(s)) once the unit is not rest-eligible; refused in Battle._cast, HUD.why_not says why.
4. Committing: using a `rest` skill sets Unit.resting (cleared at refresh): it may not then walk or cast a non-`rest` skill that turn. rest skills cost no AP of their own (Tea Talk: a charge instead) so the unit still rests at turn end.
5. **Leaders' reach** (`Memories.reach()`, `Memories.leaders()`): leaders = the player's unit and each squad's commander (`AI._commander`). Called in `Battle.end_turn()` after every unit has taken in what it sees ("after commanding"). Only allies within the leader's cha mod (`Command.cha_of`) tell it; only forces (squad recalls, both tiers) farther than its perception range and within its cha total (`stat(charisma)`) tiles of it; kept as told (the ally's detail), trimmed by its slots. Nothing where sight is unlimited. Only forces, not places ("units").
6. **Tea Talk** (`Skills/tea_talk.tres`, general Specialist tier 2, no prereq; `Behaviours/tea_talk.gd`): tags specialist, cha, rest, gossip. 0 AP, 0 cost (hand-priced: the charge is the price). `dual` so a neutral or foe can be aimed at (a foe is impossible, so `fits()` refuses it). Reach `radius_mod` charisma + 1 per rank = rank + cha mod, from where it stands (preparation: `Battle.gossip_reach`).
   - Charges: a new `Prep.USES` row `gossip` (`tell`, `cap` = charisma). `Prep.total` = rank, at most cha mod, at least 1. Granted by the *active's* behaviour: new hook `Behaviour.grants_use()`, summed in `Prep.rank()` (an active can't put effects on its holder). Per unit, not per side (`Battle._spent_key`).
   - Check: `Battle.gossip()`: cha check + rank vs `Difficulty.dc(rung)` (flat, rank 0), tag `gossip`; rungs by `Read.attitude`: ally standard ("medium"), ignore (neutral) difficult, avoid (aggressive stance) unfair ("very hard"), foe impossible, side unreadable: difficult (a stranger). READING: "aggravated but not outright hostile" = `avoid`, the only in-game middle between neutral and foe. Won: `Memories.tell(from, to)` copies the target's recalls (both tiers) into the user's short term, trimmed by its slots.
   - Preparation: a click on a unit spends Study first, then the Gossip (study is intel the target already has, so it falls through). In battle: the cast, at disadvantage (-1).
   - "Tea Time" read as Tea Talk. "can be gossiped in combat, impossible" read as: a foe can't be gossiped with, in or out of combat.
7. **`rest` tag** (user's word, `--human`, kind target so no emblem takes it) on Tea Talk, Observe, Scout, Surveyor, Evaluator, Inquisitor. `gossip` tag (user's word) kind check. New Effect stat `rest_move` (`mechanic.py stat`).
8. **Observation skills in battle**: granted uses (`Prep.granted`, not Study, not Gossip) are spendable by `Battle.prepare` in battle while the unit is rest-eligible and it is its side's turn; spending commits it (`resting`). Observe and Scout (active, cost AP) are tapped once it has moved or acted (Observe is now one cast a turn: it spends AP, so a second finds it ineligible). The HUD click for in-battle uses is not wired (Battle API only).
9. Unit: `resting`, `rest_move()`, `rest_eligible()` (= `idle()`), `rest_tapped(s)`, `rest_blocks(s)`; `still()` = steps <= max(meander, rest_move). Battle: `rest_allows` in `cast`/`cast_at`, `_commit_rest`, walk capped to `still()`'s allowance while committed. HUD.why_not says why (greying a card is B's bar).

## Tuning guesses (all unnumbered in Tuning; flagged)
- Gossip DC is flat (rank 0 of the rung) not rank-scaled; charges per rank 1, cap cha mod; leader's told detail = the ally's.
- Gossip in battle edge -1 ("at disadvantage").

## Tests
`tea_talk_test` (gossip ladder, charges, tell, reach; battle cast + commit), `rest_test` (tapped, rest_move, uses in battle), `recall_test.test_leaders_reach`. Mutations that failed a test: ignore rung -> standard; `rest_allows` without tapped; reach without the sight floor.

## Badge (after w35-skills-bar landed, merged origin/main f85fac1)
`SkillSlot.set_badge(n)` was B's; `HUD._charges(u, s)` feeds it: `Prep.use_of(s)` (new: a passive's prep_use effect or an active's `grants_use`) uses left, only in PREP/TURNS while the unit is rest-eligible. `SkillSlot._draw_badge(at)` now also draws in a left-bar row (left of the rank numeral). `HUD` usable = false for tapped or committed-out rest skills (card greys). Shots: scratchpad `shots-w35-gossip/{left,bottom}/{1-rested,2-gossiped,3-tapped}.png`. Test: `rest_test.test_bar_badge`.

## Left
HUD click-spend of in-battle prep uses (Surveyor etc.): Battle API only (`prepare` in battle); a click in battle already means walk/select/use, so left for a call.
