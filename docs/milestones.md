# Milestones

One line per annotated tag on main (`polish-NN` after each landed duet wave): the tag, the date, the hash, and what changed for the player.

- `polish-01` 2026-12-12 7b40ae4: wolves hunt in packs (Pack Hunt, also on the Ranger's Forester tree), packs and pets move as one beat, the start screen fits the screen with visible keyboard focus, and Esc backs out of Party, Arena and popups.
- `polish-02` 2026-12-12 b9ea8f3: the turn ends on its own when nobody can act (cancellable, a setting), optional fast enemy turns, pack follow-ups read as one beat and wolves close in to strike together (alpha, pups, a Ranger wolf pet, a Beasts ?? Monster path), and opaque HUD panels with names that no longer clip on the left.
- `polish-03` 2026-12-12 63e17be: the turn also auto-ends when leftover AP can't be spent, unit cards show the level as a chip with the kind uncut and scroll whole rows on a six-slot leader, the small HUD text reaches the 6 px floor, fast enemy turns skip unseen sides' bands and intro, pack followers say "follows" and close in on a foe's flank or rear, any tagged waiting skill can prime (Primed ??), and the alpha and pup wolves get their own sprites.
- `polish-04` 2026-12-13 7221a4e: any side that cannot act gets no band and auto-end reads the same rule, the Pack Hunt forecast prices the flank tile, wolves get lunge, recoil and sniff poses, opportunist dogs turn bold sooner so their fights run shorter, names page in whole words, greyed Hold and Invite reasons sit on the hint line, Primed ?? is a chip, the character sheet stash scrolls, and launch no longer errors on a missing stats folder.
- `polish-05` 2026-12-13 e322ec9a: right click cancels an aimed skill, a Prep button spends rest-turn prep uses, the skills bar loses its header and placeholder letters, the Arena setup groups into sections with a gold Start, Stats show names, area skills hit every rider in a stack, allies path around illusions by what they know, unease drives craven flight, astral and void arrivals are Planar ??, and a Garbulon Priest ?? joins the Nemes.
- `polish-06` 2026-12-13 e7376a6f: a controller plays the whole game (board cursor, skill bar, menus, Help, camera stick, glyphs and deadzone settings), prep uses are per unit, four mystery items and a Dean with a book join the world, Bond marks the pet commands, riders share XP, a priest stirs unease only when a foe is near, and a nightly sim proposes skill-scaling fixes.
- `polish-07` 2026-12-13 64504cd6: a siphon shows its loss as a band on the Energy bar, cards show Bond and Loyalty chips, charts read as Read in the stash, a held trigger turns the pad's face buttons into Hold, Invite, Hurry and Auto battle, Help links and Spellbook slots work by pad, allies can optionally resolve their orders together, and the AI turn-time scare is traced to a bad baseline.
- `polish-08` 2026-12-13 ae22ecc4: the unit hover tip sits beside its tile and loses its HP line, a siphon shows on reserves and card rows, Settings has an "Allies resolve together" box, the party drawer works by pad, `-` and `=` step Help links, and AI turns run about 15% faster through an effect-cache carry.
- `polish-09` 2026-12-13 802ccdca: allies resolving together aim from one board before any blow lands (a kill re-aims, a wound does not, same-class allies focus fire), pad buttons and the layer trigger are rebindable with duplicate warnings, roll logs read "vs", dead controls hide after a battle, the hover tip and rings follow pad cursors, Gamut's Tower steps by pad, and a test-order leak is fixed.
- `polish-10` 2026-12-13 09c73a57: allied and enemy sides alike resolve together as one beat with one camera framing, paperdoll figures are worn at runtime (a doll on Unit, parts on items, quadruped wolves, a Garbulon priest in a robe), the turn clock reads "24s", terrain says "Walking through X costs ...", rank I shows no numeral, and end screens colour the result, tally XP, list spoils as named chips and focus Main menu.
- `polish-11` 2026-12-13 82b4386a: an aloof side at peace has no turn (the Olent camp never acted; the long envoy fight is a level-18 reviving Princess against a level-1 party, F244/F274), floats stack clear of bars and units above, end screens drop stale markers and tidy spoils chips, the skills window fits with Unlock on screen, and ties read one line per rung.
- `polish-12` 2026-12-13 18d08c57: the sprite component pipeline: a spec from the hand-made references (`docs/sprite-components.md`, 32x32 frames, 48 for large, body types by seams), a sample in `Assets/parts-sample`, `PrefabDoll` with baked ramp recolor, frame and weapon-class tables, `Util/parts.py`, the `new-sprite-part` skill, two prefab units, and the export filter carrying the parts data (F275 asks for sample approval).
- `polish-13` 2026-12-14 be507aa8: the duelist is the full rig sample: hand-drawn blade diagonals, head poses and an open-mouth face, wordless actions (roar, alert, defeated, taunt, laugh) picked from skill tags by one lookup (`anims.json` `actions`), an Inspector preview of any animation, a reusable recolor (`Util/recolor.py` plus the `recolor` skill; skin, hair and eyes are kept unless a style names them), all five body types derived by seams at compose time, and a 16x16 / 8x8 scale probe (F276).
- `polish-14` 2026-12-14 2d12f757: the Journeyer walk is composable. One hand-drawn 4-frame UV base (`Util/uv.py`, Godot `UvFigure`, pixel-equal with Python) wears any outfit texture, skin ramp, head, eyes (open, half, closed), helmet, boots, sword or bow, on medium and lanky bodies (`docs/sprite-ref/uv-walk.png`). The animation plan and the questions on method and downed poses are in `docs/plans/animation-direction.md` (F277, F278).
- `polish-15` 2026-12-16 fe2c1bb4: the user's 12-16 rules built:
  - soft shoulders;
  - sprite tags with inheritance (formal, messy, monster, olent);
  - 8-way head look;
  - the whole sprite mirrors past neutral;
  - dye to any colour, live;
  - `Util/sprite_metrics.py` measuring the user's own sprites;
  - composable stat icons at 32/16/8 px on the unit card;
  - an animation manager (DollLook state and fallbacks), with UV units walking and acting in real battles from one drawn walk across four body sizes;
  - AI turns paced over frames: render_fight 1% low 4.9 -> 26.2 fps, worst frame 781 -> 129 ms, seeded results identical;
  - the Necromancer raising skeletons on its own.
- `polish-16` 2026-12-23 4fc59b19: Waves 76-85 (?803 to ?852):
  - one left bar, the log as a modal, deslop, full screen, hotbar layouts and control schemes (the user's 12-21 UI message);
  - the direction system (PR 1) and tier logs; the five cloud branches; the summon tether (PR 3);
  - risk icon and Certain Death; Glare, Dread and Grave Sight; Reflex and the cast reaction moment;
  - the action log, snapshots, undo and replays; Mindpalace;
  - Home, the Library (Libranium, lettered builds, bestiary, build sims, build ideas and studies);
  - analytics and the AI using its skills (never-cast 38 -> 31), the guard-reach fix, debuff renewal;
  - Luun and Garbulon; Intricacy, Long Night, Complicate;
  - the cast rework: plan then apply (A), the honest turn clock (C), one-off code folded into behaviours and the skill tweak (B).
