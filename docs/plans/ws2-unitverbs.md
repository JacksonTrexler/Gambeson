# ws2-unitverbs: unit verbs in `SoulOps_unit.gd`, Unit and Persona Forms routed (card in docs/plans/soulforge-2.md 3, wave 2)

User, 2026-12-27: "soulforge is high priority"; "agents should be able to use similarly to humans: use hooks that both ui editor humans and agents can call similarly under same though process".

## Hard requirements / facts
- R20-R25 one verb = one ForgeLog event; recipe replays from blank. R18/R19 refusals are words + `near`. R32/R36 expanded verbs (`stat`, `level`, `hp`, rank past a skill's cap) gated by `Expanded.open(&"soulforge")`; R27 Keyed read by `UnitBuilder._keyed()` (unchanged: it compares EXPANDED paths).
- Fact: SoulOps is an instance (ws1), so "SoulOps.verbs() merges the partial" = `SoulOpsUnit.verbs()` merged in `SoulOps.verbs()`; SoulOps.gd got 5 one-line hooks (verbs merge, tails of words_for/plan/shown, head of words_of), no other change.
- Fact: compaction keys a verb event by verb + first `key` words, so list/skill verbs take ONE word each (`ember_hex`, `power-hungry`), `key = 1`.
- Fact: a Form list edit holds the whole list; `UnitBuilder._via` diffs it against the unit (`SoulOpsUnit.lines`) into verb lines (add, `-word`, `forget`).

## Verbs (Scripts/Forge/SoulOps_unit.gd, `SoulOpsUnit`)
`learn <skill> [rank]`, `forget <skill>`, `stat <str/dex/con/int/wis/cha/mov/reach/energy> <n>`, `level <n>`, `hp <n>` (max_hp), `temper <b|none>`, `also <b>`, `adjective <w>`, `property <id>`, `clout <faction> <n>` (0 removes), `grudge <w>`, `fancy <w>`, `look <png|none>`, `vibe <w|none>`, `aura <-2..2>`, plus `appearance <w>`. List verbs: a leading `-` takes the word away. Bio verbs give a blank Bio first, in the same event group. Skills by file id or shown name (`Ember Hex ??` -> `ember_hex`), properties/factions by id or name, tempers by Bio.BEHAVIOURS.
Forms: Unit tab `OPS` adds learned, level, max_hp, the stats ("stat str": verb plus leading words); Persona `OPS_BIO`: behaviour, also, adjectives, properties, clout, grudges, fancies, appearance. `verb_done` remakes a tab's form when a verb gave or replaced the bio.

## Calls
- [T1] *`appearance` verb added beyond the card's list: ContentCheck wants a bio's appearance, so the full-unit recipe needs a word for it.*
- [T1] *List verbs add; a leading `-` removes (no unadjective/unproperty verbs); `clout f 0` removes. One word per argument (underscore for a space) so recipe compaction stays exact.*
- [T1] *`adjective`, `grudge`, `fancy` take any word (the game's adjectives are free text); only `Bio.ADJECTIVES` are offered as chips.*
- [T1] *`hp` writes `max_hp`; `stat energy` writes `max_energy`; `reach` is the one float.*
- [T1] *Rank past `Skill.max_rank` is locked unless open; a skill with no cap takes 1..9.*
- [T1] *`vibe`, `aura`, `look`, `grudge`... have no Form row routed (Unit form shows no such rows); words only.*
- [T0] STAT_MAX 99, RANK_MAX 9, CLOUT_MAX 9.
- [T2][taste] Event titles "Learn Heal", "Stat Str", "Clout Nemes".

## Tests
- `Tests/soulops_test.gd` `test_unit_words_and_the_unit_and_persona_forms_make_the_same_unit` (own func): recipe words for a full unit (class, 3 skills one at rank II, temper, 2 adjectives, property, clout, look) == the same edits in Unit, Persona, Look forms (same_state + packed scene text); ContentCheck clean; removals and bad words refused with near; `stat/level/hp` and rank past cap locked in release; Soulkey opens them and the unit is Keyed.
- Mutations (failed, reverted): stat gate removed -> locked check fails; form diff drops the rank -> 3 fails.

## Done
- baseline (clean base): 18646 checks, 0 failed (1827 tests).
- final: 18659 checks, 0 failed (1828 tests). soulforge_test titles updated: "Adjectives" -> "Adjective Weathered" (the verb's title); Strength kept by the stat verb's title.
- ui_check soulforge + soulforge_persona wide/portrait before/after: identical findings (3 known window errors, 191 warnings); shots S/uic-ws2u/{before,after}.
- `god build unit --say` (output below), unit.py check ok, skill.py check ok (known_tags stale note is pre-existing).
```
$ Util/god build unit --say "name Hob" --say "class cleric" --say "learn strike" --say "learn heal 2" --say "temper brave" --say "adjective beautiful" --say "property aquatic" --say "clout nemes 1" --say "appearance warden" --say "look bellows" --say "stat str 9" --to S/soulcli2
added S/soulcli2/Scenes/hob.tscn
$ Util/god build unit --say "learn strke"
learn strke: bad_word (strike, strategist, strike_out, spellstrike)      (exit 1)
```

## Undone
- No Form row for look/vibe/aura/grudge-like fields on the Unit tab (no rows exist). `ranks`, `prefers`, `favours`, `spec` stay plain Form events.
- SoulOps.gd hook lines may need a trivial merge with ws2-dress.
