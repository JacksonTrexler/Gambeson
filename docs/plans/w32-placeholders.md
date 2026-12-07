# w32-placeholders (card 3)
Goal: swap drawn placeholder art for confirmed sprites (user-renamed, `sheet-astral-auto`, `sheet-base-sprites-void-shades-monsters-auto`) where a match is clear. Copies only; sources untouched. No poses exist for any of them, so no `anim.py setup` (check ok).
Confirmed sets: astral = committed reviewed sheet; void = the user's 17 renames (monster-skeleton, void-floater x3, void-halfling, unit-body-elf-bow, unit-civillian-halfing, unit-cleric-holy, unit-duelist-sword, unit-dwarf-spear, unit-halfling-leather-suave, unit-head-orange, unit-mage-green, unit-mountaineer, unit-skirmisher, unit-sorcerer-metal-fire, unit-wizard-red) plus the rest of that sheet.

## Mappings (each a ?-question for the user)
Units (were letter pawns; A = astral sheet, V = void sheet):
- Skeleton <- V monster-skeleton (user-renamed; sure)
- Sorcerer <- V unit-sorcerer-metal-fire (user-renamed; sure)
- Cleric <- V unit-cleric-holy (user-renamed; replaces the 14x14 drawn god glyph; sure)
- Blinthe (Minstrel, "beloved", rotten) <- V unit-halfling-leather-suave (user-renamed; guess on "suave")
- Bulwarker (soldier hauling plate) <- A monster-gray-armored-knight (guess)
- Scrapper (soldier, spare hauberks) <- V unit-body-swordsman-gray (guess)
Items (Icons/Items):
- broadsword <- A weapon-iron-sword; dagger <- V weapon-steel-dagger; coyote_scepter <- A weapon-gold-scepter; staff (magical) <- A weapon-purple-orb-staff; hobnail_boots <- V armor-boot-brown; half_plate <- V armor-chestplate-gray
Sprites are 4-20 px wide and vary in size (icons already mixed 16 and 32).

## Skipped (unsure or no match)
- Units: Dog, Mole, Rabbit, Squirrel, Pike (no beast/fish sprites; only frog/penguin), Jester (no jester), Wisp (monster-ghost-white is not a light), Monster (generic fallback role). Probe, Starman, Starmote, Shade, AstralPrincess, Undine: astral/void, card 5 (Olent) takes the void sprites. Others (Elman, Mountaineer, RedMage...) are already real art.
- Items: potions (only brown sprites; colour-coded placeholders kept), books (one sprite per 7 books), rapier, starblade, rings, crests/sigils/badges, armors with no match (gambeson, brigandine...), plate and robe (already real art).
- Skills: no icon swapped; the 32x32 icon set has no clear weapon/item fits and the sprites are 4-20 px.

## Built
Copied the files above; imports regenerated; no code, tests or tools changed.
Test changed: item_icons_test.test_item_reads_its_icon asserted a 32px-wide icon (the placeholder size); real art varies (16px icons exist), now width > 0.
