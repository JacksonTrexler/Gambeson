# w48-valuation (card B; F248, F260)

User, F248: "dark domain needs to be made. pricing calc might be tricky but we'll want a robust, composable, flexible system in the long run anyhow: units should be able to price anxiety and other usually negative effects as beneficial or neutral depending on context as part of their Next Best Action (NBA) / decision engine calculations". F260 (not in the answers file at build time): the AI plans Dread through the same pricing, per the card.

## Calls (numbers are guesses, for the user to confirm)
1. Hook: Effect stat `values`, tagged with what it prices (`unease`, `panicked`), amount = HP a point, per_rank allowed. `Valuation.price(u, what, default)` (Scripts/Valuation.gd) sums the unit's matching effects; none = the default. Absolute, not additive, so "neutral" (0) is expressible; a status, item or passive can carry one. Tags `unease` and `panicked` made (user's words, no ??; mechanic.py tag, kind target).
2. Defaults: unease costs a unit `doom_worth` (1.0) HP a point (-1.0); a panic attack `panic_worth` -4.0 (new AnxietyTuning knob).
3. Data: Torment values unease at +1.5 per rank; Catharsis values panicked at +6 per rank; Resolute values unease at 0 (neutral). The numbers beat the AP cost of Dread / outweigh a panic cost: guesses.
4. Doom.foresee: each reached unit o's unease priced by o's own Valuation (default -doom_worth); a friend's (the caster's too) adds it, a foe's subtracts it (a foe that values unease is a loss to Doom). Resolve.shielded stays.
5. Dread.foresee (new): gain x the caster's price of unease, plus the panic price once if it would tip it past Anxiety.panic_at; zero if Resolute-shielded. AI._radiate already takes any self-only non-hostile effect-less skill, so no AI branch: Dread is planned through it.
6. Dark domain: Gods/tabs/dark.tres (School "Dark", name the user's, no ??) on Trees/dark.tres: Dread (root), Doom, Torment, Catharsis after it (Torment then Catharsis). Offered by Garbulon's pool (a Cleric of Garbulon opens it with the others). Not given to Luun or other gods (call: only the pain/dark god); Doom stays on Shadow too. Open: should another god (Luun) offer it?

## Tests
Tests/dread_test.gd test_ai_values_unease: plain unit never plans Dread; Torment holder does (unease 2); panic price flips Dread III below II, Catharsis flips it back; Resolute prices unease at 0.
