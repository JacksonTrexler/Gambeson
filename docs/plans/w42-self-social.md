# w42-self-social (S3; F210, F214, F209)

## Built
- One hook: `Social.weigh(u, temper, v)` = cha/wis factor, then (pro_social tempers only) `Anxiety.damp` by unease. Every temper number through it is now damped (AI orders, flirty, loyal...).
- F214: `Bio.modifier(b, kind, u=null)` weighs each temper term through Social.weigh. So `Partners.control` (loyal/compliant/..., explicit Anxiety.damp removed, no double damp) and every estimate skew (insolent, arrogant: anti-social, shrink with cha/wis) are scaled. Craven: `timid` tagged pro_social; AI `_craven` ally-reach (the company it needs to advance) weighed. Helpful heals: `AI.want()` weighed as `helpful` for helpful-tempered units.
- F210: `AnxietyTuning.depth_per_unease` 0.25 plies per unease, `Anxiety.depth_lost()` subtracted in `Anticipation.depth()` (on top of int loss).
- F209: partial Persona front = reader's senses net -1 but persona (p>=2, with clout) supplies HP: `Perception.unit()` passes `fronted` to `hp_unsure()` (the shared unsure state). `IllusionTuning.front_unsure` knob.

## Calls (questions)
1. depth_per_unease 0.25 (guess, knob).
2. timid tagged pro_social; only the ally-seeking craven reach is scaled, not craven_hp, the fear reach or the fell multiplier.
3. Helpful heals scaled only for helpful-tempered units (others' heal wants unchanged).
4. Partial front = net -1 with persona at its HP tier (2); no new Effect/skill; names: Brave Face (user's, no ??).
5. Unease now damps every pro_social temper weight via Social.weigh, not just Partners.control.
6. Tuning damping amounts remain good_per_unease/good_floor (existing knobs).

## Tests
- social_test.test_anxious_weighs_good_less (new; mutation: remove damp -> 2 fail). illusion_damage_test.test_partial_front_is_brave_face (new; mutation: disable fronted -> fails). social_test untagged-temper checks moved from timid to stoic.

## Undone
- Brave Face status Effect still unsourced by skill (partial front sets the state directly); AI does not weigh sycophant reports.
