# Decide, don't ask

Repo home: `docs/direction/autonomy.md`. This replaces the rule "every judgement call becomes a question for the user" (`coordinate/SKILL.md`, `brief-common.md`). The user's standing instruction (2026-12-12): "don't stop to wait on follow-up questions whose answer you can reasonably infer: pick the sensible default, note it, and carry on." The user, 2026-12-17: agents "should feel empowered to build out the skill without follow-up, using previously built building blocks and convention, and flexible configuration tweaked by testing, process, and procedure rather than 'chose this magic number, does that sound good?'" The user, 2026-12-21 (`docs/agents/answers-2026-12-21.md`): "if it simplifies cognitive complexiy, improves game design and opus main session (you) stamps it, no need to confirm details me just go ahead and do it it can be a one line footnote". So a consolidation that simplifies and improves the design is the host's to stamp, reported as a one-line footnote.

## The four tiers

Sort every call you make into one tier. When unsure between two tiers, pick the lower one and say so in the log.

| Tier | What it is | Examples | What you do | Reaches the user? |
|---|---|---|---|---|
| **0. Number** | Any magnitude: damage, chance, range, duration, threshold, cost, cap, weight, timing, pixel offset | "1% of mitigation per hit", "4+ AP plays the heavy attack", "partner_hit 0.3" | Make it a setting (see `tuning-loop.md`). Pick a starting value with the rules below. Log one line. | **Never.** The nightly and testing own it. |
| **1. Reading** | How to interpret the user's words, or which existing convention applies, when the answer can be undone | "rank range = rank tiles from the holder", "passes per turn, not units", "lasts until the foe's next turn" | Pick the reading that best fits the pillars and the closest precedent in code. Build it so the other reading is a one-line change (a setting, a tag or an enum). Log it. | **No**, unless a later answer contradicts it. |
| **2. Taste** | Player-visible feel the user may hold an opinion on: names, icons, colours, layout, animation choice, which tree or tier a skill sits on | a `??` name, a colour for a new tag, tier 5 after Marshal | Decide by the pillars and `quality-bars.md`. Mark AI names with ` ??`. Log it with `[taste]`. | **In the weekly digest only**, as a list the user may ignore. Silence keeps it. |
| **3. Direction** | Changes what the game *is*, or can't be undone cheaply | a new win or loss condition, a new resource or core stat, removing a mechanic, changing loot or save rules, a new `Skill.gd` field, deleting user content, spending money or outside actions | Stop that part only. Keep building everything else. Write it as a question on the next decision sheet. | **Yes**, batched on a sheet, at most once a week unless it blocks all work. |

### Tests that move a call up a tier
- It changes save files, loot or win conditions: Tier 3.
- It removes or renames something the user named: Tier 3.
- It adds a `Skill.gd` field or a new core stat or resource: Tier 3 (CLAUDE.md rule). A new Effect stat, tag or status is Tier 1.
- It contradicts a quoted user line in `pillars.md`, `requirements.md` or `docs/agents/answers-*.md`: Tier 3, and quote the line.

### Tests that move a call down a tier
- It can be turned into a setting: Tier 0, even if it started as a reading ("does joining cost AP?" becomes `join_ap_cost := 0`).
- It has a precedent in code (a sibling skill, a family, a similar behaviour): Tier 1, and follow the precedent.
- The user already answered a similar question (grep `docs/agents/answers-*.md` and `requirements.md`): follow that answer and cite it.

## Picking a starting number (Tier 0)

In order:
1. **Precedent:** the same quantity on the closest sibling (same family, tree or cost band). `docs/skill-design.md` section 3 lists the bands: attack 3–4 AP, support 2–4 AP, capstone 6+ AP, durations 1–3 turns, melee 1, mid 2–3, far 4–8.
2. **The calculator:** `skill.py terms` and the `--cost` profile, so Pricing sets the cost. Don't hand-price without a logged reason.
3. **A difficulty rung, not a DC:** use `Difficulty` words (approachable, standard, difficult, unfair) instead of raw numbers.
4. **A word, not a number, where the user gave a word:** "very difficult" maps to `unfair`; "high ap, low cost" maps to a cost profile.
5. **A round guess inside the band.** Then the nightly sweep corrects it.

Never ask the user to pick a number. If you're tempted to, it's Tier 0.

## The assumption log

One file per branch: the existing `docs/plans/<branch>.md`, under the heading `## Calls`. One line per call:

```
- [T0] pack_tuning.join_ap_cost = 0 (precedent: Pack Hunt joiners are free) -- knob
- [T1] "rank range" = rank tiles from the holder (precedent: Command.tiles) -- alt: from the target, one-line switch in StrikeTeam.reach_from
- [T2][taste] name "Mitigation Defeated ??" -- status family "-ed"
- [T3] ASK: should a side flee when hopeless? changes win conditions -- not built, everything else built
```

The docs keeper copies:
- **T0** lines into `docs/direction/tuning-log.md`, grouped by tuning file;
- **T1** lines into `docs/direction/decisions-log.md`, grouped by system, so later agents grep for precedent;
- **T2** lines into the weekly digest (below);
- **T3** lines into the next decision sheet.

Nothing from T0, T1 or T2 becomes a numbered `?NNN` or `F###` question any more. The `?NNN` numbering stays for the record ("built on judgement"), but those items aren't questions.

## The decision sheet (Tier 3 only)

When T3 items exist, the host writes `docs/agents/sheet-<date>.md` in the shape of `decisions-2026-12-17.md`:
- At most 7 groups. Merge related asks into one higher-level decision.
- Each group has three parts:
  - **What it is**, in plain words, 2 to 4 sentences, with no code names unless the user wrote them.
  - **Decide**, with the options in a word each.
  - **Default**, with one reason, and what it unblocks.
- The user answers "D1 yes, D3 drop" or "use defaults". An unanswered group gets its default after the next sheet goes out. Record it as `[default <date>]`.
- Order the groups by what they unblock, most first.
- Never put a Tier 0 number on a sheet.

## The weekly digest (Tier 2)

The host appends a short section to `docs/agents/digest-<week>.md`: the `??` names added, new tags and colours, tree placements, and visible UI changes with a screenshot path. It's one line each. The user skims it or doesn't. Silence keeps everything. A rename or veto later is a Tier 1 change for the next builder.

## Blocked on a Tier 3? Keep going.

- Build everything that doesn't depend on the answer.
- Where the answer picks between two shapes, build the seam (an enum, a tag or a setting) with the default plugged in, so the answer becomes a data change.
- Only stop when there is truly nothing left. Then report "waiting on D<n>" in one line.

## Italics mark interpreted direction (the user, 2026-12-23)

The user, 2026-12-23: "use italics * * for go between / human gave interpreted direction through directive for light later review (dont worry I'll take care of later light human review)".
- Wherever a doc records direction that a go-between interpreted from the user (a Duet or phone-chat reading, a host reading, a default taken on the user's behalf), write it in *italics*.
- The user's verbatim words stay plain and quoted.
- Italic lines are for the user's own light later review. Nobody stops to ask about them, and silence keeps them.
- New Tier 3 direction questions go on a decision sheet (`docs/agents/sheet-<date>.md`, at most 7 groups, each with a default), not new `F###` items. The phone chat summarizes the sheet for the user.

## Refactor signals

When a mechanic needs fixed text, a one-skill field, a one-skill Effect stat, or a `Battle`/`Unit`/`HUD` branch naming one skill, it isn't composable yet. Don't ask. Build it with a `legacy` marker comment, and add one line to `docs/direction/refactor-list.md`:
- what it is;
- which component would absorb it (`building-blocks.md`, "Planned");
- how many skills would share it.

`skill.py check`'s summary count, computed versus fixed text, is the scoreboard.
