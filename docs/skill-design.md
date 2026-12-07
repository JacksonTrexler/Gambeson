# Skill design rules (names and effects)

Surveyed 2026-12-07 over 322 `Skills/*.tres` (143 active, 179 passive; 81 `ai = true`, 241 not). Use with `.claude/skills/new-skill`. Counts are rough; guesses are marked.

## 1. What the user's renames teach (lead with this)

The history holds few recorded renames, so every one counts. Each is the user's word replacing an AI draft:

| AI draft | User's name | Lesson |
|---|---|---|
| Starpower Generator (skill and tile) | Generator | Drop the setting prefix; the tree already says Star. |
| Grudge | Enmity | Abstract noun for a lasting state, not a colloquial phrase. |
| Brawn as Brains ?? | Meathead | The user wants a blunt nickname, not a descriptive phrase. |
| Pact of Elmon | Divinity | Drop "Pact of <god>"; name the thing the pact gives. |
| Submerged / Drown | Grappled | A status is named for what it does to the unit, in its own word. |
| Opportunist (temper) | Opportunistic | Adjective for a temper (a bio disposition) matching its siblings. |
| Focus (AI stub) | Fixation ?? | Kept the AI name but moved off a word that is a reserve (Focus). A skill name must not collide with a reserve, stat or tag word. |
| Persona | Personify | Verb for something the unit does. |

So, in order of strength: (1) shorter, usually one word; (2) no owner, god or setting prefix; (3) no "X of Y" or "X as Y" phrases; (4) blunt and slangy beats descriptive (Gank, Jam, Meathead, Hitch, Peel); (5) never reuse a rule word already taken (Focus, Mana, Power).

## 2. What most names look like

- **Word count**: 1 word 216 (67%), 2 words 96 (30%), 3+ 10 (3%); the 3+ are slot rows ("Basic Magic Skill Slot +1") or the odd phrase (Waltz of Vapors, Draw from the Land, Read the Room, Thesis of Theseus, Word to the Wise, Wake and Rake). AI drafts are 68% one word; the AI is not the cause of length, but 3+ words are mostly user-made jokes or rows: do not invent phrases.
- **Rank numerals**: none in a name (0 of 322); rank is a field, shown beside the name.
- **Parts of speech**: single bare verbs for actives (Strike, Kick, Heal, Hex, Jam, Hide, Inspire, Interject, Observe, Meditate); nouns for passives and traits (Armor, Divinity, Enmity, Discipline, Harmony, Mastery); `-ing`/`-ed` adjectives or participles for statuses (Grappled, Shackled, Dazzled, Numbing, Searing, Alluring).
- **Families by a shared last word**: Strike 6 (Heavy, Brutal, Decisive, Elemental, Glancing, Striking), Bracing 6 (Agility, Balanced, Combat, Invigorating, Meditative, Vanguard), Mastery 3, Casting 3, Spell 2. An adjective plus the family word is the pattern for upgrades; reuse an existing family if the skill modifies it (Strike variants share the `strike` tag by their word).
- **Compounds**: fused words for elements and astral things (Flamedance, Flamewall, Brainfog, Deathlust, Darkstone, Darkvision, Starfall, Starnest, Startile). Two-syllable coinages for the school's own skills (Astera, Metea, Hydera, Igna, Aetha, Nadira: `-a` Arcalis-flavoured names, 13 of them).
- **Possessives** are rare (2: Ramut's Ire, Fool's Luck); plurals rare.
- **Tree themes** in `Trees/*.tres` (Fury, Currents, Stone, Showmanship, Starbuilding...) drive the diction: martial gets plain blunt verbs, Arcalis schools get coined or fused words, divine gets abstract nouns, Showmanship gets stage words.

### Name checklist
1. One word if it can be; two at most; never three (not a slot row).
2. No god, setting or class prefix ("Pact of", "Starpower", "Lancin's").
3. Active: a bare verb or short noun. Passive or trait: an abstract noun. Status: `-ed`/`-ing`.
4. Not an existing rule word (reserve, stat, tag, status, Glossary term) unless it IS that rule's skill.
5. Upgrade or variant of a family: adjective plus the family word, matching siblings.
6. Unique (case-insensitive; `skill.py check`), no rank numeral, shown name carries ` ??` when AI-made.
7. Prefer the user's own words from `docs/g-dictionary.md` and their answers (Arcalís, void, Meathead-style bluntness).

## 3. What most effects look like

Active skills (143): 
- **one tagged blow**: a `Tier` with a stat (strength 13, intelligence 10, dexterity 8 by tier use; 55 skills have damage fields), 34 with one tier line, 4 with several; ranks add dice or hits (`hits_per_rank`, `dice_per_rank`).
- **a status or buff**: put on the target via `effects` (147 skills carry effects); 54 of 143 actives are ally-targeted (`hostile = false`); durations are 1-3 turns (22 skills), 2 are 99 (until removed).
- **a behaviour** for anything the fields cannot say (90 skills have one; most are shared: `efficiency` 5, `star_place` 6, `boost` 3, `heal` 2, `cone` 2, `displace` 2).
- **a passive modifier**: tagged stat or defence effect on the holder (strength, defense, mitigate, concealment, luck, regen).

Cost bands, actives: AP 0 for 95 (free or paid in movement, mostly reactions and toggles), 3 AP (18) and 4 AP (13) the main attack band, 6+ AP for 7 big skills; Energy cost 0 for 97, 2 for 20, 3 for 11, 4+ for 15. `--cost "..."` profile words give the shape: `high ap, high cost, flat rank` (8), `low ap, low cost` (5), `low cost` (4). Radius: melee 1 (33), 2-3 mid (12), 4-8 far (9). Ranks: default cap 0 (282 skills, uncapped), 5 (20), 1 (13: unique capstones), 3 (6).

Tags: magical 128, specialist 58, martial 57, a stat tag (cha 45, int 32, wis 30, str 18, dex 16) gives the casting stat, then a damage or school tag (fire 13, curse 14, dark 10, light 9, love 6). Passives of a tree carry its class tag (warlock 17).

### Effect checklist
1. Say it in `Skill.gd` fields and existing `Effect` stats first; a new thing is a behaviour with `apply()` and `describe()`, not a field (CLAUDE.md).
2. State the rank growth in a channel (`--range-per-rank`, `roll_per_rank`, `turns_per_rank`, per-rank effect, tier) so Pricing prices it; a flat skill needs a reason.
3. Pick one cost shape and say it in `--cost`: attack 3-4 AP and low Energy; support 2-4 AP; capstone `flat rank` and 6+ AP; reaction 0 AP. One resource per skill.
4. Tag for reach: its stat (casting mod), its damage or school tag, `martial`/`magical`/`specialist`, and any word a modifier or other skill reads (`strike`, `cc`, `curse`, `love`). Prefer a shared tag over a private counter (docs/plan-composability.md).
5. A status goes in `Effects/*.tres`, with a participle name, shared where another skill could apply it.
6. Parametize and guess: put numbers in `Tuning/*.tres` or the field, note each guess as a question.
7. Lean test: none for data-only; one for a new behaviour's rule.

## 4. Lint

`skill.py check` fails a shown name that ends in a rank numeral (rank is not part of the name) and names over five words. Everything else here is judgement.
