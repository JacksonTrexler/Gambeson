# ws1-soulops: Ops base + SoulOps wave-1 verbs (card in docs/plans/soulforge-2.md 3, wave 1)

User, 2026-12-27: "soulforge is high priority"; "agents should be able to use similarly to humans: use hooks that both ui editor humans and agents can
call similarly under same though process (want this tile to be green wet and glowy, apply poison effect on turn end etc.)".

## Hard requirements / facts (one line each)
- R20-R25 every verb = one titled ForgeLog event (one undo step, one recipe line); recipe replays from blank.
- R18/R19 refusals are words (`why`), never sentences; `near` = nearest known words.
- R32/R36 expanded verbs gated by `Expanded.open(&"soulforge")`; R27 Keyed unchanged (`UnitBuilder._keyed`).
- R44-R51 species/body/style/beard on the folk doll; R50 halfling/elf unlock (species.json); R83 lanky<->tall at LookSeam.
- R62/R77 no second appearance editor: Tavern statics called (`Tavern._put/_put_spec`), never copied; `LookSeam.mounts` stays.
- Host 12-27: Ops must serve TileOps/WorldOps: `expand(line)` hook before parse; `bad_word` + `near`; optional `problems` key.
- Fact: GDScript statics aren't virtual, so Ops is an instance (`SoulOps.new(unit, log)`), not the spec's static functions.
- Fact: folk materials (eye skin armor armor2 armor3 boots pants shirt hair accessory) have no `robe`; a robe's colour is garb.robe.color (cloth ramps).
- Fact: `figure folk` base = Tavern.BASES.folk (t0-tavern-ai), no garb; presets = Tavern.presets() (folk presets + garb figures).

## Files
new Scripts/Forge/Ops.gd, Scripts/Forge/SoulOps.gd, Assets/parts/species.json, Tests/soulops_test.gd; grown ForgeLog.gd (group, read, verb
recipes), Form.gd (ops/via option), LookSeam.gd (unlock, folk_body), LookBuilder.gd (chips on verbs + Style/Build/Colours/Presets rows),
UnitBuilder.gd (ops for title/faction/role; ops_for), Builder.gd (rebuild runs say through ops_for), Util/recipe.gd (--say), Util/god (soul words), help.

## Calls
- [T1] *Ops is an instance (`SoulOps.new(target, log)`), not the spec's statics: GDScript statics aren't virtual, so a base `run` couldn't reach a subclass's verbs.* Contract documented atop `Scripts/Forge/Ops.gd`.
- [T1] Verbs plan writes without touching the target (`plan() -> {why, writes}`); the base applies, skips unchanged paths, records one `ForgeLog.group` event; `can()` = the plan's refusal (greys chips).
- [T1] Host's TileOps needs built in the base, generic: `expand(line)` hook before parse; `bad_word` + `near` (Ops.nearest: prefix, then String.similarity); optional `problems` (check()).
- [T1] A verb event keeps p/b/a (first write) and adds `verb`, `w`, `k` (slot key: "tint robe"), `g` (all writes) when several; recipe compaction keys verb events by `k` and, when any verb is in the log, keeps event order (a later verb may rewrite some paths); plain logs keep the old first-touch order.
- [T1] `apply_recipe(o, text, ops)`: a `say` goes through the verb when given Ops (gates), else paths written exactly (old recipes, plain path replay); `Builder.rebuild` uses `ops_for()` only for a recipe with words.
- [T1] `tint` takes a colour slot (UvCatalog.materials -> doll/dye, clearing doll/colors for it) or a worn garment (hat/robe -> garb.color, cloth ramps; circlet metal): "tint robe crimson" works as the spec says; a garment the figure doesn't wear is `no_room`.
- [T1] `figure folk [preset]`: Tavern.BASES.folk or a Tavern.presets() look by its title as one word ("battle-cleric") or file stem; its species and body follow the unit's Race (Race is the species authority).
- [T1] `beard <len>` sets the `beard` tag and, on a folk figure, `doll/beard_spec` via `Tavern._put_spec` on a copy (legacy shim `SoulOps._folk_spec`, Duet A2); the copy's changed fields are the writes. Hair ramp as the Tavern's `_spec_for` reads it.
- [T1] Old figure-kind chips moved under "Figure" (title "Figure") per spec; Facial hair chips are None + lengths. Tests updated to the new rule (below).
- [T1] Class, Side, Epithet rows routed through verbs (Form `ops`/`via`) now (one line in UnitBuilder.form_options), proving the seam; nick stays the name box's (the `name` verb writes nick only).
- [T1] `body` on a non-settable figure: the muted label stays (no chips with a lock: nothing unlocks it).
- [T0] Ops.NEAR_MAX 4, NEAR_MIN 0.34; build spin ranges from FolkBuildUi.KEYS.
- [T2][taste] Look order Figure (Species, Body, Figure, Style, Facial hair), Build, Colours, Presets (the last three closed cards, folk only); recipe titles for keyed verbs "Tint Robe", "Build Arms".

## Tests
- new Tests/soulops_test.gd (3): words == Look chips (state + scene text, ids aside); gates for words (halfling locked/Soulkey, femme human/dwarf beard, recipe `say` gated, bad_word near); one verb one undo step + `say` recipe line.
- updated: soulforge_test (body via the Body chip, was the old body Form), species_test (row "Figure" for "Animation"; species+body one event; beard "Short"; 3 undos).
- Mutations (each failed its test, then reverted): species gate bypassed -> 2 fails in gates test; group recorded per write -> 2 fails in undo test; `say` ignored on replay -> recipe-lock check fails.
- also updated: ws1-stage's stage test and ui_check `soulforge_stage` (row "Figure"/"Folk", preset and body via `say_verb`, was a direct doll write / the old body Form).

## Done / next
- baseline (clean base worktree): 18613 checks, 0 failed (1820 tests). Final (after merging ws1-stage): 18640 checks, 0 failed (1824 tests).
- commits: Ops/SoulOps/ForgeLog/Look; CLI + help. Merged origin/main (ws1-stage) clean.
- ui_check soulforge_look 8 sizes before/after: same findings classes (known window error at ultrawide/portrait; portrait small text/taps); more chip hits.
- ui_check soulforge_stage wide+portrait: folk rows (Style incl. class styles, Orc ?? when open) render; only the known portrait findings. Shots: S/uic-soulops/{before,after,stage}/.
- CLI checked: `god soul words`, `god soul words tint`, `god build unit --say ... --to S/soulcli` (added, recipe in words), a bad word refused `species dwarff: bad_word (dwarf)`.
- unit.py check ok, skill.py check ok, launch log clean; glossary_test caught a `{` in help (fixed).

## Undone / for later cards
- `--from` on recipe.gd is untested by a test (manual only). Form `ops` routes Class/Side/Epithet only; Persona/stats are ws2-unitverbs.
- Colours: ramps only (wheel/hex in the UI is ws2-dress; `tint <slot> #rrggbb` works by words). `wear/hair/garb/hold` are ws2-dress.
- unit.py `new --say` forwarding not done (spec lists it under the CLI; not in this card's Files).
