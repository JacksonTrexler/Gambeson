# w35-siren-illusions

Goal: (1) Siren's one-off boon text goes; Sing carries the look "ally support caster using a support skill". (2) Illusion spells (tags Illusion, Summon): Blinthe's Beautiful Boy, Gamut's Gorgeous Girl, Puck's Perfect Person, on one generic illusion machinery.

## Readings
- Boon: Skill.shows_boon / Unit.shows_boon / Read.boon / Seaborn / HUD note "Claims to be doing..". Replace by `shows_skills` (Skill + Unit, same field count): what a tricked viewer reads in the Siren's kit. Sing carries it (+ shows_tags magical, supportive: card sub reads "Holy Magical Supportive"; stance Friendly). Needs Alluring's persona stat (Perception._lie p >= 2/3) to reach: Sing alone has no persona.
- Existing paths reused: Perception._lie (persona/trickery), Perception.fools (viewer fooled?), Battle.doubt (investigation check; success = suspect = sees through), Battle._contact (on contact), pass_cost (walk through units), Battle.obstruction (template for lure cost).
- "Tricked" = Perception.fools(b, viewer, illusion): its trickery (afflicted `Effects/illusory`, rank) vs recon, less suspicion. Same side as the caster: always knows (hollow).
- Blinthe's cost: read as applying to the tricked only (the untricked walk through, no substance).
- "Reach it" = a foe's walk ends beside it or passes beside it (_contact).

## Calls (for questions; guesses marked)
1. `shows_boon` (Skill, Unit, Read.boon, HUD note, Seaborn) dropped; `shows_skills: Array[Skill]` replaces it on Skill and Unit (same field count, FLAG_CEILING stays 106): the skills a fooled viewer reads as its kit (Read.skills/kit, Perception._lie). Question: is a skill list the right shape for "uses a support skill"?
2. Sing carries the look: stance Friendly, noun "Healer ??" (pool of its holder's alias: "Serene Healer"), shows_skills [Heal] (guess: the plainest support skill). No shows_tags: more claimed tags raise dissonance and make the Siren easier to see through (lure_test, opportunist_test broke). Needs Alluring's persona stat to reach (Sing alone has none).
3. Tag `illusion` (user's word, no ??; kind target, colour #c58fd0 guess); `summon` existed. Stat `placate` (user's word "placate": its lure). Effects `Illusory ??` (trickery per rank) and `Convincing ??` (persona 2); units `Cherub ??`, `Lure Siren ??`, `Perfect Person ??` (AI names).
4. Numbers (Tuning/illusion.tres + spell data, all guesses): lure cost +2 movement per tile (plain ground 1); lure reach = rank - 1 tiles (own tile at rank 1); duration turns 3 + 1 a rank; trickery = rank + cast stat mod (at least 1); cost "even", range 3; Puck: every stat 15 + 1 a rank, max HP 16 (scene), "full health" = full on arrival; Cherub and Lure Siren: 8 HP, stats 8 (cha 14 / 18), movement 0, stoic; the unit's cha is its side of the final look.
5. Blinthe's cost read as applying to the foes it fools only (the untricked walk through, no substance), tiles within rank - 1 of it including its own.
6. Generic rules (any unit tagged `illusion`): `Battle.hollow(u, o)` = the caster's side, or a viewer Perception.fools() no longer fools (recon, suspicion). Hollow: pass_cost 0, no lure, blows in either direction deal 0 (taking_hit). Fooled: a hostile cast on it is refused outright (no AP spent), like a traitor's refusal.
7. Gamut: "reach it" = a foe's walk ends beside it or passes by it (Battle._contact); the final look is Battle.doubt() (wis vs its cha + trickery, grows suspicion on success), failing lands the `touch` effect (stunned, 1 turn). Tagged `taps` (skill.py check wants it for helpless).
8. Fading: its Illusory effect ending (spell turns) removes it at its side's turn end (stow + queue_free): no fall, XP or drops.
9. Trees: Blinthe and Gamut have no tree of their own, Puck neither: all three appended to Trees/illusion.tres (the Illusion school: Rogue's Illusionist choice and Mage's school), no prerequisite.
10. Util/skill.py check_behaviours: the `extends "res://..."` regex now finds the line after a class_name line (illusion.gd).

## As built
- Behaviours/illusion.gd (class_name Illusion, extends summon_per_rank): count 1, bearing (statuses on it), touch (+touch_turns), stat_base/stat_per_rank; Unit.illusion set on its summon.
- Battle: hollow(), lure_cost() (stride), pass_cost 0 when hollow, _cast refusal, _on_taking_hit nullify, _contact -> illusion.touched, end_turn _fade().
- Effect stat placate (describe too); Scripts/IllusionTuning.gd + Tuning/illusion.tres.
- Skills: blinthes_beautiful_boy (bearing placate, Cherub), gamuts_gorgeous_girl (touch stunned, Lure Siren), pucks_perfect_person (stat_base 15, Perfect Person); tags illusion, summon, magical, cha/int.
- Tests: Tests/illusion_test.gd (walk-through untricked + refusal + no hurt; final look stun + fade): 17 checks. Updated: aquatic_test (boon -> look), hud_test (boon note -> skills), perception_test (skills shown: Heal).
- Mutation spot-checks (each failed, reverted): hollow() always false (7 fail); touch afflict removed (stun check fails).
- Suite: 13504 checks, 0 failed (1209 tests); baseline 13467 / 1207. Launch: only "9 resources still in use".

## Undone
- No HUD marker for an illusion (a seen-through one reads as an enemy unit with no mark); a Puck person's real stats mean "inflated BST" is literal, not a presented figure.
- AI doesn't weigh illusions specially (stride prices the lure and the pass for its routes).
