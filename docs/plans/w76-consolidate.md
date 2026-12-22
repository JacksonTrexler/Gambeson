# w76-consolidate: Recon rank and Trickery rank

Design review (wave 76) of recon, concealment, persona, trickery and their cousins, in the Command-rank pattern
(`docs/plans/w75-command-rank.md`, `Command.rank_of()` at Scripts/Command.gd:85). Covered by the user's standing permission
(docs/agents/answers-2026-12-21.md): the host stamps it, and the user gets a one-line footnote.

## Verdict

Two ranks, both named in the user's own words, so no ` ??` on either:

- **Recon rank** = wis mod + the `recon` stat (tagged by kind as now) + `insight`, folded in.
  It answers "how well does this unit see through things".
- **Trickery rank** = cha mod + the `trickery` stat + clout with the viewer's side + Conspire's share + temper grants +
  the psychopathic trust term. It counts only while the unit has something to lie with.
  It answers "how convincingly does it lie".

**Concealment stays as levels, with no rank.** It is situational (dark, foliage, Hide, a trap) and comes in kinds. Its only fix
is duplication.

**Persona stays as the I-III ladder** of *what* a unit claims. It stops being a second lie number.

**Judgement, Prediction and `information` stay as they are.** w36/w38 already consolidated them into one reading
(`Insight.bonus()`, Scripts/Insight.gd:20). They are about weighing what you see, not seeing it. They are the deep layer the
user asked for.

## What the player must understand today

**Seeing others.** `recon` starts at 0 for everyone; only four skills add to it (aficionado_demon, evaluator, phantasm, wary).
Meanwhile wisdom gates perception in about ten separate places, each with its own threshold:

| Rule | Where | Threshold |
| --- | --- | --- |
| Perception range | Battle.gd:6212 | wis score / (1 + fog) tiles |
| Insightful | Unit.gd:2773 | wis mod > 0, or `insight` > 0 |
| A front fools a foe | Perception.gd:310 | wis mod <= -3 |
| Dim ally reads | Perception.gd:368 | wis mod + min(t's cha mod, 0) |
| Wary check | Battle.gd:2933 | wis 14 |
| Close enough to doubt at advantage | Battle.gd:2836 | wis mod - lie |
| Close enough to look | Battle.gd:3461 | wis mod - rank |
| Survey reach | Battle.gd:3122 | max(wis mod, 1) + rested |
| Plain read | Battle.gd:3010 | wis mod <= -3 |
| Illusion glance | IllusionTuning.gd:34 | 3 + wis mod |

So the player cannot tell from either number why a wise unit with no recon reads a disguise differently from a foolish one
with recon 2. Recon is even shown under a different word: "awareness" (WordsTuning.gd:32).

**Lying.** A lie is judged by two different numbers:

- In `Battle.doubt()` (Battle.gd:2834): persona against allies, trickery against foes.
- In `Perception.unit()` (Perception.gd:112): trickery against recon, plus `fronts_to()`, `conspires_with()` and `candid()`
  (Perception.gd:303-317, Unit.gd:2767), three separate ways an ally gets fooled.

Trickery gathers six inputs in one function (Perception.gd:573-590): the stat by kind, Conspire, clout, psychopathic trust,
`ire`, and suspicion with Memories.

**Defeating concealment and trickery.** The same set of defeaters is counted twice, once in `trickery()` (:585) and once in
`_levels()` (:648): exposure, `ire` and suspicion. They can drift apart.

**Stats used by one skill each** (counted across Skills, Items, Effects, Terrain and Races):

- `insight` (read_the_room)
- `spy`, `surveyor` (Memories.gd:108-128: two stats for one "recall more" rule)
- `embellish` (2), `brood`, `conspire`, `ire`, `detective`, `trained_eye`, `hp_doubt`, `wary`, `hypervigilance`,
  `unmask_gain`, `evaluates`

**Check tags.** inquire, survey, evaluate and wary are separate tags (Tags.gd:115-138). So "better at noticing things" must
list each one; Perceptive does this, tagged [inquire, survey].

## The consolidation

### 1. Recon rank (Perception.gd, Unit.gd, Battle.gd)

`Perception.recon_rank(o, tags := [])` = `o.mod(&"wisdom") + o.stat(&"recon", tags) + o.stat(&"insight")`.
It is held per read stretch with `Unit.hold()`, the same way `strengths` is (Perception.gd:142).

What derives from it:

- **The recon contest.** `net = max(rank, 0) + extra - concealment left`, at Perception.gd:102 and the tile read. The floor at
  0 is deliberate: low wisdom is already punished by the ally-read tiers and by Judgement, and a wis-8 unit must still be able
  to read an unhidden foe's name.
- **Every row of the table above** reads the rank instead of the raw mod. `insightful()` becomes rank > 0. The fooled-foe and
  plain-read cutoffs become rank <= -3, and Wary becomes rank >= 2. Doubt, look, survey and glance reach become rank - x.
- **Perception range** = (wis + 2 × (rank - wis mod)) / (1 + fog). Today's range is unchanged, and each bonus rank adds two
  tiles, as two score points would.
- **Tags.** `Tags.PARENT` (Tags.gd:4) gains inquire, survey, evaluate and wary → `recon`, as a parent tag that isn't shown. One
  "+1 to recon checks" then reaches all four. Perceptive's tags become [recon].
- **Folded:** `insight` is gone as a separate idea (Read the Room becomes recon +1). `spy` and `surveyor` become one stat,
  `recall` (internal; shown "recall ??"), tagged `place` or `force` the way recon is tagged `trap`.

### 2. Trickery rank (Perception.gd:569-665, Battle.doubt)

`Perception.trick_rank(t, viewer, b)` adds up:

- cha mod;
- the `trickery` stat, doubled per kind as now;
- Bio's temper grants (Bio.gd:67);
- clout with the viewer's side;
- Conspire's share;
- the psychopathic term.

It is **0 unless `t.fronts()` or it carries trickery**: a lie needs something to lie with, just as Command rank only matters
to someone giving orders.

One helper, `defeated(t, viewer)`, counts the defeaters: exposure, `ire`, suspicion, Memories and illusion dissonance.
`trickery()` and `_levels()` both call it.

What derives from it:

- **Deceived** = trick_rank >= recon_rank. This one test replaces `fronts_to()` and `conspires_with()`.
- **Conspire becomes a passive that adds to Trickery rank** toward allies in range. `candid()` stays: switched off, Conspire
  zeroes the rank toward allies.
- **`Battle.doubt()`** rolls d20 + Recon rank against d20 + Trickery rank. The persona-versus-trickery branch at :2834 goes.
- **Persona rank** (Battle.gd:7097) keeps opening the I-III tiers (what is claimed). Clout still extends it (Perception.gd:124).
- **Twist** (how far a lie spreads) keeps its formula, fed by the two ranks.

### 3. What the player sees

- **Own units:** the character sheet shows "Recon rank N" next to wisdom and "Trickery rank N" next to charisma. Their tips
  are the user's one-liners for those two stats, word for word. WordsTuning.gd:32 shows recon as "recon", not "awareness".
- **Others:** the hover card shows one row of 0-4 eye pips from `Read.net`, which is already computed. A "?" on the pips means
  doubted or deceived (Read.doubted and Read.trick). This is the single glanceable signal; the field-by-field appearing and
  disappearing stays as it is.
- **Under the hood**, never surfaced:
  - concealment kinds and nullify;
  - twist and lie distance (NATURES, dissonance);
  - suspicion stacks and Memories;
  - Judgement tiers, Prediction budgets and `information`;
  - embellish, brood, hp_doubt, detective, the Sycophant's skews.

  Glossary: add `recon_rank` and `trickery_rank`. The `recon` parent tag gets no term.

## Risks

- **Behaviour changes**:
  - **Wisdom now adds to recon net.** A wis-14 foe sees through two more levels of Hide or Disguise Self.
  - **Charisma now adds to a liar's trickery.**
  - **Allies doubt a front against Trickery rank instead of persona.** A cha-12 Personify III unit drops from 3 to 1.
  Each needs a balance pass. Card 1 lands the rank without moving any number (wis is gated behind
  `PerceptionTuning.wis_in_net`, off at first). Card 5 turns it on.
- **Seeded-test churn**: AI reads shift, so combat seeds move once at card 5.
  - Tests that name recon, trickery, persona, concealment or suspicion: 23, 22, 20, 31 and 23 files respectively, about 400
    lines. Most assert tiers, not numbers.
  - Expect changes in perception_test, persona_test, suspicion_test, illusion_test and judgement_test.
  - Re-baseline `soak` in one commit.
- **Save compatibility**: low.
  - Save.gd stores no perception state, and suspicion and memories are per battle.
  - Effect stat strings stay, apart from the spy/surveyor merge, which touches 2 .tres files through mechanic.py. Keep `spy`
    and `surveyor` as aliases in Memories for one wave.
- **Cost**: two more stat reads per Perception.unit(). They are held per stretch, so this is cheaper than today's scattered
  `mod()` calls. The w76 perf builder's dirty set, if it lands, should cover both ranks.

## Build plan (one builder each, in this order)

1. **w76-recon-rank** (M, ~150 lines; 6 tests updated, 1 new)
   - Files: Perception.gd (:65-213, :300-420, :592-612), Unit.gd:2773, Battle.gd (the wisdom gates at :2836, :2933, :3010,
     :3121, :3461, :6212), Mirage.gd glance, Tags.gd PARENT, a new PerceptionTuning, Skills/perceptive.tres.
   - Behaviour-neutral, with `wis_in_net` off.
   - Mutation test: the rank ignores `recon` → fail.
2. **w76-trickery-rank** (M, ~150 lines), after card 1 merges
   - Files: Perception.gd (:569-665 trickery/_levels/`defeated()`), Perception.gd:300-330 (fronts_to/conspires),
     Battle.gd:2831-2845 doubt, Unit.gd:2767 candid.
   - Mutation test: drop cha mod → fail.
3. **w76-fold-stats** (S); can run alongside card 2
   - Files: Memories.gd:108-128, Effect.gd (:27 doc and :294 enum), Skills/read_the_room, spy and surveyor via
     `mechanic.py`/`skill.py`, Glossary.gd.
4. **w76-perception-signal** (M), after card 2
   - Files: HUD.gd card pips (grep `known_name`, ~:4811), CharacterSheet.gd, WordsTuning.gd:32, Glossary.gd,
     docs/help/character.md and persona.md, then `Util/help.py gen`.
5. **w76-perception-balance** (S-M), last
   - Turn `wis_in_net` on. Run the big sims (10 rangers vs 10 hiders; 6 liars vs 6 wise), tune Hide's and Disguise Self's
     per-rank amounts in Tuning/ and Skills, and re-baseline `soak`.

## Needs the user (footnote, not a blocker)

- **Rank names:** "Recon rank" and "Trickery rank" come from the user's own words. Fallbacks if they read badly in play:
  "Awareness ??" and "Guile ??".
- **`recall ??`**: the merged spy/surveyor stat (internal).
- **The eye pips:** no word on purpose. If one is wanted, "Clarity ??".
- **Lore and flavour:** none touched.

## Stamp (host, 2026-12-21)
Approved under the user's standing permission (`docs/agents/answers-2026-12-21.md`), all five cards in the order above.
- **Names:** "Recon rank" and "Trickery rank" are the user's own words. Fallbacks are held back unless play shows a need.
- **Cards 1 and 3** launch now. Cards 2, 4 and 5 follow as each lands.
- **Card 5 changes play:** wisdom joins the recon net, and charisma joins the liar's rank. The user hears of it as a one-line footnote.
