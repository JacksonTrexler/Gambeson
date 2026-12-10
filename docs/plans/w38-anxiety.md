# w38-anxiety (card D; F184)

User, F184: Anxiety is a behaviour modifier. Failing a cha-wis-wellbeing check when an attack doesn't work on an enemy (immunity, defended by a wide margin) or a support spell doesn't work on an ally makes a unit anxious; emote of radial squiggles + jitter that intensify; restricts prediction depth and intelligence, lowers weight of good behaviours; checks harder the more made / failed; sound mind keeps composure. Wellbeing = perceived HP, exhaustion, debuff load, "details up to you".

## Built
- `Scripts/Wellbeing.gd`: `mod(u)` = hp_weight x (felt HP share - hp_ok) - tired_weight x Exhaustion.total() - debuff_weight x debuff ranks (`Perception.felt`, `helps() < 0`), clamped. One function, knobs.
- `Scripts/Anxiety.gd` (Battle.anxiety, signal `Battle.anxious(u, unease)`): listens `attack_rolled` + `used`. Triggers (attacker): hostile damaging attack that hit but dealt 0 (immune), or missed by >= wide_margin; support heal (non-hostile, heals()) that restored nothing to a wounded ally. `note(u)`: composure check = mean (or weakest) of cha, wis mods and Wellbeing.mod; DC = Difficulty.dc(difficulty, rank, 3 members) with rank = checks x per_check + unease x per_unease (min 1: rank 0 is the ladder's flat DC). Fail: unease += gain (cap). Odds via `Battle.odds`, rolled on its own rng stream (battle rng untouched, like Partners).
- Costs: `Unit.mod(&"intelligence")` loses `Anxiety.dulled(u)` (so `Anticipation.depth` drops, no change to Anticipation.gd); `Anxiety.damp(u, v)` shrinks positive weights, hooked in `Partners.control` (temper bonus). Unease eases `calm` per side turn.
- `Scripts/AnxietyTuning.gd` + `Tuning/anxiety.tres`, all @export, grouped.
- HUD: `_on_anxious` -> `Overlay.float_anxiety`: radial squiggles (2 + 1 per unease) + sprite shake (jitter x unease); shown if unit seen and the leader `Perception.perceives`. `Emotes` word "anxious".
- Test `Tests/anxiety_test.gd`: escalating difficulty (+ wellbeing), unease dulls and triggers. Mutations: per_unease 0 fails 2; dulled removed fails 1.

## Calls (guesses)
1. wide_margin 5; difficulty standard (eased two rungs by 3 members -> easy); per_check 0.5, per_unease 1.0; gain 1, cap 8, calm 0.5 per side turn.
2. Combine mode mean (a sound mind keeps composure), not weakest.
3. int_per_unease 0.5 (cap 4); good_per_unease 0.1 per point; wellbeing hp_weight 4, hp_ok 0.5, tired 0.5, debuff 1.0, cap 5.
4. Heal failing = non-hostile heal restoring 0 to a hurt ally (illusion damage not built yet: when it lands, the felt/real HP gap should call `note`; Wellbeing.felt_share is the one place to read perceived HP).
5. Names: "Anxiety" and "wellbeing" are the user's (no ??); emote word "anxious" is mine (??).

## Undone
- "Good behaviours" damped only in Partners.control; AI temper weights not yet. Anxiety not carried between fights (unit state). Perceiving viewer = the leader only.
