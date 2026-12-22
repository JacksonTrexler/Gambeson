# item-art-pass-2
Goal: swap more drawn item placeholders (`Icons/Items/<id>.png`) for cut sprites from `Assets/sorted/*-auto`, after w32-placeholders took the sure ones. Copies only; sources untouched; `Item.icon()` already scales any size to the card (keep aspect, nearest filter), so no code changed.
A = sheet-astral-auto, V = sheet-base-sprites-void-shades-monsters-auto, R = sheet-rough-effect-lines-demons-symbols-auto (AI-named, not user-reviewed).

## Mappings (each a question for the user; revert by `git checkout main -- Icons/Items/<id>.png`)
- rapier (blade, finesse, light) <- A weapon-silver-sword: the thinnest long blade (guess)
- starblade (astral) <- A weapon-gold-sword-2: gold blade with a star-burst guard (guess)
- burning_blade (fire) <- V weapon-gold-sword: orange blade, reads as heated (guess)
- void_bow ?? <- R weapon-bow-dark: the dark/void bow (sure-ish; R sheet unreviewed)
- void_hammer ?? (iron, heavy, dark) <- R weapon-gray-mace-1: gray hammer head (guess)
- void_spear ?? <- V weapon-void-staff-thin: thin void-coloured shaft with a point (guess)
- gravedust_locket ?? <- A item-amulet-tan: dull pendant (guess)
- coyote_charm (magical) <- V item-amulet-ruby: a charm on a cord (guess)
- skill_tome (tome) <- V item-spellbook-red: also the fallback icon of every other tome (`Item.icon()`) (sure)
- atlas <- V item-scroll-gold: a rolled map (guess)
- power_star (star, potion) <- A icon-star-gold (sure)

## Host review (2026-12-22)
- burning_blade and starblade kept their earlier icons: those were detailed art, not rough placeholders, and the cut gold swords read plainer. The other nine swaps and the Foliage tile land.

## Skipped
Potions (only brown bottles; the colour-coded placeholders say which is which), the seven books (one book sprite; one look for all would lose them apart), rings and crests (one sprite each for two items), armors other than half_plate (one chestplate), blowgun, shackles, discs, badges, insignias, sigils.
