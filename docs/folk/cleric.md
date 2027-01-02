# Folk cleric: a movement style and its composed casts ??

Jackson, 2026-12-26: "cleric animation styles, prayer, blessings, curses etc". His bar: a hand pixel animation look, 8-frame loops,
2-frame leads in and out of idle, gentle head movement (a tilt of about 1 px), components firmly attached, no orphan pixels.

- Data: `Assets/rigs/folk.d/60-cleric.json` (the `cleric` style) and `Assets/rigs/folk.d/65-cleric-casts.json` (its signature casts in
  `compose.anims`, `"styles": ["cleric"]`, and the `halo` stamps), both written by `python3 Util/folk_cleric.py build` from the tables in
  `Util/folk_cleric.py`. Edit the tables, then build; never the JSON by hand.
- No renderer code: the style is a style (docs/sprite-components.md §14) and the casts are composed animations (docs/folk/magic.md), so
  `Util/folk.py`/`UvFolk` and `Util/folk_compose.py`/`FolkCompose` draw them as they are.
- Figures: `j-cleric-sun-ai` (staff), `j-cleric-battle-ai` (two-handed warhammer) and `r-cleric-field-ai` (a plain robe, a mace, the
  holy symbol in the off hand; the mace is `Assets/parts/weapon/mace-nne-ai.*`, class `axe`, drawn by `python3 Util/folk_cleric.py art`).
  The class `cleric` (Roles/cleric.tres) plays the style (`roles`).
- Tests: `Tests/folk_cleric_test.gd` (`-- folk_cleric`). Samples: `python3 Util/folk_cleric.py sample` writes `cleric-<action>-<sun|battle>.png`
  (8x strips) and `.gif` (in from idle and back), and `cleric-overview.gif`, to `/mnt/project-files/screenshots/tavern/`.

## The style

`like: caster_general` (so run, cast, dodge, flourish, debuffed and the rest come from it), the caster's stand pose. Calm, upright,
measured: lean 0, the weight even, the near hand resting on the holy symbol at the chest. Every frame poses the near arm itself
(`own_hand`), so an off-hand symbol stays in that hand wherever it goes.

| animation | frames | what |
|---|---|---|
| idle | 8, loop | a slow breath: the hand on the symbol rises a pixel, the head lifts a pixel at the top of it, a blink |
| walk | 8, loop | caster_general's legs at 0.8 of the stride, the far arm swinging less, the near hand at the chest |
| walk_in, walk_out, ready_in, ready_out | 2 | the leads |
| ready | 8, loop | the symbol held out before the chest, the weapon forward and low, a murmured prayer |
| hurt | 8 | a jolt back, the symbol clutched, upright again at once |
| triumph | 8 | the far hand (staff, weapon) raised in thanks with a soft light, then the head bowed |
| defeated | 8 | to one knee, the weapon planted, a last prayer, then slumped |
| attack | 8 | the mace or hammer lifted behind the head and brought down in one measured blow, a gleam |
| thrust | 8 | a staff jab: drawn back at the hip, jabbed out level |
| guard | 8 | the symbol (or an open hand) held out as a ward, a radiant arc before it |
| cast | 8 | the far hand raised, the light gathered in it and sent out (kept clear of the head and torso: the live part tree draws no energy) |

A weapon set's own arms still win where it has them (the staff set's idle and walk, the heavy set's idle, walk, ready and attack).

## The casts

Each is 8 frames, `lift, gather` in from idle, `ease, settle` out to it (the shared stages, so the shared variants fit), with a
`charged` variant (13 frames: a longer charge, a flash before the release squinted against, a stronger release). Pray and heal also
have `held` (the charge as an 8-frame loop, a prayer or a heal kept up).

| animation | bare hands | staff | mace or hammer (with a symbol) |
|---|---|---|---|
| cleric_pray | to one knee, the hands together, a soft light on them | the staff planted at the side, the near hand at the chest | the same, the weapon planted |
| cleric_bless | the far hand raised (a flash), then held out: motes fall on the one before it | the staff raised, then tipped forward | the symbol held out before the chest, a flash beside it, then light from it (not over the head: the near hand can't clear it, review-8) |
| cleric_heal | both hands laid out, a gentle gold light (`buff` tint) between them | the near hand out, the staff at the side | the symbol out, the weapon at the side |
| cleric_smite | the fist raised behind the head, lit, brought down | the staff, lit at its head | the weapon, lit at its head |
| cleric_curse | the near hand drawn back gathering a pulsing dark orb (`void`), then cast at the foe, shadow wisps on the hand | as bare | as bare, the symbol kept under the chin |
| cleric_ward | the far hand planted, a ring of light (`halo`) rising round the body | the staff planted | the weapon planted |
| cleric_turn | the far hand raised, then thrust out: a blinding flash | the staff thrust out | the symbol thrust out |

**Why the hands are split so** (medium body, standing): the near hand reaches 3 px in front of the neck at most and is drawn under the
head, so it gestures at the chest (a symbol in it is 5 px tall and sits under the chin at (0, -9)); the far hand reaches 10 px out and
clears the face when raised. So bare hands and a staff gesture with the far hand; with a one-handed weapon in the far hand the near hand
lifts the symbol. A cast that differs by weapon lists the tweaks `staff` and `onehand` and writes each frame's `tw` (both arms, the
energy back where the frame put it), so the stock tweaks' hand swap leaves it as written; `Util/folk_cleric.py` `C()` fills them.

**Halo**: `halo<size>_<phase>` is the aura's rising ring without its back arc (`halos()` derives it from the aura stamps), so a ring
hugging a narrow robe never closes a pinhole against the body.

With a two-handed weapon the casts rest it on the ground (the battle cleric's hammer, head down), a bastard sword's prayer is a standing vigil with both hands on the hilt, and with an open tome the cleric reads before it gestures: docs/folk/tome.md.

## Look gate

`python3 Util/folk_qa.py check --gate` passes. The baseline was rewritten for the cleric style's new keys only (the wanderer on the
cleric style at every body, the three cleric figures on it; the two old `j-cleric-*/steady` keys went). What is left in the cleric
animations is the figures' own: 1 px holes in the battle cleric's coif and warhammer art, the energy's floating sparks (SPECK of fx),
the sun cleric's 1 px tone at the far cuff (OFF_RAMP on fx, as its steady attack had), and the wanderer's sword at large.
