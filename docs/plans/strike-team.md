# strike-team: Strike Team, and assaults called by a blow

The user, 2026-12-14: "wolf pack behavior was one example of an assault implementation, leaders units can take skills to coordinate simultaneous attacks as parties ... Strike team: passive, units in rank range using strike do so simultaneously with one another. 1% of physical mitigation is defeated per successful strike attack roll, units may resume taking their turns once strike assault is completed ... dont make wolf pack behavior overly concrete".

## Built
- `Behaviours/assault_call.gd`: the shared seam. A landed hostile blow (`&"struck"`) calls a party in on the same foe, each joiner a free aimed interrupt (`Battle.grant_interrupt()`), one after another, once a side's turn per kind of call; the AI's forecast (`forecasting()`) and turn order (`leads()`) come with it. A kind of call overrides only `opens()`, `centre()`, `reach()`, `joins()`, `cap()`, `strike_of()`, `close()`, `flank()`, `once()` and `opens_with()`. Beside it, the Assault skill (`Behaviours/assault.gd`, `AI.assault()`) stays the other seam: a party picked by hand, each paying its own way.
- `Behaviours/pack_hunt.gd` now extends it and says only who a pack is (`packmate()`), its reach, how many follow, and `close_in`. No behaviour change: pack_hunt, autoend, monster and opportunist tests pass unchanged.
- **Strike Team** (`Skills/strike_team.tres`, passive, reaction, martial, cha; General Martial tree after Marshal, tier 5, as Muster is): when its holder, or an ally within rank tiles of it, lands a strike (a skill tagged `strike`: Strike, Waterstrike, Silent Strike, Glancing Strike) on a foe, every other ally in that range whose strike reaches the foe joins, each out of turn and free, so the team lands as one beat and turns resume after. Each strike of the assault that hits puts a rank of **Mitigation Defeated** (`Effects/mitigation_defeated.tres`) on the foe before its damage.
- `Util/skill.py check`: a behaviour another behaviour extends counts as used (the base has no skill of its own).
- Tests: `Tests/strike_team_test.gd` (joins in range with its strike over its first active, free, turns resume, a non-strike calls no one; the mitigation rule). Each test was proved by breaking its rule and watching it fail.

## Calls (questions for the user)
1. **"1% of physical mitigation"** is read as 1% *of what the foe has* (a scale: 50% mitigation becomes 49.5% after one hit, 49% after two), never below none, rather than 1 percentage point off (which would push an unarmoured foe below 0, so it takes extra damage). The `op` on the status switches it.
2. **How long it lasts:** nothing ends a status exactly when the assault ends, so Mitigation Defeated lasts until the foe's next turn (`defeat_turns = 1` on the behaviour). Later strikes in the same side turn still bite deeper. Should it end with the assault instead (a small Battle hook), or carry on longer?
3. **Joiners act free** (no AP, out of turn), as Pack Hunt's packmates do, since "simultaneously ... resume taking their turns once completed". Should each pay its own AP instead, as the Assault skill's party does?
4. **"Rank range"** is read as rank tiles from the holder (`tiles_per_rank = 1`); the holder's own strike opens it too. Joiners that are out of reach do not step in (`close_in = 0`). Both are knobs on the skill's behaviour in the Inspector.
5. **Which hits count:** only the assault's own strikes (the opening one when a team will join, and each joiner's). A lone strike with no one to join it defeats nothing.
6. **Its tree:** General Martial after Marshal (tier 5). Or another leader tree?
7. **Pack Hunt's key** stays `&"hunted"`, so tests and saves that read it are unchanged; other calls key by their file (`called_<file>`).

## Host review (2026-12-22)
- Merged onto main after waves 70-78; it merged cleanly. Added `gist_parts()` so the summary reads in the F285 passive form: "When it or an ally in range lands a strike, it brings in the team's strikes on that foe." (it read "Empowers itself.").
- Under `docs/direction/autonomy.md`, calls 1-7 are T0/T1, kept as built; the knobs are on the behaviour.
