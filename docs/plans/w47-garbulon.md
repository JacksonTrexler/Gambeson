# w47-garbulon (card B; F255)

User, F255: "New deity Garbulon, illusion and dark, domain of pain. skills reward anxiety gain and help units build and leverage it without outright becoming incapacitated (or at least with good things happening while units have panic attacks) if a unit has more anxiety than their higher wis or con, they'll rest tapped until resting brings their anxiety to the lower of wis or con."

## Readings and calls
1. "wis or con" = the stat MODS (Unit.mod). Anxiety (Unit.unease, cap 8) is on the mod scale: it takes points off the int mod, its check is built from mods. Panic above max(wis mod, con mod); release at or below min(wis mod, con mod).
2. Knobs (AnxietyTuning "Panic"): `panic_floor` 1.0 (a dull unit, mods 0 or less, would panic at the first twinge; the high threshold is at least this); the low threshold is at least 0 and never above the high one. `panic_calm` 1.0: extra unease a panicked unit sheds each of its side's turns (it is resting), on top of `calm` 0.5. Without it a mod-0 unit would take 2+ turns to release; guess.
3. "Rest tapped" read as: committed to resting like Unit.resting (w35): no walking past still(), no skill that is not a `rest` one (Unit.rest_blocks, Battle travel cap), for turns on end, not just one. Implemented as a status `Panicked` (Effects/panicked.tres, stat `panicked`, 99 turns) that Anxiety.judge() puts on and takes off, called after a failed check, an unsettle and each side turn. A status, not a Unit flag, so other skills can read it (per_stat = panicked) or cure it.
4. Garbulon (user's name, no ??): Gods/garbulon.tres, domains "illusion, dark, pain", damage tag `dark`, own Divinity tree Trees/garbulon.tres (Pray, then Dread, then Torment and Catharsis), pool offers the Shadow tab. Colour #7a4a8c (SkillTab.GODS). Gods carry no tag list, so `evil` is on the skills (as Doom's), not the god. Not wired to a class's picker beyond God.pantheon() (the Wizard/Cleric domain choices read it).
5. `unease` is now a readable stat (Unit.stat(&"unease")) so any effect scales by it with existing fields (per_stat = unease, per = 1): no new Effect field.
6. Skills (all ai, shown "Name ??"; names mine):
   - Dread ??: active, self_only, 2 AP, no cost; behaviour Behaviours/dread.gd: rank x `dread_gain` (1.0) unease on the caster, no check (Anxiety.unsettle). Build anxiety on purpose.
   - Torment ??: passive, +5% damage per rank per point of unease (damage, per_stat unease). Leverage.
   - Catharsis ??: passive, regen 10% max HP a turn per rank while panicked (regen, per_stat panicked). The good thing during a panic attack.
   - Tags magical, dark, evil, wis. Data-only passives, no new Skill.gd field.

## Built
Scripts/Anxiety.gd (panic_at, calm_at, judge), AnxietyTuning (panic_floor, panic_calm, dread_gain), Unit (stat unease, panicked(), rest_blocks), Battle (travel cap), Effect (stat panicked + describe), Effects/panicked.tres, Gods/garbulon.tres, Trees/garbulon.tres, Skills dread/torment/catharsis, Behaviours/dread.gd.

## Tests
Tests/dread_test.gd: test_panic_rest_lock (engage above the higher mod, locked no cast no walk, still locked between, release at the lower, Dread stirs), test_pay_off (Torment, Catharsis read unease and panic). Mutation: release at the higher threshold instead of the lower fails test_panic_rest_lock.

## Undone
AI does not yet plan Dread or value unease; no HUD emote for panic; Garbulon not given to any NPC unit.

## Tests updated to the new rule
Eight gods now (god_slots, watch, casters, hogel lists). check_test.test_crit_range_glances, defense_test.test_attack_roll, heavy_strike_test.test_forecast_pool: eighty wide misses now cause a panic attack that rest-locks the caster, so each gives its caster wis 28 (mod 9, past unease's cap 8). Garbulon offers Slayer, Ruffianism and Shadow (god_slots wants two prowesses). Full suite: 14682 checks, 0 failed (1320 tests).
