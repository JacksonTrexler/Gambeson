# w28-hybrid-adopt (card 10, F130)
Goal: checks acting on several stats go through Hybrid.
Found (grep Behaviours/Scripts/Skills/Items): AI.gd Assault step-aside ([wis,dex] hybrid:true mean, DC medium); Perception.noticed ([wis,cha] mean, easy). Left alone: Hitch FOE_STATS and Battle mind pick (better-of, an "or"), Pick/pry (either), no .tres SkillCheck names two stats.
## Calls
1. Both now use hybrid words wis_dex / vibe with `Hybrid.dc(tag, word)` (new helper): weakest link instead of the mean, DC eased a rung. Behaviour change per F130 (shared rule beats the old mean).
2. Removed Battle._side_mod's Array+hybrid mean branch (no callers); `hybrid` option now only &"mean"/&"weakest" for words.
3. Texts say "vibe (wis + cha)"; HUD viewer already passed (Glossary.viewer), nothing to do.
## Tests
ai_tactics.test_assault line updated (weaker mod, not the better). Mutation: swap to better-of fails it.
