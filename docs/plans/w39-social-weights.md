# w39-social-weights (card A; user 2026-12-10)

User: "sycophants over-trust their leaders"; "low wis / charisma suppress pro-social behaviors ... high wis / charisma weigh pro-social higher and anti-social lower"; high int "modify behavior weights based on predicted success: less/informed heroics when the chips are down".

## Built
- Tags `pro_social`, `anti_social` (user's words), `heroic` (from "heroics"): mechanic.py, Glossary. Which temper carries which is data: `SocialTuning.tags` (Tuning/social.tres), no code per temper.
- `Scripts/Social.gd`: `eq(u)` = mean cha, wis mod; `factor(u, temper)` = pro: clamp(1 + pro_per_mod x eq), anti: clamp(1 - anti_per_mod x eq), both to [least, most]; `weigh(u, temper, v)`; `success()`, `heroics()`.
- Hooked where a temper's number becomes a weight in AI.gd: `_orders` (loyal/coordinated/compliant), `_grudge` (vindictive), `_hunger` (power hungry), `_smitten` (flirty), defiant want in `_intent`.
- Sycophant: want x `trust` 1.5; `_waived()` waves off `waive` 0.75 of Anticipation.replies on tiles beside the foe it guesses its leader wants (own prediction disagrees, it follows).
- Heroics: `Anticipation.danger()` (0..1, from the shared `_cost`); `_full` sets meta `heroics` = Social.heroics(success) for int mod > 0 and depth > 0; `_targeting` multiplies the brave/aggressive STRONG pull by `AI._heroics(u)` (1 unless the temper is heroic-tagged). int mod <= 0: untouched.
- Tests: new `Tests/social_test.gd` (2 tests, table). Updated to the new factor: bio_test.test_dog_loyal, stars_test.test_hunts, judgement_test.test_sycophant. Mutation: anti sign flipped fails social_test.

## Calls (guesses)
1. pro/anti 0.1 per mod, clamp 0.25..2.0; members cha+wis mean.
2. Tags: pro helpful, loyal, compliant, coordinated, flirty, bleeding_heart, pragmatic; anti vindictive, power_hungry, defiant, insolent, arrogant; heroic brave, aggressive. Sycophant untagged.
3. trust 1.5, waive 0.75. hopeless_below 0.5, damp 0.15 per int mod (x despair), max 0.9.
4. "Heroic" no ?? (user's word); other shown names are the user's.

## Undone
- Partners.control (temper sum not per temper) and craven/helpful heal weights not scaled; insolent/arrogant (estimation skews) not scaled. Sycophant "reports": only the intent path trusted; the leader's shared reads not weighted above its own.
