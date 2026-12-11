# w44-doom (card D)
User (2026-12-10d): "evil spell: Doom: Radiate anxiety for self and nearby units (`friendly fire` \ `dangerous`) units get rank - distance reduced by a blurred very difficult wisdom check. evil just means dark wizard warlock dark mage dark priest etc."

## As built
- Tags (mechanic.py, `--human`, the user's words, no ??): `evil`, `friendly_fire`, `dangerous` (had a colour, now a Glossary term). Kind `target`.
- `Skills/doom.tres` (human name): tags evil dark magical wis friendly_fire dangerous blurry; self_only, hostile=false, rolls=false, max_rank 5, costs "high ap, high cost" (3 AP, 2 cost).
- `Behaviours/doom.gd`: whole(); every living unit (caster, friend, foe) within reach gets unease `impact_rank - Command.tiles(d)` x the share of `Check.blurred()` after a wis save at Difficulty `unfair` ("very difficult") rank impact; `Anxiety.unsettle()` (no composure check; capped by AnxietyTuning.cap). `foresee()` for the AI: worth per unease point, foe +, own side -.
- Knobs in `Tuning/anxiety.tres` via `AnxietyTuning`: `doom_difficulty` (unfair), `doom_check` (wisdom; a Hybrid word works), `doom_worth` (1.0).
- Evil grouping: `Roles/warlock.tres` tags `evil` (Unit.has_tag reads it). Doom on Shadow tree (Mage), Mortis Arcalis tree, Warlock options.
- Test `Tests/doom_test.gd` (2 tests, 7 checks). Mutations: distance ignored fails both; blur removed fails the save test.

## Calls (guesses; for the host's questions)
1. Reading "units get rank - distance" as unease points (Anxiety.unsettle), distance by Command.tiles (rounded straight line), rank = rank impact. Caster at 0: takes rank.
2. "Very difficult" = Difficulty `unfair`; save stat plain wisdom (the user said wisdom; hybrid word possible via doom_check). Everyone saves, caster too; no cha/wellbeing member.
3. Blurry via the existing `blurry` tag: clear fail all, clear pass none, near a share.
4. `evil` kind `target`, colour #8a3f6e, as a unit/role tag and a skill tag; trees have no tag field, so the grouping is on the Warlock role and the skill (no new SkillRoot field). Dark-caster placement: Shadow (Mage), Mortis Arcalis, Warlock options. Cleric (dark priest) and Wizard not wired (no dark tree/domain exists).
5. Cost "high ap, high cost" (3 AP / 2 Energy at the calculator's price), max_rank 5, no min_tier; hostile=false like every self_only skill, penalty `major`, impact `impactful` (terms).
6. `dangerous` and `friendly_fire` defined as plain tags with no rule reading them yet (Doom carries them; the AI's worth already counts its own side as a cost). Tagging only.

## Undone
- AI does not choose Doom proactively (self_only non-hostile skills are buffs to it); foresee only prices it.
- Dark priest (Cleric domains) not wired.
