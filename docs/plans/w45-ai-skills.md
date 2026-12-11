# w45-ai-skills (card B: F248, F250, F251)

## As built
- F248 Doom in the AI: `AI._radiate()` (after `_summon` in `_full`): a self-only, non-hostile, effect-less active whose behaviours' `foresee().worth` less AP/cost/wear is > 0, with a foe in sight, is cast (best first). General, not Doom-named. `Doom.foresee` counts a unit `Resolve.shielded()` (Resolute conversions left) as 0 unease; a sure save is already counted by its odds.
- F251 Jammer: new generic hook `Behaviour.pulls(holder, target, read)` summed in `AI._hunted()` (`_drawn`); `Jam.pulls` = `DroneTuning.jam_pull` for a foe holding a channel, `jam_caster` of it for a magical-skill holder (`Situation.casting()`, lifted from `Situation.read`).
- F251 Scanner: `Battle.synergized()` also pairs a raised unit with Synergy (`_scans`) with every ally within the summoner's party reach, both ways: the existing read-sharing path (`read()`). Synergy (existing passive, no trait declaration) added to Scanner's innate slots. Drone art untouched.
- F250: Resolve was already a status icon (timed, rank on the corner); unease was shown nowhere: chip "Uneasy N" (`HUD._unease_chips`, leader and any unit its side knows). Not saved across battles (as built).
- Tests: `doom_test.test_ai_casts_doom`, `request_test.test_jammer_and_scanner`, `hud_test.test_card_unease_and_resolve`. Mutations: pulls 0, shielded off, scan pairing off each fail them.

## Calls (guesses)
1. Doom's AI price is the existing `doom_worth` (1 HP a unease point); Doom costs ~7.5 HP-equivalents at rank 5, so it needs about 8+ unease net: 3+ foes close and no friends, or Resolute caster.
2. "Immune": no anxiety-immunity concept exists; a clear save pass (odds) and Resolute stand for it.
3. `jam_pull` 8 (HUNT is 10), `jam_caster` 0.5 of it; a channeler outdraws ~8 tiles of distance.
4. Scanner shares with its whole side within the summoner's party reach (not map-wide); only while the summoner lives.
5. Unease chip: gold, red at half the cap; unease of foes is not shown (the emote is).
6. No screenshot taken (a text chip in the existing chip row).
