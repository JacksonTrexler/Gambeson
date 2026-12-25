# anim-berserker: the `berserker` folk style (2026-12-25)

Branch `anim-berserker` off `anim-martial`. Brief: the Duet's "create animations for ... berserker ... under new bioforge animation system"; the user's word "berserker". Reads `docs/plans/anim-martial.md` (its rig limits and calls apply).

## Facts
- Overlay `Assets/rigs/folk.d/60-berserker.json`, adds `styles.berserker` only. `like: martial_general`, `amp` 1.0, `stand` = martial_general's exactly, `roles: [berserker]` (Roles/berserker.tres: strike, reckless_abandon; trees havoc/fury/brawn: savage_swing, frenzy, mindless_fury, crushing_blow).
- Own: idle, walk, walk_in/out, ready, ready_in/out, hurt, attack, slam, triumph; signatures `roar` "berserker roar ??", `flurry` "frenzied flurry ??", `leap` "reckless leap ??". Inherited from martial_general/steady: run, thrust, guard, cast, flourish, dodge, debuffed, defeated, rising_cut, composed magic, and martial's salute/brace/combo (see calls).
- The berserker's stance (BZ: lean 5, knees bent wide, near arm hanging forward, blade low and forward) is written into every frame of its own animations; the style stand stays martial's so inherited animations are exactly martial's.
- Preview figure `Assets/uv/folk/figures/o-berserker-ai.json` ("a berserker ??"): bare chest, trousers, low boots, baldric, belt, vambraces, brown-hair head, sword.
- Baked `Assets/uv/folk/berserker-<body>-ai.*` (5 bodies). No other style's strip changed.
- Calm animations (idle, ready) cannot move a foot: a lean change of 1 degree on stout/large moved a foot pixel (DRIFT). Idle leans stay in 4.5..5.5, ready is lean 7 on every frame; the heave is carried by arms, weapon angle, head and tilt.
- Far arm (`ar`) reaching or raised detaches at the shoulder on stout/large at some leans (anim-martial); a scratch probe renders every frame of every own animation and finds the nearest lean/turn/x that clears ISLAND, JOINT_GAP and OVERFLOW on 5 bodies was found by rendering (scratch `autofix.py`) and written into the frames. A roar with the head thrown back needs lean >= 1 (negative lean detaches the far arm on large).
- Hair jostles tear head holes with tilt; only `left 2` on strikes and `up 2` on the walk's down frames stayed.
- Headroom: topmost body row is 6 (large) to 13 (small) in idle; air in the leap is capped at 4 px and no blade goes straight up (slam apex carries it back, w 156 to 160).
- Heavy weapon sets: `heavy` and `greatsword` lay their own arms over idle, walk, ready (and replace attack): my body motion stays, hands/weapon are the set's. `slam`, `triumph`, `hurt` and the signatures are not changed by a set, so a long blade clips at the slam apex; the weapon is carried back (w 156-160) and the blade dips only to w -38..-50 so it stays above the ground row on medium and up.

## Animations
- idle (8 @ 8): hunched, near arm swinging out and in with the breath, blade rocking, head sunk, a glare, a twitch of the grip; feet planted.
- walk (8 @ 13): a lurching stomp, lean 8-10 pulsing, head thrust out, the blade dragged and swung low with each step, near arm swinging wide.
- ready (8 @ 10): crouched and coiled, blade cocked behind the head, a tremble in the arms and blade, grimace.
- hurt (8 @ 16): rocked back, mouth open, then the head snaps forward, the shoulders shrug it off and the glare returns.
- attack (10 @ 20): wild hacking cut from behind the back with a long wind-up lean, a held bite on the impact, carried through into a stagger and a heave.
- slam (11 @ 16): crouch, both hands hauled behind the head with the blade cocked back, a held breath, the chop, drive, a held jar, panting heave, wrench free.
- triumph (9 @ 11): blade swung high to one side, roar, two weapon pumps with a stomp each, a lowered breath, blade rested on the shoulder (never straight up).
- roar (10 @ 10, rage): breath in with the whole body coiled, head thrown back and arms flung wide, a shuddering shout, a heave.
- flurry (10 @ 22, frenzy): three hacks, high-low-sweep, no recovery between, a stumble.
- leap (11 @ 14, reckless abandon): deep crouch, spring (air up to 4), blade drawn up and over, plunge, landing crack held two frames, wrench up.

## Calls
- [T2][taste] Style id `berserker`, title "berserker" (the user's word, no ??); signature titles carry ` ??`, keys do not.
- [T2][taste] Body language: hunched forward, nothing still, every blow a long wind-up and a whole-body drop; exaggeration is timing, holds and lean, not broken joints.
- [T1] Stand kept equal to martial_general's and `amp` 1.0: martial's frames are inherited unchanged (a different stand shifted every inherited frame's lean by the stand difference and brought back the far-arm detaches). The berserker's own stance is per frame.
- [T1] Inherited martial salute / brace / combo / guard / thrust stay (no way to remove an inherited animation); they are martial's, not berserker flavour. A wiring branch should not list them for berserkers.
- [T1] Roles: berserker only.
- [T0] 10-11 frames on attack, slam, leap, flurry and roar (nothing reads a fixed count).
- [T1] Preview figure has no mouth kind set; mouth states (open, grimace, exhale) draw on the default `line` mouth.
- [T1] folk_qa baseline regenerated (`python3 Util/folk_qa.py baseline`); only my figure rows added. anim-fighter will conflict in this file: regenerate after merging.
- [T2][taste] No separate heavy-weapon variants: the weapon-set arms already carry idle/walk/ready; slam kept short-blade safe.

## folk_qa (a-wanderer on 5 bodies + species, frame counts via `folk_qa.py report`; berserker vs martial_general vs steady)
- Errors 157 vs 168 vs 254; warnings 642 vs 569 vs 524. `check --only <style>` totals (includes the preview figure): 190 errors / 734 warnings vs martial 201 / 652 vs steady 1032 / 3683.
- Own animations (idle walk ready hurt attack slam triumph roar flurry leap + lead-ins): 0 errors except `LEGS_SHORT` idle k0 on medium (steady and martial have it: rig body). All remaining errors are inherited composed/run/cast/defeated frames, identical to martial's.
- Warnings above martial's come from my own forward strikes and the slam/leap: HEAD_SLIDE (148 vs 84), BELOW_GROUND (blade biting the ground, 1-3 px on small/stout), CLIP on large.
- `check --gate` 0 new; `check --godot` 0 RUNTIME_DIFF and no berserker own-animation finding (the random sampler found idle k4 drifting a foot on stout; lean 4.5 -> 5 fixed it).
- Baseline regenerated (`python3 Util/folk_qa.py baseline`).

## Double-check log
- Looked at every own animation on 5 bodies at 3-6x (`S/classes/berserker/sheet.png`, parts) and the roar, slam and leap as GIFs there. Fixed on the sheet: slam apex blade out of the top row (carried back, w 156-160); apex arms hidden behind the head on large (arms lowered, far arm joined by turn/lean search); leap apex head and hands cut at the top row (air capped at 4); roar far arm detached on large (lean >= 1); triumph frames reading the same (replaced two near-identical beat frames by pumps and stomps); idle too still (arms and blade amplified within the DRIFT limit); slam and leap blades driven 4 px below the ground row (hands raised, blade angle shallower).
- Not fixed (same kind as inherited or by design): CLIP on large, ARM_LOST where the near arm is behind the head at the slam apex, HEAD_SLIDE on the forward strikes, BELOW_GROUND 1-3 px on small and stout slam/leap (the blade bites the ground), LEGS_SHORT idle k0 medium (steady has it).

## Tests
Start: 17943 checks, 0 failed (anim-martial's final). Final: 17950 checks, 0 failed (1777 tests). Targeted `folk rig bioforge unit tavern`: 1138 checks, 0 failed (first run failed folk_test.test_dressed_matches_python until the o-berserker figure strip was re-composed after the last re-bake). folk.py check 0 errors, rig.py 0, uv.py 0; `folk_qa check --gate` 0 new; `--godot` 0 RUNTIME_DIFF. No new test (no code added). Launch log: only the known exit-time resource notes.
