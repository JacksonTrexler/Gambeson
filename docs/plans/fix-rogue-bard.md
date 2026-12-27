# fix-rogue-bard (folk-classes-5 e73a707d)
Files: `Assets/rigs/folk.d/60-rogue.json`, `60-bard.json`; rebaked strips; `Util/folk_qa_baseline.json`. Review: S/review6/report.md.

## Facts
- Weapon steps: w steps of 22.5 deg, centre 67.5 + 22.5n; boundaries at 11.2, 33.8, 56.2, 78.8, 101.2, 123.8 (keep w off them; no one-frame step change).
- Hand over the face: al upper > ~38 with fore > ~90 puts the glove on the rogue's mouth (all bodies).
- A knee dip in bard ready drifts foot_l 1 px (DRIFT error); dip with head/arms instead.
- Preview figures `p-rogue-ai`/`q-bard-ai` pngs must be recomposed (`folk.py compose`) after a rebake; left to the host (folk-offhand owns figure files): `folk_test.test_dressed_matches_python` fails for both until then.

## Calls
- [T1] rogue lead-ins: own walk/ready/run in/out, 2 frames on the crouch (lean 9-12, w 20 walk, 0 ready).
- [T2][taste] rogue idle: flip flourish dropped for a smooth sheathe (w 54, 40 -> 20), no one-frame step.
- [T2][taste] rogue ready: 7 frames (f7 == f0 dropped), beckon hand al [32-36, 60-88], dagger holds step -3 then -4 (3 frames).
- [T1] shadow_duck: arms lowered (al [44,110], ar [26,96], w 156), eyes half/open on f2-4 so the face stays.
- [T1] twirl_taunt: ~130 deg a frame (200, 330, 466, 592 -> -6) so it reads as a turn.
- [T1] thrust f4/f5 differ (ar [76,88] lean 6; [72,86] lean 5); f1 w -6 (was a flick).
- [T1] bard strum: al [44,70] down / [44,120] up in front of the torso, ar [46,98/106], w 82/90 (keeps the blade off the small face).
- [T1] triumph bow f3-4: lean 16, head [1,1], look se, eyes half (a closed-eye "s" look draws a blank face).
- [T1] dance_step f7 al [-24,-4] ar [64,108] w 92; f6 w 82 (flick).
- [T1] rallying_song/cast on large: ar lowered ([78-84,140-150]), f6 al [80,64], cast f3 al [70,120] ar [44,140] air 0; f4 w 108 (flick).
- [T1] bard idle: bob is a leg bend 0..1 with no extra head dy, tilt 3-4 (JERK_HEAD gone, HEAD_SLIDE 50 -> 7).
- [T1] bard ready: w 40, lean 4, head dip + arm lift on f1/f5; own walk/ready in/out with w 46-71.
