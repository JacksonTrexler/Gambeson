# w40-loyalty (card D, F187)
Goal: Loyal gained in play, coveted + non-trivial; losing easier; AI follow gated on same rule.
## Calls (guesses, all in Tuning/partner.tres via PartnerTuning)
- One gain path: Partners._devote() each side turn, for every kept unit (Unit.keeper, keeper.pet == u). While trusts() (bond >= trust_rung AND keeper coordinates >= trust_rank; w38 rule) its Unit.rapport rises devote_gain (1.0); else falls devote_loss (2.0). rapport >= devote_at (8) -> Unit.devoted; <= devote_keep (4) -> not. So ~8 turns of both to earn, 2 bad turns to lose.
- Bond growth stays Bonds' own (heals/rests/fights up, friendly fire down); friendly fire drops the bond so trusts() fails.
- AI gate: Unit.tempered(&"loyal") is false for a kept unit until devoted (innate Loyal dog/dragon too); true when devoted even if not authored. Unkept (follows) loyal units unchanged. All AI loyal uses go through tempered().
- Names: rapport, devoted, devote_* (no ??: plain code identifiers, no player-facing names).
## Tests
- army_test.test_loyalty_earned (bond alone, skills alone, too few turns, both, lost faster). Mutation: trusts() ignoring bond -> fails.
- bio_test.test_dog_loyal updated: a kept dog is Loyal only once devoted (set devoted+rapport).
## Undone
- rapport/devoted not saved across battles; no HUD readout (sibling owns HUD); partner control bonus still uses trusts() directly (not devoted).
