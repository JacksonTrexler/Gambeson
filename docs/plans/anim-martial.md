# anim-martial: the `martial_general` folk style (2026-12-25)

Branch `anim-martial` off `folk-stable-4`. Brief: the Duet's "create animations for ... martial general ... under new bioforge animation system"; the user's word "martial general". Fighter and berserker styles will later be built `like: martial_general`.

## Facts
- Overlay `Assets/rigs/folk.d/60-martial_general.json`, adds `styles.martial_general` only. `like: steady`, `amp` 1.0, `roles: [fighter, paladin, adventurer]` (berserker left for its own style; Roles/*.tres has no other weapon fighter).
- Stand: ll/lr `[-+14, -+9]` (wider than steady), `al [-6,34]` (off hand ready), `ar [22,46]`, `w 64` (blade up and level), lean 0.
- Own animations: idle, walk, walk_in/out, ready, ready_in/out, hurt, guard, attack, thrust, triumph; signatures `salute` "weapon salute ??", `brace` "shield-up brace ??", `combo` "combo strike ??" (10 frames). The rest (run, slam, cast, flourish, dodge, debuffed, defeated, rising_cut, guard_high, composed magic) come from steady.
- Preview figure `Assets/uv/folk/figures/i-martial-ai.json` ("a martial general ??"): brigandine, vambraces, brown-hair head, sword.
- Baked: `Assets/uv/folk/martial_general-<body>-ai.*` (5 bodies). No other style's strip changed.
- Rig limit found: a far arm reaching forward (`ar` upper 40-130) detaches at the shoulder (ISLAND + JOINT_GAP t-U) on stout at lean 1-5 and 12-16 and on large at lean -6..-5, 0..3, 7..11, 15+. `turn: 1` fixes it for every lean in 4..14 except large at 7. So every reaching frame carries `turn: 1`, lean 8-14 and no lean 7.
- Hair jostles `right 1/2`, `left 1` and `up/down 1` tear a head hole or a speck on the wanderer's hair; only `left 2` on a strike was clean. Left out elsewhere.
- Forward strikes overflow the pad on large (weapon 5 px): `x -2..-3` on the strike frames and arms 4 degrees lower.

## Calls
- [T2][taste] Style id `martial_general`, title "martial general" (the user's words, no ??). Signature titles carry ` ??`, keys do not.
- [T2][taste] Body language: planted wide feet, blade level and up, off hand ready; every move is chambered, delivered, recovered to a guard (clean weapon work). Triumph is the sword pointed up and forward at 45 degrees (a general's "charge"), not straight up: a vertical blade hits the cell's top row on tall and large (CLIP).
- [T2][taste] Salute is the signature a general-for-everyone needs; brace reads as a shield-up crouch with no shield piece (the repo has none): the near forearm up and forward, the sword trailed low behind; it ends in a shove.
- [T1] Stand lean 0 (a lean of 1 changed which composed staff animations had head holes by rounding; 0 gave fewer errors). Per-frame leans carry the stance.
- [T1] Own walk_in/walk_out/ready_in/ready_out so idle -> walk and idle -> ready join without a pop (steady's lead frames end on steady's poses).
- [T0] `combo` has 10 frames (others 8). Nothing reads a fixed count (folk check, folk_test, bake all pass).
- [T1] Roles: fighter, paladin, adventurer. Berserker, rogue, ranger are not listed.
- [T1] folk_qa baseline rewritten (`Util/folk_qa_baseline.json`): only my figures added; no old count changed. Siblings add their own: the host regenerates the file after merging (`python3 Util/folk_qa.py baseline`) if the JSON merge conflicts.

## folk_qa (a-wanderer on 5 bodies + species, `Util/folk_qa.py check`, my style vs steady on the same figures)
- Errors: martial_general 186 vs steady 723; warnings 572 vs 1237 (a-wanderer on 5 bodies + species). Own animations (idle walk ready hurt guard attack thrust triumph salute brace combo): 0 errors except `LEGS_SHORT` idle k0 on medium, which steady also has (rig body, not pose).
- Where mine is above steady: composed `staff_imbue_other*` (2, 5, 1 vs 0, 1, 0): head holes from the staff gestures sitting on my stand's arms; not my animations.
- Warnings: mine 573 vs steady 1237; worst remaining are CLIP on large (the body is as tall as the cell), HEAD_SLIDE on forward strikes, NO_CROSS walk (steady too).

## Double-check log
- Looked at every animation on 5 bodies at 3-4x (`S/classes/martial_general/sheet.png`, part_*.png) and the 2 best as GIFs (combo, salute). Fixed on the sheet: triumph blade clipping the top row; brace forearm hidden behind the head (moved forward); salute's last frame snapping from a low blade to the standing blade (now returns to w 50); strike frames detaching the far arm on stout/large; hair strands torn off in strikes; attack k1 hiding the far forearm; thrust/combo weapon past the pad on large.
- Not fixed (same as steady or inherited): CLIP on large, ARM_LOST attack k1 on 5 bodies (the wind-up arm sits behind the head; a warning), NO_CROSS walk, inherited slam/run/cast errors (fewer than steady's).

## Tests
Start: 17936 checks, 2 failed (run while my half-written overlay existed; rig_test.test_overlays + a parts.py tolerance warn). Final: 17943 checks, 0 failed (1777 tests). Targeted `folk rig bioforge unit tavern`: 1131 checks, 0 failed. folk.py/rig.py/uv.py check 0 errors; `folk_qa check --gate` 0 new; `--godot` 0 RUNTIME_DIFF.
