# w25-perceive (card I): perceiving without understanding; catching a failed try

## Goal
1. A unit that perceives (wis) but doesn't understand (int; cha for a cha skill) a cast loses its name: it sees HP changes and an emote (sick, cursed, upset).
2. A failed hostile try on a unit: one medium wis check; passing, a wrong (aggro) and suspicion (true intent of a poser shows).

## Calls (each a question for the user)
- C1 Rungs: understand = int at `low` (Difficulty easy, stat score 8); perceive = wis at `medium` (standard, 12). Added `easy: 8, standard: 12` to `Difficulty.STAT_SCORE` (+2 a rung, below difficult 14). A human (int 10) understands; a dog (int 3, wis 14) only perceives.
- C2 "sometimes cha": cha at the same rung understands a skill tagged `cha`.
- C3 HUD reading: the player's side follows a foe's cast if any unit of its side that makes out the caster or the target (or is the target) understands it; with no one of its side witnessing, the log line is as before. Own side's casts always understood. Not understood: the log says "X does something to Y" (", to no effect" on a miss; ": Y looks <emote>" when one of the side perceives), an "<Emote>!" floater over Y; the HP floater shows as ever (`_on_hp`, untouched). Roll floats (Miss, Critical) are dropped with the name.
- C4 Emote table `Perception.EMOTES` (user's words, no ??): curse/malevolent -> cursed; rotting/asphyxia/wound/poison -> sick; fear/enraptured/cc/detrimental -> upset; reads the skill's tags plus the stats of the statuses it put on the target; any other status a hostile skill put on: upset.
- C5 "Tries and fails" = every `cast()` path that runs `_miss()` (attack missed, save/contest won by the target, drag/engulf contest lost, level/life not taken, a Strike with no hit, a swapped target missed) plus an area blow dodged (`area_blow`). Not: out-of-reach refusals, a traitor's deliberate whiff (on its own side).
- C6 The check: target not friends with the caster's side, hostile skill: `check(t, wisdom, DC medium = 12)`. Pass: `caster.wrongs[t.faction] += 1` (vindictive grudge) and `suspect(t, caster)` (one stack; a poser whose trick that stack beats shows its side; spreads to allies like any suspicion). Not `_hurt_by()` (a hit's path, which rolls doubt again): the pass is the catch.
- C7 The old rule "a passed save: it felt something try, suspicious if it locates the caster" folded in as `_caught(..., felt)`: caught without a roll (one stack, not two; brainfog_test unchanged).
- C8 AI: no AI change; `Perception.understands()` is there for AI reads later (undone).

## Files
Scripts/Perception.gd (UNDERSTAND, PERCEIVE, EMOTES, understands, perceives, emote), Scripts/Difficulty.gd (STAT_SCORE), Scripts/HUD.gd (_on_used gate, _understood, _sensed), Scripts/Battle.gd (_caught, its calls at the _miss sites and area_blow), Tests/perceive_test.gd, Tests/difficulty_test.gd.

## Tests
- Tests/perceive_test.gd: test_perceives_not_understands (dog scene check; low-int party: no name, emote + HP floater; int 10: name), test_caught_trying (wis -20: nothing; wis 60: wrong + suspicion, poser no longer an ally).
- Tests/difficulty_test.gd: the "unset rung reads 0" check moved from `low` to `trivial` (low is set now).
- Mutations (each failed the file, reverted): no catch roll; `_understood` always true; `understands` always false; no upset fallback.

## As built
- Suite: start 12148 checks, 0 failed (1125 tests); end 12080 checks, 0 failed (1127 tests). The drop is RNG: the catch roll draws from `b.rng`, shifting seed-searching tests (with the roll disabled: 12160).
- skill.py check ok, mechanic.py check ok, launch log clean (only "resources still in use").

## Undone
- AI reads of casts (AI doesn't see pop-ups; nothing to gate there yet).
- Passive signs (`HUD._on_passive`) still name skills; Battle announcements other than `used` untouched.
- No visual frame captured.
