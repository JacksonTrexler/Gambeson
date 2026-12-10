# w42-bond (card D, F221)
Goal: Bond tag; Heavy-duty Grooming Kit, Friendship Disc; Bond caps loyalty rank (w40 devotion path); pet Bond on defensive wis + perceive checks.
## Calls (guesses, all in Tuning/partner.tres PartnerTuning)
- Tag `bond` (--human, no ??; kind condition, colour #e58fb0). Unit.bond_points() = ranks of worn items and equipped skills tagged bond; pair total Partners.bond(k,p) = both.
- Loyalty rank (Unit.loyalty): rapport in devote_at steps, capped by Partners.cap = bond_free (1) + floor(Bond / bond_per_rank 1.0). So no gear: today's behaviour (rank 1). Rapport clamps to devote_at x cap each turn, so removing the Bond drops the rank. Per build, not saved.
- Higher rank: weight = 1 + bond_weight (0.5) per rank above 1; scales a devoted partner's temper control bonus and a loyal healer's PARTY regard (AI.want). Unkept loyal units rank 1.
- Checks: bond_check (1.0) x pair Bond added to a unit's defensive wis checks while its keeper/pet lives (Unit.check_bonus), and to a viewer's `noticed` (subtle skills) check when the caster is its mate (Perception.noticed).
- Kit: Effect stat `groom`, item rank 2 (so /2; "divide by rank"), pet wear /= max(stat,1) (Unit.groomed, in exhaustion.penalty). "Non-specific" read as all of the pet's skills (no discriminator found). Rarity rare.
- Disc: Effect stat `pet_ap`, adds rank dex (move) AP to the kept unit in _pools: turn 1, or when it landed an attack skill (skill.attacks, dealt>0, foe) the previous turn (Unit.landed_turn set by Partners on Battle.used). Rarity rare, rank 1.
- Not tagged: no existing skill given `bond` (items only); not in loot tables.
- Names user-given (--human): Bond, Heavy-duty Grooming Kit, Friendship Disc. New names: none (stats groom, pet_ap are code ids; their labels carry ?? from the tool).
## Tests
- army_test.test_bond_caps_loyalty (cap, climb, drop on removal, checks, disc, kit). Mutations: cap ignored -> fails; landed turn off by one -> fails.
## Undone
- Not saved/HUD-shown; no loot entries; partner control bonus still trusts() based.
