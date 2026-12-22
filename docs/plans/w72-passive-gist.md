# Wave 72: passive summaries read as what happens (F285, the user 2026-12-20)

## Calls
- **Always-on passive:** the gist drops "Empowers itself, ..." and reads the phrases as finite verbs: "Somewhat increases orders given." `Gist.finite()` turns the leading participle (after a degree word) into the -s form by rule: doubled consonants, -le, -ate, -y, -sh/-ch/-ss/-x. `WordsTuning.finite_words` lists the rest. "improving" maps to "increases", the user's word.
- **Triggered passive:** `Gist.Parts.when` holds a clause a behaviour sets in `gist_parts()`, read through `WordsTuning.when_frame`: "When %s, it %s." It is set on Chaser, Final Act, Gallantry, Interject and Opportunist, the reactions with one clear trigger. Pack Hunt, Snapping Turtle and Deathlust keep the always-on frame, because their phrase already says the trigger.
- **A passive with no phrase, or a behaviour that sets its own verb:** unchanged ("Empowers itself.", "Becomes ...").
- **Fixed `gist` text:** untouched.

## As built
- Scripts/Gist.gd: `passive()`, `finite()`, `_listed()`, `Parts.when`.
- Scripts/WordsTuning.gd: `when_frame`, `finite_words`.
- Five behaviours set `p.when`.
- Tests/gist_test.gd: the Tactician row now reads the always-on frame, and a Chaser row tests the triggered frame. Both are rows in the existing shapes test, not new tests.
- All 196 computed passive gists were read by hand after the change. Seven bad verbs ("Upgrads", "Choks") were fixed by the -y and -ate rules and four table entries.
