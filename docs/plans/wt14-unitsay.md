# wt14-unitsay (?929 unit.py --say, ?931 form rows)
## Calls
- [T1] `unit.py new <id> --say L [flags]`: flags with a verb (role, faction, title, level, hp, behaviour, appearance, vibe, aura, look, also, grudges, adjectives, properties, tags, skill, stats, clout, name) become lines before the --say lines; a flag with no verb (race, bio, weapon, ...) is refused, not dropped. `--human` drops `--agent` (?? on names); `--to <dir>` forwarded. Calls `Util/god build unit`.
- [T1] The Look tab's rows (look, vibe, aura) are the rows; Persona's grudges/fancies/appearance were already verb-backed (OPS_BIO). Rows gained `ops = OPS_LOOK, via = _via`: one verb event a change, same line a typed command says. No new control (rows existed; one glanceable control each).
- [T1] `hunts` (Unit.hunts, factions) stays a plain Form row: no verb exists; adding one is a later card.
## Tests
- tooling_test.test_unit_say_forwards (same scene text via unit.py and god; weapon flag refused). Mutation: drop level line -> fails.
- soulops_test unit-forms test: vibe/aura/grudge/fancy words + rows; events carry verbs. Mutations: no ops on Look; grudges off OPS_BIO -> each fails.
