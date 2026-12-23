# w79-react-cast: Reflex ??, a martial reaction to casters

The user (2026-12-21, `docs/agents/answers-2026-12-22.md`): "martial skill that allows units with reserve dex ap to react to noticed casters with leftmost skill e.g. could jam them to prevent cast".

## Readings
- "reserve dex AP" = the unspent `&"move"` pool (`Unit.ap`, `AP.only`). "noticed" = `Perception.noticed()` (the `subtle` gate) plus the holder can place the caster (`Read.located()`). "casters" = a cast of a `magical` skill (`Situation.casting()` reads the same tag). "leftmost" = first active on the hotbar, left to right.
- Closest precedent: Opportunist/Pack Hunt (`grant_interrupt` with `aim`) open only after the cast under way; this must land before the cast does, so it casts inside the moment (`Battle.react_cast()`).

## Calls
- [T2][taste] name "Reflex ??" (passive noun, one word; `ai = true`); glyph Rf; tags martial, reaction, defensive; not a trait (takes a slot).
- [T2][taste] General Martial tree, tier 4 (beside Strike Out; a reaction with a pool cost, below the T5 capstone band).
- [T1] trigger `&"cast"`: `Battle._cast_moment()` fires once per cast (cast, cast_at, an auto cast once not per target), after it is paid and faces, before any behaviour, roll or landing; subject and by = the caster; `r.cast` = a throwaway Cast (skill, target; null target for a tile cast). Not fired for `_detonate` (a channel's strike) nor a spreading call. Alt: fire only on `magical`; rejected, the trigger stays generic and Reflex filters.
- [T1] cancel: `Battle.interrupt()` counts per unit (`_broken`); `_cast_moment()` returns false if the caster's count moved or it fell; the cast then emits `used` with 0 and returns true (paid, spent, nothing lands). Covers Jam and Stun alike, no per-skill branch. Alt: cancel any interrupt mid-cast anywhere: rejected, only checked at this moment.
- [T1] recursion: no `cast` moment while `_reacting > 0`, so a cast made in answer (any reaction's) answers nothing: one level, generic.
- [T1] leftmost skill must be `hostile` and `for_foes()`, not on a tile; reach and price are `cast()`'s and `can_afford()`'s. Else nothing, nothing spent.
- [T1] paid from the reserve only: `react_cast()` swaps the unit's AP list for one pool (the reserve, lent as the skill's `pays_with`, default skill AP) for the cast, puts the unspent back; Energy and other costs as ever. Alt: let general AP top up: no ("paid from the reserve").
- [T1] `Battle._acting()` lets `_reactor` act out of turn (not the interrupt machinery, which opens after a cast).
- [T0] `reflex.gd` consts: `PER_RANK = 1` (answers a turn per rank, `Battle.reacted_this_turn()`, turn = any side's `turns_begun`), `CASTING = &"magical"`. Rank scales through `rank_impact` (modifiers reach it).
- [T1] AI: holders react automatically (a reaction). No foresight of Reflex in the AI's target weighing yet (20/80); `Behaviour.foils()` left at default. Backlog: weigh a Reflex holder with reserve and a Jam leftmost as a risk to a caster's cast.
- [T1] ally rule rests on `cast()` refusing a hostile skill at an ally; no separate check (no mutation could tell them apart).

## As built
- `Scripts/Battle.gd`: `_cast_moment()`, `react_cast()`, `reacted_this_turn()`, `_broken`, `_reactor`, `_reacted_turn`; `_acting()`; `interrupt()` counts. `Scripts/Behaviour.gd`: trigger documented.
- `Behaviours/reflex.gd`, `Skills/reflex.tres`, `Icons/Skills/reflex.png`, `Trees/general_martial.tres`, `docs/help/play.md` (Action points).
- Gist: "Reflex ??: When a foe it notices begins a cast, it answers with its first skill."

## Tests
`Tests/reflex_test.gd` (new behaviour): Jam leftmost stops the cast and spends the reserve; control lands; no reserve / too small a reserve; other pools empty still answers (reserve alone pays); out of reach; unnoticed subtle cast vs a keen holder; plain blow not answered; ally cast not answered; leftmost not another skill; a rank a turn (I: one, II: two); no chain.
Mutation spot-checks (each fails the named check): reserve-only swap removed, noticed gate removed, fizzle (`_cast_moment` always true), `_reacting` guard removed, leftmost by `actives[0]`, per-turn cap removed, magical-only filter removed. No existing tests changed.

## Not done
- AI foresight/forecast of the risk; Reaction to the `cast` trigger by other skills (the hook is there).
