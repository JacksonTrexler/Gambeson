# Pray at rank I: a blessing per god (w85-pray-rank-one)

## 1. The user's words
Brief from the Mac host session, no user words: *"Rank-I prayers (build-from-brief): gods whose prayer does nothing at level 1 get a
rank-I effect; Gods/ and Skills/ only"*. Queue card `w85-pray-rank-one` (?850): "Eros, Sol, Vetruvis and Drael have nothing to act on near a
level 1 caster ... Needs nothing from the user unless it changes a god's identity."

## 2. One line
Prays to its god, blessing nearby allies with a status of its domain (Garbulon: unnerving nearby foes).

## 3. Pillar fit
- Synergy: the blessings are existing Effect stats every rule already reads (`regen`, `damage`, `defense`, `move_ap`, `fret`); Garbulon's is
  the existing Unnerved ?? (Phantom Pain's), so it feeds Torment and Catharsis like any unease.
- Useful somewhere: a level 1 Cleric or Paladin's Pray now always lands something (itself at least); bunched parties gain most; at higher
  ranks reach and strength grow with the god's own prayer.
- Readable without reading: a status icon on each blessed unit.
- Minutiae: amounts sit in the status; the summary names the god's blessing.

## 4. Building blocks
| Part | Block | New? |
|---|---|---|
| verb | `Behaviours/blessing.gd`: a god-gated aura (aura.gd's afflict loop), settings `god`, `effect`, `on_foes`, `turns`, `bless_worth` | new behaviour |
| effects | inline Effects on Pray (regen, damage, defense, move_ap); `Effects/unnerved.tres` | no new stat or status |
| reach | Pray's `radius_per_rank` (rank range) | no |
| cost | Pray's own, hand-set, unchanged | no |

## 5. Knobs (Tier 0)
| Knob | Start | Where | Why |
|---|---|---|---|
| Eros regen | 0.05 a rank | Pray, Effect_eros | Intervention, Rejuvinate 0.05 |
| Sol damage | 0.1 a rank | Pray, Effect_sol | Frenzy, Inner Fire 0.1 |
| Vetruvis defense | 1 a rank | Pray, Effect_vetruvis | Mage Armor 1 |
| Drael move_ap | 1 a rank | Pray, Effect_drael | Aethendine 1 |
| turns | 1 | blessing.gd | Flamedance 1 |
| bless_worth | 1.0 a unit (x rank for per-rank) | blessing.gd | a +1 Defense or 5% regen turn is worth less than a blow; alone at rank I it doesn't pay Pray's 4, so the AI prays when its side is bunched or the god's own prayer has something |

## 6. Readings and taste
See Calls.

## 7. Asks
- none

## 8. Where it sits
On Pray (every god tree that has it, and the Paladin's). Max rank as Pray.

## 9. Tests
- `gods_test.test_blessing_rank_one`: each of the four gods at rank I: on itself and the ally beside it for 1 turn, not the foe; an ally 2 off gets nothing.
- `gods_test.test_blessing_by_god`: Garbulon's on the foe beside it only; Ramut's worshipper gets none; foresee counts the foe; descriptions by worshipper.
- `gods_test.test_drael` adjusted: "the buff stays" now checks the luck buff by identity (Drael's own blessing is on the ally too).
- Not run: no Godot in the cloud session; nothing was mutation-checked here.

## 10. Quality bars
- [x] scales (rank range reach, per-rank amounts) - [x] interacts (existing stats; unease) - [x] priced (Pray's hand price, logged)
- [x] numbers are settings - [x] describes from data - [x] AI (foresee) - [x] visible (status icons) - [x] no core file names it

## Calls
- [T1] The brief's "Gods/ and Skills/ only" can't hold for the verb: `ContentCheck.check_behaviours` refuses a skill behaviour outside
  `res://Behaviours/` ("foreign behaviour") and CLAUDE.md puts new verbs there. So one new file, `Behaviours/blessing.gd`; no Scripts/ or
  owned file touched (Battle.gd's `pray()` is in forges section 7, so the blessing sits beside it on the skill, not in it).
- [T1] *A blessing adds to the god's prayer at every rank, not only when the prayer has nothing to act on* -- alt: gate on
  `Battle.pray_worth() == 0`, a line in `apply()`.
- [T1] Reach is rank range (as aura.gd), strength rank impact -- alt: impact for both, as `Battle.pray()`.
- [T1] Garbulon included: its prayer did nothing at any rank (no `pray()` branch); Unnerved goes on foes with no save, as Vetruvis's
  earthwork and Luun's darkness need none -- alt: drop its blessing (one sub-resource).
- [T1] `on_foes` is a setting, not read off `Effect.helps()`: `fret` isn't in `Effect.HARMFUL`, so Unnerved reads as a help.
- [T1] Urlo, Luun and Ramut get no blessing: their prayers act at rank I (Urlo its own items, Luun its darkness, Ramut the Ire).
- [T1] A worshipper's skill page shows only its god's blessing; the bare skill page lists all five, as Pray's own lines list every god.
- [T2][taste] status names "Cherished ??" (Eros), "Kindled ??" (Sol), "Grounded ??" (Vetruvis), "Buoyed ??" (Drael).
- [T2][taste] the four domain picks: Eros love/healing -> regen; Sol light/fire -> damage; Vetruvis earth -> Defense; Drael water/air -> move AP.
- [T0] 6 knobs (section 5).
- [T1] Pray's hand price kept; `impact()` is `&""` so SkillTerms reads Pray as before.
