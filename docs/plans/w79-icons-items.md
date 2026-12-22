# w79-icons-items: skill icons (?814) and Leashbell (?818)

## Calls
1. [T1] "Initials in the square bar" = any icon that is a white placeholder (`SkillSlot.art()` needs coloured art). 325 of 369 skills were. `Util/icon.py auto` draws each as a coloured 16x16 glyph at x2 (activity look), chosen by id words first (sight = eye, doom/undead = skull, heal = heart, disguise = mask...), then tags (fire flame, water drop, reaction bolt, ...), else passive = chevrons, spell = rune. 25 shapes: 18 new in `SHAPES`, plus eye/skull/sword/shield/cross. Skills with coloured art are skipped (never overwritten).
2. [T2][taste] Placeholders by rule, not 325 hand picks: the verb is a hint and real art replaces the file. Glyph words/tags are tables at the top of the tool (`AUTO_IDS`, `AUTO_TAGS`).
3. [T1] Dread status icon: `Icons/Effects/dread.png` (eye). Statuses had a hard-coded Suspicion icon only; `HUD._status_mark(skill)` now uses `Icons/Effects/<skill id>.png` when it exists, else the skill's letters. (Small HUD edit; other effects with art join by dropping a file.)
4. [T0] Leashbell ?? (`Items/leashbell.tres`): trinket, rare, tags magical + bond, `tether_ease` 2.0 (1.6 ranks' worth of untethered weight at `ease_per_rank` 1.25; noticeable, not a licence for a swarm). Rare since summoners are few and it nearly doubles an early summoner's reach.
5. [T1] Loot: `Loot/demonologist.tres` (the summoner unit's table, tomes only before): added `items` + weight 1.0, so equal to each tome inside its 0.08 chance. Done by hand: `item.py --loot` needs an existing `items` line.
6. [T3] none.

## Done
Icons for 325 skills, dread effect icon, Leashbell, sheet `docs/agents/img/w79-icons/sheet.png` (one per shape, looked at; fang is the weakest). No test files (sweep and checks cover data).
