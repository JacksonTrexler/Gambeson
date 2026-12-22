# Luun and Garbulon build-out (brief, 2026-12-22)

A brief for `.claude/skills/build-from-brief`. The user's direction (F290, `docs/agents/answers-2026-12-22-sheet.md`): "lets build out god lore / skills as needed next" and "yes to both 1. for gods". Calls inside this brief are Tier 0 to 2 (`docs/direction/autonomy.md`) unless marked T3.

## Settled by the user
- **Luun is the dark moon god of complications.** Domains "dark, moon" (was "dark, jovial"). Lore, verbatim from the user's 2026-12-17 Duet notes (not yet in the repo; recorded here): "His nemesis is Luun: a god who takes great joy in the complications and complexities of life. Patron of stall comps, odd-makers, and “complicated” characters. Exudes an irrational intelligence, devoid of empathy, but fully understanding of nuanced characters and situations, possibly to a fault." and "Rich exploration and exploitation of Gambeson mechanics ought to be a reward in itself, and rewarded *in* itself."
- **Ramut is Luun's nemesis.** The user's 2026-12-17 words, verbatim: "Ramut is a god of vengeance and impulsivity: loves cinematic, engaging combat, and despises meta / cognitive complexity, as well as cheap strategies. Spectating the combat of mortals is his lone source of entertainment, is greatly frustrated when degenerate strategy or cognitive complexity ruins the fun. While filled with hatred, has love for stories snd the deeper lives and dreams of mortals, and wants to see them brought to any conclusion that brings closure and resolution. Suffers from black-and-white thinking. Boons offered by Ramut protect  and encourage roleplay components of gambeson. The game is complicated, but enjoying it shouldn’t have to be."
- **The Dark tree** (`Gods/tabs/dark.tres`: Dread, Doom, Torment, Catharsis) moves from Garbulon's pool to Luun's.
- **Garbulon keeps illusion and pain** (domains "illusion, pain"; drop "dark" from its domains, or keep it as its damage tag: T1, follow whichever keeps saves and tests green).

## What exists (main `a898491`)
- Luun: `Gods/luun.tres` (tag `dark`, pool Havoc, Slayer, Shadow, Ruffianism), own tree `Trees/luun.tres` (Pray, Level Down, Death, Clairvoyance), smite `Gods/smites/luun.gd` (execute at rank × 5% HP), prayer = allied darkness zone. No Glossary entry.
- Garbulon: `Gods/garbulon.tres` (tag `dark`, pool Dark, Shadow, Slayer, Ruffianism), own tree `Trees/garbulon.tres` (Pray, Dread ??, Torment ??, Catharsis ??), anxiety system (`Scripts/Anxiety.gd`), Garbulon Priest ?? on Nemes. No smite, no illusion skills, no Glossary entry.
- Ramut: `Gods/ramut.tres` ("war, power"), Ramut's Ire, Ramut's Wrath (2026-12-17).

## Build, in order (each its own card)
1. **Data moves:** Luun's domains and pool, Garbulon's pool and domains as above. Garbulon's own tree keeps Dread, Torment, Catharsis (they're on both trees today), so a Garbulon cleric loses no skill. Tests that list god pools update.
2. **Glossary:** entries for Luun and Ramut from the user's words above, and a short Garbulon entry built only from F255's words ("illusion and dark, domain of pain… reward anxiety gain"). No invented lore beyond those (T3 if more is needed).
3. **Luun's identity in play** (T1/T2, logged): skills that reward complexity and long fights, the opposite of Ramut's Wrath, which punishes "units with a lot going on". Precedent to build from: Clairvoyance (hidden information), the Dark tree (anxiety as a resource), stall-friendly effects. A moon theme (phases by round, night tiles) is a reading for the builder to log, not a question.
4. **Garbulon's illusion half:** build from the existing `illusion` behaviour (5 settings, 8 skills) and trickery/concealment, keeping the pain/anxiety link. A smite for Garbulon (`Gods/smites/garbulon.gd`), e.g. anxiety on hit, scaled by rank, every number a setting.
5. Names an agent invents get ` ??`; the user's names (Luun, Garbulon, Ramut, Dark) go in as written.
