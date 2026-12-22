# The user's answers to the 2026-12-17 decision sheet, 2026-12-21 (verbatim)

The sheet is `docs/agents/sheet-2026-12-17.md` (D1 to D7, each with a default). Jackson answered in the Duet main chat on 2026-12-21 at 04:14 UTC:

```
defaults honestly look pretty solid
d5
zombies etc: give them a dazed perm dazed effect / trait indicating a weak connection to their undead mortal coil that an experienced summoner / quality item may mitigate or remove. this effect is a primary balance to the numbers of monsters that can be summoned, they often have to decide between moving or making meaningful attacks due to ap restriction and str / dex penalties.

dark druids / rangers may summon an undead beast/humanoid companion that does not have this effect.

F271: most units just see Wolf or Dire Wolf
wise / animal savvy units may differentiate by hunting role if it has one “flanker, initiation etc” or (faux fantasy?) scientific name if they’re book smart

dumb units on a failed read (blur reads) may designate large / strong wolves “Alpha” and mistake them for leaders, when this happens they’ll overestimate them and underestimate the others

d6 I do want units to surrender / flee if there’s no hope and they have the wherewithal / individuality to lay down their arms. Such units are recognized as neutral by at least passingly perceptive units.

Units with weak wisdom may still realize a unit has lost the will to fight, but may also mistakenly take a tactical retreat as surrender. if a chain of communication is how a leader is percieving combat: not a good idea to put dense (wis) units in the front and trust their judgement.

Units with high charisma associate a unit’s face with information gathered this way (it’ll show next to an enemies health bar like an effect)

units with high charisma **and** high int will predict accuracy of an ally’s claims. 

ill finish older open items later but envoy fight should be pretty long as a test of endurance builds, exhaustion mechanics etc.

library: plan and save builds. when upgraded run configurable battle simulations with saved builds against collected bestiary entries

thin impl of bestiary for now

use standard skill ui with color shifted / brightness adjusted display (more bookish / library-like: older and dustier)
```

## Outcome per decision (Duet's reading; the defaults stand wherever he gave no answer)

- **D1, cast rework (F281, F282, F283): defaults.** Start it in the order A → C → B. F282: yes to the one "skill tweak" field, and to deleting one-skill fields and Effect stats as each folds, each guarded by the soak digest. F283 already has his own answer in `follow-up.md` ("cast resolution should not cause frame hangs ideally: it should be under 0.25 seconds…"); that answer stands, and stage C is how it gets met. If a cast still runs long, the clock keeps running and the slow frame isn't charged.
- **D2, who sees a skill's numbers (F284): default, the host reading**, as built in wave 70. F285 was answered by the user on 2026-12-20 and is unaffected.
- **D3, Strike Team: done.** On 2026-12-22 the cloud session pushed its five branches as `claude/strike-team`, `claude/tests-restore-tuning`, `claude/item-art-pass-2`, `claude/foliage-tile-art` and `claude/util-tools-cleanup`, with the Strike Team readings as built. They sit on older main commits; `claude/strike-team` touches `pack_hunt.gd`, `Trees/general_martial.tres` and `Util/skill.py`.
- **D4, the 12-17 animation calls: default.** Keep them all, with the downed kneels 1–2 px lower.
- **D5, Supply plumbing: the seven rules stand as defaults.** His "d5" text is about summoned undead, so it is read as new direction rather than a change to the Supply rules: summoned undead (zombies etc.) carry a permanent Dazed trait, the main balance on summon counts, which an experienced summoner or a quality item can lessen or remove; dark druid and ranger undead companions don't have it. If he meant it to replace a Supply rule, his word overrides this reading.
- **D6, older items:**
  - **Wolf names (F270, F271):** most units see "Wolf" or "Dire Wolf". Wise or animal-savvy units may read a hunting role ("flanker", "initiation"); book-smart units a scientific-style name. A dumb unit on a failed (blur) read may call a big wolf "Alpha", overrating it as a leader and underrating the others. This replaces "Alpha Wolf ??" and "Wolf Pup ??".
  - **Concede or flee (F272): yes**, overriding "not now". Hopeless units with the wherewithal and individuality surrender or flee and read as neutral to at least passingly perceptive units. Low-wis units may mistake a tactical retreat for surrender (so a leader relying on a chain of reports from dense units gets bad reads). High-cha units pin what they learned this way next to that enemy's health bar, like an effect. High cha and high int together predict how accurate an ally's claims are.
  - **Envoy fight length (F274):** the fight should be long, as a test of endurance builds and exhaustion.
  - **F271's Primed name, F273 Try again, F262 export templates:** he'll finish these later; defaults hold in the meantime.
  - **Library (F286): go.** Plan and save builds; once upgraded, run configurable battle simulations with saved builds against collected bestiary entries. A thin bestiary for now. It uses the standard skill UI, colour-shifted and dimmed to look older and dustier.
- **D7, the direction system: default, adopt.** `docs/direction/` and `.claude/skills/build-from-brief/` land with this PR, and the host applies the nightly's tuning proposals inside each setting's safe band, logging them.
