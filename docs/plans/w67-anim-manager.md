# w67-anim-manager: UV figures in real battles, an animation manager, a 40+ unit perf bar

Card: S/briefs/w67-anim-manager.md (the user's 18:59 message, docs/agents/answers-2026-12-16.md).

## Readings
- Before: `Unit.doll: Paperdoll` -> `DollLook.frames(u)` -> one SpriteFrames played by `Unit.animate(state)` (its fallback chain hard-coded).
  `PrefabDoll.frames()` already cached by signature. No game unit used the UV path (`UvFigure.compose`: Images of the 4-frame walk only).
- Walks are Overlay tweens on `u.position` (0.07 s a tile); nothing played a walk animation.

## As built
- **Manager = `DollLook`** (folded in, not a second system): `DollLook.state(u, want)` maps a unit at rest to `downed` (Downed) or
  `dazed` (a status bearing `cc`); `DollLook.resolve(frames, name)` walks anims.json `fallbacks` (declared chain, `*` for unknown names)
  then waiting, default; `&""` (nothing plays, nothing errors) with none. `Unit.animate` uses both; a held state (a played collapse) isn't
  restarted when a one-shot ends. Unit listens to its own `died` (plays defeated) and `dbno_changed` (`_lie` -> animate).
- **States** (anims.json `unit_states`): + walk, cast, dazed (debuffed), downed, defeated. PrefabDolls gain them too (same tables).
- **`UvDoll extends Paperdoll`** (addons/paperdoll/uv_doll.gd): figure spec + body + dye. `frames()` composes anims.json `uv.animations`
  (frames of a drawn base + sub-frame offsets: dx/dy, head bob, 8-way look, grip turn, weapon over) once per (figure, dye, body) into
  shared ImageTextures (`_made`); repeated sub-frames share a texture inside one doll too. `UvDoll.composed` counts compositions.
- **`UvFigure`** split: `prepare(fig)` (ramps, textures, head layers, weapon per grip: once), `frame(fig, ctx, base, f, sub)`;
  `derived(base, body)`: body types at run time, cached (port of `uv.py derive`, pixel-equal to the baked lanky base: test).
  Stout widens the upper body (torso_w > 0: middle columns repeated), in both runtimes (Util/uv.py derive_frame too).
- **Base art:** `Assets/uv/stand-medium-ai.txt` (2 frames: stand = the rest pose with soft shoulders, strike = sword arm out).
  Idle, attack, cast, hurt, dazed (twitchy look cycle), downed/defeated are sub-frames of stand + strike; walk is the drawn walk.
  So the art is 2 bases (walk 4 frames, stand 2), every outfit, dye and body wears them.
- **Walk:** `Overlay.walk` plays `walk` for the tween, turns the sprite per horizontal step (`Unit.face_x`), rests at the end.
- **Units:** `Scenes/uv_journeyer.tscn`, `Scenes/uv_duelist.tscn` (Dolls/uv_*.tres), `Scenes/necromancer.tscn` (Mage 8, Skeleton 3,
  Mana; reserves hand-added like Icor's). Arena preset `Arenas/uv_legion.tres` ("UV Legion ??"): 10 + 10 UV duplicates in one squad
  + the starter vs the Necromancer + 21 class units. Units without UV art keep their sprites (both paths coexist).
- **Perf fixes (HUD):** `view()` memoized while a `_refresh` runs (each unit read once a refresh: 114 -> 45 ms); refresh at most every
  250 ms while `busy` (AI turns; `BUSY_REFRESH_MS`); AI turns split across frames once a frame's turns pass 8 ms (`FRAME_WORK_MS`).
- **Timing run:** `Tests/sims/render_fight.gd` (windowed; `-- secs=60 [novsync] [full]`).
- **Clip:** `docs/sprite-ref/anim-in-battle/uv-battle-native.gif` (480x270, the whole battle), `uv-battle-crop-3x.gif` (one UV duelist
  tracked: walk, hurt, strike), `uv-bodies-walk.gif` / `-4x.gif` (small, medium, lanky, stout from the one medium walk, journeyer and duelist).
  Driver: S/driver-w67.gd (walks shown at 0.2 speed in the clip only; camera held still for the crop).
- **Tool fix:** `unit.py check` read a `reserves` dictionary as clout; it now reads only `clout = ` lines.

## Numbers (M3, 1920x1080 window, vsync on, 60 s after a 2 s warm-up, all units on AI; ~46 units at start, 61-63 at the end with 20-23 skeletons)
| | before (HUD as on main) | after |
|---|---|---|
| fps average | 32.5 | 63.9 |
| fps minimum | 1.4 | 0.9 (one 1.1 s frame, see blockers) |
| 1% low fps | 2.5 | 4.3 |
| frame ms p95 | 231.8 | 52.7 |
| frames > 16.7 ms | 216 of 1956 | 490 of 3833 (12.8%) |
| frames with an AI act, process ms mean / p95 | 220 / 401 | 101 / 190 |
| render CPU ms mean / p95 | 0.26 / 0.33 | 0.29 / 0.37 |
| UV compositions | 42 | 44 (all at load) |
AI turn alone (#PERF around `AI.act`, after): 26-34 ms mean, max 140-150 ms. busy_fight 22v22 squads headless: unit turn mean 31, p95 82, max 135 ms.
Rendering and the sprite path cost nothing measurable (0.3 ms a frame; GPU time reads 0 on Metal: not measured).

## What blocks 60 and the next fix
1. **AI turn on the main thread** (26-34 ms mean, 140 ms max per unit): any frame with an act misses 16.7 ms. Next: plan AI turns off the
   main thread (WorkerThreadPool over a read-only snapshot) or make `AI.act` resumable in time slices; HUD shows the result next frame.
2. **HUD `_refresh`** still ~45-70 ms (`_show_units`: one `Battle.read` per foe, 0.56 ms each, mostly `Unit.stat` rebuilding effects;
   `_find_reach` once 2.4 s when the leader is selected on a big field). Next: refresh only changed units (dirty set from traveled/used),
   cache reads per (viewer, unit, version), bound `_find_reach` to the leader's move box.
3. **One 0.7-1.1 s frame a run** (before and after): the turn change (end_turn + the leader's reach), and the driver's own Skeleton cast.

## Calls
- Manager folded into `DollLook` (no new class); fallbacks are data in anims.json.
- `dazed` = waiting under any status bearing `cc`; `downed` = waiting while Downed (the existing tilt stays).
- UvDoll ignores worn items' parts (its outfit is its textures): items dressing a UV figure is later work.
- Stand base drawn (2 frames) instead of deriving idle from walk frame 0 (legs apart); strike drawn once for every armed attack.
- Grip turns run counterclockwise on screen (13 = a rest-nne blade pointing forward); noted in anims.json.
- Walk fps 24 for UV (a stride a tile at 0.07 s a tile); prefab walk table untouched.
- Hurt: 2 px back then 1, head tilts nw, w, sw.
- Necromancer named from the user's words (`--human`); "UV Legion ??", "UV Journeyer ??", "UV Duelist ??" are AI names.
- The AI never casts Skeleton on its own (even with Mana): the timing run casts it at each Necromancer turn. A question for the AI owner.
- HUD throttles: 250 ms refresh while busy, 8 ms of AI turns a frame. Units' readouts may lag a beat on other sides' turns.

## Tests
- `anim_test.test_manager_falls_back`: every ask resolves to an animation the frames have; no frames: nothing plays, no error; UV roar -> cast; dazed.
  Mutation (chain cut to the name alone): 2 checks fail.
- `uv_walk_test.test_duplicates_share_textures`: duplicate composes nothing, shares textures; dye composes once; runtime lanky == baked.
  Mutation (cache not stored): 2 checks fail.
- Suite: 15428 checks, 0 failed (1417 tests) (from 15419 / 1415). Tool checks ok (skill, unit, parts, uv, anim); launch log clean.
