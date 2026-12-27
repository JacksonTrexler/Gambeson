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
(see below, filled as built)

## Done / next
- start: suite baseline running.
