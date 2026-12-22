# Animation direction (2026-12-14): composable, hand-animated-looking unit animation

The user's words, verbatim: `docs/agents/answers-2026-12-14.md` (16:56 UTC). This plan answers their question, "what is the industry best practice ... single colourable base leg animation with established points / colors indicating armor can be attached?", and folds in each request.

## The answer: hand-drawn base frames, UV-mapped clothing, per-frame anchors

Pixel games that dress one animation in many outfits use three techniques together.

1. **UV-mapped (lookup) sprites** for anything that wraps the body: skin, armor torso, legs, boots, gloves.
   - An artist hand-animates each base frame once per body type. Every pixel's colour is a coordinate (u, v), not a colour.
   - A small flat **texture** (the "skin" of that outfit) holds the real colours. At draw time a shader replaces each pixel with `texture[u, v]`.
   - Swapping the texture re-dresses every frame of every animation at once, and the motion stays hand-drawn: no stiffness, no seams through the pose.
   - This is the user's "single colourable base leg animation with ... colors indicating armor". It's the method Aarthificial's pixel-art UV-mapping devlogs made popular, with the same idea in many commercial 2D games.
   - Recolor is still our ramps: a texture is drawn in ramp tones, so the `Util/recolor.py` styles apply unchanged.
2. **Layered per-frame sheets** for parts that sit on the body but don't wrap it: head, hair, helmet, capes, quivers.
   - Each is drawn per **pose class**, not per frame: rest, tilt-back, tilt-down, and eyes open, half or closed.
   - Each frame of a base animation carries **anchor data**: the neck point, the hand points with a grip angle index, and a z-order flag.
   - The layer is placed pixel-perfect on the anchor. This is the "established points" half of the user's idea.
   - It's how the LPC-style universal sheets and most tactics games keep accessories synced on "the exact same draw".
3. **Weapons rigged by combat style:** one hand point plus a drawn orientation per frame, from shared style tables (below). A weapon is one drawing; the style supplies the motion.

**Why not what we have now?** Today, body types come from seams and arm poses from flips. That is exact and cheap, but it's stiff by nature (the user: "most importantly: look good / not stiff"). UV mapping keeps all of today's plumbing for heads, weapons, ramps and prefabs, and replaces only how the body moves.

**Body types** (the user, 12-14: "reachable through a runtime transform"):
- Each body type gets its own hand-animated UV base. There are 5 bases, and every outfit texture fits all 5.
- Proportions change by base, not by scaling.
- For a cheap start, the small, stout and lanky bases can be derived from medium by the existing seam tool and then retouched by hand.

## The cost, and how it stays in budget

- **One base, everything at once:** one UV base per animation per body type is the hand work. Every outfit after that is one small texture, e.g. 16x24.
- **Start small:** begin with medium and the Journeyer's walk as the proof. The user asked that the Journeyer walk be composable: "any unit wearing same armor should be able to use the walk frames with different skin color, unit proportions, head, weapon, boots".

## Combat styles (shared between weapons)

Two weights, each with the user's seven actions:

| style | weapons | actions |
|---|---|---|
| light | dagger, shortsword, agile use of normal weapons | thrust, slash, slam, brandish, triumph, guard, off-keel |
| medium | longsword, warhammer, most weapons | the same seven |

Attacks per weapon family:
- **Knife:** light attack is the stab; heavy is the flourish backstab.
- **Sword:** light attack is the slash; heavy is the flourish cleave.
- **Axe:** light attack is the swing; heavy is the flourish chop.

**Flourish** is an overlay component, not a separate animation. It plays on critical hits, on hits with major attacks that were unlikely to land, and on big rare skill activations. It's one hook: Battle already knows the hit chance and crit, and `anims.json` maps them.

A weapon's class picks its style; the style supplies the frame tables. This replaces today's per-class `attack.*` tables, and the existing `actions` tag map stays.

## States and their 4-frame poses

Four frames should be four distinct stages of motion: anticipation, action, overshoot or settle, hold. In-betweens go only where the arc bends.

**Downed or death (every unit):** 4 frames before or as the death effect plays.
- **Downed** holds the last frame in a slow idle loop and never plays the final dying portion.
- **Dead** collapses 1–2 frames further, then the effect removes it.

The pose depends on the unit's style or role:

| who | downed pose |
|---|---|
| sword | staggers to one knee, propped on the sword |
| staff | collapses onto both knees, holding the staff |
| berserker | a low hunch, arms lowered, the weapon hanging low as if about to lunge |
| performer | a low bow |
| unarmed | collapses, nearly flat, propped on the hands |

**Eyes become a head component**, in three states: open, half and closed.
- Units that can act keep their eyes open or half open.
- Units that are almost dead or becoming dead close them a moment before the death effect.
- The eyes are their own small layer on the head's eye anchor, so every head gets every state.

**Dazed idle:** standing confused and unprepared, weapon lowered.
- The default idle for zombies and thralls.
- Also plays for drowsy units, and for stunned units when the stun is potent.

**Twitchy (enraged, unstable):** random 1 px jitters to the head, weapon, arms and stance, seeded per unit per beat. These are offsets and orientation-index nudges on the existing layers; no new art.

## What to build, in order

1. **The proof:** the Journeyer walk as a UV base (medium), with two outfit textures (the Journeyer's own and the duelist's armor). Each worn with two skin ramps and two heads, eyes as a component, a sword and a bow. Delivered as small native-size sprites under 32x32, plus a sheet.
2. **Light and medium style tables:** the seven actions plus the knife, sword and axe attacks, with the flourish overlay.
3. **The downed set:** sword, staff, berserker, performer and unarmed; dazed idle; twitchy.
4. **Templates:** heads (unanimated), armor textures and weapons, at native size.

## Simplified (the user, 2026-12-16: "we may need to simplify / specify animation system")

The user's rules, verbatim in `docs/agents/answers-2026-12-16.md`, cut the work:
- **One side only:** draw facing one way and flip past the neutral x. Handedness swaps with the flip.
- **Heads tilt 1 px in 8 directions** as a layer offset on the neck anchor, for movement, jumps, actions and the targeting cursor. No new head art.
- **Live dye to any colour** in Godot for every part and effect. Dye is a ramp generated from one colour, applied in the same recolor pass the UV composer already runs (`PartOps.recolor`).
- **24 px figures** (F276).

**The smallest system that meets all of that:**
1. Head, hair, helmet and eyes are anchored layers (as above), with the 8-way tilt offset added.
2. The body is one hand-drawn base per animation per body type. UV mapping is how one base wears every outfit and every dye. The fallback, if F277 says no to UV, is drawing each outfit's frames by hand, which multiplies the art by the number of outfits.
3. Weapons are one drawing on the hand anchor, moved by the light and medium style tables.
4. Everything recolors through one dye pass.
