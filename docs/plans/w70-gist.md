# w70-gist: computed one-line skill summaries, qualitative words, numbers gated by perception

Card: host scratchpad `briefs/w70-gist.md`. The user's words: `docs/agents/answers-2026-12-17.md` (F284).

## Goal
- `Skill.gist()`: "Verb range target, doing-this." computed from data; a `gist` override only where data can't say it.
- `Tuning/words.tres` (WordsTuning): numbers -> qualitative words, stat nouns, status phrases, verbs, range words.
- `Perception.details(viewer, holder)`: the one gate for numbers (markup) on every HUD surface.
- `skill.py check`: gist coverage (computed / fixed / weak) via `Util/terms.gd gist-check`.

## Files
- Scripts/Gist.gd (new), Scripts/WordsTuning.gd + Tuning/words.tres (new)
- Scripts/Skill.gd (gist field, gist(), tip()), Scripts/Behaviour.gd (gist_parts hook), some Behaviours/*.gd
- Scripts/Glossary.gd ({g:stat|word} gradient token), Scripts/Perception.gd (details())
- Scripts/SkillSlot.gd, SkillEntry.gd, SkillGrid.gd, SkillWheel.gd, SkillDetail.gd, HUD.gd effect_icons
- Util/terms.gd (gist, gist-check), Util/skill.py (check coverage, `gist` subcommand)
- Tests/gist_test.gd (table + gating truth table)

## Decisions (calls)
(filled as built)

## Done
(filled as built)

## Next
(filled as built)
