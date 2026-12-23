# w83-library-ideas (queue card w-library-ideas, F286 (3))

Goal: roster units suggest builds of their own at the Library desk (wis: more, int: better); the Librarium drops studies that lean ideas toward a skill tree.
User's words (follow-up.md F286 (3)): "wis: more ideas, int: better ideas. use statistics / trends if those become available to simulate units own research. librarium drops studies / papers to boost knowledge of certain skill trees for build purposes".
Baseline: 15937 checks, 0 failed (w83-home's last line). Final: 15967 checks, 0 failed (1533 tests). Changed test: library_test.test_drop (papers nulled for its no-chance case).

## As built
- `Scripts/Ideas.gd` (class_name Ideas): `count(wis_mod)`, `samples(int_mod)`, `studies()` ({SkillTab: n} from the stash), `tab_skills(tab)`, `for_member(i, host)` (roster member -> ideas), `offer(plan, wis, int, seed, studied, trend)`, `score(plan, studied, trend)`.
  - A draw = the plan's points spent afresh by the NPC's own weights (`Unit.spec_options()`) under a random `Bio` (0-2 preferences from its class's non-plain tags, a spec), picking by weight - cost + noise. Draw k is seeded by (unit seed, k) only, so a longer search only adds draws: the best of more is never worse.
  - `offer` keeps the best `count(wis)` of `samples(int)` distinct draws by `score`: postures it has an active for, shared tags, ranks past the first, bar fill, the sims' trend, studied-tree skills.
  - A study in the stash (each copy counts, none used up) adds that tree's learnable/raisable skills to a draw's options at `study_weight x n` and scores each such skill held at the same.
  - Trend: `Analytics.rates()` reads `reports/analytics/<day>/ai_skill_use*.jsonl` (casts / held, newest `trend_days` days, held >= `trend_min_held`); none there -> {} and no change.
- Desk: an "Ideas" toggle at the end of a member's letters row (`LibraryDesk._letters_row`, `Think<i>`); pressed, an `Ideas<i>` flow row of buttons, each a hotbar of icons (no words; score in the tooltip). Picking one opens the plan screen on the member's first letter not made (the last if all are), the idea loaded; Save keeps it as that letter.
- Studies: `Item.study` (a Trees/<id> name; group Study), `Items/study_general_{martial,specialist,caster,scout,journeyman,dancer}.tres`, table `Loot/librarium_study.tres` (chance 0.25, equal weights), `Dungeon.papers` (a second windfall Loot; `Dungeon.paper(rng)`; `arrive()` appends it; listed among the drops); `item.py check` holds `study` to a Trees file and a consumable.
- `Builds.mod(i, stat)` (the class's stat mod; `slots()` uses it).
- Knobs (`LibraryTuning`, group Ideas): ideas_base 1, ideas_per_wis 1, ideas_max 6, samples_base 2, samples_per_int 4, sample_noise 6, cost_weight 1, posture 4, synergy 1, depth 0.5, bar 1, trend 3, trend_min_held 10, trend_days 14, study_weight 6.

## Calls
- [T0] All the knobs above (best guesses; count = 1 + wis mod and the cap 6 are the card's e.g.).
- [T1] Quality is best-of-N by a heuristic score, not a BuildSim fight (a fight is seconds each; a draw is ~0.1 s, the cost of a unit's own auto-spend). Search "depth" is the draw count.
- [T1] Roster entries carry no live stats: wis and int come from the class's stat table (as `Builds.slots` does for int).
- [T1] Ideas seed = hash(name, role, level): stable on the desk, and a level-up (or a new study changing the score) gives fresh ones. No refresh button.
- [T1] Studies are kept, not consumed: reading is the stash holding them (the whole roster benefits; a second copy doubles the lean). Consumed-or-kept was left to me.
- [T1] A study leans ideas in two ways (offered as options in every draw; scored), so both "more are offered from it" and "score higher" hold.
- [T1] Trend is a nudge (trend_weight 3 of a typical ~25 score) and a pure read of the nightly files under `res://reports/analytics`; absent in a packaged game or a fresh clone: nothing changes.
- [T1] Papers are a second Loot on the Dungeon (`papers`), not folded into `prize`, so their chance is their own knob and Libranium's stays as it was.
- [T1] Item.study is an Item field (not Skill.gd: no creep alarm). A tag would have needed a Glossary term and could not name the tree.
- [T1] Six studies, one per general tree a class can open (martial, specialist, caster, scout, journeyman, dancer): names "<tree> Study", the tree's own name plus the user's word "studies", so no `??` (`--human`).
- [T2][taste] Idea buttons show only icons; the score is the tooltip; a unit with no points has no ideas, and the button then opens an empty row.
- [T3] ASK: none.

## Mutation spot-checks
- `count` ignoring wis: test_ideas_count fails (3 checks).
- `samples` ignoring int: test_ideas_quality fails (the base count, and best idea not better).
- Study skills not added to the draw's options: test_ideas_study fails (share of the tree).
- Study term out of `score`: test_ideas_study fails (score delta).
- `Dungeon.arrive` not appending the paper: test_papers fails.

## Tests
`Tests/ideas_test.gd`: test_ideas_count, test_ideas_quality, test_ideas_study, test_ideas_trend, test_papers, test_ideas_desk.

## Undone
- A draw is ~0.1 s at level 10 on an M3 (a unit's own auto-spend), so a desk press on a high-int, high-level unit takes about a second here and maybe 4x that on the target; sampling is sync. A time cap or chunked draws (like BuildSim) if it is felt.
- Studies drop only from the Librarium; no way to read one from a unit's own sheet.
- Shots: `docs/agents/img/w83-library-ideas/`.
