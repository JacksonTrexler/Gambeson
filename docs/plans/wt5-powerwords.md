# wt5-powerwords

Goal: the tile verbs (`on_step`, `on_turn_end`, `while_on`) understand heal, empower, protect, energize, debuff, daze, damage (the user's words, 2026-12-27). Another session makes the tiles.

## Facts
- Before: heal/empower/protect/energize/debuff/daze were bad_word; `damage` found Effects/charge.tres by stat (a buff).
- Lookup: `TileWords.effect()`: file id, alias (`words.effects` in `Assets/tiles/tiles.d/10-words.json`), shown name, stem, then Effect stat.
- Describe: every effect already describes itself (`Effect.describe/summarize`; HUD tile tooltip); nothing extra needed.

## Calls
- [T1] new effects via `Util/mechanic.py effect --human` (the user's words, no ??): heal (regen 0.1, = shrine), empower (damage +0.15), protect (mitigate +0.2: damage taken -20%), energize (ap +0.1, = Haste), debuff (damage -0.15, mirror of empower).
- [T0] numbers above are knobs, not per_rank (a tile puts them at rank 1).
- [T1] daze: reuse Effects/dazed.tres (ap -0.1) by stem match, not a new file.
- [T1] damage: alias to venom (poison 4%/turn: the shared damage-over-time path stew uses), not a new effect or flag. Harm over time, not a one-off hit.
- [T1] stat fallback kept, last. It cannot tell harm from help (stat `damage` is both empower and debuff); the alias table is the declared fix for a word whose stat misleads. "poison" -> venom still by stat.
- [T2][taste] stem = strip ing/ed/es/e/s/d (len >= 3 left), shortest file id wins (dazed before dazed_dex).
- [T2][taste] debuff = damage dealt down (generic weaken); no tag-based "beneficial/detrimental" auto-tagging of the tile (left to the tile maker).

## Tests
- `Tests/tileops_test.gd: test_the_power_words_find_their_effects`: table, 8 words through `TileOps.say("on_turn_end <w>")`, intended file, `helps()` sign, describe text.
- Mutations: stem match off -> daze fails; alias off -> damage lands on Effects/debuff.tres, fails. Both reverted.
