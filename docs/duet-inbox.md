# Duet inbox

Problems and tasks handed to Claude Duet for round-the-clock consideration. The master session can't reach Claude Duet directly, so they are kept here, and Duet (or a polish wave) picks them up. The user, 2026-12-12: "don't stop to wait on follow-up questions whose answer you can reasonably infer: pick the sensible default, note it, and carry on". Items here are the ones with no inferable default: their `Answer:` lines in `follow-up.md` are left blank. Defaulted ones carry `[host 2026-12-12 default]` there.

## Phone-session work waiting for review (2026-12-16)
- **Cloud branches to review before main:** the user's phone Duet chat reports Strike Team, item art pass 2, a foliage tile, util cleanup, test-restore, round 9 sprite parts and Python+Pillow batch/tag/weight/lint scripts. As of 18:40 UTC nothing was on GitHub but `main`.
  - When pushed to non-main branches, the host reviews each for Gambeson format: the tools in `.claude/skills/`, ` ??` names, lean tests, signals not coupling, `skill.py check`.
  - The host lands what passes with `land.sh`, and records rejects here with the reason.
- **Never received:** the Strike Team open design questions and the `pack_hunt.gd` heads-up meant for the host. They should come with the branch, in its `docs/plans/<branch>.md`.
- **Specs for the phone side:** `docs/sprite-components.md` (sections 2, 10, 11), `docs/plans/animation-direction.md` ("Simplified"), `docs/plans/perception-ui.md`, and the hand-off page.

## Needs the user
- follow-up.md design wanted batch (L332): the trees and skills only you can design (Divinity trees, Wizard and Mage trees, Martial and Specialist roots, Life, Merchant, Charm, Inspire and the rest); nothing is built until you design it.
- F70 Pragmatic (?364): your definition of Pragmatic ("hate", aura blindness, "bad person is good"); until then it is the heal style.
- F112 Filch (?403): the skill text, which was blank.
- ?237 Seaborn ?? and betrayal ??, ?180 Glossary readings (Lancin, Lancela, Lancin Proper) and the "Names to review" batch: strike or keep each `??` name; default is keep the `??` until reviewed.
- F86 Starbuilding ?? tree and the Effect stat names (Acts as ??, Max ??, Paid in AP ??, Wear ??, Second hotbar ??): approve or rename.
- F151 sprite piece names (12 pieces): rename any in `Assets/sorted/sheet-base-sprites-void-shades-monsters-auto/names.csv`.
- F193 sprite review tool: try `sprites.py review` on the three -auto folders and say if the layout helps.
- F202 Blinthe's own sprite: point at the file.
- F213 Bedlam: who leads Nemes and the Olent (Lancin line broke off at "Senator Erving, "), which other sides join, gear tiers for solo and leader generals.
- F254 export presets: add your real presets (platforms, icon, version) in the editor, keep the include filter `docs/help/*`.
- F262 export templates: install 4.7.2 templates (Editor > Manage Export Templates) and set `import_etc2_astc=true` for macOS universal.
- F266 divinity tint: which gods get which colours (art and lore); also whether Probes or reforms get Portitis.
- F270 wolf names ("Alpha Wolf ??", "Wolf Pup ??") and whether rough ground calls the Wolf instead of the Mole.
- F271 "Primed ??" name and whether the placeholder `WolfAlpha-ai.png` and `WolfPup-ai.png` read well enough until real art.

## Open design problems
- F272 concede or flee when hopeless (?737): a side whose every member reads the fight as lost (outnumbered, no kill in reach for N rounds) would flee or yield, ending kiting fights early; it changes win conditions and loot. Not built (w53). Twin: an Auto party that stops chasing out-of-reach opportunists. w60 sweep: no small scenario has a tail (p90 6-10 rounds), and the envoy's 24 seeds (median 20, p90 27 rounds) end 15 in a party wipe, 9 in a win, with 1.6 no-damage rounds a fight: a concede rule has little to bite on.
- F244 long camp fights: with the Olent camp acting in the astral_envoy fight, camp seeds take 23 to 114 turns (6 to 28 rounds of 4 sides). Options: (a) accept as the AI's pace; (b) shrink the camp or its aggression, parametized in the scene; (c) a turn or round cap that ends the fight in a draw or a retreat; (d) have the camp side retire when it has lost a fraction of its units. w60 sweep (`flow_watch envoy`): the Olent camp is aloof and never acts, so (b) and (d) change nothing; the length is the level-18 Princess (revives, Metea, drones, regenerating Interdictor) vs a level-1 AI party; (a) accept, or tune the boss. Its band is now skipped (`Battle.can_act`). See docs/plans/w60-pacing.md.
- F219 Heel, Sic ?? and Stay ?? (?650): what Heel should do (built as "ranger companions return to side", answering what comes within 3), and what the other two orders do and are called. Options: Heel = follow and guard the keeper; Sic = focus the keeper's marked foe; Stay = hold post and counter only.
