# w48-cool (F252)

The user's answer: "'Cool' behavior suppresses anxiety gain for better or worse depending on rank, but reduces weight on reactive behavior choices (unit may be slower to put out fires so-to-speak)". Cool is the user's name (no ??).

Built on the w36 rank path (`Bio.param`) and the one Social hook (`Social.weigh`). All numbers are guesses.

- **Anxiety.** `Anxiety.eased(u, amount)` multiplies every unease gain (a failed composure check, `unsettle()`) by `1 - Bio.param(cool, cool_anxiety, AnxietyTuning.cool_gain)`. `cool_gain` 0.3 at rank 1; `TemperTuning.steps.cool_anxiety` 0.5 per rank above 1 (rank 2: 0.45 shed, rank 3: 0.6). "Better or worse depending on rank": read as the shed share growing with rank; the worse side is the weight cost below.
- **Choices.** New behaviour tag `reactive` (SocialTuning.tags rows, Glossary, Tags colour) on helpful, timid, bleeding_heart, vindictive: the tempers that answer a threat, an ally in trouble or a grudge. `Social.weigh` multiplies a reactive temper's weight by `max(1 - Bio.param(cool, cool_reactive, SocialTuning.cool_reactive), cool_least)`: `cool_reactive` 0.3 at rank 1, step 0.25 per rank (rank 3: 0.45 shed), `cool_least` 0.2 floor.
- Test: `anxiety_test.test_cool`, mutation-checked (no anxiety easing, no reactive weight each fail it).
