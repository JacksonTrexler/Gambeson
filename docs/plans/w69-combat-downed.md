# w69-combat-downed: combat styles, flourish, the downed set, dazed and twitchy on the UV path

Card: S/briefs/w69-combat-downed.md (F277, F278 approved 12-17; the user's words in docs/agents/answers-2026-12-14.md 16:56 and
answers-2026-12-16.md). Base: b620ceae.

## Plan
1. Art: new frames in `Assets/uv/stand-medium-ai.txt` (windup, lunge, follow, overhead, guard, offkeel, crouch, brandish; kneel and
   downed poses; slump). Frames named in anims.json by name (`"f": "lunge"`).
2. Data: weapons.json classes get `style` (light|medium) and `attacks` [light, heavy]; anims.json `uv.styles` (7 actions x 2 styles),
   `uv.attacks` (stab, backstab...), `flourish`, `downed` poses + rules, `idle_states` rules (dazed, twitchy).
3. Code: UvDoll composes styles, flourish variants (`<anim>!`), downed sets, twitchy; DollLook picks; Battle passes crit/chance.
4. Shoulder rule: masculine/heavy cap (error), others warn.
5. Show: sheet + GIFs, in-battle clip.

## Calls
(filled as made)

## Done

## Next
