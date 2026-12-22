# The user's answers to the 2026-12-22 follow-up sheet (verbatim)

The sheet is `docs/agents/sheet-2026-12-22.md` (E1 to E7, each with a default, covering every open `Answer: ____` in `follow-up.md` at `a898491`). Jackson answered in the Duet main chat on 2026-12-22 at 00:51 UTC:

```
1: sounds good, sociable units can get other nearby units take

especially perceptive units may even get an enemy or neutral unit’s take

more icons: clover: unlikely success predicted due to skill/effect resolution
green smiley: action is popular among witnessing allies
yellow: same for neutrals

2: keep eliminating first wave placeholder art in favor of new generated items / new imports / art aligned with design rules, particularly for rougher placeholder art

4: lets build out god lore / skills as needed next, what’s currently built / drafted for garbulon and luun

5: sure

6: fwd screenshot to duet?

7: go for lets get those consolidated to avoid friction later
```

## Outcome per group (Duet's reading; defaults stand where he gave no answer)

- **E1, forecasts (F287, F288): defaults, plus additions.** A unit's own blurred estimate drives every risk colour and skull, as on the sheet. Added: a sociable unit also gets nearby units' read of the action; an especially perceptive unit may get an enemy's or a neutral's read. New forecast icons: a clover when the unit predicts an unlikely success because of how a skill or effect resolves; a green smiley when witnessing allies approve of the action; a yellow smiley for the same among neutrals.
- **E2, placeholders (F86, F151, F193, F202, F213 names, F271 Primed and wolf sprites): default, plus a standing art direction.** Names stay ` ??` on a review list, not questions. Keep replacing first-wave placeholder art with newly generated items, new imports, or art that follows the design rules, roughest placeholders first.
- **E3, specs that broke off (F70, F112, F213, F219): no answer, default.** Each stays as built; Heel, Sic ?? and Stay ?? fold into the Dec 21 basic commands under Command and Marching Orders.
- **E4, gods (F290, F266): build out god lore and skills next, as needed.** He asked what exists for Garbulon and Luun (answered in the Duet thread). The F290 domain calls (Luun "dark, moon", moving the Dark tree, Garbulon's focus) still wait on his word; the build-out starts from what exists.
- **E5, Try again (F273): yes.** Build it after the cast rework, restarting from the battle's opening state, with an hourglass on the turn clock in place of "24s".
- **E6, one-bar UI and portrait (F291, F292): default, keep as built** in waves 77 and 78. He may send a screenshot of something he wants changed.
- **E7, the five cloud branches: go.** Land them one at a time by the usual merge-and-verify, tests and tools first and `claude/strike-team` last (it touches `Behaviours/pack_hunt.gd`, `Trees/general_martial.tres`, `Util/skill.py`). `claude/tests-restore-tuning` widens `Tests/run.gd`'s `_tuned` restore from PackTuning to every `Tuning/*.tres`.

## Follow-up, 2026-12-22 00:56 UTC (verbatim)

Asked: should Luun become a dark moon god of complications and take the Dark tree (1. yes, both; 2. moon only; 3. keep Luun as is)?

```
surrendered units join neutral faction, save surrender for named units for now

leadership skills may allow unit to prompt a larger pool of units to surrender as an execute

yes to both 1. for gods
```

- **Gods (F290): option 1.** Luun becomes the dark moon god of complications ("dark, moon" in place of "dark, jovial"), with the user's 2026-12-17 lore (quoted in the brief) (Ramut's nemesis, patron of stall comps and "complicated" characters), and takes the Dark tree into its pool. Garbulon keeps illusion and pain. Build-out brief: `docs/plans/gods-luun-garbulon.md`.
- **Surrender (adds to F272):** a surrendered unit joins the neutral faction. Only named units surrender for now. Leadership skills may push a larger group to surrender, as an execute.

## Follow-up, 2026-12-22 02:34 UTC (verbatim)

Asked: was the "d5" undead text a change to the Supply rules or a new idea?

```
undead dazed is new idea, lets roll it into / buikd off of similar rule used on summoned demons as well / any effect that may summon many strong units is tempered by a tumultuous entrancr / thin connection to this world:

a druid summoning an enhanced pack of squirrels should be able to go toe to toe with an equivalent level necromancer summoning legions of the dead

composability is key!
```

- **Supply (D5):** the seven plumbing rules stand as recorded; the undead text was new direction.
- **Summon tether:** one composable rule for every summon that brings in many strong units, built off Portitis on summoned demons. See `docs/direction/building-blocks.md`, "Summon tether".
