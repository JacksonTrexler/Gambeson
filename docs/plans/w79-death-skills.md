# w79-death-skills: Glare, Dread, Grave Sight ??

Card w-death-skills (`docs/queue.md`). Sources: `docs/agents/answers-2026-12-22.md` (verbatim: "skill that make a unit convinced they will die",
"skill that makes unit death predictions much more accurate based on rank, in rank range decaying", "dread as skill and namesake stacking effect,
like anxiety", the 12-21 glare lines, the 12-22 armor "Dampens" lines), F288, `docs/plans/w79-risk-death.md`.
Baseline: 15426 checks, 0 failed (1460 tests). Final: 15452 checks, 0 failed (1466 tests). All 10 mutations caught (`S/w79d-mut.sh`).

## One line each (gists)
- Dread: "Glares at a nearby enemy, stacking dread."
- Grave Sight ??: "Reads nearby allies' deaths truly."

## As built
- **Glare** (tag `glare`, the user's word, kind check, Glossary; `Scripts/Glare.gd`): `carries()` (skill or modifier tags), `may_dodge()`
  (`Perception.noticed` and `reacts()`), `save_stat()` (a declared SkillCheck's `against`, else `glare_save_stat`), `armor()` (sturdy part),
  `impact()` (DC + Dampens cut, keyed blur: pure), `resolve()` (dodge -> save -> blurry con: `{share, dodged, saved, dc, cut}`), `share()`, `odds()`
  (forecast: [past dodge and save, mean share, chance any builds]). `Battle._cast()`: one block after the drag/engulf checks; a glare skips the skill check
  and the attack roll; share 0 is a miss (`_miss`, `_caught`); else `strength *= share` (effects' scale) and `acts.bag.glare`.
  `Battle.hit_chance()`: a glare's chance is `Glare.odds()[0]`.
- **Dampens** (the user's term, Glossary): armor above the impact DC cuts it by `gap x Prediction.blur(t, dampen_share, key)`, at most `dampen_most`.
- **Dread** (`Skills/dread.tres`, the user's name: `ai` dropped, tag glare, range 2 + rank, rolls off, "moderate ap, low cost"):
  `Behaviours/dread.gd` stacks `dread_per_rank x rank impact x strength` (luck-rounded) of the **Dread** status (`Effects/dread.tres`,
  `mechanic.py effect --human`: foreboding 0.1 x stacks, so `CertainDeath.bias` reads it). The caster takes `dread_gain` unease (`aim()`).
  `foresee()`: stacks x `dread_worth`, + `dread_convinced_worth` if it would convince; caster unease and a tipped panic at its Valuation price.
- **CertainDeath**: `dread()`, `add_dread()` (cap, hold, `fades`: a stack a turn), `dread_at()` (wis mod + `dread_over`, floor `dread_floor`),
  `convinced(u, sharp)`, `sight(u)`; `believes()` is now an instance method (needs the battle for sight): convinced -> believes anything;
  `believed(..., sharp)` cuts error and bias by sharp. `stay_fatal()` drops its loss > 0 guard; `_dares_walk()` checks a no-loss walk only
  for a unit with Dread. HUD walk forecast uses `battle.death.believes`.
- **Grave Sight ??** (`Skills/grave_sight.tres`, passive, Mortis Arcalís after Grave Aura, max V): Effect stat `death_sight` = rank (reach in
  tiles). `sight(u)` = best ally (self too, awake) within reach: `sight_per_rank x (reach + 1 - distance)`, max `sight_most`.
- Knobs: `RiskTuning` groups Glare, Dread, Grave Sight. Words: `death_sight`, `foreboding` phrases; Effect descriptions for both.
  Help: `docs/help/board.md` (Certain Death line), `Util/help.py gen`. Priest bio updated.

## Calls
- [T1] Glare lives in Battle._cast as one generic block (any skill tagged glare, a modifier's too), not in Dread's behaviour: later gaze skills
  are data. -- alt: a behaviour-only glare.
- [T1] Its share scales the cast's `strength` (the same lever `decays` uses), so a data-only glare's effects land scaled. Damage tiers aren't scaled.
- [T1] The mental save's stat knob = the skill's SkillCheck `against` if it declares one, else `glare_save_stat` (wisdom): no new Skill field.
- [T1] "Noticed" = `Perception.noticed` (only `subtle` skills can go unnoticed) and the target can react (Jammed can't dodge). Dodge is all or none.
- [T1] "Armor" for Dampens = armor Defense less its dex part (`dampen_sturdy_only`): sturdiness, not nimbleness. "Blurred" = the target's own
  Prediction spread on `dampen_share`, keyed (caster, target, skill, round): forecast and roll agree.
- [T1] Host review fix (the user: "units are expected to not quite make it even with sturdy armor"): the impact check is a **flat** DC
  (`glare_impact_dc` 12, rank-independent; rank grows the stacks), with a **wide** blurry band (`glare_blur` 0.75 of the DC: `Check.blur()`'s new
  optional band), so armor can Dampen it at every rank and a clean pass (nothing builds, a miss) is uncommon. The impossible rung scaled with
  rank made rank I easy (DC 10) and armor irrelevant from rank III (DC 18 over any real armor). `Check.blur` gained an optional band share.
  Numbers (villager con +1, past the save; rank I and III identical): unarmored 0.52 mean share, 0.95 builds; Bulwark (sturdy 20) 0.33, 0.75.
  Real armor (gambeson 10, half plate 12, brigandine 14 sturdy) is near the DC: brigandine Dampens 2 at most.
- [T1] Dread's old self-anxiety folds in as a flat `dread_gain` unease on each cast, landing or not: keeps Garbulon's Torment/Catharsis loop and the
  AI's pricing. No longer per rank (would panic a Dark-tree caster in two casts).
- [T1] Convinced (stacks x (1 - sight) > wis mod + 2, at least 3) = believes any action and staying fatal: HP-bar skull with no harm, and every walk
  asks the wis check (once per walk key a turn). Casts have no gate (as before). The skill-use forecast shows no skull without a walk.
- [T1] Dread stacks decay like a `fades` status: held `dread_hold` turn, then a stack a turn. -- alt: anxiety's per-side-turn calm.
- [T1] Grave Sight ?? helps its own side only (Self-evaluation's shape), itself included; sight cuts belief error, bias and Dread's push.
- [T2][taste] Grave Sight ?? on Mortis Arcalís (death magic), after Grave Aura; tags magical, wis. Name with ??, unique; "Memento Mori" not used.
- [T2][taste] Dread range 2 + rank (a gaze is close work); cost "moderate ap, low cost".
- [T1] AI: no new AI code; Dread scores through `hit_chance` (Glare.odds) and `foresee` worth. Its calm-turn self-readying via `_radiate` is gone
  (Dread needs a target).
- [T0] glare_dodge unfair, glare_save unfair, glare_save_stat wisdom, glare_impact_dc 12, glare_blur 0.75, dampen_share 1.0, dampen_most 4, dampen_sturdy_only 1;
  dread_per_rank 2, dread_cap 12, dread_hold 1, dread_over 2, dread_floor 3, dread_worth 1.5, dread_convinced_worth 6, foreboding 0.1/stack;
  sight_per_rank 0.25, sight_most 0.9; dread_gain 1 (flat). Not sim-tuned.
- [T1] Names: tag `glare`, terms Glare, Dampens, Dread (the user's, no ??); stat `death_sight` (no shown name); skill "Grave Sight ??" -- for the todo docs.

## Tests (mutation spot-checks, S/w79d-mut.sh)
- glare_test.test_no_armor_roll (a rolling copy): `and not glares` off the attack roll -> 2 fail.
- glare_test.test_dodge_only_if_noticed: `may_dodge` without `noticed` -> fails.
- glare_test.test_save_gates_buildup: save's early return removed -> fails.
- glare_test.test_dampens: gap guard removed -> 3 fail; dex part counted -> 1 fails.
- glare_test.test_sturdy_falls_short (table: rank I/III, bare vs Bulwark): rank-scaled impossible DC -> 2 fail; Dampens uncapped -> 2 fail.
- risk_death_test.test_dread_convinces: `convinced` false -> 2 fail.
- risk_death_test.test_sight_sharpens: `sight` 0 -> 3 fail; bias not cut -> 1 fails.
- Updated to the new rule: dread_test (panic rest-lock casts at a foe; caster unease flat; Valuation via foresee on a foe, not `_radiate`;
  priest log), doom_test.test_calm_radiate (Dread no longer self-readies).

## Undone
No hit-chance view of the expected buildup in the HUD beyond
  the chance. A glare carried by a modifier on a skill with tiers: damage unscaled. No icon art for Dread status beyond defaults.
