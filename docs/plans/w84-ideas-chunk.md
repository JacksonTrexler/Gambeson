# w84-ideas-chunk
Goal: Library desk ideas (Ideas.gd) chunked across frames, progress mark, same results as whole; cheaper draw if clear.

## As built
- `Ideas.Run` (inner class): a search as pieces (draw start; options slice, per skill; one purchase; filing). `piece(until)`, `step(ms)` (>=1 piece), `whole()`, `best()` (found so far, best first), `progress()` (0..1, draws + points spent in this one), `done()`. `Ideas.offer` = `Run.whole()`, so chunked == whole by construction; draw k still seeded by k alone. `Ideas.start(i, host)` makes a Run on a plan it owns; `for_member` = start + whole.
- Knob `LibraryTuning.ideas_ms` 4.0 (ms of a frame, Ideas group).
- Desk: `_think` on first Ideas press adds a thin gold `Mark<i>` along the foot of the button (anchor_right = progress, gone when done, no text); `_process` steps one member's run per frame; `_show_ideas` relays the best-so-far as it grows; `finish_ideas()` for tests; `_exit_tree` frees plans.
- Cheaper draw: `Unit.unlock(s, given)` and `Unit.spec_options(given)` take an options() already worked out (default {} = as before). A purchase called options() twice (spec_options, then unlock's check); now once, built in slices by the Run.

## ms (M3, level 10 Fighter, 14 draws = wis 3 / int 3, warm)
- Before: 806-985 ms per offer (58-70 ms/draw); worst piece ~14 ms (unlock) plus a 70 ms first-use load.
- After: 552-601 ms (~40 ms/draw), -30..40%; slices of ~4 ms. Results byte-identical (hash of 6 offers, seeds 1/42/99, with/without study, old vs new).
- Left: options() per purchase (missing() over every skill, ~4-14 ms, grows with purchases) is the rest; caching it across purchases needs Unit's rules (what a purchase unlocks) - not done. Two first-use loads (~70 ms each: skill/tree resources, once per session) are not sliceable.

## Calls
- [T0] ideas_ms 4.0.
- [T1] Progress mark = gold strip on the Ideas button's foot (glanceable, no text); ideas appear as found (best-so-far re-laid each time a new distinct build is found).
- [T1] One member thinks at a time per frame; a second Ideas press queues behind it.
- [T1] Unit.gd touched only with two optional params (no behaviour change); Battle/Skill/Effect untouched.
- [T3] ASK: none.

## Tests (Tests/ideas_test.gd)
test_ideas_chunked (chunked == whole, with study + trend; early ideas; other seed differs), test_ideas_budget (step worst < 2x knob + 3 ms; desk frame; mark; done). test_ideas_desk calls `finish_ideas()`.
Mutations: step loop ignoring the budget -> test_ideas_budget fails (3); re-seeding rng per step -> test_ideas_chunked fails.
