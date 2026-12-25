# anim-caster: folk style `caster_general` (2026-12-25)

## Hard facts
- Style `caster_general` ("caster general", the user's words) in `Assets/rigs/folk.d/60-caster_general.json`; `like: steady`; roles wizard, mage, sorcerer, warlock, cleric, druid (data only; the wiring branch reads it).
- Composed casts (`50-magic.json`) reach a `like` style through steady, shifted by (its stand - steady's stand) x amp. So the stand keeps steady's arms (al, ar); only the feet are narrower (ll -10/-6, lr 10/6) and the staff is upright (w 86). Composed casts then look as on steady (checked beside it: staff_raise, chant, imbue_self, attack, barrier, invoke_raise/blast/coalesce) with no jump from the idle hand.
- Own anims: idle, walk, walk_in/out, ready, ready_in/out, hurt, triumph, cast, guard. Signature: `caster_sigil` "trace a sigil ??", `caster_channel` "channel ??", `caster_study` "read by staff-light ??". Everything else inherits.
- Figure `j-caster-ai` "scholar mage ??" (robe classic-blue, hood down, staff, smooth face, curly blond hair: chosen for fewest QA holes of 30 head/hair pairs).
- Energy in own anims (orb, flash, bolt, burst, spread, mote) only where it clears the head and body: mote stamps and flares left HOLE/CLIP findings next to the head, so sigil uses an orb at the fingertip, channel and study an orb at the staff's head, guard a `spread` 3 px out and 3 down, triumph a flash at the staff's tip.

## Body language
idle: upright, near hand rises to trace and falls (returns to stand, so it joins the casts). walk: steady's gait at 0.8 legs, near hand at chest, staff a walking stick. ready: palm out, staff forward, murmuring mouth. hurt: hand pulled to chest, no flailing. triumph: staff lifted and flashing, palm out, smile. cast: gather at chest, staff up, point, burst (same limb numbers as the composed gestures). guard: a ward, staff planted, palm pushed out, barrier arc. sigil: hand circles at chest with a glowing fingertip. channel: eyes shut, staff upright, orb pulsing. study: head bowed, cupped hand, staff-light pulsing.

## Calls
- [T1] stand arms = steady's, so the composed casts shift only by the feet (scaled() adds the stand difference to every cast frame; a hand-at-chest stand would have flung the casts).
- [T2][taste] triumph is a staff flash, not a raised weapon; guard is a ward (palm), not a brace.
- [T1] no `aura` or `mote` energy in own anims (leaves HOLE / CLIP in QA); `ready`'s look dropped (HEAD_SLIDE on large).
- [T2] `roles` list includes cleric and druid as the brief's own list names them.
- [T1] folk_qa_baseline.json: 12 added lines (the new style's cases, figure j); nothing existing raised. `check --gate` 0 new.
- [T0] titles of the signature anims carry ` ??`; the class title does not.

## Double-check
- folk_qa (wanderer + figure j, 5 bodies, errors/warnings): wanderer caster 237/502 vs steady 292/525; j caster 86/2116 vs steady 94/1857 (the extra warnings are BELOW_GROUND on the staff butt and COLOURS, both from the robe + staff figure; steady's own idle already has the staff below ground in all 8 frames). Errors in own anims: only idle LEGS_SHORT (the body, same as steady).
- `check --gate` 0 new; `--godot` 0 RUNTIME_DIFF; folk.py, rig.py, uv.py check 0 errors.
- Sheet and GIFs (4x) in the session scratchpad `classes/caster_general/` (sheet.png: every animation on j medium; sheet-<body>.png: own anims on 5 bodies; sigil, cast, channel GIFs).
- Fixed on the sheet: aura/mote holes, near arm hidden behind the head in triumph and study (ARM_LOST 34 -> 0), head slides in guard/ready, staff-tip clip in channel and triumph.
- Tests: folk rig bioforge unit tavern 0 failed (1131 checks); full suite 17943 checks, 0 failed (1777 tests), no tests added.
- Undone: no preview in the in-game HUD; the figure is a placeholder pick; the wiring branch reads `roles`.
