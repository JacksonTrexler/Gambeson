# w27-brain-drain (card B)
Goal: Brain Drain, Hard int check; fail -> target loses its `memories` (new tag) for 1..rank turns (Check.blur of margin), then they return.

## Calls (best guesses)
1. Placed on Trees/elmon (warlock, after Brainfog) and Trees/general_caster tier 3 (wizard, sorcerer, mage reach it via `magical`; "dark mage" has no class: general_caster covers it). Second wiring hand-edited (skill.py wires one tree).
2. Check is the target's plain int check vs `Difficulty.dc(hard, rank)`; single stat, no hybrid (a hybrid word would fit `STAT`).
3. Memories held, cheap ones that exist: `Battle.noticed[u]` (per unit), and the side's pooled `explored`, `sightings`, `sighted_when`. Left out: perceived skills, bond recall, `studied`, `known_to` (not per-unit memory / not cheap).
4. A side's pooled memory goes only when no living member of the side remembers (a party keeps what one holds); else one drain would blank the whole party's fog.
5. Returns (not re-learned): stash set aside in `Battle.forgotten`, merged back under what was learned meanwhile. A side's stash returns with the unit that triggered it.
6. Turns = clamp(ceil(blur(margin, dc) * rank), 1, rank): failing by a hair is shorter. Duration counts the target's tick() like any status.
7. Generic hook: `Unit.forgetting(u, now)` signal (sync_forgotten() from afflict()/tick()) -> `Battle._on_forgetting`; a new holder joins `Battle.MEMORIES`. Any source of the `forgotten` stat works.
8. Status "Forgotten ??" (AI name) = Effects/forgotten.tres; tag `memories` (user's word, no ??), stat `forgotten`. Cost: "high sweet nothings" (Warlock's Brainfog-like).
9. Name "Brain Drain" is the user's: `ai` dropped, no ??.

## As built
Files: Skills/brain_drain.tres, Behaviours/brain_drain.gd, Effects/forgotten.tres, Tests/brain_drain_test.gd, Trees/elmon+general_caster, Scripts/Unit.gd (signal, forgotten(), sync_forgotten()), Battle.gd (_on_forgetting), Effect.gd/Glossary.gd/Tags.gd (tool).
Test: one (check, turns scale, let go, side rule, return + merge). Mutation: removing noticed.erase fails it.
10. Dropped cc tag/bears (forced_test audit: memory loss doesn't impair acting).
