# w25-snatch: Knave, Ruffianism, Snatch (card D; user's words: follow-up.md, "Rogue, specialist knave tree...")

Start 11953 checks (1108 tests); end 11987 checks, 0 failed (1112 tests).

## As built
- `Trees/knave.tres` (specialist, Knave): Snatch alone, `Branch.tier = 4`. No Filch (no spec: floater records an F-item).
- Rogue: tab "Knave" (`role.py tab rogue`, colour #b08a5a: glossary_test wants every tab's own).
- Ruffianism: `Gods/tabs/ruffianism.tres` (kind Prowess, roots [knave]) in Luun's pool (`role.py god luun --offers`): the Prowess slot of a god-served class (Paladin, ...) picks it.
- `Skills/snatch.tres` (human): physical dex martial offensive cc, 1d4+dex (low), radius 1, `weapon_tag` (takes the wielded weapon's damage tag), cost "even". `Behaviours/snatch.gd`.
- Stats (mechanic.py stat): `disarm` (human), `weapon_rank` (??). Effects: `disarmed` (human; bears cc, disarmed), `plunder` (Plunder ??). Tag/term `disarmed` (human, condition).
- Disarm: `Unit.wielding()` = weapon unless a `disarm` status is on it; `items()`, emblems, link, has_tag, weapon_bonus, wielded, Battle hit tag, refills, Brutal, Bludgeon read it. The weapon stays in its slot (`weapon`); back when the status ends. afflict("disarm") re-arranges slots + refits.
- Thief's loot: `Unit.weapon_rank()` = sum of `weapon_rank` statuses (x rank) whose `by` (the victim) is still disarmed by it (`disarmed_by`): added to the weapon's rank where item effects are gathered, to Brutal, and as damage on strength attacks beside enchant.
- Hook: `Behaviour.answered(b, held, e, a, u, blow)`, called by `Battle._on_taking_hit` for each status `a` with `a.by == u` and `a.skill` on any unit when `u` is hit by someone else. Snatch ends its disarm (and plunder) there. Unit emits, Battle dispatches.

## Calls (for questions)
1. Knave and Ruffianism are one tree (`knave.tres`) offered two ways: a Rogue tab and a Prowess tab in Luun's god pool. Only Luun (dark, jovial) offers it; Ramut broke paladin_test's exact list and was left alone.
2. "t4" = `Branch.tier 4` on the single-skill tree.
3. "Disarm slot disabled" built as a generic `disarm` Effect stat + `Unit.wielding()`, not a flag; the weapon stays equipped, lends nothing (effects, lent skills, tags, damage tag, attack stats, bonus, weight) while disarmed.
4. Contest: thief dex check + rank vs target dex save (ties to the thief, like Slam Jam); rank also sets the disarm's rounds and the loot.
5. Needs a weapon to take: a foe with `weapon == null` isn't disarmed and the thief gains nothing (no contest rolled).
6. "+rank to the user's weapon" = weapon rank +rank (scales per_rank effects, Brutal) AND +rank damage on strength attacks (as an enchantment is both). Gone the moment the victim isn't disarmed by that thief; one Plunder per thief (snatching a second foe moves it).
7. "No further than the lower of their dex mod tiles": the lower of the disarmed foe's and the hitting friend's dex mods, as the distance from the friend to the thief, at least 1 (a melee ally always counts). The foe itself ends it from any distance. Any hit (`Unit.hit` by someone) counts, damage taken or not.
8. Rounds are the victim's own faction turns (Effect timed turns, as Hitch/Jam); the Plunder's own turns are rank + 1, bounded by the link.
9. Tags: cc on the skill (disarm impairs) so forced_test lists `snatch`, stat `disarm`.
10. AI: nothing built; `foresee` reports the disarm chance as `afflicts` 0.5 of a turn (as Slam Jam), the sweep casts it.

## Tests
`Tests/snatch_test.gd` (4 tests: disarm and loot and expiry, contest lost / no weapon, ends on hits (foe any range, friend in/out of reach, thief's friend, nobody), placement). Updated: forced_test (cc lists), specialist_test (Rogue's tabs).
Mutation spot-checks (each failed as expected, reverted): always disarm (contest_lost), drop foe-self clause (ends_on_a_hit after fixing the test to hit from 5 tiles), reach ignored, `wielding()` ignores disarm, loot unlinked from the disarm.
