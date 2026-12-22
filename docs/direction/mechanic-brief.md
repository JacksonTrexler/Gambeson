# Mechanic brief: the spec an agent writes for itself

Repo home: `docs/direction/mechanic-brief.md`. When you get a high-level description ("Strike Team: allies near the holder join a landed strike, cutting the foe's mitigation"), copy this template into `docs/plans/<branch>.md` and fill it in **before writing code**. Fill it from the user's words, `pillars.md`, `building-blocks.md` and the closest precedent in code. Don't ask the user to fill any of it. Where a field is unknown, decide by `autonomy.md` and log it.

A Haiku-sized brief is about 40 lines. If yours runs past 80, the mechanic is probably two mechanics. Split it and build the shared part first.

---

```markdown
# <Name or Name ??> (<branch>)

## 1. The user's words
> <verbatim quote, with date and source file>
(If none: "Brief from <host>, no user words": everything below is Tier 1 or 2.)

## 2. One line, in the summary pattern
<Verb> <range word> <target>, <doing> <object>.
e.g. "Rallies nearby allies, joining their strikes and wearing down armor."
This must be computable from the data you write (pillar 2). If it can't be, add a line to the refactor list.

## 3. Pillar fit (one line each, skip any that don't apply)
- Synergy: which existing tags or rules it reads, and which it adds that others will read.
- Useful somewhere: the build or situation where it beats its alternatives, at low and at high investment.
- Readable without reading: what the player SEES (icon, emote, tile, number) before any text.
- Minutiae gating: what the summary hides that int, wis or cha reveal.

## 4. Building blocks (from building-blocks.md, highest row that works)
| Part | Block | New? |
|---|---|---|
| trigger | react(&"struck") | no |
| effect | status `Mitigation Defeated ??` via Effects/*.tres, stat `mitigate` | status new |
| shape/range | rank tiles from holder (Command.tiles) | no |
| cost | --cost "low ap" / joiners free | no |
| stage-B shape | reaction_strike ?? | marked |

## 5. Knobs (every number; Tier 0)
| Knob | Start | Where | Why this start |
|---|---|---|---|
| mitigation_cut | 0.01 x of mitigation per hit | Tuning/pack.tres | precedent: ... |
| join_ap_cost | 0 | skill setting | Pack Hunt joiners are free |

## 6. Readings and taste (Tier 1 and 2), each with the alternative
- [T1] ...
- [T2][taste] ...

## 7. Asks (Tier 3 only; usually empty)
- none

## 8. Where it sits
Tree/role, tier, prereq (precedent: ...). Cost shape. Max rank.

## 9. Tests (lean)
- One rule per test, each proven by breaking it: ...
- Data-only? Then no test file; the sweep covers it.
- Sims touched: skill_scaling picks it up automatically if it damages, heals, buffs or cc's.

## 10. Quality bar check (quality-bars.md)
- [ ] mechanic bar  - [ ] UI bar  - [ ] summary computed  - [ ] AI can use it or a ticket says why not

## Calls (the assumption log; autonomy.md format)
- [T0] ...
```

---

## Worked example (the Strike Team brief, as it would have been written)

1. **Words:** the user's Strike Team note (12-13, phone).
2. **Line:** "Rallies nearby allies to strike its target, wearing down armor."
3. **Pillars:**
   - Synergy: it reads `strike` and adds a `mitigate` cut that any later hit benefits from.
   - Useful: it's strong for melee-heavy parties and weak for casters, and Marshal builds want it.
   - Seen: the joiners' blows play as one grouped beat, and the status icon stacks.
   - Gated: the per-hit cut and the join range show only with int.
4. **Blocks:** `react(&"struck")`, `grant_interrupt`, a new status with stat `mitigate`, `Command.tiles` for range. Its shape is `reaction_strike ??`, so Pack Hunt and Strike Team share one base (`assault_call.gd`).
5. **Knobs:** cut per hit, how long the status lasts, join AP cost, join range, close-in steps, once per turn. All of them are settings.
6. **Readings:**
   - [T1] The cut is 1% *of* mitigation, so it never goes below zero. The flat alternative is one setting away.
   - [T1] It lasts until the foe's next turn, because no hook ends a status when an assault ends. That hook is a stage-A candidate.
   - [T2] Tier 5 after Marshal, like Muster.
   - [T2] "Mitigation Defeated ??".
7. **Asks:** none.

Under the old rules this produced 4 questions for the user. Under these, it produces 0.
