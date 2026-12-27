# anim-fighter: the `fighter` folk style (2026-12-25)

Branch `anim-fighter` off `anim-martial`. Brief: the Duet's "create animations for ... fighter ..."; the user's word "fighter". Reads `docs/plans/anim-martial.md`: reaching strikes carry `turn: 1`, x -2/-3 on strikes, no blade straight up.

## Facts
- Overlay `Assets/rigs/folk.d/60-fighter.json`, adds `styles.fighter` only. `like: martial_general`, `amp` 1.0, `roles: [fighter]`. Stand copied from martial_general (so inherited animations scale with no shift).
- Class read (Roles/fighter.tres; trees protector, vanguard, slayer: shields_up, obstruct, resolute, snapping_turtle, turtle_tactics, warcry, inspire, bludgeon, sundering, stamina): a defensive shield-and-weapon soldier.
- The repo has no shield piece. The shield is the near arm (`al`): forearm held up at the chest/shoulder (`al [-8, 150]`; angles near [-26, 177] at guard, [-45, -170] a raised fist in hurt). Blade held low and forward behind it (`ar [24, 62]`, `w 24`), feet wider and lower (`ll [-17,-10]`, `lr [17,10]`), the far arm behind the torso (`back: [ar]`).
- Own animations: idle, walk, walk_in/out, ready, ready_in/out, hurt, guard, attack, triumph; the rest (thrust, combo, salute, brace, run, slam, cast, flourish, dodge, ...) from martial_general/steady.
- Signatures: `bash` "shield bash ??" (cock the shield arm back, drive it across and forward, press, rebound; the blade stays back; lean 7-10, x -1..-2, turn 1), `challenge` "challenge ??" (blade levelled at the foe, free fist beckons, hilt hammered on the shield arm, gleam on the clang), `second_wind` "second wind ??" (hunched and spent, blade hanging forward, three pants, a breath in, straighten, shield back up).
- Preview figure `Assets/uv/folk/figures/n-fighter-ai.json` ("a fighter ??"): tunic, trousers, tall boots, cuirass, pauldrons, gauntlets, belt, brown-hair head, sword.
- Baked `Assets/uv/folk/fighter-<body>-ai.*` (5 bodies); no other style's strip changed.
- Rig limits met again: far arm reaching forward on large needs lean >= 8 (not 7) with `turn: 1`; challenge beckon needs lean 12 + x -3 (lean 8-10 detached the far arm on large with the near arm raised).

## Calls
- [T2][taste] Style `fighter`, title "fighter" (the user's word, no ??). Signature titles carry ` ??`, keys do not.
- [T2][taste] Body language: shield arm always up and the blade low behind it; guard is the shield high beside the head; triumph is a hilt-and-shield clang with the blade at about 45-55 degrees (no straight up), not the general's roar.
- [T1] No shield sprite exists, so "shield" = near arm raised. Unlisted: a shield sprite part would be a `new-sprite-part` ask (not made).
- [T1] Stand identical to martial_general so thrust, combo, salute, brace inherit without a shift; idle, walk, ready, hurt, guard, attack, triumph rebuilt (walk from martial's legs/hair with the shield arm and blade replaced).
- [T0] Blade hanging in second_wind points forward-down (w -14), not straight down: a straight-down blade pierced the bottom of the cell on large.
- [T1] Roles: fighter only. Paladin and adventurer stay on martial_general.
- [T1] folk_qa baseline regenerated (`Util/folk_qa_baseline.json`); expect a merge conflict with anim-berserker: regenerate after merging.

## folk_qa (`Util/folk_qa.py check --only <style>`: the wanderer on 5 bodies, plus the style's own figure)
- Errors: fighter 204 vs martial_general 201 (steady alone is far higher); warnings 686 vs 652. Own animations: 0 errors except `LEGS_SHORT` idle k0 on medium (rig body, steady has it too). The 3 extra are composed `staff_*`/`cast` frames on stout/large, which sit on the inherited arms (same kind as martial's).
- `check --gate` 0 new; `check --godot` 0 RUNTIME_DIFF; folk.py check 0 errors.

## Double-check log
- Looked at every animation on 5 bodies at 3-4x (`S/classes/fighter/sheet.png`, part_*.png) and GIFs of challenge, bash, second_wind. Fixed: shield arm hidden behind the torso (al toward the chest is drawn under the pauldron: raised the forearm instead); walk/walk_in blade at the old w 40 against idle's 24 (pop); attack recover blade snapping up; attack strike on large detaching the far arm (copy martial's legs/tilt); challenge beckon ISLAND on large; ready blade 1 px past the pad on large; second_wind blade through the cell bottom; ready k6 blade dipping sharply; triumph blade steep.
- Not fixed: HEAD_SLIDE on forward lean strikes, CLIP on large, ORPHAN weapon pixel on walk (also steady).
