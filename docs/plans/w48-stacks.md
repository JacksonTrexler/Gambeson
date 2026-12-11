# w48-stacks (F242, F243)
Goal: Portitis on summons; stack naming, jiggle sprite, lives heart; Identify.
## As built
- Portitis: `Effects/portitis.tres` (mechanic.py effect --human; stat helpless, bears cc+overcome, lasting). `summon_per_rank.apply_at` puts it on each unit raised. `Battle._overcome(u)` (in the `turn` setter, after refresh): any timed effect bearing `overcome` gets a Con save (Check.Kind.SAVE, defensive) at `StackTuning.portitis_difficulty/rank`; pass erases it. Generic: later statuses join with the `overcome` bear.
- Naming: `Battle.stack_name(u, own, net)`: "<count word> Stacked <noun>"; used by HUD._name and HUD._info (foes). Data: StackTuning.count_words, nouns (by Read.net: <0 Stack, 0 Battlestack, 1 Tome, 2+ Book; own side = Book).
- Sprite: `Scripts/StackEcho.gd` (own, not sprite_fx: that plays one-shot effects): up to 3 copies of the top's current frame behind it, each lagging 0.07 s more, lifted 2.5 px, sideways wobble 1.2 px.
- Lives: `Scripts/LivesChip.gd` heart+number beside the HP bar, made by `Overlay._lives()` (replaces the TickCounter badge and HudTuning.stack_ring). `Battle.lives_of(u)`: stacking unit = riders on its tile (itself included); else `Unit.lives_left()`. Astral Envoy's Princess already has `hearts`/`summons` (Regeneration Probe), so she shows it with no new concept.
- Identify: `Skills/identify.tres` (Student tree, tier 9, self-only, low ap/cost), `Behaviours/identify.gd`: each item worn loses up to rank mysteries of level <= rank. New `Scripts/Mystery.gd` (text, level), `Item.mysteries`, `Item.unravelled` (per item, copy-on-write), `unravel()`, `mystery_lines()` shown in Item.describe. Nothing hid info on items before, so generic list added; no item has mysteries yet (data to author).
## Calls (questions for the user)
1. Portitis DC: standard, rank 0 (flat 12). Helpless until passed (not "acts weakened").
2. Portitis only on summon_per_rank summons (Summon Demon, Skeleton, Theseus), not revival Probes or reforms.
3. Count words Single/Twice/Thrice/Four-fold/Five-fold/Six-fold (user's "Thrice"; rest mine); nouns by Read.net; a lone unit unprefixed.
4. Echo: 3 copies max, 0.07 s lag, 2.5 px lift. Old stack-count badge removed in favour of the heart (it was top-right of the tile).
5. Identify: on the Student tree, tier 9, self-only (works on worn items), caster's items only, "Identify ??" (ai-named skill id identify; the user's word, but not --human: it was written as a spell/skill name only), level = rank = count.
6. Mystery is plain text; unravelled shows the line, hidden shows "??? (level N)".
## Tests
battlestack_test (badge test now checks heart + echo; new test_stack_name), summon_test.test_portitis, identify_test (rank x rank limit, copy-on-write, cast).
Shots: scratchpad/shots-w48-stacks/ (stack-a/b/c.png, jiggle-strip.png).
