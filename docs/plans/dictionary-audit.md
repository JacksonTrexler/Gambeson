# dictionary-audit

Docs-only audit of in-game names and help text against `docs/g-dictionary.md`. Code and data are untouched; anything that needs a code or data rename is a call below.

## Fixed (docs only)

- `docs/g-dictionary.md`: the Burnout row still gave the old rule (recovering Energy or HP wears the pool's max). The user renamed that rule Recovery Endurance and gave Burnout to exhaustion's harsher child on `int` skills (todo 195; `Scripts/Burnout.gd`, `Scripts/RecoveryEndurance.gd`, `Scripts/Glossary.gd`). Burnout now reads as the game does, and Recovery Endurance has its own row.
- `docs/help/skills.md`: "Int skills burn out instead (Burnout)" read as if Burnout replaced exhaustion; now "wear harder", as the Glossary's Exhaustion entry says.
- `docs/plan.md`: "An arcane and Cleric spell" (Clairvoyance) now "An Arcalís and Cleric spell".

## Calls (not changed: code or data, or the user's own words)

- C1. The Wizard's root is named "Arcane" (`Roles/wizard.tres`, `Root_Arcane`); the dictionary prefers Arcalís over Arcane as a school name. Rename the root (e.g. "Arcalís")? Best guess: yes, the root is the Wizard's school of magic broadly.
- C2. The magical kind shows as "Magic" in game: `Skill.CATEGORIES` (`&"magical": "Magic"`), the Adventurer's "Magic" root, Magic slots ("Magic slot: holds only magic skills"), the skill "Basic Magic Skill Slot +1", and `docs/help/hotbar.md` ("martial, magic and specialist skills"). Is "Magic" here a school name the dictionary covers? Best guess: no, it is a kind beside Martial and Specialist, so left as is; the help keeps matching the game's labels. If yes, rename the labels in code first, then the help.
- C3. AI-named skills "Wild Magic", "Blood Magic" and "Arcana" (`ai = true`, shown with ??) carry Magic / arcane in their names. Left for the review their ?? already asks for.
- C4. `docs/g-glossary.md` names White Magic and Green Magic: the user's own lore words, kept verbatim as that file's rule says.

## Checked, no mismatch

Help pages outside PR 9 and the forge-owned pages (board, builders, character, checks, conditions, controls, ground, hotbar, persona, skills, sounds, terms), the generated pages, `Scripts/Glossary.gd`, skill names and descriptions, tree and root names: no fatigue, spam penalty, sneak attack, dying, knocked out, second energy or resource type; Mana and Stamina are used only for reserves; "level" only for a unit's level, "rank" for a skill's.

## Overlap

PR 9 (help-today) edits `docs/help/adjust.md`, `casting.md`, `clock.md`, `index.md`, `play.md`, `reticle.md`; this branch touches none of them. No file in section 7's Owns columns of `docs/plans/forges.md` is touched.
