# claude/stat-colors: rainbow stat hexagon, stat-coloured skill fills, one source of stat colours

The user, 2026-12-23: "stat icons should be in sraight line for perfect star on chart. tilt chart to hexagon to save vertical space", "recolor hexagon for each stat so its a rainbow. the points / spikes for higher stats should have a more saturated coloring. (more neutral towards center)", "when a stat is boosted ... boosted stats pulsate / boost portion of graph should be unique", "if a unit can predict stats > impact on skills of a perceived unit, colorize that skill accordingly via gradient fill", "a high strength character should have a strike skill with a brilliant orange / str color filling most of it", "if a skill is boosted, cursed etc it should be adaptive accordingly", "use composable system for adaptive stat / resource bar coloring", "configurable stat hex colors, can be tweaked in options > visual tab".

Review of PR 6 (Feature branch merges, 2026-12-23): make Hue the single source of stat colours; Tags.gd's stat colours, the reticle and cast fill, and the skill-summary gradients read it; keep both the Audio and Visual tabs.

## Calls (italics: read beyond the user's words, for review)
- *Tilt* = the hexagon turned 30 degrees, flat on top and bottom; physical stats stay on top (STR upper left, DEX upper right, CON the right point).
- *The five hues besides strength's orange* (DEX yellow, CON green, INT sky blue, WIS indigo, CHA violet) run round the ring as a rainbow. They replace Tags.gd's old stat colours (str red, dex green, con orange, int blue, wis teal, cha pink), so a DEX reticle is now yellow, as its hexagon point is.
- Tags.color() asks Hue.stat_color() for any stat word (short tag or full name); Tags.COLOR keeps the same values for the Python tools that read the table. CastFill.colors() reads Hue directly.
- *Cursed* look: duller, tinted purple; a lowered stat on the hexagon is a dashed ghost back to its base.
- A skill is *boosted* when its rank is above what it learned or the stat it leans on is boosted, *cursed* when a curse disabled it, took ranks, or lowered that stat.
- The skill fill is *the viewer's estimate*: emblem modifiers and the attack roll left out.
- Only the HP bar adapts so far; other bars take the same path (Hue.bar()) once something says when their pools count as boosted or cursed.
