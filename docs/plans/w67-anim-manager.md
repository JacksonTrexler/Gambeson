# w67-anim-manager: UV figures in real battles, an animation manager, a 40+ unit perf bar

Card: S/briefs/w67-anim-manager.md (the user's 18:59 message, docs/agents/answers-2026-12-16.md).

## Readings
- Today: `Unit.doll: Paperdoll` -> `DollLook.frames(u)` -> one SpriteFrames played by `Unit.animate(state)` (fallback chain hard-coded there).
  `PrefabDoll.frames()` already caches by signature (`_made`). States: anims.json `unit_states` (default, waiting, attacking, hit, investigating).
- UV path (`UvFigure.compose`) only makes Images of the 4-frame walk base; no game unit used it.
- Walks are Overlay tweens on `u.position` (0.07 s a tile); nothing played a walk animation.

## Plan
1. Manager = `DollLook` (fold, not a second system): `DollLook.state(u, want)` maps a unit's state (waiting -> dazed under cc, downed...) and
   `DollLook.resolve(frames, state)` walks anims.json `unit_states[state].fallback` then `waiting`, `default`. Unit.animate uses it.
2. `UvDoll extends Paperdoll` (addons/paperdoll/uv_doll.gd): figure spec + body + dye; frames() from anims.json `uv` tables (base + frame + sub-frame offsets),
   static cache by signature (figure, dye, body) so duplicates share textures. Runtime body derive (`UvFigure.derived`), cached.
3. A stand base drawn once (`Assets/uv/stand-medium-ai.txt`, the rest pose) for idle/attack/cast/hurt/dazed sub-frames.
4. Walk: Overlay.walk -> `u.animate(&"walk")`, back to waiting at the end.
5. Perf: `Tests/sims/render_fight.gd` windowed timing run.

## Calls
(as made)

## Done

## Next
