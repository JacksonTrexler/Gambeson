# w79-gods: Luun and Garbulon build-out (cards 1, 2, 4, then 3)

Brief: `docs/plans/gods-luun-garbulon.md` (F290). Baseline suite: 15430 checks, 0 failed (1477 tests).

## Calls
- [T1] Garbulon keeps `tag = dark` (its damage tag; saves/tests green); "dark" leaves only its domains.
- [T1] Garbulon's pool gains an Illusion school in Dark's place: new `Gods/tabs/illusion.tres` (School, `Trees/illusion.tres`), so a Garbulon cleric's School slot can take the illusion half. Pool: Illusion, Shadow, Slayer, Ruffianism.
- [T0] Illusion tab colour #9e73c7.
- [T1] Luun's pool: Havoc, Slayer, Dark, Shadow, Ruffianism (Dark added; nothing dropped).

- [T1] Glossary (`docs/g-glossary.md`): Luun, Ramut verbatim (typos theirs); Garbulon from F255 only, lightly rephrased into a lore line ("Its skills reward…"); domains "illusion, pain" since F290 though F255 says "illusion and dark".
- [T3] ASK: Garbulon has no lore beyond F255's mechanic words. Who is Garbulon (personality, worshippers, relation to Luun now that Luun holds the dark)?
- [T3] ASK: the 2026-12-17 Ramut text says "His nemesis is Luun" in Ramut's voice; is Luun's own pronoun "he"? (Entries keep the user's words; no pronoun added.)

- [T1] Garbulon's smite (`Gods/smites/garbulon.gd`): unease on hit, no check (Anxiety.unsettle: Resolute/Cool still apply), unease_per_rank x r; the pain half: pain_unease more per pain_share of max HP dealt (gross). Settings are @exports on the Smite sub-resource in Gods/garbulon.tres.
- [T0] unease_per_rank 0.5, pain_share 0.25, pain_unease 0.5 (rank V on a quarter-HP blow: 3 unease; panic floor 1).

- [T1] Illusion half: one generic Effect stat `fret` (unease taken as its side's turn begins, after calming, no check; Anxiety._on_turn) any status/item/tile can carry, a status `Effects/unnerved.tres` "Unnerved ??" (fret 1), and an illusion skill "Phantom Pain ??" (`Skills/phantom_pain.tres`, data on `Behaviours/illusion.gd`: Distraction scene, Blinthe's lure `placate` per rank, touch = Unnerved for 3 turns) on Garbulon's own tree after Pray. Trickery -> anxiety link with no Garbulon-only counter.
- [T2][taste] Reused `Scenes/distraction.tscn` (Blinthe's cherub) rather than a new phantom unit; a Garbulon-specific look is art follow-up.
- [T0] fret amount 1, touch_turns 3, placate 1/rank, range 3, cost "even".
- [T1] Illusion gist_parts now names its touch ("leaving those that reach it stunned"): Gamut's gist gains it too.

## Done
1. Data moves: `Gods/luun.tres` ("dark, moon", +Dark), `Gods/garbulon.tres` ("illusion, pain", Dark -> Illusion). Test: `gods_test.test_domains` +2 checks (mutation: revert the Gods files, both fail).
2. Glossary entries Luun, Ramut, Garbulon in `docs/g-glossary.md`.
4a. Smite: `Gods/smites/garbulon.gd`, `smite_test.test_garbulon` (mutations: drop x r -> fail 1; drop pain term -> fail 2).
4b. fret stat + Unnerved ?? + Phantom Pain ??; `anxiety_test.test_fret` (mutation: hook off -> fail). Skill data-only: sweep covers it.

## Next
3. Luun's identity in play (stretch): not built. Reading to start from: rewards for long fights (round count) and many statuses on the field; moon phases by round as flavour.
