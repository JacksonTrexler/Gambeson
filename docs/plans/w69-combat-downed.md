# w69-combat-downed: combat styles, flourish, the downed set, dazed and twitchy on the UV path

Card: S/briefs/w69-combat-downed.md (F277, F278 approved 12-17; the user's words in docs/agents/answers-2026-12-14.md 16:56 and
answers-2026-12-16.md). Base: b620ceae.

## As built
- **Art (O(N): one drawn base):** `Assets/uv/stand-medium-ai.txt` grows from 2 to 17 frames: crouch, lunge, windup, follow, guard,
  offkeel, brandish (combat); sag, kneel1, kneel2, hunch, bowing, bow, propped, slump (downed/dead). `uv.py bake` reads per-frame options
  `frame <name> grip=N weapon=over` (grip_l/grip_r too), so each frame carries its weapon turn beside its hand anchors; any weapon on the
  hand follows. Every outfit, dye and body wears them (body types derive at run time as before).
- **Weapons** (via `parts.py new`, then drawn): `Assets/parts/weapon/` dagger (+ its drawn `ne`), axe (new class `axe`), warhammer
  (`heavy`), staff. All "??".
- **Data:** `weapons.json` classes get `style` (light|medium) and `attacks` [light, heavy]. `anims.json`: `uv.styles` (light and medium x
  thrust, slash, slam, brandish, triumph, guard, off-keel; 4 frames: anticipation, action, overshoot/settle, hold), `uv.attacks` (stab,
  backstab, slash, cleave, swing, chop, slam, smash...: style action + flourish flag), `uv.flourish`, `uv.downed` (5 poses, idle, dead),
  `uv.twitchy` (seeded generator), `downed_poses`, `idle_states`, `flourish` (trigger), new action rules, fallbacks.
- **UvDoll:** `tables(held)` (pure data: what a figure plays) + `frames()` composes it once per (figure, dye, body). Animations:
  `<style>.<action>`, `attacking` (light attack), `heavy`, `agile`, each with `<name>!` (flourished), `downed.<pose>`,
  `downed.<pose>.idle`, `defeated.<pose>`, `twitchy`, `debuffed` (dazed: weapon lowered, head lolls). Frames are 48x32 (`PAD` 8 columns a
  side) so a thrust's blade isn't clipped; the texture stays centred. `held_class()` from the figure's weapon sidecar.
- **UvFigure.frame:** `pad`, `eyes` (open/half/closed per sub-frame), `gleam` (a glint on the weapon tip: the flourish). `res()` keeps
  absolute and `user://` paths.
- **DollLook (the manager):** `state()` -> `downed.<pose>` / `defeated.<pose>` / idle_states (dazed, twitchy); `pose()`; `flourish(blow)`;
  `held()`; rule words `ap>=N`, `class:<c>`, `armed`, `tag:`, `bears:`, `stat:`; `resolve()` tries `name!` -> `name` -> its dotted stems
  -> fallbacks, so posed/prefab art plays its old animations for every new name.
- **Unit.animate(state, blow)**: flourish on the payload; a played collapse rolls into its `.idle` loop; loops start at a per-unit frame
  (twitchy duplicates don't jitter in step); `_lie()` skips the sideways tilt when the figure has a drawn downed pose.
- **Battle:** `roll_attack` notes each landed hit's crit and chance (`Check.outcomes`) in `_flair[caster]`; `_done_casting` passes
  `{crit, chance, skill}` with the action (`caster.animate(action, blow)`). No Battle reference on Unit.
- **Shoulder rule:** `sprite_tags.json` `masculine`, `heavy` (`shoulder_cap`); `bodies.json` stout and large tagged heavy.
  `parts.check_shoulders(..., body)`: an error only with a shoulder cap, a warning (drop the arm joint 1 px, relax the angle) otherwise.

## Calls
- Heavy attack rule: `offensive` + `execute`, or `offensive` + `ap>=4` (Strike is 3 AP: at 3 every strike went heavy). Agile (the light
  style with any weapon): `offensive` + `finesse` or `dex`.
- Flourish: crit; a landed hit at < 35% chance; a skill of 6+ AP or tagged epic, legendary, mythic. Overlay = the attack up to its
  action frame, then that frame held with a gleam twice, then a spin (grip +4, +8, +12), then the rest.
- Families: knife = dagger class (light: stab/backstab), sword = blade (medium: slash/cleave), axe = new `axe` class (medium:
  swing = slash at 0.8 pace, chop = flourished slam), warhammer = heavy (slam/smash), polearm thrust/lunge, staff thrust/slam, bow and
  tome brandish, shield bash, unarmed jab/haymaker (light). Heavy attacks of knife, sword and axe are flourished (the user's
  "flourish backstab/cleave/chop").
- Downed poses: berserker role -> berserker; bard and jester -> performer; staff class -> staff; unarmed -> unarmed; any other weapon
  -> sword. Eyes half from the 3rd downed frame; dead adds 2 `slump` frames (eyes half, then closed) and ends; the fade follows.
- Idle states narrowed per the card: dazed = tag zombie or thrall, a status bearing `drowsy`, or a `helpless` status (Stunned: the
  "potent stun"); other cc statuses no longer daze (anim_test updated). No zombie/thrall/drowsy/enraged content exists yet: the rules
  wait on those tags (tag:enraged, tag:unstable, bears:rage -> twitchy).
- Twitchy jitters the whole stance (dx), the head (look) and the grip; arms can't move apart from the UV body without new art, so no
  separate arm jitter.
- Shoulder warnings remain on 2 raised-arm frames (windup, brandish): the checker reads a raised hand as the shoulder line. Left as warns.
- Showcase figures for the GIFs live in the driver/dump scripts (S/w69/), not in `Assets/uv/figures` (those need walk reference strips).

## Tests (Tests/anim_test.gd)
- `test_style_lookup` (class -> style -> action, agile, fallback). Mutation: style forced medium -> 1 fails.
- `test_flourish_trigger` (payload rule + Battle's note on roll_attack). Mutation: chance not recorded -> 2 fail.
- `test_downed_vs_dead` (downed loops its last frame, dead ends with eyes closed, no tilt). Mutation: no idle hand-off -> 2 fail.
- Updated: `test_manager_falls_back` (dazed under Stunned, not any cc); `uv_walk_test.test_tags_pick_rules` (plain warns, heavy fails,
  Olent heavy passes).
- Suite: 15448 checks, 0 failed (1421 tests). Tool checks ok (skill, parts, uv, anim, unit); launch log clean.

## Show
- `docs/sprite-ref/combat-styles.png` (14 actions, sword, 1x and 4x); `docs/sprite-ref/combat/`: `<dagger|sword|axe|warhammer>-styles`,
  `attacks`, `crit-flourish`, `downed`, `dead`, `dazed-twitchy` (each 1x and -4x), `battle-native.gif`, `battle-crop-3x.gif`.
- Fixed on review: dead sank feet under the ground (dy) -> drawn slump; twitchy grip swings too frequent -> rarer.

## Next
- Real zombie/thrall/enraged content to light up the idle rules; drowsy status.
- A shoulder heuristic that ignores raised hands.
- Items dressing UV figures (a wielded item's weapon part choosing the figure's weapon and style).
