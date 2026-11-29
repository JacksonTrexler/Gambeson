# w25-enmity-docs
Goal: rename skill Grudge -> Enmity (user 2026-11-29); record the mage-school rules and lore.
## Calls
- Skill id grudge -> enmity by git mv (Skills, Icons/Skills + .import); no skill.py rename route exists. Name "Enmity", no ??.
- "Grudge" first-time pop-up (HUD SIGN_TINT &"grudge", Battle.first_time, AI) STAYS: ?271 made it share the skill's name, but it names the vindictive temper; with the skill renamed it now is the temper's own word. Bio.grudges, Unit.wrongs, AI._grudge, `vindictive` untouched. Herds/tempers unchanged.
- Tests: ai_tactics_test and downed_test names/strings/vars grudge -> enmity; param_test list. Bio/stars tests (temper) untouched.
- Old docs (todo.md, docs/todo, plan.md, queue.md history) still say Grudge: left as history.
- g-glossary: White Magic and Green Magic entries (lore text lightly formatted; Green Magic line is a builder's reading of the user's words).
## Done
All of the above.
