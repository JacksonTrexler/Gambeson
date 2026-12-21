# w76-perception-signal (card 4 of docs/plans/w76-consolidate.md)

Goal: what the player sees of the two ranks. Foe's hover card: one row of 0-4 eye pips (Read.net) + "?" when doubted. Own character sheet: "Recon rank N" beside wisdom, "Trickery rank N" beside charisma, tips = the user's one-liners. Words: recon shown "recon". Glossary `recon_rank`, `trickery_rank`. Help pages. Plus the HUD.gd deferred-lambda flake. Flags (PerceptionTuning) untouched: card 5 flips them.

## As built
- Read.gd: `EYES := 4`, `eyes()` = clamp(net + 1, 0, 4) (net -1 none, 0 name+side = 1 pip, 1 identity, 2 class, 3 skills = 4), `eyes_doubted()` = doubted or trick.
- HUD._info(): `info.eyes = [lit, doubted]` for a unit not on the viewer's side (own side's card gets none). UnitCard.eye_pips() draws it (first row under the chips): 4 x StatIcons `wisdom-eye` at 8 px, lit white, unlit 20% alpha, a muted "?" after. Tip: "Made out: N of 4 (doubted)". No new art. The field-by-field reveal is untouched.
- CharacterSheet: own units only (`r == null`), two rows `ReconRank`, `TrickeryRank`: stat icon (8 px), "WIS 16 · Recon rank 3" / "CHA 16 · Trickery rank 0". Row tip = StatScale.MEANING[wisdom|charisma] verbatim. Values: Perception.recon_rank(u), Perception.trick_rank(u) (no viewer, no battle).
- WordsTuning.nouns recon: "<tags> recon" (was awareness).
- Glossary (mechanic.py tag --human, kind target): `recon_rank` "Recon rank", `trickery_rank` "Trickery rank"; colours #a9c9a0 (recon's) and #c4a0a9. `recon` parent tag still has no term. Generated terms page regenerated (`help.py gen`).
- Help: character.md (new paragraph on the two ranks), persona.md (Trickery vs Recon rank; the pips and "?").
- Flake: HUD._on_taking_hit and _on_being_healed deferred a lambda that read `_blows`/`_taken`/`_healed` through the captured `self`; a HUD freed before the idle frame (test teardown) gave "Lambda capture ... was freed" then "Bad address index". Now `_forget_blow.call_deferred(u)` / `_forget_heal.call_deferred(u)`: methods, so the engine drops the call when the HUD is gone; `u` is a Variant so a freed unit is only a key to erase. (Other call_deferred sites in HUD are already methods.)

## Calls
1. Pips = net + 1 clamped to 0..4 (0 pips: concealed, net < 0). The design said "0-4 pips from net" without the map; each pip is a tier opened.
2. "?" = `doubted or trick`, never `deceived` alone: a lie that works must show nothing. (trick only exists with doubted, so it is the player's own suspicion.) Test pins both.
3. Pips only on cards of units not on the viewer's side; no pips on tiles or own units.
4. Sheet rows show the score too ("WIS 16") so "beside wisdom" is literal; the character sheet had no stats before. Own-side sheet only; a foe's character sheet (Read given) shows none. No hexagon change.
5. Trickery rank on the sheet = trick_rank(u) with no viewer: 0 unless the unit has something to lie with (lies()), per the design; it follows the card-2 flags (cha mod joins once `cha_in_trick` is on). Same for Recon rank: it always includes wisdom mod.
6. Help/glossary describe the design (rank vs rank, higher Recon sees through): true of `rank_deceives` on, so exact once card 5 flips the flags. Glossary text for the ranks says "its wisdom mod plus its recon and insight" (card 1) and "charisma mod plus trickery, clout, Conspire and temper" (card 2).
7. Colour for trickery_rank is mine (#c4a0a9); recon_rank reuses recon's.
8. No `??` anywhere: both names are the user's words (fallbacks "Awareness ??"/"Guile ??" in the design footnote, not used).

## Tests
- hud_test.test_eye_pips (13 checks, new): pips lit == clamp(view.net + 1) over recon -2..4 and move (>= 3 distinct); no "?" for a deceived-but-unsuspected unit; "?" once suspected; sheet rows by name, tip == StatScale.MEANING, text ends "Recon rank N"/"Trickery rank N" from the Perception functions.
- Mutations (all reverted): eyes() returns EYES -> 5 fail; eyes_doubted() false -> 1 fail; `deceived or ...` -> 1 fail.
- No existing test changed. temperament_test.test_stat_meanings_in_help still passes (one-liners unchanged).

## Flake
`godot ... -- tomes reverse` x4 on this branch: 55 checks, 0 failed each, no "Bad address index". Not reproduced (it needs a HUD freed with a deferred call pending: timing). The earlier hits were pad_test (base-full), path_test (verify.log) and tomes_test, all at HUD.gd:3265/3299, i.e. these two lambdas.

## Screenshots
docs/plans/img/w76-perception-signal-hover.png (foe's card, net 0: one pip lit), docs/plans/img/w76-perception-signal-sheet.png (own sheet, wis 16: Recon rank 3, Trickery rank 0 for a unit with nothing to lie with).

## Results
Start: full 15803 checks, 0 failed (1438 tests).
After: full 15816 checks, 0 failed (1439 tests); soak 15992, 0 failed (prior soak 15979 + 13 new). mechanic.py, skill.py, help.py checks ok; launch log: only "11 resources still in use".
Undone: nothing in scope; flags (`wis_in_net`, `cha_in_trick`, `rank_deceives`, `one_defeat`) still off for card 5.
