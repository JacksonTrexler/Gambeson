# Quality bars: when a mechanic or a screen is done

Repo home: `docs/direction/quality-bars.md`. These are the checks a builder runs on its own work before reporting, and that the host runs before landing. A box you can't tick is either fixed or logged with its reason. You don't need to ask about it.

## Mechanic bar (against lazy implementations)

A mechanic is done when every box is ticked:

- [ ] **It scales.** At least one priced channel (rank → impact, rank → range, stat → impact, stat → range). A flat skill needs a logged reason, such as a capstone or a 1-rank unique.
- [ ] **It interacts.** It reads or carries at least one tag another rule uses (its stat, damage or school tag, `martial`/`magical`/`specialist`, posture, `cc`, `strike`…). `skill.py modifiers` shouldn't list it as fitting nothing.
- [ ] **It's priced by the calculator.** It has a `--cost` profile, not a hand price, unless a reason is logged. Anything that stops a unit acting usefully is priced high (requirements: "precious and priced high").
- [ ] **Its numbers are settings.** No literals in logic (`tuning-loop.md`).
- [ ] **It describes itself from data.** `describe()` sits beside `apply()`. The summary line comes from its fields. Fixed text goes on the refactor list.
- [ ] **The AI can use it.** `foresee()`, a valuation, or an AI weighing exists, so a foe or an Auto ally will pick it. If it doesn't, a backlog line says why. A mechanic the AI never touches is half built.
- [ ] **It's visible without text.** It has an icon (a placeholder at the fixed path is fine), and a status or effect the map shows. Its beat reads in the log as one grouped line where it chains.
- [ ] **It's built from the highest block that works** (`building-blocks.md`, section 1), and no core file names it.
- [ ] **Its test proves its rule.** One test per rule, broken once to watch it fail. A data-only skill has no test file.
- [ ] **It's deterministic.** It draws only from `Battle.rng`, and the soak digest is unchanged unless the change is meant to move outcomes. If it is meant to, say so in the log.
- [ ] **Its names follow the rules.** `skill-design.md`. AI names carry ` ??`. No rule words.

**Red flags (stop and rework):**
- a copy of an existing behaviour with different numbers. Configure the existing one instead, or extract the shared part;
- a new `stat(&"x")` read in Unit, Battle, HUD or AI for one skill;
- an `if skill.id == …` or a skill name in a core comment;
- a "temporary" one-skill field;
- a counter only its own skill reads (a "hoagie token");
- a number the AI and the forecast compute differently from the cast.

## UI bar (against slop)

The rule behind it is requirements' "Streamline player info": one glanceable signal over text, no duplicates, no vague words.

- [ ] **Signal before text.** Show it with an icon, bar, colour, emote, tile mark or one number first. Text is the last resort, never the first.
- [ ] **No duplicates.** If the information is already on screen (the hexagon, the card, the bar), don't show it again.
- [ ] **No vague words.** Don't write "high" or "strong" where a number or bar fits. Where the unit's perception hides the number, use the word table, not a made-up adjective.
- [ ] **Perception-gated.** It shows only what the controlled unit perceives (`perception-ui.md`): a dim unit sees categories, and exact numbers need int, wis or cha.
- [ ] **One grammar.** Tag colours come from `Tags.color()`. Terms link to the Glossary (`{k:…}`). The summary line pattern is *verb, range, target, effect, object*.
- [ ] **No refusals as sentences.** Grey it out, dim it, or show it on the map. Don't explain after the fact.
- [ ] **No made-up chrome.** No gradients, rounded cards, drop shadows, emoji or font changes the HUD doesn't already use. Reuse HUD components (`HUD.gd`, `Overlay.gd`, the shared Settings scene) before making a new one.
- [ ] **It's in its zone, spaced by the scale.** Placed, grouped and padded as `ui-design.md` says: one home per control, commits apart from settings, one primary action, gaps of 1, 2, 3, 4, 6 or 8 px.
- [ ] **It fits every size.** 480×270 base, whole-scale stretch (`ScreenFit.gd`). `Util/ui_check.sh` shows no new ERROR at the quick sizes, and none at `sizes=all` before a layout change lands. Bands and names aren't cut off.
- [ ] **Pixel art stays pixel art.** It's built from components (`docs/sprite-components.md`) at a 24 px figure in a 32 px cell, with palette ramps from the recolor tool, and no facings. Placeholders sit at fixed paths, marked as placeholders.
- [ ] **Before-and-after screenshots.** Any visible change runs `Util/ui_check.sh` before and after (skill `ui-check`); the two count lines and the pictures' paths go in the plan. The host looks at them before landing.
- [ ] **Animation is an action or emote.** For example, a berserker buff is a roar. No new facing or turn frames.

**Slop list (never ship):**
- a new panel or label that repeats a number shown elsewhere;
- placeholder abbreviations ("Atk+", "RE") in shipped UI;
- a tooltip that gives instructions ("Click to…") or sums;
- generic stock icons or text glyphs where a drawn icon path exists;
- a colour picked by eye instead of from `Tags.COLOR` or the HUD palette;
- an effect with no on-map presence that's only described in the log.

## Report shape (builder → host)

What was built, which blocks were used, new settings (knob and start value), calls by tier (T0 count, T1 and T2 lines, T3 asks), tests and the suite's last line, screenshot paths, and what's undone. Keep it under 250 words.
