# folk-classes-6: class animations + folk-stable-4 onto bioforge-2 @ 92ea15ae

Merge origin/folk-classes-5 (d93da90d) into a branch off origin/bioforge-2. Goes to the Duet, not main.

## Hard requirements / facts
- Their design wins where both exist: the Duet's anchored `offhand` slot (Util/folk_grip.py, addons/paperdoll/folk_grip.gd, docs/folk/weapons.md) replaces ours.
- Our signature animations pose the near arm (fighter bash, martial brace, caster study, merchant weigh): must survive their hold pose.
- folk-stable-4 snap on every trig site (folk_grip new: hilt_at cos/sin, solve atan2/acos/cos/sin); FOLK_JITTER ±1e-12 bake+compose leaves git clean.
- Their trinkets: Assets/parts/weapon/<name>-nne-ai.{png,json,tres}, sidecar slot offhand, rig folk, hold hang|grip|cover; drawn at uv.weapon_pixels (fixed GRIP 12,12, class rest, turn grips.offhand.turn).

## Calls
- [T1] Offhand: the Duet's slot (folk_grip offhand/offhand_drawn/hold) wins. Ours removed: folk.py/uv_folk.gd offhand_of, prop_pixels, prop layering; rig anchored.offhand in folk.json (60-weapons.json has it); UvCatalog offhand dir; UvDoll.takes offhand; materials owner `offhand` (105) in tables/FolkMaterials/Bioforge (their offhand claims no material owner, so it was dead). folk_qa palette() keeps "offhand" (reads any trinket's sidecar ramps).
- [T1] Our props as their trinkets: Assets/parts/weapon/{round-shield,tome,coin-pouch}-nne-ai.{png,json,tres}, sidecar rig folk + hold (shield cover, tome grip, pouch hang); pixels shifted so the old sidecar grip lands on the canvas GRIP (shield +1 row, tome +2). Hand-drawn PNGs, not folk_grip.py PARTS pixel maps (their KEY palette has no crimson/sand/gilt ramps). Figures i-martial, n-fighter, j-caster, m-merchant point at them.
- [T1] Dropped folk_test.test_offhand_at_its_hand (tested our hand choice/layering, gone); their folk_twohand_test covers the slot.
- [T1][for the Duet] Hold pose vs class animations: a frame flag `"own_hand": true` skips the offhand hold in FolkGrip.gripped / folk_grip.gripped (one condition each runtime): the frame poses the near arm itself and the item follows the hand. Set on every frame of fighter bash, martial brace, caster caster_study, merchant weigh (all 8 frames would have been overridden). Test folk_twohand_test.test_own_hand_keeps_the_near_arm (mutation: condition dropped -> FAIL).
- [T1] Snap: folk_grip.py hilt_at cos/sin, solve atan2/acos/cos/sin -> folk.snap/sin/cos; folk_grip.gd same via UvFolk.snap/sinq/cosq. folk_armor/folk_garb have no trig. 60-weapons.json rebuilt: one baked arm moved (-14 -> -13).
- [T1][for the Duet] Two-hand sets over longer blows: berserker attack (10) / slam (11) got the set's 8 arms cycled (restart mid-blow). folk.armed / UvFolk.armed now spread arms proportionally when the counts differ (i*len/n; equal counts unchanged). folk_grip.py check and folk_twohand_test.test_frame_counts: loops exactly 8, blows at least 8 (test also checks the last frame ends on the set's last arms).
- [T2][taste] Rogue ready 7 -> 8 frames (the user's 8-frame loop bar for two-hand sets): one settle frame between the last and the first (al [34,69], ar [30,69], w -10).
- [T1] folk_qa recording.energy wrapper lacked bioforge-2's new `sub` arg (selftest/baseline crashed on bioforge-2 too): forwarded.
- [T1] folk_magic_test PY/FX_PY from folk_compose.py sig/fxsig (snap moved the digests; Godot equals Python).

## Done
- Merge 81508f2d. Conflicts: 25 generated PNGs (strips, figures, sprite-ref: took bioforge-2's, rebaked) and Tests/folk_magic_test.gd (digests regenerated). Code merged clean; our offhand removed by hand.
- FOLK_JITTER +-1e-12 bake + compose + folk_grip build: git clean. uv/rig/folk/parts/skill/folk_grip check 0 errors. folk_qa selftest 34/34, gate ok (baseline 2667 errors / 12675 warnings), --godot 0 RUNTIME_DIFF.
- Suite: bioforge-2 alone 18418 checks, 47 failed (parity, this Mac's libm vs their bake + a parts.py warn); merged 18519 checks, 0 failed (1812 tests). folk rig bioforge unit tavern 1706/0.
- Look: S/classes/carry6/{n-fighter-ai-bash,i-martial-ai-brace,j-caster-ai-caster_study,m-merchant-ai-weigh}.png (5 bodies x prop/no-prop at 4x, zoom-*): props at the hand, near arm moves as in the no-prop row.

## Next
- Duet: review own_hand and the arm spread (calls above); other class signatures that pose the near arm (haggle, guard on fighter) could take own_hand too.
