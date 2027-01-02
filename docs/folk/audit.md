# Folk live tree audit: layering and occlusion ??

Jackson, 2026-12-29: "identify weak points and address them proactively / systemically if possible / offhand should be in front of facial
hair in certain positions / is obscured by beard when holding energy". The audit renders every look the runtime draws through every
animation of its style and measures what a viewer would call a layering fault, so weak points are found by measurement and a regression
fails a test.

- Code: `Util/folk_audit.gd` (`FolkAudit`: the measures, the run, the baseline check), `Util/folk_audit_run.gd` (runs it, writes the
  results), `Util/folk_audit_report.py` (the ranked report and the contact sheet). Baseline: `Util/folk_audit_baseline.json`.
  Test: `Tests/folk_audit_test.gd`.
- Run (about 17 minutes for all 64 looks, 43 590 drawings):

  ```
  godot --headless --path . -s Util/folk_audit_run.gd -- out=/tmp/audit [figs=a,b] [anims=cast,idle] [keep=24] [before=1] \
      [baseline=Util/folk_audit_baseline.json]
  python3 Util/folk_audit_report.py /tmp/audit [--before /tmp/audit-before] --md report.md --sheet sheet.png
  ```

  `before=1` turns round 16's rules off (`FolkDepth.enabled`, `FolkHold.clear_face`, `FolkHold.staff_beside`): the fixed order as it
  was, for a before/after. `baseline=` writes the gate's baseline.

## What it plays

Every `Assets/uv/folk/runtime/*.json` and `Assets/uv/folk/figures/*.json`, each through every animation its style plays that differs
(`FolkSmooth.anims_of`: unit states, flourishes, combos, casts and their variants), at the live tree's own drawings: the keys and the
in-betweens of `FolkTreePose.table_schedule` at each animation's draw rate, exactly as `FolkTree.play` shows them, cut by
`FolkTreePose.cut`.

## The measures (per drawing)

The top owner of each pixel is the last layer drawn there (overlays such as shading, material and part-tag tints, glints and the chin's
shadow own nothing; an energy layer owns only its stamp's own pixels, `stamp`, not the light it throws).

| kind | measured | flagged at |
|---|---|---|
| face_cover | share of the face's anchors (the eyes, and the nose and mouth patch: the face's pixels in the two rows under the eyes, across them) whose top pixel is a held item, energy, a hand or an arm, plus hair past what the figure's rest drawing (idle's first key) shows there, less a pixel's give (a bow under the hair, pose `veil`, is meant) | 20 % |
| held_hidden | share of a held item's pixels (weapon, off item), or of a hand not behind the body, under the body, beard, hair, head or robe (its own hand and fingers, energy and the item a hand holds don't count) | item 60 %, hand 50 % |
| detached | the drawing in more than one 8-connected piece (energy, glints, material and part-tag overlays, auras and a staff's element floating in its crescent aside), as the runtime tests check | any |
| outside | pixels of the parts outside the unit's frame (the cell and 8 columns each side, `UvDoll.PAD`) | any |
| energy_face | energy stamp pixels on the face or the eyes | any |
| hair_lost | a braid with fewer than two pixels showing; the back hair gone from a side of the head where the rest drawing (same facing) shows 3 or more | any |
| order_flip | two watched parts that overlap (hands, forearms, items, beard, hair front, face, braid, energy, torso, skirt) swapping which is on top and swapping back within two drawings | any |

Each drawing's score (face 6 per share, hidden 3 per share, detached 4, outside 0.2 a pixel to 20, energy on the face 0.6 a pixel to
10, hair 2, flicker 3 a pair to 2) ranks the report; the contact sheet shows the 24 worst (at most two of one figure's animation), each
beside itself with the flagged pixels marked (red: a face anchor covered, amber: an item or hand hidden, magenta: energy on the face).

## The gate

`Util/folk_audit_baseline.json` holds the flags by `figure|animation|kind` after round 16. `Tests/folk_audit_test.gd` audits a spread
(11 looks: the bearded, staff and braided wizards, the orc with the orb, the halfling's staff, the rogue's symbol and wand, the curly
fighter, the paladin, the claymore, the sun cleric; 11 animations: idle, walk, cast, attack, hurt, the held coalesce, blast and void
coalesce, the barrier, the chant, guard) and fails if any figure's animation flags more of a kind than the baseline. A change that fixes
flags can rewrite the baseline (`baseline=`); one that adds them must be looked at.

The same test checks the cases by name: the near hand holding energy draws over a long beard (the classic and curl-beard wizards); the
staff shows (8 pixels and 40 %) in every drawing of every staff cast (built crescent staffs, the old staff, the halfling's); palm-up holds
(the palm, its orb, its energy) cover none of the face on small and medium bodies (the small orc, the fire wizard medium and small, the
bearded wizard); a braid shows on either shoulder (near over the body, far behind it); the depth order's hysteresis (no flicker over
three looks' idle, walk, attack, coalesce and cast); and the moved holds keep the in-betweens smooth (`FolkSmooth.survey`: no flag).

## Before and after (round 16)

All 64 looks, every animation (43 590 drawings before, 43 584 after: the moved holds change a few attack phases' drawings), flagged
drawings by kind (`before=1` against round 16; report `screenshots/tavern/r16-audit.md`, contact sheets `r16-audit-before.png` and
`r16-audit-after.png`):

| kind | before | after |
|---|---|---|
| face anchors covered | 4450 | 1186 |
| held item or hand in front hidden | 4162 | 1808 |
| detached parts | 867 | 867 |
| parts outside the frame | 3636 | 3636 |
| energy stamp on the face | 2084 | 61 |
| hair lost on one side | 28 | 62 |
| draw-order flicker | 93 | 110 |

What did it: the near hand and its energy over the beard (depth: the bearded wizards' 340 and 349 hidden items and hands to 36 and 48), palm-up
holds and presented symbols kept off the face (the dark orb at the face, the fireball in the palm, the small orc's orb, the paladin's and
the rogue's symbols: 699, 279 and 372 covered faces to 1, 1 and 0), what was drawn over the head giving the face's anchors back (the hooded
rogue's dagger guard, 338 to 0), energy moved off the face as a last guard, a staff stood through the body moved beside it (the fire
wizards' 80 to 156 hidden staffs and hands each to 20 to 36).

The audit also found the staff's element floating in its crescent counted as detached (650 drawings): it is meant (a ball of fire in the
crescent's centre), so the measure leaves it out, before and after alike.

## What it still flags, and why

- **outside (3636, unchanged)**: staffs and polearms raised overhead, jump attacks and tall hats go past the cell's top row (the
  sun cleric's study, the casters' raise, every jump attack). The cell is the rig's (32 rows, `folk.json`); a taller frame or a
  shorter raise is a rig and animation change, not draw order.
- **detached (867, unchanged)**: gaps in the skinned body itself on some looks (the orc cleric's raised near hand off its forearm and its
  arm off the shoulder in the jump attack, 250; d-species 196; the robe's raise 111): bone skinning (`UvFolk.bones` / `skin`, which the
  baked frames share for parity), outside this round's area.
- **held_hidden (1808)**: mostly two-handers and polearms held behind the body in combo transitions and guards (the halberd caster 65,
  the greataxe 61), as their keys put the arm behind (`back`); and, new, a symbol or dagger held before the face now gives the face's
  anchors back, so part of it is under the face (the hooded rogue's dagger guard, 96): the face reading wins over the item there.
- **face_cover (1186)**: blades and maces swung across the face mid-swing (slam, rising cut, jump attack: the weapon is drawn over the
  body in the strike, `over`), and staffless casters' big dark orb raised between the hands at the head (the coalesce's raise). The
  swing is meant; the raised orb is the energy rule's limit (3 forward, 2 down) against a 7-pixel stamp.
- **hair_lost (28 to 62)**: the robe figure's back strands behind a staff now stood beside the body in its raises (e-robe, 46): the staff
  shows, the hair behind it doesn't. Meant.
- **order_flip (93 to 110)**: the two-handers' combo transitions (`over` changing for one key in the combo's own keys, 7 each, before and
  after: combat data) and 17 new flickers in guards and slams where a key's depth sits between the lines and the far arm's swap with the
  near one depends on their overlap drawing to drawing (guard_high, slam). Small (17 of 43 584 drawings); a per-animation lock of the
  arms' order would remove them.
- **Not measured, not fixed here**: left facings mirroring the light on heads without the face kit (`FolkFacing`'s mirror of the head
  drawing: folk_facing.gd), and the eyes still moving when a resting 3/4 unit turns a step (the face kit's glance anchors:
  folk_face_kit.gd); both outside this round's files.
