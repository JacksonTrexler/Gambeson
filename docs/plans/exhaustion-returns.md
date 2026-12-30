# exhaustion-returns: diminishing returns on overuse, and Overtime

The user, 2026-12-28: "are units considering exhaust cost / is exhaustion increasing cost of skill spam enough / for long enough to be considered by UI?";
"exhaustion should also have negative impact modifier: overusing certain stats / skill sets / particularly skills has depreciating returns"; "specialist
skill passive Overtime: Reduced penalties from exhaustion, unit takes small to small moderate amounts of damage instead. extent based on rank, also small
HP max % penalty based on rank (1 * rank %)". Cloud thread, Godot 4.8-stable headless.

## The question first: does exhaustion bite, and for long enough?
- The AI weighs it: every blow, area blow, ground and command it weighs has the HP-worth of the extra AP and cost exhaustion adds taken off (`AI._wear()`,
  capped so a worn skill keeps 20% of its worth), heals and buffs are ranked fresher first (`_fresh()`), and a kill that eases other counts is counted
  (`_relief()`). With this change its forecasts (`Battle.damage_range()`) also read the weaker blow, so the AI weighs both.
- The UI shows it: pips on the slot (a whole pip bites), the raised cost drained off the bars, the re-tap preview, and the cost line ("exhausted x2",
  now ", 20% weaker").
- How much and how long (`Tests/sims/wear_watch.gd`, 40 mixed-class fights, 5v5, 6 random skills each, main): 43.5 paid uses a fight; 53% are paid above
  fresh cost, 25% at the bite or past it (x1.5 and up); the mean cost multiplier is 1.18; 13% of uses repeat a skill already used that turn; a skill used
  twice in a turn stays bitten for 1.2 of its unit's own turns after. So spam is priced within a turn and for about one turn after; casting one skill
  once a turn never costs more (a use is got over each turn end). That is the design (Glossary: exhaustion), and this change leaves it as it is.

## What changed
- `Exhaustion.potency(s)`: past the bite a worn skill keeps less of what it does, DULL (0.1) less a unit of `pressing(s)` - its own repeats (whole), the
  other skills of its skill set (half, IN_KIND) and those that scale on its stat (half, IN_STAT, `Skill.stat()`), the nearer of the two; unrelated skills
  add nothing - times its penalty (Burnout, Wear, Overtime), never under FLOOR (0.5). Held as a use is paid (`held`, `open`), as `begun` holds its rate.
- Read in the three reckonings every cast and forecast goes through: `Battle.blow_of()` (`bl.mult`), `mend_of()` (`h.hp`, at least 1), `afflict_of()`
  (`a.scale`). No skill, AI or HUD code names it: the AI, the forecast and the bars read it through those.
- Overtime (Specialist general tree, beside Discipline; the user's name): Effect stats `wear_ease` (10% a rank off exhaustion's penalty, cost and
  potency alike) and `hp_cut` (1% of base and level HP a rank, `Unit.refit()`), and `Behaviours/overtime.gd`: a use paid worn costs 2% (rank I) to 5%
  (rank V) of max HP a step of wear (`Exhaustion.STEP`), at most two steps, at least 1 HP, never the last HP.

## Calls
- [T1] "Overusing certain stats": skills sharing `Skill.stat()` count half against each other (like a skill set). A support skill with no stat tag falls
  back to strength there, as `Skill.stat()` does everywhere. -- alt: count only tier stats.
- [T1] Diminishing returns start at the bite (the 2nd use of a skill), with the cost: one threshold for both. -- alt: from the first repeat at MILD.
- [T1] Potency scales damage, healing and the strength of what a skill lays, not how long it lasts.
- [T1] "Small to small moderate" = 2% to 5% of max HP a step of wear (Difficulty's low and mild bands read as shares of HP).
- [T2] Overtime never takes the last HP: a strain, not a way to die. -- alt: let it kill.
- [T1] Overtime sits after Discipline on the Specialist general tree (a self-discipline passive).

## Results
- wear_watch (40 fights, same seeds), main -> branch: uses 43.5 -> 43.5, worn 53% -> 53%, bitten 25% -> 25%, rate 1.18 -> 1.18, kept 1.000 -> 0.968,
  repeat 13% -> 13%, lasting 1.24 -> 1.21. Uses that repeat lose 10-20%; the AI's choices barely move (repeats were already rare and priced).
- Tests: exhaustion_test (potency), overtime_test new; quick suite in the PR body.
