# Sprite metrics: the user's hand-made sprites, measured

Written by `python3 Util/sprite_metrics.py write` (do not edit by hand; `check` holds it current). The weights an algorithmic
generator and the checker score against (docs/sprite-components.md section 11). Heuristic landmarks: see the tool's docstring.
Columns: height and width (bbox, px); head_h, head_w (above the neck); arm_len (rows), arm_w (px per row); leg_l, leg_r (pixels);
colours (distinct), families (colour families: a role and its hues, `recolor.py sprite --list`), tone_step (median dV between
a family's adjacent tones); lone (pixels with no neighbour); shoulder_flat (the longest flat shoulder run, neck aside,
`parts.shoulder_run`); eye_gap (columns between the eyes).

## Distribution: figures

| metric | median | min | max | n |
|---|---|---|---|---|
| height | 21 | 14 | 31 | 38 |
| width | 17 | 11 | 36 | 38 |
| head_h | 5.5 | 3 | 9 | 38 |
| head_w | 9 | 2 | 13 | 38 |
| arm_len | 7 | 1 | 18 | 28 |
| arm_w | 2.25 | 1 | 4 | 28 |
| leg_l | 15 | 2 | 35 | 34 |
| leg_r | 15 | 2 | 71 | 34 |
| colours | 32 | 12 | 80 | 38 |
| families | 4 | 2 | 7 | 38 |
| tone_step | 0.027 | 0.004 | 0.09 | 38 |
| lone | 0 | 0 | 0 | 38 |
| shoulder_flat | 3 | 1 | 7 | 38 |
| eye_gap | 3 | 2 | 6 | 31 |

## Distribution: heads

| metric | median | min | max | n |
|---|---|---|---|---|
| height | 8 | 6 | 11 | 18 |
| width | 9 | 5 | 11 | 18 |
| colours | 10.5 | 3 | 21 | 18 |
| families | 3 | 1 | 4 | 18 |
| tone_step | 0.043 | 0.024 | 0.239 | 17 |
| lone | 0 | 0 | 0 | 18 |
| eye_gap | 3 | 2 | 3 | 13 |

## Olent figures (tag olent: formal + monster), medians

| metric | median | n |
|---|---|---|
| height | 21.5 | 10 |
| width | 18.5 | 10 |
| head_h | 4.5 | 10 |
| head_w | 9 | 10 |
| arm_len | 8 | 5 |
| arm_w | 2 | 5 |
| leg_l | 12 | 8 |
| leg_r | 13 | 8 |
| colours | 29.5 | 10 |
| families | 2 | 10 |
| tone_step | 0.014 | 10 |
| lone | 0 | 10 |
| shoulder_flat | 2.5 | 10 |
| eye_gap | 3 | 9 |

## Per sprite

| sprite | kind | height | width | head_h | head_w | arm_len | arm_w | leg_l | leg_r | colours | families | tone_step | lone | shoulder_flat | eye_gap | palette |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Units/Journeyer.png | figure | 24 | 17 | 7 | 9 | 7 | 2 | 19 | 19 | 32 | 5 | 0.012 | 0 | 3 | 3 | cloth 4 hair 3 leather 4 skin 4 trim 1 |
| Units/WanderingDuelist.png | figure | 28 | 29 | 7 | 13 | 5 | 3 | 27 | 26 | 18 | 4 | 0.047 | 0 | 4 |  | metal 6 trim 6 trim 3 trim 2 |
| Units/OlentArcher.png | figure | 22 | 12 | 7 | 10 |  |  |  |  | 22 | 2 | 0.027 | 0 | 4 | 3 | trim 1 trim 12 |
| sheet-astral-auto/unit-body-barbarian-axe.png | figure | 22 | 20 | 5 | 7 | 6 | 4 | 12 | 12 | 40 | 4 | 0.02 | 0 | 3 | 3 | hair 1 leather 19 skin 5 trim 1 |
| sheet-astral-auto/unit-body-blue-robe.png | head | 6 | 5 |  |  |  |  |  |  | 3 | 2 | 0.239 | 0 |  |  | leather 1 trim 2 |
| sheet-astral-auto/unit-body-brown-tunic.png | head | 6 | 5 |  |  |  |  |  |  | 3 | 3 |  | 0 |  |  | leather 1 trim 1 trim 1 |
| sheet-astral-auto/unit-body-pink-hair.png | figure | 24 | 17 | 7 | 9 | 7 | 2 | 19 | 19 | 32 | 5 | 0.012 | 0 | 3 | 3 | cloth 4 hair 3 leather 4 skin 4 trim 1 |
| sheet-astral-auto/unit-body-spear-warrior.png | figure | 24 | 19 | 7 | 9 | 10 | 1 | 18 | 18 | 48 | 4 | 0.027 | 0 | 3 | 3 | hair 4 leather 21 skin 1 trim 4 |
| sheet-astral-auto/unit-body-white-hair.png | figure | 26 | 17 | 7 | 9 | 10 | 3 | 23 | 21 | 43 | 4 | 0.035 | 0 | 2 | 3 | hair 5 leather 12 metal 1 trim 3 |
| sheet-astral-auto/unit-head-brown-hair.png | head | 8 | 9 |  |  |  |  |  |  | 10 | 3 | 0.031 | 0 |  |  | leather 3 skin 4 trim 1 |
| sheet-astral-auto/unit-head-green-cap.png | head | 8 | 9 |  |  |  |  |  |  | 13 | 4 | 0.027 | 0 |  | 3 | cloth 5 skin 3 trim 3 trim 1 |
| sheet-astral-auto/unit-head-hair-dark-brown.png | head | 7 | 10 |  |  |  |  |  |  | 6 | 1 | 0.043 | 0 |  | 3 | leather 6 |
| sheet-astral-auto/unit-head-hair-spiky-brown.png | head | 8 | 9 |  |  |  |  |  |  | 15 | 3 | 0.043 | 0 |  | 2 | leather 8 trim 1 trim 1 |
| sheet-astral-auto/unit-head-messy.png | head | 8 | 9 |  |  |  |  |  |  | 15 | 3 | 0.043 | 0 |  | 2 | leather 8 trim 1 trim 1 |
| sheet-astral-auto/unit-head-purple-hair.png | head | 8 | 10 |  |  |  |  |  |  | 21 | 3 | 0.029 | 0 |  | 3 | skin 2 trim 2 trim 5 |
| sheet-astral-auto/unit-head-smooth.png | head | 8 | 11 |  |  |  |  |  |  | 20 | 3 | 0.051 | 0 |  | 3 | leather 7 metal 3 trim 1 |
| sheet-astral-auto/unit-sm-head-sandy.png | head | 6 | 10 |  |  |  |  |  |  | 6 | 1 | 0.129 | 0 |  | 3 | leather 6 |
| sheet-astral-auto/unit-sm-head-white-hair.png | head | 9 | 9 |  |  |  |  |  |  | 11 | 4 | 0.027 | 0 |  | 3 | hair 5 leather 1 skin 1 trim 1 |
| sheet-astral-sm-icons-heads-weapons/unit-head-messy.png | head | 8 | 9 |  |  |  |  |  |  | 15 | 3 | 0.043 | 0 |  | 2 | leather 8 trim 1 trim 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-archer-brown-bow.png | figure | 23 | 14 | 3 | 9 | 15 | 1 | 13 | 13 | 23 | 5 | 0.02 | 0 | 1 | 6 | cloth 1 hair 1 leather 8 skin 6 trim 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-body-angel-white.png | figure | 21 | 16 | 3 | 7 |  |  | 17 | 11 | 14 | 3 | 0.051 | 0 | 4 |  | hair 3 leather 9 metal 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-body-brawler-red.png | figure | 20 | 17 | 4 | 7 | 7 | 3 | 18 | 20 | 47 | 5 | 0.025 | 0 | 6 | 3 | cloth 1 leather 5 metal 1 skin 4 trim 8 |
| sheet-base-sprites-void-shades-monsters-auto/unit-body-dwarf-bearded.png | figure | 20 | 23 | 4 | 9 | 3 | 2 | 20 | 20 | 25 | 3 | 0.043 | 0 | 2 | 3 | leather 12 metal 5 trim 2 |
| sheet-base-sprites-void-shades-monsters-auto/unit-body-elf-bow.png | figure | 24 | 22 | 7 | 8 | 7 | 3 | 15 | 15 | 38 | 2 | 0.043 | 0 | 6 | 3 | leather 13 trim 12 |
| sheet-base-sprites-void-shades-monsters-auto/unit-brawler-brown-spear.png | figure | 21 | 16 | 7 | 10 |  |  |  |  | 37 | 5 | 0.029 | 0 | 4 | 3 | cloth 1 leather 9 metal 1 skin 3 trim 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-civillian-halfing.png | figure | 14 | 12 | 4 | 8 | 4 | 2 | 9 | 9 | 17 | 7 | 0.09 | 0 | 3 |  | cloth 2 leather 2 skin 1 trim 1 trim 3 trim 1 trim 3 |
| sheet-base-sprites-void-shades-monsters-auto/unit-cleric-holy.png | figure | 26 | 21 | 7 | 9 | 17 | 1 | 3 | 3 | 56 | 6 | 0.024 | 0 | 4 | 3 | cloth 1 leather 5 metal 1 metal 4 skin 3 trim 25 |
| sheet-base-sprites-void-shades-monsters-auto/unit-cultist-red-blade.png | figure | 21 | 14 | 7 | 10 | 9 | 2 | 9 | 9 | 59 | 5 | 0.037 | 0 | 3 | 3 | cloth 2 cloth 1 leather 5 trim 7 trim 2 |
| sheet-base-sprites-void-shades-monsters-auto/unit-dryad-green.png | figure | 21 | 17 | 6 | 11 | 5 | 3 | 15 | 15 | 20 | 3 | 0.029 | 0 | 3 | 3 | metal 1 skin 5 trim 11 |
| sheet-base-sprites-void-shades-monsters-auto/unit-duelist-sword.png | figure | 20 | 19 | 5 | 8 |  |  | 17 | 19 | 22 | 7 | 0.039 | 0 | 2 | 3 | cloth 2 leather 4 metal 5 metal 2 metal 1 trim 1 trim 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-dwarf-spear.png | figure | 23 | 36 | 5 | 10 | 3 | 2 | 27 | 26 | 37 | 3 | 0.024 | 0 | 7 | 3 | cloth 1 leather 16 trim 6 |
| sheet-base-sprites-void-shades-monsters-auto/unit-goblin-blue-vest.png | figure | 21 | 16 | 6 | 12 | 5 | 3 | 15 | 16 | 25 | 4 | 0.02 | 0 | 5 | 3 | leather 1 metal 1 trim 19 trim 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-halfling-leather-suave.png | figure | 17 | 12 | 5 | 9 |  |  | 11 | 11 | 21 | 4 | 0.031 | 0 | 2 | 3 | cloth 2 leather 10 metal 1 skin 2 |
| sheet-base-sprites-void-shades-monsters-auto/unit-head-green-hair.png | head | 6 | 11 |  |  |  |  |  |  | 11 | 4 | 0.024 | 0 |  | 3 | leather 3 metal 1 skin 1 trim 4 |
| sheet-base-sprites-void-shades-monsters-auto/unit-head-orange.png | head | 6 | 7 |  |  |  |  |  |  | 3 | 1 | 0.165 | 0 |  |  | leather 3 |
| sheet-base-sprites-void-shades-monsters-auto/unit-mage-green.png | figure | 25 | 18 | 3 | 3 | 18 | 1.5 | 3 | 3 | 69 | 6 | 0.027 | 0 | 3 |  | cloth 2 cloth 11 leather 8 skin 3 trim 2 trim 27 |
| sheet-base-sprites-void-shades-monsters-auto/unit-mercenary-chain-2h-sword.png | figure | 21 | 22 | 4 | 8 | 4 | 3 | 18 | 20 | 24 | 5 | 0.043 | 0 | 3 | 3 | cloth 1 hair 2 leather 8 metal 7 trim 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-mountaineer.png | figure | 27 | 24 | 3 | 4 | 6 | 3 | 26 | 26 | 48 | 7 | 0.027 | 0 | 4 |  | cloth 2 hair 3 leather 4 metal 3 metal 2 skin 1 trim 6 |
| sheet-base-sprites-void-shades-monsters-auto/unit-olent-archer.png | figure | 22 | 12 | 7 | 10 |  |  |  |  | 22 | 2 | 0.027 | 0 | 4 | 3 | trim 1 trim 12 |
| sheet-base-sprites-void-shades-monsters-auto/unit-olent-knight-purple-shield.png | figure | 29 | 23 | 3 | 2 | 6 | 1 | 24 | 26 | 44 | 5 | 0.029 | 0 | 2 |  | leather 1 skin 1 trim 6 trim 3 trim 22 |
| sheet-base-sprites-void-shades-monsters-auto/unit-olent-knight-shield-hammer.png | figure | 26 | 27 | 3 | 9 | 14 | 4 | 35 | 34 | 80 | 2 | 0.008 | 0 | 3 | 4 | trim 1 trim 28 |
| sheet-base-sprites-void-shades-monsters-auto/unit-olent-knight-sword.png | figure | 23 | 28 | 4 | 9 | 8 | 3.5 | 29 | 71 | 12 | 3 | 0.039 | 0 | 2 | 3 | trim 2 trim 9 trim 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-olent-robed-mage-staff.png | figure | 21 | 25 | 3 | 7 |  |  | 4 | 4 | 59 | 4 | 0.008 | 0 | 4 | 4 | leather 3 trim 1 trim 1 trim 31 |
| sheet-base-sprites-void-shades-monsters-auto/unit-olent-robed-mage.png | figure | 21 | 20 | 6 | 9 | 11 | 2 | 3 | 3 | 78 | 2 | 0.004 | 0 | 2 | 2 | trim 1 trim 39 |
| sheet-base-sprites-void-shades-monsters-auto/unit-olent-shade-blue.png | figure | 21 | 11 | 6 | 10 |  |  | 12 | 13 | 20 | 2 | 0.012 | 0 | 2 | 3 | trim 1 trim 16 |
| sheet-base-sprites-void-shades-monsters-auto/unit-olent-shade-shield.png | figure | 21 | 17 | 5 | 9 | 1 | 1 | 12 | 13 | 20 | 2 | 0.016 | 0 | 4 | 3 | trim 1 trim 16 |
| sheet-base-sprites-void-shades-monsters-auto/unit-olent-shade-spear.png | figure | 18 | 16 | 3 | 10 |  |  | 12 | 12 | 37 | 4 | 0.008 | 0 | 2 | 4 | cloth 1 metal 3 trim 1 trim 26 |
| sheet-base-sprites-void-shades-monsters-auto/unit-skirmisher.png | figure | 21 | 20 | 6 | 9 | 8 | 2.5 | 15 | 15 | 60 | 7 | 0.025 | 0 | 3 | 3 | cloth 3 hair 1 leather 11 metal 5 skin 9 trim 1 trim 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-soldier-gray-helm.png | figure | 20 | 13 | 6 | 10 |  |  |  |  | 23 | 7 | 0.027 | 0 | 2 | 3 | cloth 1 hair 1 leather 6 metal 5 trim 1 trim 2 trim 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-sorcerer-metal-fire.png | figure | 21 | 17 | 6 | 10 | 5 | 3 | 12 | 13 | 26 | 4 | 0.027 | 0 | 1 |  | hair 1 leather 8 metal 6 trim 1 |
| sheet-base-sprites-void-shades-monsters-auto/unit-wildling-red.png | figure | 14 | 12 | 5 | 8 | 3 | 3 | 2 | 2 | 30 | 3 | 0.035 | 0 | 3 | 3 | leather 7 skin 5 trim 9 |
| sheet-base-sprites-void-shades-monsters-auto/unit-wizard-red.png | figure | 31 | 23 | 9 | 13 | 14 | 2 | 25 | 24 | 54 | 3 | 0.02 | 0 | 4 | 3 | leather 10 metal 1 trim 10 |
| sheet-rough-effect-lines-demons-symbols-auto/unit-head-demon.png | head | 6 | 7 |  |  |  |  |  |  | 5 | 1 | 0.118 | 0 |  | 3 | trim 4 |
| sheet-rough-effect-lines-demons-symbols-auto/unit-head-flame.png | head | 9 | 9 |  |  |  |  |  |  | 7 | 2 | 0.027 | 0 |  |  | leather 6 trim 1 |
| sheet-rough-effect-lines-demons-symbols-auto/unit-head-ghost-pale.png | head | 11 | 8 |  |  |  |  |  |  | 14 | 3 | 0.055 | 0 |  | 2 | cloth 3 hair 1 trim 4 |
| sheet-rough-effect-lines-demons-symbols-auto/unit-sm-head-flame.png | head | 10 | 6 |  |  |  |  |  |  | 5 | 2 | 0.22 | 0 |  | 2 | leather 4 trim 1 |
