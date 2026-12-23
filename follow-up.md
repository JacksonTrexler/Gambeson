# Follow-up worksheet (2026-11-23)

> From 2026-12-21, open asks live on decision sheets (`docs/agents/sheet-<date>.md`, `docs/direction/autonomy.md`); items here without a Tier 3 tag are kept as built.

Answer inline after each `Answer:` (a word is enough: "ok" takes the best guess; "skip" leaves it as built), then say **continue**. Where you leave one blank, the best guess is what gets built and recorded as a numbered call. Ids: `?NNN` is an existing question in `todo.md` (detail in `docs/todo/*.md`, `docs/plans/*.md`); `F1` to `F30` are new, from your 2026-11-23c answers (`docs/agents/answers-2026-11-23c.md`, wave 18). Already answered and left out: ?278 (clean up leaks), ?279 (camera, now wave 18), ?276's old form, delete the merged branches, the Nexus void and generators (now F-items), ?255, ?256, ?216, ?218, ?220, ?222, ?223, ?214. Everything still open in `todo.md` that nothing waits on is batched under "Standing calls" in each group: "ok" keeps it as built.

Blocking order inside each group: first items hold up the most wave 18 cards (A hscroll, B camera, C leaks, D nexus, E starmen, F fog, G flex, H jester, I monster, J theseus).

---

## 1. Items and dungeons (wave 18 D, E)

**F1. Pane and tile: which is which, and what does "x" and "base power" count?** Your rule: `pane * base power, tile * x, (Gen), tile * x, pane * base power`, rows and columns alike, diagonals panes, "the generators should basically be in a wired circuit". Two readings: (a) a run of that many cells; (b) a weight. Your 2026-11-23b spec had startiles forming the grid round each generator and starpanes filling the gaps, which puts tiles beside the Gen (the wire) and panes outside, and that matches the rule as written.
Best guess: as written. Along a row or column from a Gen: `x` startiles, then panes up to the next Gen's tiles; `x` = 2, "pane * base power" = a run of 2 panes (base power = a constant, not a unit's reserve); diagonals always panes. Record the reading in `docs/plans/w18-nexus.md`.
Ref: `Scripts/AstralNexus.gd:9-14,53-70` (now `REACH` 4 square, `BROKEN` 0.25, `VOIDED` 0.15, startile on every even offset); tiles `Terrain/startile.tres`, `starpane.tres`, `cracked_startile.tres`, `starpower_generator.tres` (`passes`, `source`).
Answer: **x is radiating power from sources. signal decays by "1" each discrete tile away (diagonals count for two, one horizontal, one vertical). These signals interact with powered effect tiles, as well as with starpanes and startiles to create latticies / surfaces in the astral. every 20% power produces 1 tile of signal traveling along generators and wiring, which is needed for star flooring to exist, build out, and maintain itself.
If I recall: Starpanels carry power current and emit signal, generators collect and distribute power to nearby tiles and units, and Startiles are somewhat fragile but otherwise reliable flooring that self-regenerate when powered.
New tile type: Stardust: linger after startiles are broken. If powered they'll eventually regenerate into a startile. It takes y turns, with y being the signal distance from the nearest power source.

give generators in nexus / starnests rank 5, and starpanels rank 1: starpanels create and maintain walkways with generator power. generators have larger platforms they exist on.

Wizard, astral mage t3: Starpower: Mana is Power: now called Starpower. It regenerates like Power and can be used like Power **only for power exclusive skills**: cannot be used as energy. +Rank Starpower. `Starpower` is greenish teal
Wizard, mage: Mana Resonance: Unit energy is now mana. Abilities that use energy consume AP instead. Exhaustion penalty, base + base* (1/rank)
*icon is blue star with yellow circle behind*

Astral skills for Wizards, Mages, Sorcerers, adventurers.
these require Power
t1: Startile: place a startile within rank range. Seals 1 power until tile is destroyed. It lasts for rank rounds unpowered.
t2: Starbridge: Connect two powered tiles with rank columns of Startile. Each tile seals 1 power.
t2: Starpanel: Place starpanels in a line, up to casting mod + rank tiles away. They each seal 1 power until destroyed.
t3: Starpower Geneerator: Startile but it's a starpower generator. It shares rank with skill. Seals 1 + 10% * rank power until destroyed.
t6: Starway: On a percieved Startile, create a pair of Starway tiles. When powered they have entrance effect: relocate unit to paired tile. Has mod stat total + rank range.


t7 Manifest Starchitecture. Cheap. Unit may configure and utilize Starchitect hotbar to create. `pillar`. Dismissing and returning to regular hotbar is free. Divide cost of first rank casts cost by rank, aside from power `seal` effects.

t9 Starnest: Creates rank generators, linked horizontally or vertically by starpanes, which support new startiles layered on top of existing tiles. (Use procedural generation rules for starnest setpieces). Seals 20% * rank power. can go negative as reserve debt.

`Negative Energy`: some skills and effects allow for negative energy gain past 0. In these circumstances the debt must be paid before new energy can be gained. There is a % energy gain penalty based on the overage (-100% of energy means 0.5 efficiency gains, -50% means 0.75 efficiency etc.)
Answered 2026-11-24: built in wave 22 as ?369 to ?378 (signal field and Stardust, Negative Energy and seal, Starpower and Mana Resonance, the Starbuilding tree, Manifest Starchitecture and Starnest); calls in F76+.
Follow-ups built 2026-11-24: ?379 to ?385 (HUD signal, Stardust arc, locked marker, mid-walk Starway, bridge fall, AI star terrain, mending from the field, bar fixes, screenshots in the scratchpad).
Follow-ups built 2026-11-24: ?386 to ?389 (HUD polish, the repeated-cast refusal explained as Exhaustion, reach across a Starway, the AI leaving a lapsing bridge).
Follow-ups built 2026-11-24: ?393 to ?399 (Wave 24: Ctrl to fall, the siphon check, the Nexus layout, fog ranks, tempers, group AI, Assault); open readings F103 to F111.
Follow-ups built 2026-11-29: ?400 to ?403 (Wave 25: Enmity, Starpower regen, Ambush base and Backstab, Snatch); open readings F112 to F115.
Follow-ups built 2026-11-29: ?404 to ?409 (Wave 25 second half: Pet, Field Training and the Dog, Wary, Hypervigilance and Paranoia, bonds, perceiving effects, Grievance); open readings F116 to F122.
Follow-ups built 2026-11-29: ?410 to ?414 (Wave 26: seeded fights, bond emotes, the AI casting Grievance and Paranoia, the Druid's pet, the Dog in Meadows); open readings F123 to F127.



**F2. "Live circuit" for Power Siphon.** Which tiles count as live?
Best guess: every startile connected to a generator by an unbroken run of startiles (4-neighbour; a cracked or missing startile cuts it); a generator's own tile is live; panes never are. A unit on a cut-off startile gets nothing.
Ref: `Scripts/AstralNexus.gd:102 _connect()`; `Terrain/starpower_generator.tres`.
Answer: **Yes unpowered starpanes / startiles do not confer energy transfer, 4-neighbour, but signal strength depends on rank of starpower generator / starpanel rank. a rank 1 powered tile confers power to tiles within 1 tile, rank 2 > two tiles etc.**
Answered 2026-11-24: already held (an unpowered pane or startile radiates nothing, rank n reaches n tiles); no change, covered by `astral_test.test_signal` (?394).

**F3. Power Siphon's numbers.** "Draining 5% health on turn end to gain 5% power, from each unit standing on the live circuit." 5% of max or current HP? Allies and the foe both? Can it kill? What is "power" for a unit with no Power reserve (Energy share)?
Best guess: 5% of max HP (at least 1), floor at 1 HP so it never kills; every unit on the circuit, either side; gains 5% of max Power if it has the reserve, else nothing (still drained: a trap, as built for pits). Runs in the owning side's turn-end, once per unit a turn.
Ref: new hook beside `Terrain.gd` tile effects; `?267` says generators are inert today; Power reserve in `Scenes/starman.tscn`.
Answer: **the generator gets 5% out of 100% (abstract). the units standing near a generator lose 5% of their max hp. Units standing on a star generator or starpanel *get* a small amount of energy, or a moderate amount of Power if they can regain power. Roll siphoning as medium con checks with tile rank as penalty**
Answered 2026-11-24: built as ?394: units near a generator lose 5% of max HP, units on a generator, pane or startile gain and skip the drain, siphoning is a medium Con check with the tile rank as penalty.

**F4. How much larger is "a little larger"?** Today 23 x 13 with 3 generators.
Best guess: 31 x 17, 5 generators sprinkled (not in a line), `START` on the left edge; 4 to 6 starmen as now.
Ref: `Scripts/AstralNexus.gd:9-11` (`WIDTH`, `HEIGHT`, `GENERATORS`), `Scenes/astral_nexus_play.tscn`.
Answer: **2-3 generators, there should be plenty of pockets of empty space. also include a few bridges only composed of startiles, 2 wide, panel rank *2 in length connected to panels on either side. Scale generator ranks, panel ranks, map size, and number of starmen spawned with difficulty.
Answered 2026-11-24: built as ?395: 2-3 generators, empty pockets, a few 2-wide startile bridges 2 x pane rank long, ranks, map size and starmen scaled by difficulty.

**F5. Astral void is impassable, but a pit you can jump.** Does a unit that jumps onto a void tile fall, or only across it? Do flyers and floaters stay up on it? Do hostile NPCs with no Jump treat it as a wall for pathing?
Best guess: a jump must land on non-void; "floating or flying" (a `float` / `flight` tag) ignore it; void is a wall in `AI` paths and the Path overlay (enter cost 99 today stays as the "impassable" for walkers, ?267).
Ref: `Terrain/astral_void.tres`; grep found no `jump` code in `Scripts/Unit.gd` or `Battle.gd`, so Jump is new, build on the push / teleport movement.
Answer: *units can't try to fall by default (ctrl click when targeting landing?)**
Answered 2026-11-24: built as ?393: a landing on void needs Ctrl; the AI never falls on purpose.

**F6. Same tiles as the astral envoy encounter.** Reuse the envoy's tile resources (`Scenes/astral_envoy.tscn`) in the Nexus. Does the envoy fight pick up the generators and Power Siphon too, or only share art?
Best guess: share the resources only; the envoy encounter stays as it is (its tuning is ?29).
Ref: `Scenes/astral_envoy.tscn`, `Dungeons/astral_nexus.tres`.
Answer: **they're the same tile resources yes. different ranks maybe / instances of course**
Answered 2026-11-24: built as ?395 (the Nexus shares the envoy tile resources, ranks set per instance).

**?267 (rest). Power Star.** Win reward at 15% a rank, charge lost on save, starmen on the unaligned faction. Still right now that the starmen are Vindictive towards hostile astral creatures (F8)?
Best guess: keep; the Envoy and Princess stay on a hostile faction, starmen "unaligned" so Vindictive has someone to hunt; no loot change.
Ref: `Dungeons/astral_nexus.tres`, `Items/power_star.tres`, `docs/plans/w16-nexus.md`.
Answer: **the starmen are vindicitve primarily so they attack envoy princesses on sight in and out of the encounter. for starnests there's a very rare chance a neutral princess shows up alongside a signficiantly increased number of starmen.**

**Princesses have vindictive against unallied astral creatures: they'll go out of their way to attack starmen and defectors, even if that means engaging on a neutral unit**

Answered 2026-11-24: built as ?395 (the rare neutral Starnest princess) and ?397 (Princess grudges, Starmen already hostile to her).

**Standing calls (items):** ?118 item rank-up and the Habergeon sources; ?212 Send Off's ward on a foe sent away; ?213 `Unit.pack`, `POINT`, `DELAY`, Astral Princess loot (`Loot/astral_princess.tres`); ?228 free lends, Hollow Bones' flight and defense, the plain lend free for Broadsword, Hobnail Boots; ?249 are all item icons committed. Best guess: keep all as built, say so below.
Answer: **keep for now**

---

## 2. AI and behaviours (wave 18 E, F)

**F7. Fog radius in tiles (blocks F).** "Units can only see others within full wis range; tiles outside are in the fog of war." Sight already exists: a unit's reading range is its wisdom total in tiles, shared by its side, with appearances only inside half of it. So is the fog the full range, per unit or per side, and is it the same number?
Best guess: reuse the existing number (wisdom total, one tile per point, the full ring, not the half); the fog is the union over the player's side (any ally sees), drawn dimmed over unseen tiles, terrain remembered once seen, units there hidden; the AI uses the same `in_range`, so no new cost.
Ref: `Scripts/Battle.gd:219` (`sight`), `:4973 in_range()`, `:4719 beyond_sight()`, `Scripts/Perception.gd:492 _range()`.
Answer: **give the fog ranks. fog divides sight range for units inside by 1 + rank.**
Answered 2026-11-24: built as ?396: fog ranks 0 to 5, sight divided by 1 + rank for a unit inside.

**F8. Vindictive (starmen) against the existing vindictive temper (blocks E).** The temper exists: `Bio.BEHAVIOURS` vindictive "goes after whoever hurt it or its own", grudges by name, class, race or tag (`Unit.wrongs`, `AI._grudge`). Your starmen Vindictive: "singlemindedly prioritize hostile astral creatures in combat if not otherwise aggressed". One rule or two?
Best guess: one rule. A starman's Bio carries `behaviour = vindictive` with `grudges = ["astral"]` (a tag), so it starts with a standing grudge on any hostile unit tagged astral; being struck by anyone else adds that attacker's side (existing weights, 2 a blow, cap 3) and "otherwise aggressed" = the new grudge outweighs the standing one.
Ref: `Scripts/Bio.gd:9,18,39`, `Scripts/AI.gd:846 _grudge()`, `Scripts/Unit.gd:170 wrongs`, `docs/plans/w16-tempers.md`.
Answer: *details not super important at present, but yes a vindictive unit with a grudge has a preset list of tags used to direct aggro against units. vindictive units are still vindictive though, they'll prioritize whichever units engage with them as well.*
Answered 2026-11-24: kept as one rule; built with ?397 (Princess grudges, grudges skip friendly factions).

**F9. Flippant: what is "a significant amount of damage"?** Skirts evasively or aimlessly until punished.
Best guess: 25% of max HP lost in one fight (any source), then it switches to `aggressive` for the rest of the fight; aimless = a random walk to tiles out of foes' reach, cheap (no scoring), so the turn budget is untouched.
Ref: `Scripts/Bio.gd:18`, a new branch in `Scripts/AI.gd` beside `_recover` / `_escape`.
Answer: **we should have this added to the table in some way, but yeah about 15%-20% should be enough for evasive units to swap to an aggressive confrontation style**
Answered 2026-11-24: built as ?397: flippant at 18% of max HP, in the Guide table.

**F10. Power Hungry.** Moves beside the target with the most Power (else Energy, else other reserves) and transfers energy, also from neutrals. Does that count as a hostile act (neutrals turn hostile)? Which skill does it use?
Best guess: not hostile (neutrals stay neutral), uses the existing Energy Transfer (`Skills/energy_transfer.tres`, `Behaviours/energy_transfer.gd`) as its only skill, "high" = largest share of its max, it won't drain below 25% of the target's.
Ref: `Behaviours/energy_transfer.gd`, `Behaviours/energize.gd` (named, not defined), `Scripts/AI.gd` `_strike`.
Answer: **this is "harassment" not hostile per se but certainly not friendly. Units that are either confident in their ability to succeed in combat against them (higher BST + wis, not deterred by int check on simulating), or unable to percieve the danger / hold their hand (low wis and/or low cha / inability to size up an opponent well and moderate their own behavior). Basically theft with these unit stealing energy: not often worth dying over**
Answered 2026-11-24: built as ?397: the "dares" gate (oblivious, or confident by BST + wis), still non-hostile.

**?270. Ramut's Ire: does it need a cost? (still unanswered).** Built with none, on its holder, tier 2 after Pray.
Best guess: no cost (it is a reaction to being wronged and "lands on its holder"); keep tier 2.
Ref: `Skills/ramuts_ire.tres`, `Trees/ramut.tres:7-11`, `docs/plans/w16-ire.md`.
Answer: **very cheap not free, easy to exhaust, extreme exhaust impact (can basically only be used once per turn)**
Answered 2026-11-24: built as ?397: Ramut's Ire at 1 AP and 1 Energy with the new `exhausting` tag (one use counts 4).

**?257, ?243, ?260, ?266. The AI's time budgets.** Unit turn 200 ms, a side's end_turn 1000 ms on the target (M3 x 4); the 30-a-side stare p95 ~950 to 2050 ms with a ~5% margin. Acceptable, or keep cutting?
Best guess: acceptable ("raise the budget provided players don't actually spend time waiting"); no more cuts unless a swarm gets slow. Optional micro-cuts stay unbuilt: `end_turn` stat reads, a path round a unit's own column (?266), Opportunist on `_recover` / `_escape` / `_hunt` (?263), `Battle._enter` (?265).
Ref: `Tests/sims/busy_fight.gd:25-26`, `docs/plans/w13-aifast.md`.
Answer: **that's fine frankly the turns are going sort of fast right now, good problem to have. like units should probably act and descisionmake as a group when possible: a group of soldiers or monster hunters would decide to path to and attack the same monster. in addition to the moves being made almost simultaniously they could attack in a quick sequence too in many cases: they're a unit after all. might be fun to allowed skilled leaders on allied sides / as a player coordinate group attacks: effects that only retain for a single assault could be shared among allies**
Answered 2026-11-24: budgets kept; group decisions built as ?398 (kin share one target and act back to back).

**t3 specialist leadership tree skill: Assault: select rank + 1 allies, then select a target. Units will attempt to use movement and their leftmost attack skill on up to rank selected targets, attacking the target closest to them. Attack order is determined by selection order. If no valid tile is available, units occupying needed spaces may attempt a medium wisdom + dex hybrid check**

**details of implementation are up to you for now**

Answered 2026-11-24: Assault built as ?399 (`Skills/assault.tres`, `AI.assault`, the `assault` tag).

**?271, ?272. Tempers and herds, as built.** "Grudge" pop-up shares the Grudge skill's name; weight 2 a blow cap 3; flirty cut cha 14; `SIGN_HOLD` 0.3 s; "skilled leader" = tag `leader` or cha 14 (no unit has the tag, no Glossary entry); herd size 3, `COHESION` 3 tiles, herd members in a fight take full turns; no test for the soft strike.
Best guess: keep; add a `leader` Glossary tag and one soft-strike test when next in the file.
Ref: `Scripts/AI.gd:87`, `Scripts/HUD.gd:2181`, `Scripts/Command.gd:63`, `Scripts/Battle.gd:1873 first_time()`.
Answer: **I like "herds" and "tempers", yeah we should be careful of that good catch, rename skill "Grudge" to "Enmity"**
Answered 2026-11-29: built as ?400 (skill Grudge renamed Enmity; the pop-up and `vindictive` keep the word).
**spin up a fast / 20/80 bond system. these bonds should be somewhat invisible / subtly indicated and developed through the games progression / as a means of discovering things about units and characters in a fun way. skilled leaders foment and start out with bonds. Give Alabaster and Icor bonds with any units properly associated with their faction (has faction tag "Lancin" or "Nemes"). Taking down units, fighting, and assisting units builds bonds with whoever their partners are (need not be next too eachother, but fighting side by side also builds bond). Bonds are built somewhat slowly, not as slowly as one might think though.  a lot can happen over the course of a fight. taking out a foe with a much higher BST or saving a units life is huge. use / expand table for converting adjectives into numeric modifiers, (much higher might be *2.5 or *3. Units add their bond with another unit / their commanding leader when coordinating with one another: two seasoned fighting partners rarely get in eachother's way. It works the other way too. two units with negative bond (when clocked on a wis check) will not synergize well.**
Answered 2026-11-29: built as ?407 (Bonds.gd, Difficulty.COMPARE, `lancin` and `nemes`, the command bonus); calls in F120.
**mid t warlock, dark mage priest, wizard skill: Grievance: select a unit, or up to rank units. selected singular unit temporarily loses bond with their teammates (scale on rank). for multiple selected units lose bond temporarily with one another (additional units dilute effect, strongest for a pair). Can be partially or fully resisted (`blurry`, close failures (within 33%) apply partial effect based on overage. Near misses (within 33% apply parital effect based on gap)), imposes difficult wis check opposed by caster's cha. This effect is only visible to units passing an easy hybrid wis/cha check, otherwise it just appears that units aren't synergizing well (X seems uninterested, X and Y aren't getting along) skill pop-ups in this case just show as mad faces / frustration emotes**
Answered 2026-11-29: built as ?409 (Grievance, `blurry`, `subtle`, Elmon and Shadow trees); calls in F122.

**when units aren't capable of understanding the impact of effects on units (often int, sometimes cha) but *are* capapble of percieving it (wis, decent stat for stats impacted or utilized), they don't see the skill pop-up but will still see things like health/resource updates, a unit becoming *sick*, or *cursed*, or *upset* in the form of emotes, dialogue pop-ups. the minutia of using a skill on a unit, as percieved by a dog, will absolutely be lost on it, but it can still tell the unit was hurt and roughly how it was hurt thanks to its refined senses**
Answered 2026-11-29: built as ?408 (`Perception.understands` / `perceives`, `EMOTES`); calls in F121.

**dogs: they have good wisdom, decent dex, good con, better strength. good charisma, very low intelligence. they have trait: perceptive: adds rank to checks made to observe and scrutinize. may have a variety of behaviors depending on its personality, but most often it'll have Loyal included**
Answered 2026-11-29: built as ?405 (the Dog unit, Perceptive trait); calls in F118.

**Loyal: Leader's 
Answered 2026-11-29: cut off mid-sentence; built conservatively as part of ?405, see F117.

**ranger t3 Pet: Ranger selects a pet of rank level based on their current tile. See Druid wildhape options. Ranger can recast to dismiss pet. Dismissed pets can be resummoned without the needed tile. Commanding a pet / beasts requires wisdom instead of cha**
Answered 2026-11-29: built as ?404 (Pet, `Unit.keeper` / `pet`, Command.stat_for wisdom for beasts and pets); calls in F116.
**pets only take orders from their owner, you can order an owner to give a pet an order though**
Answered 2026-11-29: built as ?404 (owner-only orders, relayed through the keeper).

**commanding summons like skeletons requires int instead of cha**
Answered 2026-11-29: built as ?404 (intelligence for the `summon` tag).
** ranger, druid, specialist tamer t3: Field Training: Pets stick close to their owner by default, mirroring movement / moving near simultaniously when possible. Pet behaviors are suppressed within rank tiles in favor of behavior: coordinated (attack same unit partner attacks, follow closely). Triggers within rank tiles before pet is stranded and needs orders / will act in own alignment. While following closely, gain rank movement, allowing more ground to be covered spending less dex ap / regular ap (lost if ordered or separated)
Answered 2026-11-29: built as ?405 (Field Training, `coordinated`, `loyal`, Following Closely); calls in F117 and F118.

**?269. Ambush as built.** Stretch = since its side's turn began, a miss uses it up, Sally 20% a rank, Fusillade's rank extra rolls, the Ambush skill a flat melee dex blow. Spelling: you typed "Fussilade", built as "Fusillade".
Best guess: keep all; keep "Fusillade".
Ref: `Scripts/Unit.gd:392 ambush_rolls`, `docs/plans/w16-ambush.md`.
Answer: **obvious typos are always ok to correct, thank you. Stretch =? what do you mean by that? sally 20% a rank is correct, i'm just going to shorten it as +20% damage per rank going forward. I think `ambush` should be more of a base mechanic: it triggers when attacking out of concealment or a disguise and by default, grants advantage**
Answered 2026-11-29: built as ?402 (Ambush base advantage and disguise, Sally text "+20% per rank", Backstab, `directional`).

**Rogue, martial slayer mid t `directional`: Backstab: Roll damage rank times and take highest when `Ambush`ing from behind (use direciton system, whichever way a unit is facing)
Answered 2026-11-29: built as ?402 (Backstab through `Behaviour.rolls`, tag `directional`); see F113, F114.

**`Directional`

**`Wary`: units with high wis make a check on lowest percieved enemy concealment with advantage at the start of their turn with advantage. Passing this check produces a subtle fading radial wary _\|/_ emote from the unit itself, Unit and unit within cha tiles flash lighter yellow briefly (up to 25% opacity) and become `Wary`. units cannot be ambushed while `Wary`, they'll briefly flash yellow (up to to 25% opacity) if a concealed unit percieves the noticing unit passed a check to determine if there was a nearby hidden hostile presense.**
Answered 2026-11-29: built as ?406 (Wary status and start-of-turn check); calls in F119.

**`Wary` units rest efficiency is halved.**
Answered 2026-11-29: built as ?406 (rest halved).

**General skill t4 / trait: Hypervigilance: lower wis units can still attempt `Wary` checks within perception range, but they'll become `Wary` of neutral units and allies. This prevents ambushes all the same, but can create false positives. Add rank to `Wary` checks.**
Answered 2026-11-29: built as ?406 (Hypervigilance, General tier 4); calls in F119.

**Curse, Paranoia: Select rank units in rank + mod range. they become `Wary`, and gain rank Hypervigilance for rank rounds**
Answered 2026-11-29: built as ?406 (Paranoia on the Elmon tree); calls in F119.
^ this can be a warlock wizard cleric spell etc wherever it makes sense. Don't need to confirm calls if the school or domain makes sense

**the mage schools / arcane schools of magic should be stanrdard mmo / rpg fair, generally healing is off the table though.**

**Doctors, Mages, Wizards should be able to use magic to heal in theory, it used to be a component of White Magic and Green Magic. Proud gods seem to have used their domain to restrict access to devout divine practitioners, though nobody really knows why**

**Knowledge oriented White Mage monestaries have since fallen into disrepair: what White Magic spells that should have mended flesh and bone with radiant light now only burn and agitate**

**Standing calls (AI):** ?130 a unit with one toggle and no pool holding enough stays put; ?233 `AI.LOST` 0.35 (`Scripts/AI.gd:43`); ?244 `AI.BLOCKS` 3 (`:75`); ?252 `AI.STRUCK` 0.5 (`:79`); ?253 a striker counts only if it can fund its skill, AP not asked; ?246 Opportunist's "ran into" = a walk ending beside it, first active, faction not read; ?250 the react filter by the `reaction` tag; ?206 cc priced `BLOW` 5, `CC` 0.5 (`:74,76`); ?260 `HUNT_FAR` 2.0 (`:84`); ?264 `SUSPECT_TILES` 3 and stacks 3 (`Scripts/Battle.gd:244-245`); ?261 Detective observes inside `survey()`; ?217 Skeleton's AI numbers; ?238 the Disturbed soft cap leaves a low-int caster no summons; ?262 and ?255 closed by ?269. Best guess: keep all as built.
Answer: **if it can be implemented efficiently, medium wis `perception` check on units that try and fail to use a skill on them. Passing the check generates agro / may inform true intentions of a "neutral" or "friendly unit" as if an attack or debuff attempt was made: unit caught them even if it didn't work.**
Answered 2026-11-29: built as ?408 (`Battle._caught` on every failed hostile try); calls in F121.
**Rogue, specialist knave tree, martial prowess Ruffianism: t4 Snatch: adjacent only. attack unit with low damage. On a hit, impose dex contest on target. On a success target is disarmed for rank rounds (`disarm` weapon slot is disabled). add skill rank to user's weapon while opponent is disarmed this way. Disarm ends if target or an ally no further than the lower of their dex mod tiles way lands a hit on the thief.**
Answered 2026-11-29: built as ?403 (Knave tree, Ruffianism, Snatch); calls in F115.
**Rogue, specialist knave tree, martial prowess Ruffianism: Filch: **
Answered 2026-11-29: no spec, not built; see F112.
^ thats any rogue, any unit with specialist tree: Knave, and units choosing the Ruffianism prowess

**F31. Void, jumps and Hop as built (wave 18 E; see ?288).** A jump lands only where its jumper can stand (never on void unless it floats or flies); walkers keep void as enter 99; units with a jump skill leap on their approach when it brings them nearer. Hop is an innate active (1 AP, 1 Power, radius 2) rather than a trait, because a trait is always-on.
Best guess: keep as built.
Ref: `docs/plans/w18-starmen.md`, `Scripts/Battle.gd` `footing`, `Behaviours/jump.gd`, `Skills/hop.tres`.
Answer: Hold ctrl ('Unrestricted Targeting' keybind) to target tiles causing degenerate effects.
Units that enter touching tile (not flying or floating etc) fall through.
Answered 2026-11-30: built as ?420 (an `unrestricted_targeting` keybind, default Ctrl; units pushed or landed on void fall through and are slain); the guide text still says Ctrl-click.

**F32. Starmen tempers: weights and thresholds as built (wave 18 E; see ?290, ?291).** Several tempers a unit (`Bio.also`); the astral grudge is weight 5 (a standing grudge) against 2 a blow cap 3 = 6, so a foe that strikes it three times outweighs the astral grudge; Flippant turns aggressive at 25% HP lost, Power Hungry skips targets under 25% of their reserve, and takes from neutrals without making them hostile.
Best guess: keep as built (no balancing now).
Ref: `Scripts/Bio.gd`, `Scripts/AI.gd` `_feed`, `_richest`, `_skirt`.
Answer: Parametize it: should have reasonable defaults but configurable by ranking the behavior, good default for most balancing questions.
Answered 2026-11-30: built as ?421 (temper numbers read through `Bio.param`, rank scales them, defaults as built); the per-rank steps are guesses (F129).

**F37. Fog of war as built (wave 18 F; see ?297, ?298).** The fog radius is the unit's sight (wisdom total, the full ring), union over your side; clear in sight, dimmed (0.45) where seen before, darker (0.75) never seen, terrain faintly visible; "remembered" is only the dim shade, not a frozen copy of the ground. The AI needed no change (already sight-gated), though it does not yet path by explored ground.
Best guess: keep as built; frozen look and AI pathing are later cards.
Ref: `docs/plans/w18-fog.md`, `Scripts/Overlay.gd` `fog_of_war`, `Scripts/Battle.gd` `sight_cells`.
Answer: previously viewed terrain should be desaturated rather than dimmed for fog of war, darkened for darkness (cave, magical darkness) and obscured by transparent white / translucent fog tile or sprite for actual fog (spell, environment, tile). terrain outside of current view is not updated.
Answered 2026-11-30: built as ?419 (remembered ground desaturated, darkness darkens, fog a translucent white, frozen to last seen); the shade numbers are guesses (F131).

t3 warlock, dark mage/wizard/sorc spell: Brain Drain: Hard int check. Unit loses their `memories`, they recover in rank turn, dependent on how close to passing it they were. Rank range.

**I'm going to have you just make best guesses as to how skills should scale if I dont specify / going to be more vague on the specifics for the most part. you dont' need to confirm, particularly if no weird scaling rules are added / no magic-numbers are used.

everything should be parametized and composition oriented. if there is a LoS targeting sytem needed for a skill, it will probably come up again. hybrid checks will likely come up again.

For hybrid checks, reduce check difficulty by one level (or overall check by 1 if alreadya t lowest level) for every stat added to the check. a hard dex int wis check would likely become medium-easy, an impossible str con dex check is approachable for units with well balanced physical fitness (14s and 16s), but a unit with 20 str, 14 con, 8 dex would likely have a dififcult time with it

give each hybrid permutation a name / tag so they can easily be mixed and matched, applied to skills and effects later
strength: str
dexterity: dex
etc. for singles
fitness: str-dex-con
mindfulness: cha-wis-int
bodymind: all core stats
BST: standard BST calculation, modfied as needed for checks.
endurance: str-con
vibe: wis-cha


units with 10-14 int can see the permutations. Units with 15-20 int can see their source stats
Answered 2026-11-30: Brain Drain built as ?418 (Hard int check, `memories` tag, Forgotten ?? status); hybrid checks built as ?417 (`Scripts/Hybrid.gd`, 57 named groups, one rung easier per extra stat, int sight of names); parametized and composition-first held. Readings in F130 and F132.


**F42. The AI and Power Siphon as built (wave 18 follow-ups; see ?310 to ?312).** The AI prices the siphon as turn-end HP on a live-circuit tile (through `Battle.hazard`, so the HUD forecast shows it too); the Power it gives is not weighed, generators do not recharge from it, and the price reads the true circuit.
Best guess: keep as built; weighing the gain and the recharge are later cards.
Ref: `Scripts/Battle.gd` `hazard`, `_owe_wound`, `docs/plans/w18-ai-siphon.md`.
Answer: [host 2026-12-10] closed: the Power gain is weighed, built as ?327, ?328 (F50); the recharge is F49.

**F44. The AI and the fog (wave 18 follow-ups; see ?315, ?316, ?319, ?326).**
Best guess: keep as built. The AI reads `explored` (never-seen ground by the unknown-terrain rule), filled lazily from the disc it plans from, so ground walked past but never planned from stays unmarked (card w18-fog-seen); the fog freezes terrain only, not ground effects, and not timed (card w18-fog-effects).
Ref: `Battle.known_ground`, `_mark_seen`, `Overlay.memory`, `docs/plans/w18-fog-ai.md`, `docs/plans/w18-fog-frozen.md`.
Answer: [host 2026-12-10] closed: ground walked past is marked, built as ?330; frozen ground effects built as ?331 to ?333.

**F45. A cornered Flippant starman holds still (wave 18 follow-ups; see ?325, ?326).**
Best guess: keep; Floaty never stalls, and a Flippant starman with every tile unsafe holds 3 to 4 turns until struck.
Ref: `Tests/stars_test.gd` `test_floaty_no_stall`, `docs/plans/w18-flip-test.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F49. Generators recharging from siphoned Power (wave 18 follow-ups; see ?311).** The card w18-siphon-recharge (a starpower generator recharging from the Power siphoned on its circuit) was not built; you never asked for it, and it adds a mechanic.
Best guess: do not build.
Ref: `Scripts/Battle.gd` `_owe_wound`, `docs/plans/w18-ai-siphon.md`.
Answer: [host 2026-12-12 default] do not build (as the best guess); no mechanic is added without you asking.

**F50. The AI weighs a siphon's Power gain at 0.5 HP a Power (wave 20; see ?327, ?328).** A powered unit's siphon price drops by `SIPHON_POWER_HP` (0.5) HP for each Power it gains, never below 0 (a gain over the loss is a free tile, not a lure); Energy units unchanged. The 0.5 is a guess.
Best guess: keep as built.
Ref: `Scripts/Battle.gd` `_owe_wound`, `docs/plans/w20-siphon-gain.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185).

Answered 2026-12-10: built as ?660 (AiTuning.siphon_power_hp).

**F51. The fog hides what is laid out of sight (wave 20; see ?331 to ?333).** Layers and marks laid on a tile out of sight, or never seen, are now hidden (they used to show live through the fog); a fire lit in the dark is not seen until the tile is seen again. Layers, trodden ground and marks freeze to their last-seen look; the lattice, debris and traps do not. No screenshot has been taken.
Best guess: keep as built.
Ref: `Scripts/Overlay.gd` `_ghost`, `_sighted`, `docs/plans/w20-fog-effects.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

---

## 3. Skills and classes (wave 18 G, H, I, J)

**F11. Flex trees: the prerequisites (blocks G, H).** "Flex trees have prereqs, slackened for Rogues and Bards (`generalist`), none for Adventurers and Jesters (`jack`)". What is a prerequisite here?
Best guess: a flex tree needs one skill from the class's own root tree (or a minimum level / one rank in the tree's tier-1 skill), set per flex tree in its `.tres`; `generalist` halves it (rank 1 of any skill in the tab), `jack` skips it. Cadence as you said: one flex tree per 10 levels (Rogue, Bard 5; Adventurer 3).
Ref: `Scripts/Unit.gd:757` (flex slots, `burned()`), `:3031 grant_tree()`, `Scripts/Role.gd`, `Trees/general_student.tres`, `general_journeyman.tres`; the flex picker is still missing (?208).
Answer: [host 2026-12-10] closed: built as ?285 (flex trees and their prerequisites, w18-flex).

**F12. Scout flex tree: who and what.** "Ranger General, Scout Martial; Rogues, Paladins have Scout Martial as a flex option." Is Scout the Ranger's general tab itself, or a new martial flex tree the Ranger gets free while Rogue and Paladin choose it?
Best guess: a new martial flex tree `Trees/scout.tres`, free on the Ranger's General tab, a flex option for Rogue and Paladin; seed it with Perception-flavoured skills only (a stub like Student started, ?199).
Ref: `Trees/general_martial.tres`, `Roles/ranger.tres`, `Util/role.py include`.
Answer: [host 2026-12-10] closed: built as ?286 (Scout tree and who offers it).

**F13. Which trees count as martial, specialist, caster flex?** Needed for the Jester's costs (F14). Student, Journeyman, Scout: which type each?
Best guess: Scout martial; Journeyman specialist (it sits on the martial and specialist tabs); Student caster.
Ref: `Trees/general_*.tres`.
Answer: [host 2026-12-10] closed: built as ?295 (`flex_kind`: Scout martial, Journeyman specialist, Student caster; see F35).

**F14. Jester's inverted page: cost size.** Unlock a flex tree by spending base stats: martial costs a chosen mental stat, specialist str or int, caster a chosen physical stat. How many points, permanent, and can a stat fall below a floor?
Best guess: 1 point of the stat per flex tree, permanent, floor 6 (below 6 refused); the tree still follows its normal cadence, `jack` (no prerequisites). The inverted page is its own tab mirroring the class page.
Ref: `Util/role.py`, `Scripts/Role.gd`; no `Jester` anywhere in the repo yet (grep).
Answer: [host 2026-12-10] closed: built as ?292 (1 point a tree, permanent, floor 6; see F34).

**F15. Jovia, the new warlock patron.** "Allows warlocks to use the inverted Jester tree." Does the warlock pay stats too, and what is Jovia's flavour (domain, tag)?
Best guess: yes, same stat costs; Jovia a trickster patron with `suit` neutral, tag `jest`; she burns one flex slot of the patron tree (like the other patrons).
Ref: `Gods/`, `Util/role.py god --patron`, `Roles/warlock.tres`.
Answer: [host 2026-12-10] closed: built as ?294 (Jovia; see F35).

**F16. Monster class (blocks I, J).** Level-1 path chosen or preselected: starmen, Sirens, skeletons. "Monsters get their traits for free and may rank them up with skill points." Are these player-selectable, or NPC-only, and where do their other skills come from?
Best guess: playable and NPC; a path is one `Trees/monster_<path>.tres` whose traits are granted at level 1 (Floaty and Hop for starmen; the Siren's `Starkind` etc., existing traits ?185); other skills from the unit's own skills; the Siren, Skeleton and Starman scenes keep working unchanged.
Ref: `Scenes/starman.tscn`, `Scenes/siren.tscn`, `Scenes/skeleton.tscn`, `Util/role.py`.
Answer: [host 2026-12-10] closed: built as ?299 to ?301 (Monster class and paths; see F38).

**F17. Floaty and Hop numbers.** "Floaty": Jump distance x (rank + 1), movement / (rank + 1). "Hop": an active movement skill, a small Power cost, performs a Jump. Whose rank, and which numbers?
Best guess: the trait's own rank (a starman has rank 1, so Jump x2, move /2, rounded up, at least 1); Hop costs 1 Power, 1 AP, Jump base distance 2, so a starman hops 4 tiles and walks half as far. Hop is the only Jump source until a Jump skill exists.
Ref: new traits next to `Skills/` trait files (`skill.py new --trait`); `Scripts/Unit.gd` movement.
Answer: [host 2026-12-10] closed: built as ?288, ?289 (Floaty and Hop; see F33).

**F18. Thesis of Theseus: which classes (blocks J).** "Wizards, warlocks, dark mages, dark clerics": there are no dark mage or dark cleric classes (no `dark` tree; `Roles/` has wizard, warlock, mage, cleric). Where does it go, and what is "rank level"?
Best guess: a t6 skill (tags `dark`, `nature`) on the Wizard and Warlock trees only; "dark mage" and "dark cleric" read as a Mage or Cleric who took the Necromancy / death route (a tree not yet made, see ?240's death-cleric tree) so it waits; "rank level" = the summoned Monster's level equals the skill's rank; it uses the summon soft cap (?238).
Ref: `Roles/wizard.tres`, `Roles/warlock.tres`, `Skills/skeleton.tres`.
Answer: [host 2026-12-10] closed: built as ?302 (Thesis of Theseus placed; see F39).

**F19. Thesis of Theseus: the design step.** "Designing" a monster: just pick a path, or also choose its traits?
Best guess: pick a path only (starman, Siren, skeleton), the AI picks its own by what it lacks; the summon lasts the fight, uses summon AP rules (?197).
Ref: `Behaviours/` summon hook `summon_ap`.
Answer: [host 2026-12-10] closed: built as ?303 (path pick; see F40, F47).

**Standing calls (skills):** ?185 more traits, whether `insignia` / `badge` reach a trait; ?186 tier placement of Backstab, Glancing, Heavy Strike and the natural-20 reading; ?189 Striking Intellect's placement and `attack_stat`; ?190 the 26 flat-rank profiles, 38 hand prices; ?191 the 22 concrete skills and Gallantry's check; ?192 to ?197 (cc audit edges, Chaser tier, Skill Slot +1 gating, exhaustion numbers, Wake and Rake); ?198 to ?201 (Cram, Defense adds, `postpone` / `overcome`); ?202 to ?204, ?206, ?208 (Journeyman tier 2 and max rank 5; the flex picker now rides F11); ?209 recoveries add Exhaustion uses; ?215 and ?216 roster, a fallen member; ?240 a death-cleric tree for Grave Aura (rides F18). Best guess: keep as built; ?209 no.
Answer: [host 2026-12-12 default] keep as built; ?209 no (the best guess). Per F224 any number stays a knob.

**Design wanted (batch):** Divinity trees for Urlo, Drael, Vetruvis, Survival, Paladin leadership flex, burn tier cap (?122, ?81); Wizard and Mage real trees (?70); Martial and Specialist roots (?15); a Life tree (?121, ?122, ?124); Merchant tree for Drone (?119); Trade Skills and Grind (?2, ?11); more Rogue, Bard, Luun, Elmon, Hogel skills; the cut-off Demon / Warlock / Dark Magic skill; Inspire, Sundering, Silent Strike, Sunder (?13); Charm (?14); Commitment to the bit; Energize and Power Transfer. Best guess: nothing is built until you design it; the Suit system (F27) is the frame for the next trees.
Answer: *[host 2026-12-23 default] keep as built; the best guess stands.*

**Smaller calls (batch):** Winded (?126), Burnout's burnt max (?121), `Unit.guard` on helpless (?127), 0-AP actions while tapped (?119), snapped forms (?140), a flank / rear rider skill (?142), unshaping skills (?126, ?153), Discipline's initiative half and the Pike (?80, ?82, ?120), clout and tempers (?91, ?93), Jam's Focus hit (?97, ?100). Best guess: leave as built.
Answer: [host 2026-12-12 default] leave as built (the best guess).

**F33. Floaty: movement stays fractional (wave 18 E; see ?289).** Movement /(rank + 1) at rank 1 on 5 is 2.5, left unrounded, and Jump x2 makes Hop 4 tiles.
Best guess: keep fractional; round only if a unit stalls.
Ref: `docs/plans/w18-starmen.md`, `Scripts/Effect.gd` ops `scale`, `divide`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F34. Jester's inverted page: the stat lists and the skills (wave 18 H; see ?292, ?293).** Mental stats read as int, wis, cha; physical as str, dex, con. 1 point per tree, permanent, floor 6. The Jester's seven skills are data only (Jape, Heckle, Tumble, Juggle, Read the Room, Fool's Luck, Pratfall), all `??`.
Best guess: keep; behaviours for the skills are a later card once you pick the names.
Ref: `docs/plans/w18-jester.md`, `Scripts/Unit.gd` `FLEX_PAY`, `buy_flex`.
Answer: [host 2026-12-12 default] keep; skill behaviours wait on names (kept ?? until you review).

**F35. Jovia and `flex_kind` (wave 18 H; see ?294, ?295).** Jovia's tree is the Jester's Inverted root itself; the warlock pays the same stat costs and must meet each tree's prereq floors (checked before paying). Types: Scout martial, Journeyman specialist, Student caster. No `jest` tag, no suit yet.
Best guess: keep as built.
Ref: `Gods/jovia.tres`, `Trees/inverted.tres`, `Scripts/SkillTab.gd`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F38. Monster paths and class as built (wave 18 I; see ?299 to ?301).** Playable and on the starting screen; the path is picked free on the skills screen at level 1 (a Monster may enter battle unpicked, no traits); Starmen = Floaty, Hop; Sirens = Alluring, Seaborn ??, Opportunist; Skeletons = a new invented trait Undead ?? (no effect per rank yet). Class stats str 14 dex 11 con 14 int 8 wis 10 cha 9, human, gambeson and dagger.
Best guess: keep as built; Undead ?? keeps its `??` and gets a per-rank effect on a later card.
Ref: `docs/plans/w18-monster.md`, `Roles/monster.tres`, `Skills/undead.tres`, `Trees/monster_*.tres`.
Answer: [host 2026-12-10] closed: built as ?299 to ?301, Undead rank per your rule as ?347, ?348 (line above).
Answered 2026-11-23d: the Undead rank effect is now the user's rule: the rank is added to any check defending against instant death, and healing tagged `dark` or `undead` is boosted rank * 5% (built, ?347, ?348; `Undead ??` keeps its `??`).

**F39. Thesis of Theseus: where it sits and who casts it (wave 18 J; see ?302).** Placed on the Wizard's Transgression root and on Elmon (the Warlock's patron tree), both at t6. Not placed: a dark mage (Mortis Arcalis holds 2 skills, no t6) and a dark cleric (no death-cleric tree, ?240).
Best guess: keep; place it when those trees grow.
Ref: `docs/plans/w18-theseus.md`, `Roles/wizard.tres`, `Trees/elmon.tres`.
Answer: [host 2026-12-12 default] keep; place Thesis on the dark mage and dark cleric trees when they grow.

**F40. Thesis of Theseus: level, design, price (wave 18 J; see ?303 to ?305).** The Monster's level is the cast's rank, one a cast; "design" is picking a path (its level - 1 skill points stay unspent); 4 AP and 3 cost at every rank; the AI picks the path fewest on its side and values a level L Monster as L + 1 Skeletons.
Best guess: keep as built; trait-level design waits for your word.
Ref: `docs/plans/w18-theseus.md`, `Behaviours/theseus.gd`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats; the AI now spends the Monster's points (F47).

**F46. NPC flex trees (wave 18 follow-ups; see ?317, ?318).**
Best guess: keep as built. An NPC (has a bio) takes the first offered flex tree when a slot is due, an authored pick stands, and a Jester pays with its lowest stat above floor 6.
Ref: `Unit.take_flex`, `docs/plans/w18-flex-ai.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F47. Monster AI spends points, reversing ?303 (wave 18 follow-ups; see ?320 to ?322).**
Best guess: keep as built. An NPC or summoned Monster picks the path fewest on its side and spends its level - 1 points on that path's traits, cheapest first, so a Theseus Monster arrives with them spent (?303 said unspent). A player's Monster is left alone (card w18-monster-ai-player). Undead ?? is +1 pierce Defense a rank, a guess.
Ref: `Unit.take_path`, `fewest_path`, `path_auto`, `Skills/undead.tres`, `docs/plans/w18-monster-ai.md`, `docs/plans/w18-undead-rank.md`.
Answer: [host 2026-12-10] closed: superseded by `Unit.auto_spec()` from your words, built as ?354, ?355 (lines above).
Answered 2026-11-23d: the user's "AI should pick skills when they have points to spend based on their bio, otherwise sticking to their class tree" generalises this: every NPC now spends through one `Unit.auto_spec()`, a Monster's default pool being its path traits as before (built, ?354, ?355).
Answered 2026-11-23d: the +1 pierce Defense a rank guess is replaced by the user's rule (rank added to checks against instant death; dark or undead healing +rank * 5%); built, ?347, ?348.

**F52. Auto-playing a player's Monster (wave 18 follow-ups; see ?320).** The card w18-monster-ai-player (a player-side Monster left on auto picking its path and spending its points) was not built: it takes the choice away from the player.
Best guess: do not build.
Ref: `Unit.take_path`, `path_auto`, `docs/plans/w18-monster-ai.md`.
Answer: [host 2026-12-10] closed: your "Player auto AI doesn't spec on their behalf", built as ?355, ?357 (line above).
Answered 2026-11-23d: "Player auto AI doesn't spec on their behalf": a player's unit never auto-specs unless the player long-presses Spec Automatically or Hard is on (built, ?355, ?357); the best guess stands.

---

## 4. HUD and UX (wave 18 A, B)

**F20. Horizontal scroll: the shared container (blocks A).** "On the parent menu so it can be used for any nonbreaking horizontal list." Name and inputs?
Best guess: a `HScroller` Control in `Scripts/` (one scene node you drop under any menu): wheel and shift-wheel, trackpad two-finger pan, click-drag, edge arrow buttons; first user is the class picker in `Scenes/entry.tscn`; the selected item scrolls into view with the arrow keys.
Ref: `Scenes/entry.tscn`, `Scripts/HUD.gd` (band / bar rows are the other long lists).
Answer: [host 2026-12-10] closed: built as ?280 (HScroll), and VScroll as ?334 to ?336 (line above).
Answered 2026-11-23d: menus also scroll vertically as needed (the demo start screen did not fit in landscape): built as `VScroll`, a twin of the HScroll container (?334 to ?336).

**F21. Camera: multitouch.** "Allow scrolling using multitouch." A trackpad two-finger pan, or touchscreen drag too?
Best guess: both: `InputEventPanGesture` (macOS trackpad) and a one-finger drag on touch, speed follows the gesture's speed; the existing middle-drag and arrow keys stay.
Ref: `Scripts/BattleCamera.gd:17,49` (`edge_pan`, the edge branch), `PAN := 360`.
Answer: [host 2026-12-10] closed: built as ?281 (w18-camera), since replaced by the pan-zoom addon (?510, ?511).

**F22. Camera: the edge zone's shape and speed.** "Rectangular elliptical (rounded) pan radius; same total velocity at top-middle and top-right; adjust dead zones; speed from distance to edge, tempered by map size."
Best guess: normalise the push vector so the corner is not faster than the middle (|v| capped at 1, direction from the cursor's depth into a rounded rectangle, corner radius = 1/4 of the short side); depth = 0 at an inner edge ~48 px, 1 at the edge (the `EDGE` 3 px band becomes this); max speed scaled by sqrt(map width in screens), at most 2x; the HUD side panels still block it.
Ref: `Scripts/BattleCamera.gd:19 EDGE`, `:49`.
Answer: [host 2026-12-10] closed: built as ?281 (w18-camera edge zone).

**F23. Camera: edge pause out of full screen.** "At the very edge outside full screen, pause: it's likely outside the screen."
Best guess: pause when the cursor is within 1 px of the window edge and the window is not fullscreen; also stop on `NOTIFICATION_WM_MOUSE_EXIT` / window focus loss (the better signal where the OS sends it), resume on `MOUSE_ENTER`.
Ref: `Scripts/BattleCamera.gd:49`, `Scripts/HUD.gd` where `edge_pan` is set from Prefs.
Answer: [host 2026-12-10] closed: built as ?281 (w18-camera edge pause).

**F24. The camera's null `hud.selected` guard (?279).** The camera is being rewritten (F21 to F23); fold the guard in.
Best guess: yes, no separate card.
Ref: `Scripts/BattleCamera.gd` `hud` group lookup; `docs/plans/w17-reverse.md`.
Answer: [host 2026-12-10] closed: folded into the camera rewrite, ?281.

**?241. The band at level 20 on 16:9.** Whole band names or whole bar names.
Best guess: whole bar names (a long row scrolls via F20 if it must).
Ref: `Scripts/HUD.gd`, `docs/plans/w9-band.md`.
Answer: [host 2026-12-12 default] whole bar names (the best guess); a long row scrolls via F20. Per the streamline rule, one glanceable row.

**Standing calls (HUD):** ?221 command readiness and the glow's size; ?222 do intel-only uses roll, tier 2 for "low"; ?224, ?225 passive signs, held rounding pieces, wrap rather than scale, merged "On <who>" lines; ?247 the Restless Dead chip not a rename, the boon a note, a screenshot; ?97 and ?100 a HUD showing more than the largest reserve; round and initiative lines using the arrow (`docs/todo/ui.md:8`); more resources (Rage, Hype, Clout, Gold) and shops; ?125 retuning colours (now with red, black, blue, purple from F27). Best guess: keep as built.
Answer: [host 2026-12-12 default] keep as built (the best guess).

**F43. HUD chips for the further tempers (wave 18 follow-ups; see ?313, ?314).** A starman's `Bio.also` tempers (Flippant, Vindictive, Power Hungry) show as chips on the leader's card only; a foe's card shows none, as it shows no behaviour chip today.
Best guess: keep; a foe's tempers stay unshown until you want them read.
Ref: `Scripts/HUD.gd` `_info`, `docs/plans/w18-hud-also.md`.
Answer: [host 2026-12-12 default] keep; a foe's tempers stay unshown (the streamline rule: no unread chips).

**F48. One HUD picker for any skill with choices (wave 18 follow-ups; see ?323, ?324).**
Best guess: keep. Any non-tile skill whose behaviour has `choices` asks through the one HUD picker and casts at once; Elemental Strike migrated, and `Battle.cast` takes a `chose` argument.
Ref: `Scripts/HUD.gd` `_pick_choice`, `docs/plans/w18-picker-es.md`.
Answer: [host 2026-12-10, from your words in CLAUDE.md: "prefer shared tags and one generic hook over bespoke counters"] Keep: one HUD picker for every skill with choices.

---

## 5. Tests and tooling (wave 18 C)

**F25. ?276: "probably keep a rolling window?"** The question was whether to keep the bar-keyed drop of the held-effects cache while the hotbar fills. Reading: keep it, but as a small rolling window of recent bar states rather than drop-all on any change?
Best guess: keep and bound it: a last-2-hashes window (a tiny LRU) in place of the single `_fx_bar`; no behaviour change (nothing tests it today), one test that feeds it a changing bar. If you meant a rolling window of something else (e.g. the leak list), say.
Ref: `Scripts/Unit.gd:1889-1896` (`_filling`), `:4075 _fx_bar`, `:4080 _held_fx()`, `docs/plans/w17-equip.md`.
Answer: [host 2026-12-12 default] rolling window kept in mind but not changed now: nothing tests the single `_fx_bar` and it is touched by the equip code; backlogged in docs/plans/duet-backlog.md (last-2-hashes LRU + one test).

**F26. The leak list (blocks C).** Each swept leak is appended to a running list "solved in batches later".
Best guess: `Tests/leaks.txt`, committed, one line per `test | node class | path`, deduped, sorted; kept even after a clean run (it only grows until a batch fix empties it); never fails the run. The same list also gets orphan nodes counted at exit if Godot reports them.
Ref: `Tests/run.gd:62,119-131` (the sweep, `leaked`).
Answer: [host 2026-12-10] closed: built as ?282 (`Tests/leaks.txt`).

**?275, ?274, ?277. Equip follow-ups.** The mechanical 545-line test diff (each test calls `sync_bar()` after handing skills); the fill-order quirk kept (Icor's bar order, Mana before Hex, ?259); the gain was ~4%, the refit / `_take_looks` setup not pursued.
Best guess: all fine as built.
Ref: `Scripts/Unit.gd:1366 sync_bar()`, `docs/plans/w17-equip.md`.
Answer: [host 2026-12-12 default] all fine as built (the best guess).

**?268. Test segments and the risk tier.** Anything of terrible importance lost under the 20/80 audit? Is the risk list right?
Best guess: nothing lost; keep the segments as built (`Tests/run.gd` words: quick, reverse, soak).
Ref: `docs/plans/w16-testaudit.md`, `Tests/run.gd:17`.
Answer: [host 2026-12-12 default] nothing lost; keep the segments (quick, reverse, soak) as built.

**?203, ?204, ?210. Flags to confirm.** `no_density` and `scaling` (`FLAG_CEILING` 105 in `Util/skill.py`).
Best guess: both stay.
Answer: [host 2026-12-12 default] both stay (the best guess); `FLAG_CEILING` is an alarm, not a ban (CLAUDE.md).

**Standing calls (tooling):** ?258 the looser tests; ?239 expand typing (the 27 declarations, ?248) only for safety; ?251 and ?249 `test_icons` and the icon files; ?183 sims and budgets (see ?257 above). Best guess: keep.
Answer: [host 2026-12-12 default] keep (the best guess).

**F41. `skill.py` fix as built (wave 18 follow-ups; see ?307 to ?309).** `new` now writes `intensity` only with an explicit `--tier`, `check` fails a skill with a field `Skill.gd` does not declare (`check_declared`), and a stray `description` left `Skills/undead.tres`. Default-valued fields are not checked.
Best guess: keep as built.
Ref: `Util/skill.py`, `docs/plans/w18-skillpy.md`. This closes F36.
Answer: [host 2026-12-10] closed: built as ?307 to ?309.

---

## 6. Naming and docs (`??`)

**F27. Suit system, recorded as your words (wave 18 K).** diamond = non-divine, non-natural magic, magical, evoker; heart = divine / natural, spiritual, invoker; red = caster colour; spade = offensive, martial; club = defensive, specialist; black = physical colour; invokers (clerics, druids, warlocks, sometimes wizards, paladins, rangers) blue; evokers (mages, sorcerers, sometimes wizards, monsters) purple. Your text says "Suite system"; I write "Suit".
Best guess: record verbatim under a "Suit system" heading in `requirements.md`, no code or tags yet; wizards (and a Ranger / Paladin) are "sometimes" so no fixed suit on their `.tres`.
Ref: `requirements.md`, `docs/g-glossary.md` (a Glossary entry each).
Answer: [host 2026-12-10] closed: recorded under "Suit system" in `requirements.md`.

**F28. Are suits tags later?** Will `diamond`, `heart`, `spade`, `club` become skill tags (like `magical`, `strike`)?
Best guess: yes eventually, on skills and trees; not now.
Answer: [host 2026-12-12 default] yes eventually, on skills and trees; not now (the best guess).

**F29. Names taken as given.** Scout, Jester, Jovia, Floaty, Hop, Jump, Flippant, Vindictive, Power Hungry, Power Siphon, Thesis of Theseus, Monster, starpower generator, astral void, startile, starpane. None carries `??`. Any collide with an existing name? (grep found no skill, tree or class called Scout, Jester, Jovia, Jump, Hop or Floaty; `Monster` is a tag word already used on units.)
Best guess: no `??` on any.
Answer: [host 2026-12-10, from your words in CLAUDE.md: "a name the user gave goes in as it is"] No `??` on any of these names.

**F30. Pane and tile in the code.** You wrote "pane" and "tile"; the files are `startile` and `starpane`. Rename?
Best guess: keep the file names, say "pane" and "tile" in comments and the Glossary as the short words.
Ref: `Terrain/startile.tres`, `starpane.tres`.
Answer: [host 2026-12-12 default] keep the file names; "pane" and "tile" as the short words in comments and the Glossary (the best guess).

**?237. Seaborn ?? and betrayal ??; `shows_boon`.** Keep the `??` markers, and is `shows_boon` the home of the shows_* look family?
Best guess: keep the `??` until you approve each; `shows_boon` is the home.
Answer: *[host 2026-12-23 default] keep as built; the best guess stands.*

**?180. Glossary readings of Lancin, Lancela, Lancin Proper.** Builder's own reading, "delete if wrong".
Best guess: keep. Answer: *[host 2026-12-23 default] keep.*

**Names to review (batch).** `Traits Suppressed ??`, `Crit range ??`, `Glancing ??`, `Opening attacks ??`, `Attack stat ??`, `Reserve.burns ??`, `Disablings postponed ??`, `To be overcome ??`, `no_density ??`; and unmarked: `ambush_rolls`, `fusillade`, `Sally`, `starpower_generator`, `astral_void`, `power_star`, `soaks`, `held`, `wrongs`, `grudges`, `fancies`, `first_time`, `skilled`, `Trees/ramut.tres`. Best guess: all stay; the `??` ones keep their mark until you strike it.
Answer: *[host 2026-12-23 default] the names stay as built, each keeping its ` ??` until you review it.*

**F36. The `skill.py` `intensity` line (wave 18 H; see ?296).** `skill.py` wrote `intensity = &"faint"` on Juggle, a field no other skill has; the builder removed it. Fix the tool?
Best guess: yes, a tooling card (w18-skillpy) stops it writing the field unless set.
Ref: `Util/skill.py`, `docs/plans/w18-jester.md`.
Answer: [host 2026-12-10] closed: the tooling card was built as ?307 (see F41).

---

## 7. Wave 21 batch 1 (from your 2026-11-23d answers, `docs/agents/answers-2026-11-23d.md`)

Note: you suggested "a .py script for class authoring". `Util/role.py` already does that (`new`, `tree`, `tab`, `include`, `god`; skill `new-class`), so no new script was built. Say if you want something it lacks.

**F53. Vertical scroll: a twin class, `reserve` 16, the menus covered (wave 21; see ?334 to ?336).** `VScroll` is a separate ScrollContainer, not a generalised HScroll; it asks for min(content, screen - 16), the screen never being under 270 tall. Applied to the entry page, Party grid, the whole skills screen and the portal menu body; the battle HUD's side panels, sheet, settings and spellbook fit and were left. No drag scroll, no scroll-to-Unlock. HScroll `max_width` 440 to 420, and an idle row passes the wheel.
Best guess: keep as built.
Ref: `Scripts/VScroll.gd`, `docs/plans/w21-vscroll.md`.
Answer: [host 2026-12-10] closed: built as ?334 to ?336, at your request in F20.

**F54. Sprite extractor as built (wave 21; see ?337 to ?339).** One folder per sheet in `Assets/sorted/<sheet-stem>/`; alpha above 0 counts as sprite, so 48 one-pixel specks among the 718 PNGs (275, 147, 296) were kept (default `--min-size 1`; `--min-size 2` would cut them); colour word is the nearest of 12 by redmean, so light grays read pink or white; clashes `-2`, `-3`.
Best guess: keep; delete the 48 specks and default `--min-size` to 2 if they are clutter.
Ref: `Util/sprites.py`, `docs/plans/w21-sprites.md`.
Answer: [host 2026-12-10] closed: specks removed and `--min-size` 4, built as ?358 (line above).
Built 2026-11-23 (not an answer; your "update follow-up.md as needed"): the default `--min-size` is now 4 and the 104 specks under 4 px (48 one-pixel, 56 of 2 or 3) were deleted; survivors kept their names, so `-n` suffixes have gaps (?358, F67).

**F55. Animation: pose to state mapping, frame rates, triggers (wave 21; see ?340 to ?343).** attacking = left then right, hit = left, investigating = right, waiting = the numbered cycle else neutral; rates 6, 6, 3 and 4 a second; attacking fires on any finished outermost cast, hit on damage over 0, investigating on `inspect` / `investigate`; frames in `Units/<Name>.tres` beside the sprite. No posed art exists yet, so none of it has been seen in play.
Best guess: keep as built.
Ref: `Util/anim.py`, `Unit.ANIMS`, `docs/plans/w21-anim.md`.
Answer: [host 2026-12-12 default] keep as built; rates are knobs in `Units/<Name>.tres` and `Unit.ANIMS`, retune once posed art exists.

**F56. Animation pace multipliers (wave 21; see ?342).** Wounded (HP under half, or a `wound` status) and slowed (a status lowering movement or initiative) play at 0.6; hasted (raising either) and frightened (a `fear` status) at 1.5; all multiply. The numbers and the half-HP line are guesses.
Best guess: keep as built.
Ref: `Unit.ANIM_PACE`, `docs/plans/w21-anim.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185).

Answered 2026-12-10: built as ?660 (AnimTuning.pace).

**F57. Objective panel (wave 21; see ?344, ?345).** Top left of the visible map; "Foes left: N", or `?` ("? (3 seen)") with the fog on, dropped when a foe side is `lasting`; a map adds its own lines (Meadows: demons slain, the portal clock; its old tally label is gone). Hidden under menus and after victory; it does not fade.
Best guess: keep as built.
Ref: `Battle.objectives`, `HUD.objective_lines`, `docs/plans/w21-hudpanels.md`.
Answer: [host 2026-12-12 default] keep as built.

**F58. Tile pane (wave 21; see ?346).** Always up at the map's top right; with the pointer off the map it keeps the last tile (before any, the selected unit's or leader's); it fades to 0.2 while the view moves and returns once still for 0.25 s. Speeds 6 and 2.5 a second are guesses.
Best guess: keep as built.
Ref: `HUD.pane_cell`, `fade_step`, `docs/plans/w21-hudpanels.md`.
Answer: [host 2026-12-12 default] keep as built; speeds 6 and 2.5 are the fade knobs in the HUD, retune by feel.

**F59. Undead rank rule as built (wave 21; see ?347, ?348).** The rank adds to every check against instant death through an `execute`-tagged defensive check effect (the shared last-stand and Death check); Luun's Smite execute is a HP threshold and is untouched. Healing tagged `dark` or `undead` is boosted rank * 5% by a new Effect stat `healed`; untagged heals (items, pulse, regen) are not; the boost lands before `being_healed` listeners.
Best guess: keep as built.
Ref: `Skills/undead.tres`, `Unit.heal`, `docs/plans/w21-undead.md`.
Answer: [host 2026-12-10] closed: your Undead rule, built as ?347, ?348.


**F60. Focus state and the pointer hold-off (wave 21; see ?349, ?350).** A left click or tap on a tile waits 0.2 s before it targets; a second click, a double tap or a right click in that time focuses the tile (the card and tile pane show it, white brackets), without changing the selected unit or the armed skill. No wait when the tile is already focused, when Ctrl, Meta, Shift or Alt is held, in preparation, or off the map; every tile waits, walks too.
Best guess: keep as built (0.2 s, under your 0.25).
Ref: `HUD.TARGET_HOLD`, `focus_cell`, `docs/plans/w21-focus.md`.
Answer: [host 2026-12-12 default] keep as built (0.2 s `HUD.TARGET_HOLD`, a knob).

**F61. Right click focuses before it disarms (wave 21; see ?351).** A right click on a tile not yet focused focuses it, also while aiming; only a right click on the focused tile or off the map cancels as before. So disarming a skill by right click now takes two clicks over the map. Esc is unchanged.
Best guess: keep; if the extra click annoys, make the right click cancel while a skill is armed and focus only when none is.
Ref: `HUD.right_click`, `docs/plans/w21-focus.md`.
Answer: [host 2026-12-12 default] keep; if the extra click annoys, make the right click cancel while a skill is armed (backlogged in docs/plans/duet-backlog.md, a HUD item).

**F62. AI foresight: horizon, projection and margin (wave 21; see ?352).** A unit with wis mod above 0 looks wis mod turns ahead (cap 4) with a cheap projection (each located foe walks to it, then deals its read blow each turn), and misjudges by up to clamp(0.3 - 0.1 x int mod, 0.05, 0.6) + 0.3 x the share of foes whose blows it can only guess, from a deterministic local RNG. Energy is projected with no error. It runs on self-directed full turns only; villagers (wis under 12) never use it, and no cost was measurable.
Best guess: keep as built; the 0.3 base, the guess share and the cap 4 are guesses.
Ref: `AI.horizon`, `margin`, `_foresee`, `docs/plans/w21-foresight.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185).

Answered 2026-12-10: built as ?660 (foresight constants in AiTuning).

**F63. Foresight: pleas, orders, and Energy pleas that never fire (wave 21; see ?353).** A unit that a heal would keep alive longer heals itself, else pleads (`PLEA` 2.0 to a healer that reaches it); its skilled leader's plea adds `ORDER` 2.0 ("command healers"). No skill restores an ally's Energy, so an Energy plea can never be answered and none is raised; the answer code waits for the first such skill. No HUD sign (log lines only). The 30-a-side unit turn p95 is 258 ms at M3 x 4, over 200 before this branch too.
Best guess: keep as built; design an ally-Energize skill when you want Energy pleas.
Ref: `AI._aid`, `_answer`, `docs/plans/w21-foresight.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185).

Answered 2026-12-10: built as ?660 (AiTuning plea and order).

**F64. Autospec by bio: scoring and the pool (wave 21; see ?354, ?355).** Bio gains `prefers` (tags, postures, kinds) and `spec` (exploratory, training, remedial). A purchase scores 10 per preference met plus 5 for the mode (unlock, raise, or the thinnest bucket); class skills are always in the pool, other trees only when a preference matches; with neither, the class tree cheapest first. Every non-player NPC now spends at ready and each level-up (before, only Monsters). A player's unit with a bio never auto-specs by itself.
Best guess: keep as built; the 10 and 5 weights are guesses.
Ref: `Unit.auto_spec`, `Bio.prefers`, `docs/plans/w21-autospec.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185).

Answered 2026-12-10: built as ?660 (prefer_weight and spec_weight in AiTuning).

**F65. Autospec refund under enforced auto (wave 21; see ?356).** Points spent while a unit is Disturbed or uncontrolled are refunded newest first at its side's next turn once control returns, and at battle end. A save written mid-fight while it is still Disturbed keeps the auto-spent skills (not fixed; card w21-autospec-save).
Best guess: keep; the save card fixes the gap.
Ref: `Unit.unspend`, `refund_auto`, `docs/plans/w21-autospec.md`.
Answer: [host 2026-12-10] closed: the save gap was fixed, built as ?367 (F73).

**F66. Hard toggle and Spec Automatically (wave 21; see ?357).** Hard (a settings check button) makes every unit, the player's too, auto-spec at level-up (not at battle start) and never refunds the player's. Spec Automatically is a button at the left of the skills footer, 500 ms long press, disabled at 0 points.
Best guess: keep as built.
Ref: `Unit.hard`, `HUD._on_auto_spec`, `docs/plans/w21-autospec.md`.
Answer: [host 2026-12-10] closed: your "Player auto AI doesn't spec on their behalf" (F52), built as ?357.

**F67. Sprite specks removed, `--min-size` 4 (wave 21; see ?358).** The extractor now skips islands under 4 px and 104 specks (48 of 1 px, 56 of 2 to 3 px) were deleted from `Assets/sorted`; survivors keep their names, so `-n` suffixes have gaps in two sheets (astral, rough). Re-running would rename them.
Best guess: keep; leave the gaps.
Ref: `Util/sprites.py`, `docs/plans/w21-minsize.md`.
Answer: [host 2026-12-10] closed: built as ?358.

**F68. Books: Read, consumed pass or fail (wave 21; see ?359, ?360).** Four common books (Applied Charizzmatics, Sensible Approaches, Life by the Gavel, Dungeoneer Delicacies) drop from the Meadows champion's table at weight 1. Read costs 1 AP and rolls a medium charisma and a medium intelligence check (flat DC 12), both always; the book is gone whether or not the reader passes; on a pass the player picks one tweak or none. Life by the Gavel offers two tweaks (you gave it no preference+). Books cannot be read between battles. The bio is now saved with the unit (an optional save key).
Best guess: keep as built; say if a failed read should keep the book.
Ref: `Battle.study`, `HUD._read`, `Item.blurb`, `docs/plans/w21-books.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats; a failed read still consumes the book.

**F69. Deity+ is a guess (wave 21; see ?362).** Bio gains `favours`, gods it holds dear. A godless unit with a favoured god can Pray to the first one; autospec leans toward the favoured god's domain tag (Eros love, Urlo energy, Ramut physical, Drael water). A class god is unchanged. `Bio.line` shows favours nowhere.
Best guess: keep; say what a favoured deity should do.
Ref: `Bio.favours`, `Unit.deity`, `docs/plans/w21-books.md`.
Answer: [host 2026-12-12 default] keep as built; a favoured deity leans autospec to its domain tag. Retune once a scene uses favours.

**F70. Pragmatic: what do you mean? (wave 21; see ?364).** I mapped the temper `pragmatic` to the existing heal style (skip heals wasted on a nearly whole ally, weigh level). Your wider idea ("hate", aura blindness, "bad person is good") is NOT implemented; I had no definition. Does Pragmatic need more than the heal style, and what is the "bad person" rule?
Best guess: leave as the heal style until you define it.
Ref: `AI._heal`, `Bio.BEHAVIOURS`, `docs/plans/w21-books.md`.
Answer: *settled by answers-2026-12-22-sheet.md E3: no answer from the user, default holds: stays as built (the heal-style Pragmatic).*

**F71. Compliant and Hungry as built (wave 21; see ?365, ?366).** Compliant: the aim of the leader it follows is worth ORDERED 4.0 (half for a foe within 2 tiles of an aimless leader); no leader, 0. Hungry: a skill tagged `siphon` or `drain` is worth + 0.5 x hit chance x min(average damage, what the target has); only in the strike pick. No lifesteal skill exists yet. No HUD sign for either.
Best guess: keep as built.
Ref: `AI._orders`, `_hungry`, `docs/plans/w21-books.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185).

Answered 2026-12-10: built as ?660 (AiTuning ordered and hungry_gain).

**F72. AI units never read books yet (wave 21; see ?363).** The AI's tweak pick (`Unit.fancy`) exists, but no AI turn uses an item, so only the player reads books. Card w21-books-ai is queued.
Best guess: build the card: an AI unit with a readable book reads it on a calm turn.
Ref: `Unit.fancy`, `Battle.study`, `docs/plans/w21-books.md`.
Answer: [host 2026-12-10] closed: built as ?368 (F74).

**F73. Mid-fight save writes the refunded state (wave 21; see ?367, F65).** A save written while a unit is Disturbed shows it as if its auto-spent points were refunded; the live unit is untouched. Saved learned rows now use `points_in()`.
Best guess: keep as built.
Ref: `Unit.to_dict`, `_lowered`, `docs/plans/w21-autospec-save.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F74. AI units read books on calm turns (wave 21; see ?368, F72).** The first readable book in `Unit.pack` is read at the nothing-to-strike branch or the start of a prowl; consumed pass or fail. Not read in the `_dress` tail or `_drill`. No scene gives any NPC a book, so it never fires in play yet.
Best guess: a later scene gives one named NPC (a scholar or a champion) a book to show it.
Ref: `AI._study`, `docs/plans/w21-books-ai.md`.
Answer: [host 2026-12-12 default] a later scene gives one named NPC (a scholar or champion) a book; backlogged in docs/plans/duet-backlog.md.

**F75. AI pack is not saved (wave 21; see ?368).** A book an NPC carries is lost on a save and load, since `pack` is not written for AI units.
Best guess: save `pack` for NPCs once a scene gives them books.
Ref: `Unit.to_dict`, `docs/plans/w21-books-ai.md`.
Answer: [host 2026-12-12 default] save `pack` for NPCs once a scene gives them books (the best guess); rides with the F74 item in the backlog.

**F76. Manifest Starchitecture: what "first rank casts" means (wave 22; see ?377).** As built, while Manifest is on every power skill's Energy/Power price is divided by Manifest's rank (rounded down, so rank 2+ makes the Starbuilding casts free; seals stay whole). Your "first rank casts" might mean only rank-I casts of a skill are divided.
Best guess: divide by Manifest's rank for all power skills (as built); reread to rank-1 casts only if you meant that.
Ref: `Effect cost_div`, `Unit.price()`, `docs/plans/w22-astral2.md` call 6.
Answer: [host 2026-12-12 default] divide by Manifest's rank for all power skills (as built); `cost_div` is the knob, reread to rank-I casts only if you say so.

**F77. Mana Resonance: 0.5 AP per Mana point, forced (wave 22; see ?374).** "Abilities that use energy consume AP instead" is built as 0.5 AP per Energy point (the effect's amount is the knob); the Mana toggle is moot (Energy always acts as Mana); a spell with its Mana short is not paid in AP.
Best guess: keep 0.5 AP a point.
Ref: `Effect cost_ap`, `Unit.runs_on`, `docs/plans/w22-starpower.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (0.5 AP a point is the effect's amount).

**F78. Unpowered star flooring does not decay (wave 22; see ?369).** Your rule says signal is needed for star flooring to "exist, build out, and maintain itself". Built: flooring needs signal to be laid and to regrow, but an existing unpowered startile stays (decaying them would wreck the Envoy, which has no generators). Only skill-placed startiles lapse unpowered.
Best guess: keep: no decay of the Nexus or Envoy flooring.
Ref: `Battle._repair_tiles`, `docs/plans/w22-signal.md` call 8.
Answer: [host 2026-12-12 default] keep: no decay of Nexus or Envoy flooring (the best guess).

**F79. Panes give 1 tile of signal, only with a charged generator in the circuit (wave 22; see ?370).** A starpane (rank 1) radiates only when powered: on a lattice component (side-on) holding a ranked source with charge > 0. Wiring carries power, not strength: each powered pane re-emits 1 (the walkway), generators their own reach (the platform).
Best guess: as built.
Ref: `Battle._field`, `radiate`, `docs/plans/w22-signal.md` call 2.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F80. Starpower: "regenerates like Power" and "astral mage" (wave 22; see ?373).** Built: Starpower has no own regen and comes back only by the star lattice (the x2 to x5 boost) and by restoring that reserve, not by Energy grants. "Astral mage" is read as the Mage's school `Trees/stars.tres` (not the Druid's `Trees/astral.tres`), placed after Starfall as t3. "+Rank Starpower" is +1 max a rank. Mana Resonance sits on both the Mage and Wizard.
Best guess: keep as built.
Ref: `Unit.grant_power`, `Trees/stars.tres`, `docs/plans/w22-starpower.md`.
Answer: **Rather has the better regenerative qualities of both (can be recharged like power from items and abilities, tiles, but otherwise regenerates like Mana)**
Answered 2026-11-29: built as ?401 (Starpower regenerates like Mana, `grant_energy` forwards to `grant_power`).

**F81. The Power-skill gate and the power tag colour (wave 22; see ?373, ?375).** Tag `power` marks skills only Power can pay: a powered unit's Energy or Starpower. Plain Mana, Stamina and unpowered Energy never pay it, so Stamina never pays and no skill outside Starbuilding carries it yet. Colours: `power` keeps its orange (#f2a93b); `starpower` is teal (#26b89a, your "greenish teal"); the teal first tried for `power` is dropped.
Best guess: keep as built.
Ref: `Unit.pays_power`, `Tags.gd`, `docs/plans/w22-astral1.md` calls 3, 13.
Answer: [host 2026-12-10, from your words in F1: "`Starpower` is greenish teal"] Keep: `starpower` teal #26b89a, `power` keeps its orange, and the Power-skill gate as built.

**F82. Starway: min_tier 6, no seal, teleport timing (wave 22; see ?376).** Starway sits at t6 through a new `min_tier` (needing Generator and Starbridge alone would be t5). No seal or lapse (you gave none). "Powered" = the entered tile in signal; the unit relocates only when a walk ends on it (or `place`), not on passing through it mid-walk; the partner must be free; arrival is not chained; the range is the casting mod + rank. The AI is blind to Starways.
Best guess: keep; later make a mid-walk Starway teleport.
Ref: `Battle._portal`, `docs/plans/w22-astral1.md` calls 10, 18.
Answer: [host 2026-12-10] closed: the mid-walk hop was built as ?381 (F93), and chains as ?391 (F102).

**F83. Skill costs are guessed (wave 22; see ?375, ?376, ?378).** You gave none. Startile, Starbridge, Starpanel and Generator: 2 AP and 1 Energy; Starway 3 AP and 1; Starnest 3 AP and 1 Power; Manifest 1 AP and 1 to switch on (off is free). The seals are the real price. A skill-laid generator starts charged at rank/5 and lapses if never fed.
Best guess: keep.
Ref: `Skills/startile.tres` and siblings, `docs/plans/w22-astral1.md` call 20.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F84. Starnest: 6-tile spacing and its seal (wave 22; see ?378).** Generators grow 6 tiles apart (`AstralNexus.SPACING`) from a random earlier one in a cardinal direction, linked by starpanes; rank 5 rarely fits all five on a small map (fewer are laid). The seal is one per cast: 20% x rank of max Power, with debt, lifted when any tile it laid is gone.
Best guess: keep 6; try 4 if small maps stay bare.
Ref: `Behaviours/star_place.gd` shape nest, `docs/plans/w22-astral2.md` calls 7, 9.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185).

Answered 2026-12-10: built as ?660 (AstralTuning).

**F85. The icon reading for Mana Resonance (wave 22; see ?374).** "Blue star with yellow circle behind" is a blue star in front of a yellow disc (`Util/icon.py star`). Coloured, not white-on-clear, so the skills screen's tint reads weakly. Starpower's icon is a plain teal star. Manifest and Starnest have glyph placeholders.
Best guess: as built; no screenshot was taken yet.
Ref: `Skills/mana_resonance.tres`, `docs/plans/w22-starpower.md`.
Answer: [host 2026-12-12 default] as built; the icon is a placeholder to retune once a screenshot is taken.

**F86. New names marked ?? (wave 22; see ?375, ?377, ?373).** The tree "Starbuilding ??" (you wrote only "Astral skills"); Effect stats "Acts as ??", "Max ??", "Paid in AP ??", "Wear ??", "Second hotbar ??". Your names went in as given: Starpower, Mana Resonance, Startile, Starbridge, Starpanel, Starpower Generator, Starway, Manifest Starchitecture, Starnest, Stardust, signal, seal.
Best guess: name the tree and stats, or keep the ?? names.
Ref: `Trees/starbuilding.tres`, `Scripts/Effect.gd`.
Answer: *settled by answers-2026-12-22-sheet.md E2: names stay ` ??` on a review list, not questions; keep replacing first-wave placeholder art.*

**F87. Debt: floor, efficiency and what pays (wave 22; see ?371, ?372).** Floor is -max where allowed (a `debt` effect or a seal bearing `debt`); gain efficiency 1 - 0.5 x debt/max read at the start of a gain, debt filled first, the part past 0 whole; fractions carry. A skill cannot pay a cost with a pool at or below 0 (only seals and effects take it negative). Your "-100% of energy means 0.5" is the same line.
Best guess: keep.
Ref: `Unit._level_to`, `docs/plans/w22-negative.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F88. A unit on a breaking bridge dies: `slay()`, not fall damage (wave 22; see ?382).** As built a unit with no footing after a layer change (a bridge broken to Stardust over void) falls as at 0 HP: Downed, death, Final Act reactions. No existing pit rule existed. Flyers and floaters stay up. You might want damage, or placement on the nearest ground.
Best guess: keep the kill; offer fall damage if you want survivors.
Ref: `Battle._restack`, `docs/plans/w22-bridge-break.md` call 1.
Answer: [host 2026-12-12 default] keep the kill; fall damage can be added as a knob later if you want survivors.

**F89. A cracked startile still bears a unit (wave 22; see ?382).** A startile breaks to a cracked startile (still solid, the unit teeters) and only the next break leaves Stardust and void. So a bridge gives one warning step before a fall.
Best guess: keep.
Ref: `Battle.break_layer`, `docs/plans/w22-bridge-break.md` call 3.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F90. Mending rate and the dropped repair cost (wave 22; see ?380).** A cracked startile mends a round by the signal on it (0 at a source's edge, 5 on the source) toward 5, so a full source mends in 1 round and the edge never. The old 5% charge to begin repairs is dropped: mending is free. Charge now has no sink there.
Best guess: keep free; if you want a price, a small charge draw per mend.
Ref: `Battle._repair_tiles`, `docs/plans/w22-starfield.md` calls 1, 2.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats; mending stays free.

**F91. A charged Envoy startile radiates signal and feeds panes (wave 22; see ?380).** So Envoy flooring has a source to mend from, a charged `starpower` startile radiates 1 tile per 20% charge (to 5). Side effects: it also feeds panes, regrows Stardust near it and powers lapsing startiles beside it.
Best guess: keep.
Ref: `Battle._rank`, `docs/plans/w22-starfield.md` call 3.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F92. The AI's lapsing-bridge hazard and Stardust wait (wave 22; see ?383).** Ending a walk on a bridge with 1 round or less before it gives way is priced at the unit's whole HP (the AI never ends there; the HUD forecast shows it); powered Stardust mending within `DUST_WAIT` 3 rounds counts as no gap, so the AI waits at the edge. A unit already standing on one is not moved off.
Best guess: keep 3 rounds and full HP; make the AI leave a lapsing tile next.
Ref: `Battle.hazard`, `AI.DUST_WAIT`, `docs/plans/w22-ai-stars.md` calls 3, 4.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185). Leaving a lapsing tile was built as ?389 (F100).

Answered 2026-12-10: built as ?660 (AiTuning.dust_wait).

**F93. Starway hops: first portal only, no chaining, cost 0 (wave 22; see ?381, ?383).** A walk crossing a powered Starway hops at once to its pair at no move cost, and only the first portal on a walk fires (no chain). The walk continues from the pair only if its next tile is beside it, else it ends there. The AI's route has the same hop edge.
Best guess: keep.
Ref: `Battle._cross`, `_exit_of`, `docs/plans/w22-starway-walk.md`.
Answer: [host 2026-12-10] closed: superseded: chained Starways are walked whole, built as ?391 (F102).

**F94. Second bar and the auto-equip rule (wave 22; see ?384).** Disabling Manifest (Brainfog) drops the Starchitect bar and it returns when the disabling ends. A newly learned skill the bar takes (a power skill) goes on it; any other goes to the regular layout and is left unequipped if that is full.
Best guess: keep.
Ref: `Unit.want_bar`, `Unit._auto_put`, `docs/plans/w22-bar-fixes.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F95. The "LK" locked row shows on the leader's card only (wave 22; see ?379).** Seals on other units are unread, so only the leader's info row lists "LK locked N" per sealed pool; the map bar's hatched segment shows for any unit with a seal.
Best guess: keep.
Ref: `Unit._lock_mark`, `docs/plans/w22-hud-signal.md` call 4.
Answer: [host 2026-12-12 default] keep (the best guess); one glanceable signal per the streamline rule.

**F96. Skills grid tabs keep 176 px (wave 22; see ?385).** w21's VScroll collapsed `TreeScroll` to 0 px so every grid tab but the Adventurer wheel was blank (found by the screenshots). Fixed with min height 176, the wheel's; the detail and foot now sit below the fold (scroll).
Best guess: keep the fix; say if the screen should be restructured.
Ref: `hud_test.test_adventurer_skills_screen`, `docs/plans/w22-shots.md`.
Answer: [host 2026-12-12 default] keep the fix; restructuring the screen is a UI-screens item for a later wave.

**F97. Hotbar names shrink to 4 px (wave 22; see ?386).** The 5-slot bar clipped "Mana Reson" and "Starpower G"; the name font now shrinks from 7 to 4 px so the whole name shows (5 px still cut "Starpower Generator"). Tiny but complete. Alternatives: wrap onto two lines, or shorter display names.
Best guess: keep.
Ref: `SkillSlot.name_font`, `docs/plans/w22-hud-polish.md` call 1.
Answer: [host 2026-12-10] closed: superseded: cut names scroll in a MarqueeLabel, built as ?519.

**F98. Wizard is on the entry screen (wave 22; see ?386).** `role.py`'s `NPC_ONLY` no longer lists wizard (the Icor still uses the role), so it is the 14th playable role, scrolling right. You may want it NPC-only again.
Best guess: keep it playable.
Ref: `Util/role.py`, `Scenes/entry.tscn`, `docs/plans/w22-hud-polish.md` call 4.
Answer: [host 2026-12-12 default] keep it playable (the best guess).

**F99. A repeat Startile cast is refused by Exhaustion, as designed (wave 22; see ?387).** Each use of a skill in a battle adds 0.5 x pressure to its AP and cost, so Startile's second cast costs 6.5 AP against a 4-AP pool and `Unit.pay` fails. Not a bug, no change; tests turn Exhaustion off (`Test.calm()`). The HUD now says "Not enough AP for X (needs N, has M)" (?389). You might want cheap, low-AP builders like Startile to be exempt or to cost less.
Best guess: keep.
Ref: `Scripts/Exhaustion.gd`, `docs/plans/w22-cast-at.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (Exhaustion stays as designed).

**F100. The AI always steps off a lapsing bridge before it strikes (wave 22; see ?389).** `AI._leave` runs first: from a `gives_way` tile it walks to the nearest safe tile (least HP owed by `hazard`, then fewest steps), even where it could have struck from the bridge. It picks the nearest safe tile, not the best tactical one. Player units are untouched.
Best guess: keep; offer strike-then-leave if you want bolder foes.
Ref: `AI._leave`, `docs/plans/w22-lapse-leave.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F101. The skills grid opens at the highest learned tier (wave 22; see ?390).** Your words: "open at the highest unlocked tier, or at the top if none are unlocked". Read "unlocked" as learned, item-lent ranks counted; the learned row's bottom sits at the bottom of the view (above the scrollbar) so the tiers above it show; none learned opens at the top. You may mean "tier you could learn next" (unlocked by prerequisites), which would open one row higher.
Best guess: keep.
Ref: `SkillGrid.open_y`, `SkillTree._scroll_to_open`, `docs/plans/w22-tree-open.md`.
Answer: [host 2026-12-12 default] keep (read "unlocked" as learned).

**F102. A Starway chain emits `ported` once per hop (wave 22; see ?391).** Reach and the AI route already followed chains; the walk now does too: each entry/exit pair gives one `ported` event, hops free, walking costs as before.
Best guess: keep.
Ref: `Battle._cross`, `docs/plans/w22-chain-portals.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F103. Ctrl on a void landing slays the caster (wave 24; see ?393).** A tile skill aimed at void with Ctrl lands there and the caster falls as `slay()`, the existing fall rule; there is no HUD hint or tooltip that Ctrl does it. Only the landing check takes the flag, so any behaviour using `footing()` / `fits_at` inherits it; Switcheroo and displace stay as they were.
Best guess: keep; add a hint ("Ctrl: land on void") if wanted.
Ref: `Battle.footing`, `Behaviour.fits_at`, `HUD.intent`, `docs/plans/w24-fall.md`.
Answer: [host 2026-12-12 default] keep; the "Ctrl: land on void" hint is a HUD item, backlogged in docs/plans/duet-backlog.md.

**F104. Siphon: one Con roll a unit per turn end (wave 24; see ?394).** Not one per source: the penalty is the highest rank among feeding sources (rank 5 generator -5, rank 1 pane -1), a pass spares the drain. Units near that fail still gain as before; units on a source skip the drain and keep the gain (5% max Energy, or Power, min 1). The AI still prices the siphon as if every near unit lost HP.
Best guess: keep.
Ref: `Battle.end_turn`, `signal_rank`, `_siphon`, `docs/plans/w24-siphon.md`.
Answer: [host 2026-12-10, from your words in F184: "Predicting success / best actions should ideally be something ai is good at"] Keep the one Con roll. The AI should price the siphon by its chance of failing that roll, not as a sure loss (w42-self-foresight).

Answered 2026-12-10: built as ?661 (Power Siphon priced by the Con fail chance).

**F105. Starnest = the Nexus, with a 4% neutral princess (wave 24; see ?395).** Read "starnests" as the Nexus itself (the Starnest skill is unchanged). Scaling by difficulty d: map 33x21 + (8,6) x (d-1), generator rank 4 + (d-1), pane rank 2 + (d-1), starmen 3 to 5 x d. A 4% chance (`rare`) of one Astral Princess in a new neutral faction `Factions/wanderers.tres` and the horde x1.75; starmen hunt her by grudge.
Best guess: keep; the 4% and 1.75 are guesses.
Ref: `Scripts/AstralNexus.gd`, `Factions/wanderers.tres`, `docs/plans/w24-layout.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185).

Answered 2026-12-10: built as ?660 (AstralTuning).

**F106. Fog only on the observer's own tile (wave 24; see ?396).** Sight is divided by 1 + rank for a unit standing in fog; fog on the target's tile or between does nothing. A scene's old `fog` condition now means rank 1, and Undine's Waltz of Vapors (level = rank) halves sight inside it. The strongest of area or zone counts.
Best guess: keep; fog on the target's tile as well is a small change.
Ref: `Battle.fog_rank`, `Battle.fog_at`, `docs/plans/w24-fog.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F107. Power hungry "dares" rule (wave 24; see ?397).** A unit steals only if oblivious (wis or cha mod below 0) or confident: its BST + wis beats the target's times (1 + its int error); a target with no known stats is read from level, with no idea it is not confident. Starmen (cha about 8) are already oblivious, so nothing changed for them; only sharper units are gated.
Best guess: keep; say if Starmen should be gated too.
Ref: `AI._dares`, `docs/plans/w24-tempers.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats; Starmen stay ungated (oblivious).

**F108. Ramut's Ire: `exhausting` tag (wave 24; see ?397).** Hand price 1 AP, 1 Energy; the new tag `exhausting ??` makes one use count 4 for Exhaustion, so a second cast the same turn costs x3. Ire is applied by `Battle._ire` and never paid, so this only bites if it is ever cast or lent. A shared tag so any skill can join.
Best guess: keep.
Ref: `Skills/ramuts_ire.tres`, `Scripts/Exhaustion.gd`, `docs/plans/w24-tempers.md`.
Answer: [host 2026-12-10, from your words in CLAUDE.md: "prefer shared tags and one generic hook over bespoke counters"] Keep `exhausting ??` as a shared tag any skill can join.

**F109. Princess grudges astral and starman; flippant 18% (wave 24; see ?397).** She carries vindictive with grudges ["astral", "starman"] ("starman" because tags are only read once a unit is recon'd); `AI._grudge` now skips friendly factions, so allied astral units are not hunted. Neutral starmen count as foes already. Flippant switches at 18% of max HP (you said 15% to 20%).
Best guess: keep.
Ref: `Scenes/astral_princess.tscn`, `Bio.FLIPPANT`, `docs/plans/w24-tempers.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185).

Answered 2026-12-10: no change needed, ?660 (flippant is already TemperTuning.flippant).

**F110. Group AI as built (wave 24; see ?398).** A group is kin (faction, role, race) of 2 or more alive "in step" units (no behaviour, not Restless, Downed, posing, timid or flippant). One target a side turn, picked by the first member from the members' mean distance; a pull of 4.0 on top of the usual scoring, so a likely kill or a foe only in reach still wins. Kin act back to back with no `pace` wait between them.
Best guess: keep.
Ref: `AI._group_aim`, `AI.in_groups`, `docs/plans/w24-group.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185).

Answered 2026-12-10: built as ?660 (AiTuning.grouped).

**F111. Assault's guesses (wave 24; see ?399).** The caster directs and does not attack; picks are rank + 1 allies then rank foes, one foe is enough; ranged attacks never ask anyone to yield (they find their own tile); the yield is a flat DC 12 wis + dex mean (`hybrid` option on `Battle.check`), one success per attacker, no HUD signal; the AI never casts Assault (no worth hook); no content bears the `assault` tag yet, so sharing is latent. Cost "low cost" (4 AP, 1 Energy).
Best guess: keep.
Ref: `Behaviours/assault.gd`, `AI.assault`, `docs/plans/w24-assault.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats (still-hardcoded ones move onto `Tuning/` in w42-self-knobs, per F185). The AI casting Assault rides w42-ai-command (F222).

Answered 2026-12-10: no change needed, ?660 (Assault's DC is the shared CheckTuning rung).

**F112. Filch has no spec (wave 25; see ?403).** Your Filch line under "Rogue, specialist knave tree, martial prowess Ruffianism" is blank, so nothing was built; the Knave tree holds Snatch only. Best guess: wait for the text. Ref: `Trees/knave.tres`, `docs/plans/w25-snatch.md`.
Answer: *settled by answers-2026-12-22-sheet.md E3: no answer from the user, default holds: Filch waits for the text.*

**F113. Ambush skill, `directional` and Backstab rank I (wave 25; see ?402).** With ambush now giving advantage by default, the Ambush skill lost its redundant `test=ambush edge=1` contingency and is a plain dex blow (1d10 a rank plus the weapon tag), adding nothing a Strike does not: what should it add? `directional` is a marker tag nothing reads: should a Glossary or HUD filter or a rule read it? Backstab rolls damage rank times, so rank I rolls once (no effect): should it be rank + 1 rolls? Best guess: keep as built until you say.
Ref: `Skills/ambush.tres`, `Behaviours/backstab.gd`, `Behaviour.rolls`, `docs/plans/w25-ambush-base.md`.
Answer: [host 2026-12-12 default] keep as built until you say (the best guess). Defaults if asked: Ambush stays a plain dex blow; `directional` stays a marker; Backstab rank I rolls once.

**F114. Per-rank damage text (wave 25; see ?402).** Sally's text now reads "+20% per rank" at rank I and "+60% (+20% per rank)" above; every per-rank `damage` effect (Interdict, Frenzy, Flamedance, Inner Fire, Wauaw) shows it too. Best guess: keep. Ref: `Effect.describe`. Answer: [host 2026-12-12 default] keep.

**F115. Snatch's calls (wave 25; see ?403).** Ruffianism is offered only in Luun's god pool (Ramut broke paladin_test's exact list); a foe with no weapon is not disarmed and nothing is rolled; "+rank to the user's weapon" is weapon rank and +rank damage on strength attacks, one Plunder per thief; the effect name `plunder` is `Plunder ??`, the stat `weapon_rank ??`; the lower of the dex mods sets how far a friend may be and still end it; the AI only foresees the disarm. Best guess: keep.
Ref: `docs/plans/w25-snatch.md`, `Behaviours/snatch.gd`, `Unit.wielding`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats; `Plunder ??` and `weapon_rank ??` keep their marks until you review them.

**F116. Pet and the Wildcaller (wave 25; see ?404).** Pet sits on the Forester tree after Field Experience, so Wildcaller (the capstone) moved from depth 3 to 4 to make room: is that the order you want? Also built: Pet reads the tile alone (the Druid's Beastshape still asks for a biome); Rabbit, Squirrel, Mole and Wisp are new beasts with invented stats and none of the form traits; a pet arrives with its AP spent; relaying an order costs the keeper an order; a keeper's fall leaves its pet orderless; pets do not persist between battles. Best guess: keep.
Ref: `Skills/pet.tres`, `Behaviours/pet.gd`, `Scripts/Command.gd stat_for`, the Ranger's Forester tree, `docs/plans/w25-pet.md`.
Answer: [host 2026-12-12 default] keep (the best guess): Wildcaller at depth 4 after Pet; Pet numbers are knobs, retune from the sims.

**F117. Loyal is cut off (wave 25; see ?405).** Your line reads "Loyal: Leader's" and stops. Built conservatively: a Loyal unit goes for the foe its leader (else its keeper) struck last or aims at, defends against whoever last struck its leader, and with no foe in sight keeps up with it; nothing else. What was the rest of the sentence? Field Training's `coordinated` and Following Closely (+rank movement, lost when ordered or separated) are built as read. Best guess: keep until you finish the line.
Ref: `Scripts/AI.gd`, `Skills/field_training.tres`, `docs/plans/w25-field-dogs.md`.
Answer: [host 2026-12-10] closed: Loyal is earned in play, built as ?647 (F205); Bond caps it next (F221, w42-bond).

**F118. Dogs and Field Training, unplaced (wave 25; see ?405).** The Dog is built (your stats, level 2, Strike only, Perceptive rank I as the survey and inquire check tags) but is not a Pet option and is in no scene; the Druid has no pet, so Field Training on its Sylvan tree does nothing yet; there is no specialist tamer tree, so Field Training sits on the general Specialist tree (tier 3). Personality variants are not built. Best guess: add the Dog to the Pet list and a scene; wait for the tamer tree.
Ref: `Scenes/dog.tscn`, `Trees/general_specialist.tres`, `docs/plans/w25-field-dogs.md`.
Answer: [host 2026-12-10] closed: the Dog is a Pet option (`Behaviours/pet.gd`) and is placed in Meadows; Rangers command companions through Heel (?650).

**F119. Wary, Hypervigilance, Paranoia (wave 25; see ?406).** The existing Wary skill kept its ambush and trap effects and now adds its rank to the check, and any bonus to Wary checks lets its holder check whatever its wis (so villagers check too): should the skill only add rank? The check range is perception range for everyone. Paranoia picks foes only, and the AI never casts it (it reads as a buff on a foe). Wary halves rest; own-side units never count even with Hypervigilance. Best guess: keep.
Ref: `Scripts/Battle.gd _wary_check`, `Skills/wary.tres`, `Behaviours/paranoia.gd`, `docs/plans/w25-wary.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F120. Bonds as built (wave 25; see ?407).** New neutral faction tags `lancin` and `nemes` (Alabaster, Icor) start Sworn with their side; a negative bond always hurts coordination (the wis check only decides whether the player sees it, as one unit-card line); the bonus is whole rungs on a unit's charisma for orders, slots and reach. Group AI and Synergy do not read bonds; a block that prevents death is not counted; no bond emotes and no Character Sheet row. Best guess: keep; bond emotes next.
Ref: `Scripts/Bonds.gd`, `Scripts/Difficulty.gd COMPARE`, `docs/plans/w25-bonds.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F121. Perceiving without understanding (wave 25; see ?408).** Understanding is int 8 (`low`), perceiving is wis 12 (`medium`), cha for a cha skill; a perceiver sees an emote (sick, cursed, upset) and HP changes, not the skill name. A failed hostile try is caught by one wis check at DC 12 per use: a pass gives aggro and one suspicion stack, and replaces the old free "felt something" on a passed save. Skill names in passive signs are not hidden yet; the AI does not read it. Best guess: keep.
Ref: `Scripts/Perception.gd`, `Battle._caught`, `docs/plans/w25-perceive.md`.
Answer: **this is a good opportunity to expand the reference table: what is a unit with high, servicable, middling, low, nonexistent perception / ability to do a certain thing? table should codify it. that code can be used in the context of thresholds to percieve certain things.

percievers with less than stellar wis & cha will struggle to evaluate the full gravity skills have on other units.

warlock, dark wizard mage cleric: Numbing: easy to hit attack with lowest damage in rank + mod range. On a hit, target rolls a very difficult `Blur` con check. On a failure, applies 'Numbed'

Numbed: unit percieves effects and HP loss as if they were someone else: they will have a more difficult time accurately determining their own health and debuffs. Add rank as penalty to checks made to percieve and evaluate effects and debuffs applied to target.
Answered 2026-12-01: built as ?422 (the information table, `Difficulty.ABILITY`) and ?424 (Numbing and Numbed); thresholds are guesses.

**F122. Grievance's calls (wave 25; see ?409).** Foes only (no souring your own side); the caster's cha mod raises the wis save's DC rather than an opposed roll; `blurry` reads your 33% as one ramp across the DC (a close fail applies more than half, a close pass less); the Shadow school is the only place besides Elmon (no priest or dark mage tree), reaching wizard, cleric and mage; `subtle` is a plain tag without `??`; the AI never casts it. Best guess: keep.
Ref: `Behaviours/grievance.gd`, `Scripts/Check.gd blur`, `docs/plans/w25-grievance.md`.
Answer: player specific effects and mechanics should be kept to a minimum: what if pvp is added? co-op?

blurry tag makes adjustment on a skill's impact, by default linearly. 33% is fine for now but parametize it to be configured later. a success is a sucess, a near miss could be worse (likely as if caster had very low rank and mod) a clear cut miss will be impactful whether or not a skill targets a large area.

high t ire mage, wizard, fire cleric: fireball: medium difficulty check, range mod + rank, creates fire explosion effect with size 1 + log(rank) (decays with more rank). Deals high damage.
Answered 2026-12-01: built as ?425 (`Check.blur_band` 0.33 configurable, `Check.aim` near miss, Fireball); the near/clear rule is wired for Fireball only.

**F123. Seeded fights (wave 26; see ?410).** `Battle.luck` hashes names, so a viewer, caster and skill always roll the same notice or scramble; the persona alias (`Unit._pick_alias`) still uses the global `pick_random` and the HUD dice display is random: derive the alias from the unit's name? Best guess: keep the alias random (text only).
Ref: `Scripts/Battle.gd luck`, `Scripts/Unit.gd _pick_alias`, `docs/plans/w26-rng.md`.
Answer: keep, not a problem till it's a problem

**F124. Bond emotes (wave 26; see ?411).** Emote words by rung and the HUD showing them only when the leader makes the bond out are my reading. Undone: no screenshot, a between-battle party-screen row (`Game.bonds` only), and an emote for dampened (Grievance) bonds. Best guess: keep.
Ref: `Scripts/Bonds.gd EMOTES`, `docs/plans/w26-bond-emotes.md`.
Answer: symbols instead of words for emotes, use a nerd font, wing dings etc or simple text if placeholders are needed.

:), >:(, :o < display these rotated if needed

big picture I'd like them to be short animations / icons to indicate a unit is aggitated, happy, relieved, startled, sleepy etc.

warlock, dark mage wizard sorc "Brainfog": within rank + mod tiles from targeted location within rank + mod range, tiles whose centers are contained get a new top layer: "Brainfog", a translucent light pink. Units standing in "brainfog" tiles have difficulty processing information, and may not attempt to understand which skills are being used or what their full implications are (`information` - rank, no lower than ability to see emotes). Victims roll a very difficult con check to mitigate or avoid effect.

rogue, ranger, martial prowess Skirmisher: Evasive Technique: Unit attempts to avoid area effects by moving up to rank tiles with left-over AP from their last turn by rolling a dex check instead of usual check. the skill's dex check is rank rungs easier than the usual check, +1 rung more difficult for every tile that needs to be traveled. Progressive failure still applies, with units failing the check miserably taking the full effect.

If unit runs out of movement (not dex / base ap, movement) the overage is applied as a penalty to next turn's movement. can be negative, preventing unit from moving efficiently until they catch their breath.

The mechanic of moving to avoid or mitigate an effect is called 'Evade'. Evasive Technique allows units to 'Evade' area effects that the vast marjority of units would be caught out by and forced to immediately roll other stats for.
___
**Units that only escape an attack due to their dexterity (armor equipment gives 15 + dex mod, unit has +2 dex mod, attack rolled on them is 16) must move to an untargeted tile to physically avoid the attack. The inability to do so restricts dex component of armor calculations / can turn near misses into confirmed hits**

martial skirmisher, rogue skill: limbo: No actual movement requirement to `Evade`. difficulty penalty of distance the unit would have had to move still applies, but is alleviated by rank -1. Movement cost still applies

Bard, specialist dancer flex: Blade Dance: 'Movement efficiency +1' for movement spent to `Evade`

^ build and utilize other composable systems as much as possible for these. the same information level used to determine if units are competent to see skill pop-ups and percieve consequences for other units accurately is the same information level brainfog acts on.
Answered 2026-12-01: built as ?426 (Brainfog tile, Fogbank ?? skill), ?427 (emote symbols), ?428 (Evade, Evasive Technique), ?430 (dex dodge, Limbo, Blade Dance); open readings F133 and F135.

**F125. The AI and the curses (wave 26; see ?412).** Grievance is worth 2.0 HP a rung times the fail chance; Paranoia 1.0 a foe less a flat 1.5 for each ally ambush it would cost, so it is held when an ally would ambush. Undone: no price for Hypervigilance's false positives; the 1.5 is a guess, not the ally's damage times advantage; group members get GROUPED +4 on any blow before the worth gate, so a zero-worth skill is cast on a group's target. Best guess: keep; price the quirk later.
Ref: `Scripts/AI.gd`, `Behaviours/grievance.gd`, `Behaviours/paranoia.gd`, `docs/plans/w26-ai-curses.md`.
Answer: **keep for now, parametize behaviors for easy tweaking later. the major cost of hypervigilance is "Rest Efficiency -1", units don't rest well while anticipating disaster and recover health and energy more slowly while resting**
Answered 2026-12-01: built as ?429 (Rest Efficiency, Hypervigilance -1); open reading F134.

**F126. The Druid's pet (wave 26; see ?413).** Pet sits on Sylvan at depth 3 with Field Training at 4, so a Druid without the Sylvan tree has no pet. Best guess: keep; offer Pet elsewhere if you want it for every Druid.
Ref: `Trees/sylvan.tres`, `docs/plans/w26-druid-pet.md`.
Answer: **keep, not all druids will pursue connections with animals and that's fine**

**F127. The Dog's scene (wave 26; see ?414).** The Dog is a Pet on tall tiles only (plain grass stays a Rabbit), not a Beastshape form, and stands unaligned in Meadows (a lancin side broke 6 tests), not in the museum. Undone: a dog bite skill and personality variants. Best guess: keep.
Ref: `Behaviours/pet.gd`, `Scenes/meadows.tscn`, `docs/plans/w26-dog-scene.md`.
Answer: **Give meadows dog instances `Demon`, `Dark` tag, they spawn in packs of 2-6 (difficulty dependent) and have `Opportunist`, they'll attempt evading hostiles while staying close enough to dash and attack themselves, choosing to strike when they think they have a chance to secure a kill safely, gradually becoming more aggressive the longer they exist for**

**Opportunist grants up to 1 nonstacking trickery and persona: 'Curious'**

**long-term memory: units that rest build long term memories. they are less likely to be tricked by the same unit twice, and will get better at finding hiders that reuse the same strategies in similar circumstances (suspicious rocks > rockpiercers, disturbed foliage > hostile rangers etc)**

**thus: a unit who percieves dogs as hostile when they originally presented as "curious" will be more wary of "curious" beasts in the future: checks to defeat trickery become 1 rung easier**
Answered 2026-12-01: built as ?432 (Meadows Dog packs of 2 to 6, Opportunist temper, Curious, memories); open reading F136.

**F128. Hypervigilance's price and the hunted gate (wave 26; see ?415).** Paranoia counts 0.5 HP per landed foe with a hidden non-enemy in range, a guess. The hunted bonus (grudge, orders, hunger, GROUPED) now needs a skill worth above zero, which is broader than the GROUPED complaint, so a worthless blow no longer climbs on a grudge or order either. Undone: the flat 1.5 AMBUSH guess (not damage times advantage). Best guess: keep.
Ref: `Behaviours/paranoia.gd`, `Scripts/AI.gd`, `docs/plans/w26-ai-hypervigilance.md`.
Answer: **I don't have particular opinions on the inner mechanics yet, but paranoia/hypervigilance makes units less prone / protected to surprise, more hostile and wary of allies, and less restful passively**
Answered 2026-12-01: built as ?429 (Hypervigilance: unambushable, hostile to non-side units, trusts no one, rests worse).

**F129. Temper rank steps (wave 27; see ?421).** `Bio.STEPS` are guessed per-rank percentages: harm +25%, feed -20%, hunger +25%, grudge +25%, grudged +25%, grudge blow cap +34%. Flippant stays 18% in code, not the card's 25%. Best guess: keep.
Ref: `Scripts/Bio.gd STEPS`, `docs/plans/w27-temper-params.md`.
Answer: these are fine for now, but parametize them: they should be tweaked for more natural behavior, while testing that needs to happen outside of fresh compile. I should be able to click on a unit instance in editor and adjust their stats, skills, bio, persona, behavior via mouse and keyboard.
Answered 2026-12-01: built as ?435 (`Tuning/temper.tres`, a `TemperTuning` resource editable in the Inspector or Remote tree; the steps, Flippant and Opportunist numbers moved out of `Bio` consts; a unit's own stats, skills and bio were already exported).

**F130. Hybrid check easing (wave 27; see ?417).** Each stat past the first is one rung easier (`EASE_BY` 1); at or below trivial the DC drops 1 per extra stat with a floor of 0 (not 1). Default mode weakest link, BST mean. Undone: the HUD readout does not pass the viewer to `Hybrid.label`; no skill uses a hybrid yet. Best guess: keep.
Ref: `Scripts/Hybrid.gd`, `Scripts/Difficulty.gd`, `docs/plans/w27-hybrid-checks.md`.
Answer: keep? there are definitely a few skills that use hybrid by now when imposing checks unless they were forgotten. any check that acts on "dex and str" or similar is a hybrid check.
Answered 2026-12-01: built as ?431 (the Assault step-aside and `Perception.noticed` use hybrid checks; no other multi-stat check found).

**F131. Fog look shades (wave 27; see ?419).** Overlay constants are guesses: `MEMORY_SATURATION` 0.2, `DARK_SHADE` 0.3 a level (cap 0.75), `HAZE_SHADE` 0.18 a rank (cap 0.6). Best guess: keep.
Ref: `Scripts/Overlay.gd`, `docs/plans/w27-fog-looks.md`.
Answer: keep, make sure they're parametized. would be interesting to make some maps gloomier or hazier than others.
Answered 2026-12-01: built as ?433 (Battle exports `gloom` and `haze`).

**F132. Brain Drain's length (wave 27; see ?418).** Turns = clamp(ceil(blur * rank), 1, rank), so a near miss is shorter. A side's pooled memory goes only when no living member keeps it. Undone: per-unit explored fog is not tracked. Best guess: keep.
Ref: `Behaviours/brain_drain.gd`, `docs/plans/w27-brain-drain.md`.
Answer: keep. I do want units to track known tiles individually but that sounds like performance hell.

Units may remember the locations of wisdom mod + int mod special tiles/locales, and up to wisdom mod + cha mod units/squads.

so an adventurer may remember that there's a pit in front of a chest, and that the urlo shrine is trapped to high hell, just not particularly where returning to the area / getting their bearings after a debuff.

Locale: a place units may remember, often a setpiece in a larger map

the same adventurer may remember there was a pack of orcs north of the shrine, remembering the rough number and that they looked exhausted (low HP)

squads: a way to keep track of combat groups. the player's party is a squad, they'll often team up with an allied faction squad, facing an opposing faction squad. also a way to build out encounters with configurable enemy unit sizes that can scale with difficulty or luck.

Off-screen there's little need to keep track of individual units if they stick to their squad for the most part. upon units getting closer the squad "explodes" into it's composed units off-screen spawning units performing their usual behavior. squads may explode early if scryed / information skills used on them etc.

squads can be as small as 1-3 sirens spawning together or as large as a lancin commander and his 30+ troops or a necromancer and their army of the dead

specialist skills:
rogue, ranger, flex scout spy: add rank to unit/squad placements that can be remembered, with refined and additional detail.
ranger, flex scout, berserker Surveyor: add rank to tile/locale placements that can be remembered, with refined and additional detail.
Answered 2026-12-01: built as ?434 (recalls: places by wis + int mod, forces by wis + cha mod, Spy and Surveyor add rank; Brain Drain sets them aside) and ?436 (squads that explode on approach or scrying); open readings F137 and F138.

**F133. Brainfog the curse or Fogbank the skill (wave 28; see ?426).** The tile is "Brainfog" as you named it, but the Elmon curse already has that name, so the skill that lays the tile is "Fogbank ??". Rename the old curse to free the name, or keep Fogbank? Best guess: keep.
Ref: `Skills/fogbank.tres`, `Skills/brainfog.tres`, `docs/plans/w28-brainfog.md`.
Answer: Tiles, skills, effects can have the same string name, I'd imagine that'd come up quite a lot for effects that create tiles.
Answered 2026-12-02: built as ?447.

**F134. Resting heals HP? (wave 28; see ?429).** Resting never healed HP, so Rest Efficiency only moves Energy and recovery. The path is built (`Vigil.REST_HP`, default 0); 5% a rest broke two tests (idle units healed). Should resting heal HP, and at what rate? Best guess: keep off.
Ref: `Scripts/Vigil.gd`, `docs/plans/w28-hypervigilance-rest.md`.
Answer: Yes resting does recover HP based on con / max HP %, usually a small amount, as natural regeneration.
Answered 2026-12-02: built as ?446.

**F135. Dex dodge in the forecast (wave 28; see ?430).** The dodge (an armor dex miss turned into an Evade) is not in the forecast, HUD odds or the AI, and has no marker. Show it, or leave it as a surprise? Best guess: keep; add a forecast note later.
Ref: `Battle._dex_dodge`, `docs/plans/w28-dex-dodge.md`.
Answer: account for it, dependent on a unit's evalutation and prediction skills and abilities of course
Answered 2026-12-02: built as ?448.

**F136. Opportunist, the temper or the skill (wave 28; see ?432).** The Meadows Dogs' Opportunist is a `Bio` temper, but a siren reaction skill "Opportunist" already exists, and skill names are unique. Rename one, or keep both (one a temper, one a skill)? Best guess: keep both.
Ref: `Skills/opportunist.tres`, `Scripts/Bio.gd`, `docs/plans/w28-meadows-dogs.md`.
Answer: yes bio tempers can be the same as a skill, but yes in this case lets rename temper  to "Opportunistic"
Answered 2026-12-02: built as ?447.

**F137. Squad size by luck (wave 28; see ?436).** You asked for encounter sizes that scale with difficulty or luck. Squad size is `Formation.count(difficulty)` only; luck is not read. Which luck (the party's, `Battle.luck` seed, a stat), and should better luck mean smaller or larger foe squads? Best guess: leave out until you say.
Ref: `Scripts/Squad.gd`, `Scripts/Formation.gd`, `docs/plans/w28-squads.md`.
Answer: parametize spawning to be reduced slightly by luck (max 1 per group). If unit has challenge seeking bio/persona traits eg: predator, the spawn rates are increased instead.
as with everything, parametize the hell out of it to make everything as easy to tweak, modify, and alter by both devs and players
Answered 2026-12-02: built as ?449.

**F138. Recall and squad numbers (wave 28; see ?434, ?436).** Guessed: detail = rank (position fuzz 3 - rank tiles, counts rounded to 4 - rank, condition to 1/(2 + rank)), sight 6 for noticing forces, squads march 2 tiles a turn and explode 1 tile past perception, the oldest recall goes first when slots are full. Nothing reads recalls yet and unexploded squads are not remembered. Best guess: keep.
Ref: `Scripts/Memories.gd`, `Scripts/Squad.gd`, `docs/plans/w28-memory-locales.md`.
Answer: "that should be fine"
Skill: Scout: Unit `Departs`, visits rank squads in a chosen direction, then reports back in tiles traveled / (dex total + (rank * dex mod) turns (`travel time`).
Gives rank intel on targets.
Answered 2026-12-04: built as ?460 (the Scout skill).


**F139. Where Locales and squads are declared (wave 28; see ?445).** No map declares Locales, and only Meadows musters squads (by export), so remembered places and forces only come from special tiles and chance sightings. Which maps should name Locales (a name, an area, tags), and which should start with squads placed? Best guess: leave out until you pick places.
Ref: `Scripts/Locale.gd`, `Scripts/Squad.gd`, `Scripts/Battle.gd`, `docs/todo/systems.md` ?445.
Answer: your call, but 

Meadow locales
Lake: Blobs of water tiles, surrounded by shallows and patches of reeds.

Undines may spawn with Lakes (1-2)

Siren's perch
small rocks may spawn close to shore (2-5 tiles total) with a Siren (1-3) attempting to lure units into the water.


Reeds are like shallows but as `brush` they provide a rank bonus to concealment block line of sight, have an additional movment penalty, and units that rest there attempt to conceal.
Answered 2026-12-07: built as ?484 and ?485 (Lakes, Siren's perch, Reeds); other maps' Locales stay F154.

**F140. The AI and the dex dodge (wave 29; see ?448).** The forecast now accounts for the dodge as the viewer judges it, but the AI still prices attacks as if no dodge exists (passing it broke `ai_tactics` and the starmen no-stall test). Should the AI read the dodge too, at the cost of shifted fights? Best guess: keep unaware until a card retunes those tests.
Ref: `Battle.attack_odds`, `Tuning/forecast.tres`, `docs/plans/w29-forecast-dodge.md`.
Answer: Yes dodge should be included with forcasts.
Answered 2026-12-05: built as ?472 (own-attack odds judged); threat estimates are F147.

**Forcasts should ideally, forcast unless performance inhibiting: include dodge / dexterity ac to the best of a predicting unit's ability

**F141. A predator tag (wave 29; see ?449).** Spawn luck raises groups with challenge-seeking units (aggressive, brave, power_hungry) by `seek_raise`; the tag `predator` is read as a knob but does not exist as a tag or Glossary term. Create it, and which units bear it? Best guess: leave until you name them.
Ref: `Scripts/SpawnTuning.gd`, `Formation.seeks`, `docs/plans/w29-spawn-luck.md`.
Answer: [host 2026-12-10] closed: built as ?474 (line below).
Answered 2026-12-05: built as ?474 (the `predator` tag).

**F142. Memory constants (wave 29; see ?450).** Slots and the long factor (5x) are on `Tuning/memory.tres`, but `FUZZ`, `SIGHT` and the other numbers in `Memories.gd` are still constants. Move all of them onto the resource? Best guess: yes, later.
Ref: `Scripts/Memories.gd`, `docs/plans/w29-memory-tiers.md`.
Answer: [host 2026-12-10] closed: built as ?458 (line below).
Answered 2026-12-04: built as ?458 (onto `Tuning/memory.tres`, `rest.tres`, `area.tres`, `look.tres`).

**F143. Swarm shortcuts' gain, outcomes and promotion (wave 29; see ?451).** The saving is modest (AI turn mean 35.1 to 30.7 ms in squads; plain 30 a side unchanged), squad fights drift in outcome (8v3.5 to 0.5v14 on the busy_fight), and when a commander falls its squad reverts to full turns (no promotion of the next highest charisma). Keep, or promote a successor and retune the drift? Best guess: keep.
Ref: `Tuning/swarm.tres`, `AI._commander`, `docs/plans/w29-swarm-shortcuts.md`.
Answer: if we're measuring in ms we're doing something right. Swarms of units with similar behavior / if it doesn't make sense to promote, may still save time if units would all make the same choice anyways. Will say, expecially with modest savings: we don't want units in different circumstances not showing their true colors to save time. for example: craven units that are injured should highly prioritize saving their own skin, especially if their leader falls.
Answered 2026-12-04: promotion built as ?459; the outcome drift is unanswered.

Optional (each under about 5% value; not queued): wrap "Starpower Generator" onto two lines on the hotbar if the 4 px name feels small (?392, `docs/plans/w22-bar-reshoot.md`).
**rename it "Generator" as well as the tile it creates via refactor**
Answered 2026-12-01: built as ?423 (skill and tile ids and shown names are now Generator).
Answered 2026-12-07: built as ?488 (craven true colors).

**F144. Frail rung and Scout numbers (wave 30; see ?457, ?460).** Guessed: a Frail rung is 3 DC (`Tuning/check.tres` `rung_dc`), so Dark Form at rank II is 6 DC worse against light checks; Scout's cone is 60 degrees, squads and detail equal rank, the report goes to the scout alone, away n full own turns. Keep, or give numbers? Best guess: keep.
Ref: `Scripts/CheckTuning.gd`, `Tuning/scout.tres`, `docs/plans/w30-light-weakness.md`, `docs/plans/w30-scout-skill.md`.
Answer: not sure what frail rung is exactly, your call. rung scaling doesn't preclude a skill from stat, skill, rank, situational etc impact, but gives a baseline for how difficult a check is to pass, usually based on consequences or deviation from conventional solution

Scouts report to their commanders as well. 
Answered 2026-12-07: built as ?489 (reports go up to the commander and leader).

**F145. Left HUD panel with many items (wave 30; see ?463).** The leader card and hotbar column fits a 4-item leader after cutting separation to 1, but 5+ worn items or 3 chip rows would overflow again. Scroll it, show fewer rows, or widen the column? Best guess: scroll.
Ref: `Scenes/UI/hud.tscn`, `docs/plans/w30-screens.md`.
Answer: [host 2026-12-10] closed: built as ?468 (line below).
Answered 2026-12-05: built as ?468 (the card scrolls, with a hint ?475).

**F146. Numbed has no skill or status (wave 30; see ?461).** The Glossary defines Numbed as a concept only; no skill or status applies it by name (Numbing exists as an effect). Should a status "Numbed" exist and which skills lay it? Best guess: leave until you name them.
Ref: `docs/plans/w30-glossary.md`.
Answer: Monsters, Warlocks, druids, clerics, rogues, specialist flex trees may learn: Sting, if appropriate in skill tree. It applies numb. rank scaling up to you.
Passive: Venemous Sting: Sting skills
Weapon: blowgun: Sting gets weapon rank range.
Answered 2026-12-05: effect names lead with their Glossary term (?471); whether a Numbed status exists is unanswered.
Answered 2026-12-07: built as ?486 (Sting) and ?487 (Venomous Sting, Blowgun); the user's 'Venemous' is spelled Venomous (F150).

**F147. Should threat estimates be judged too (polish 3; see ?472).** The AI's own-attack odds read the dex dodge through `Perception.judge`, but threat estimates (`_blow`, `_struck`) still use the unaware odds. Judge them as well? Best guess: keep unaware until the AI misjudges a fight.
Ref: `Scripts/AI.gd`, `Tuning/forecast.tres`.
Answer: try to avoid players thinking "oh that doesn't make sense" where possible. Units that are capable of percieving a dexterous threat and guessing it will have a hard time being able to hit it (at least on its own) should act accordingly.

I'd like both players and AI to have limited amounts of time to think: units can only guess results of a given action (Move, attack, skill use etc) ceil(Wis mod, assocaited stat (str for str martial skills, dex for movement etc.) times per turn.

Game is getting bigger: it's getting more important to follow best software dev practices to avoid system creep getting out of hand: prediction should use shared systems wherever DRY is best applied.
Answered 2026-12-07: built as ?490 and ?491 (threats judged, plus the guess budget, F148).

**F148. Prediction budget formula (wave 32; see ?490).** Built from your rule 'ceil(Wis mod, associated stat) times per turn': guesses a turn for an action kind = max(1, ceil(0.5 x wis mod + 0.5 x stat mod)), the three numbers on `Tuning/prediction.tres`. One pool per stat (str skills share one, dex covers moves), not per skill. A guess is keyed (user, skill, target, target's cell), so the attacker's tile is free to change and re-hovering is free. Hovering spends a guess at once, with no dwell delay, so a mouse sweep across foes burns them; past the budget the HUD shows unknown. Keep, or: average vs the lower of the two mods, a pool per skill, a dwell delay, a HUD counter of guesses left (needs a name)? Best guess: keep.
Ref: `Scripts/Prediction.gd`, `Tuning/prediction.tres`, `docs/plans/w32-prediction.md`.
Answer: think that's ok? instead of a hard cap, predictions take longer the more of them are made (no consume for standard tiles). no delay to cap but afterwards starts taking longer and longer. a player who has planned out multiple move paths before moving may need to waste 2 precious seconds of their turn timer to make a decision. ai units should feel similar pressure: the number of paths they can check are constrained by their wisdom and the stat itself, as well as skills.

Movement plan cost is not spent when evaluating old tiles. skill plan cost is not spent when evaluating the same skills on the same target

short hover confirm before spending while targeting / movement planning. **the confirm takes longer the more predictions made** but for the most part only meaningfully so after soft cap. should feel similar to skill use exhaustion, though can be spammed more of course

Ranger, scoute etc. passive Trailblazer: Make rank additional movement predictions

Answered 2026-12-07: built as ?493 (scoped guesses: a shared wis pool plus each kind's stat overage); the HUD readout is F164.

Answered 2026-12-09: built as ?582 to ?585 (confirm time, free re-checks, Trailblazer; the AI path cap is F200).

**F149. Olent aloofness, grudges and kit (wave 32; see ?480 to ?483).** Olent are neutral and aloof (peaceable until struck; Starmen are neutral but hunt). Kit applied at spawn: tag `void`, a temperament from sullen=vindictive, serious=brave, anxious=timid, composed=opportunistic, reserved=stoic, agitated=aggressive, calm=compliant, one gambeson, and one role weapon per scene, no trinket. A blow sets a grudge that makes the striker and every Olent mutual foes with no decay. Questions: should every neutral side be aloof; does the striker's whole side count; can a grudge be soothed (Sing, bond, time); should an attack be witnessed before it provokes; what do Olent do on their own turn (they idle); a per-role basic template for gear; the unused void sprites. Best guess: keep.
Ref: `Factions/olent.tres`, `Scripts/Read.gd`, `docs/plans/w32-olent.md`.
Answer: attacking neutrals should result in negative bond. push a side hard enough depending on their temperment and yes they should turn hostile. whether or not the entire side turns against a faction should depend on the unit temperments themselves: individualist / more selfish behaviors

Answered 2026-12-09: built as ?586 to ?588 (neutral bonds, turning by temperament).

**F150. Venomous spelling and Venom numbers (wave 32; see ?486, ?487).** Your text read 'Venemous Sting: Sting skills' (cut off). Built as Venomous Sting (spelling corrected): Sting skills also poison, Venom 0.04 max HP a turn per rank for rank turns, Blowgun +1 range per item rank to sting-tagged skills. Sting is on monster, warlock, druid, cleric, rogue by Role.options and on the specialist flex tree, 3 AP. Confirm the spelling and the passive's effect. Best guess: keep.
Ref: `Skills/venomous_sting.tres`, `Effects/venom.tres`, `docs/plans/w32-sting.md`.
Answer: [host 2026-12-12 default] keep the corrected spelling "Venomous Sting" and the passive as built; Venom 0.04 is a knob (`Effects/venom.tres`).

**F151. Sprite piece names to review (wave 32; see ?476).** The split tool named 12 pieces by sight (medium or low confidence): monster-void-shade-blue, monster-void-robed-mage-staff, monster-void-knight-sword, monster-soldier-gray-helm, monster-cultist-red-blade, monster-brawler-brown-spear, monster-archer-brown-bow, monster-void-knight-purple-shield, monster-wildling-red, weapon-wood-bow-2, item-box-gray, icon-orb-orange. Loose fragments are misc-part-1 to misc-part-6. Rename any in names.csv. Best guess: leave until you review.
Ref: `Assets/sorted/sheet-base-sprites-void-shades-monsters-auto/names.csv`.
Answer: *settled by answers-2026-12-22-sheet.md E2: names stay ` ??` on a review list; no per-name question.*

**F152. Placeholder swaps that were guesses (wave 32; see ?479).** Skeleton, Sorcerer and Cleric took your renamed sprites. Guesses: Blinthe from unit-halfling-leather-suave, Bulwarker from monster-gray-armored-knight, Scrapper from unit-body-swordsman-gray. Keep or revert (the old drawn placeholders are in git). Best guess: keep.
Ref: `Units/Blinthe.png`, `Units/Bulwarker.png`, `Units/Scrapper.png`, `docs/plans/w32-placeholders.md`.
Answer: I think Blinthe has his own sprite elsewhere, call the new halfling "Dean". 

Scrapper > Mercenary-chain-2h-sword
Bulwarker > Alloyed Golem

Answered 2026-12-09: built as ?589 to ?591 (placeholders restored, the rename, Dean).

**F153. New Locale tags (wave 32; see ?492).** Encounter Locales wanted tags `camp`, `lattice` and `perch`; mechanic.py needs a colour per tag and a new tag is your call, so they were dropped and the Locales carry only coloured tags. Add them? Best guess: leave until a rule reads them.
Ref: `Scripts/Locale.gd`, `docs/plans/w32-encounter-polish.md`.
Answer: you can give the locales their own colors, colour doesn't have to be unique right? use best judgmeent

Answered 2026-12-09: built as ?592 (the tags with their own colours).

**F154. Encounter gaps not built (wave 32; see ?492).** The audit found: no Brainfog patches (the tile sets need a source edit) in Museum, Meadows or Envoy; no encounter with dark zones or a darkvision or lightvision user (a Wraith or Seraph encounter, or a gloom setting); Olent only in the Envoy (neutral wanderers in Meadows or the Nexus?); Scout only on Olent, no Scout squad in Meadows and no Squads in the Nexus; Museum has no area_tags (indoors). Which do you want? Best guess: leave.
Ref: `docs/plans/w32-encounter-polish.md`.
Answer: leave, give museum a holy temple area with multiple healing shrines, and an unholy temple area with hidden traps, visible stew, and a sinigular energizing shrine at the center. each are locales

Answered 2026-12-08: built as ?551, ?552 (temples, Energizing shrine; weeds and foliage ?550).

**F155. Camera numbers (wave 32; see ?477).** Guessed on `Tuning/camera.tres`: zoom 0.5 to 3.0, damping 14/s, wheel step 1.12, pan gain 1.5, bounds margin 48 px; zooming about an off-centre point stops follow, a hand pan. No keyboard zoom action and no Settings entry yet. Hand-check on a trackpad and touch. Best guess: keep.
Ref: `Tuning/camera.tres`, `Scripts/Lib/PanZoomCamera.gd`.
Answer: panning from drag needs to be much, much more sensitive, current should be absolute least sensitive, configurable in settings. zoom is oK

Answered 2026-12-08: built as ?566 (one pan slider for drags too, default x8).

**F156. Reeds have no sight-screen cue (wave 32; see ?484, ?485).** Reeds block line of sight (`Battle.screened`) and conceal a resting unit, but nothing on the HUD shows that a shot or sight is screened, and the AI does not avoid or seek reeds. Tall grass is not brush (you said reeds only). Add a cue, and should Tall grass screen too? Best guess: leave until you see it in play.
Ref: `Scripts/Battle.gd`, `docs/plans/w32-meadow-locales.md`.
Answer: tall grass isn't brush it's difficult terrain. new tiles Weeds / Foliage: like reeds but doesn't get units wet / doesn't count as water.

Answered 2026-12-08: built as ?549 and ?550 (tall grass, Weeds, Foliage as sight cues).

**F157. Craven numbers (wave 32; see ?488).** Guessed: a craven herds only at 80 percent HP or more, not hurt since last turn and with its leader standing; flight reach doubles once the leader falls; a leader is the squad's top-charisma commander or the party leader. Keep, or give numbers? Best guess: keep.
Ref: `Tuning/swarm.tres`, `docs/plans/w32-true-colors.md`.
Answer: for most behaviors have them tunable by rank, this is a fine rank 1 default

Answered 2026-12-08: built as ?554 (rank-scaled craven and other behaviour numbers).

**F158. The 1/3 'mac' reading (wave 33; see ?494, ?495).** You wrote '1/3 caster or specialist mac' for Reach Defenders. Read as MAX: at most 1/3 (`outside` 0.34) of a squad's rank and file may be part-casters, specialists or rangers; the rest martial. Right reading? Best guess: keep.
Ref: `Tuning/army.tres`, `Armies/reach_defenders.tres`, `docs/plans/w33-armies.md`.
Answer: keep not super important on specifics here just make sure it's dynamic: if I add new  units later they should spawn as part of  existing armies no problem if they're both tagged correctly

Answered 2026-12-08: built as ?546 to ?548 (evaluation by stat, Trained Eye).

**F159. Army and squad numbers (wave 33; see ?494, ?504).** Guessed: strength = worth (BST + level) squared, so 8 goblins ~ 1 dragon ~ 2 trolls; squad budget 400 at difficulty 1, a unit joins at 0.5 of its strength covered, at most 8 rank and file, 3 to 5 squads 4 tiles apart; the Olent Vanguard at 0.8 of the budget (20 heads). Keep, or give numbers? Best guess: keep.
Ref: `Tuning/army.tres`, `Tuning/void.tres`.
Answer: that's the right direction

Answered 2026-12-08: built as ?559 and ?560 (army knobs, leads, Hexbinder).

**F160. Army draw rate in random encounters (wave 33; see ?497).** A Meadows demon spawn draws an army 20% of the time, at half the squad budget, with its general 25% of the time. Luck does not size armies. Keep? Best guess: keep.
Ref: `Tuning/army.tres`, `Scripts/Meadows.gd`.
Answer: not into specifics but make sure it's easy to change later / adaptive when more units are added without too much manual tuning: spawn pool weight instead of raw %?

Answered 2026-12-08: built as ?562 (the weighted Meadows draw).

**F161. Partner control numbers (wave 33; see ?498).** A partner stronger than its keeper obeys at 70% + 10% a bond rung + 4% a keeper wis mod, minus 30% per whole multiple it outstrips the keeper (clamped 10 to 97%); a refusal Disturbs it for a turn so it acts on its own. Rabbit and Dog are never affected; the pair starts at bond 50. Keep, or give numbers? Best guess: keep.
Ref: `Tuning/partner.tres`, `Scripts/Partners.gd`.
Answer: the specifics don't concern me yet. Behavior adds modifiers. Loyal being the highest bonus and defiant being the highest penalty.
Defiant: prio to what a leader *doesn't* want to do (invert), though with bravery. Defiant behaving units get advantage on trickery checks and have a knack for also knowing what *enemy* leaders don't want either, also assigning inverse prio based on percieved enemy leaders: opposes authority

Answered 2026-12-08: built as ?555 (control modifiers) and ?556 (Defiant).

**F162. Army and unit names (wave 33; see ?496, ?504).** Your names went in as given (Witch Corp., Reach Defenders, Voidriders, Witch, Witch General, Young Dragon, Ranger General). AI-made with ??: Void Tamer ??, Reach Paladin ??, Hexbound Host ??, Olent Vanguard ??, Olent Warden ??. Rename any? Best guess: keep until you pick.
Ref: `Armies/`, `Scenes/`.
Answer: Hexbinder instead of hexbound host, 

Answered 2026-12-08: built as ?558 and ?560 (tags, Hexbinder).

**F163. Void gravity radius and pull (wave 33; see ?502).** Guessed: a loose or floating unit (or one on void) within 9 tiles of a Void Pit is drawn 1 tile a turn toward it and falls if it ends without footing; fliers are loose only over void. Keep, or give radius, pull and who counts as loose? Best guess: keep.
Ref: `Tuning/void.tres`, `Scripts/Gravity.gd`.
Answer: rank radius, unit gets a dex-strength check

Answered 2026-12-08: built as ?553 (gravity rank and resist).

**F164. HUD guesses-left readout (wave 33; see ?493).** The prediction budget has no readout of guesses left on the HUD (no cheap place in HUD.gd; `Prediction.left()` is the hook). Where should it show? Best guess: a small counter by the forecast.
Ref: `Scripts/Prediction.gd`, `docs/plans/w33-prediction-scoped.md`.
Answer: yeah small circle by forcast. counters should tick down smoothly with bottom number dropping and fading quickly, replaced by new number fading in, for each use in rapid sequence fo 

Answered 2026-12-08: built as ?565 (guesses-left circle) and ?564 (TickCounter).

**F165. Skill-design lint thresholds and inferred renames (wave 33; see ?501).** `skill.py check` flags a rank numeral in a name and names over 5 words (guessed). The 8 recorded renames (Generator, Enmity, Meathead, Divinity, Grappled, Opportunistic, Fixation, Personify) were read from the history and your answers; Personify and Fixation are only 'user-chosen-ish' (Fixation is AI-named, only moved off Focus). Confirm the thresholds and the list? Best guess: keep.
Ref: `docs/skill-design.md`, `Util/skill.py`.
Answer: keep

Answered 2026-12-08: keep (no build).

**F166. Sprite recategorizing by eye (wave 33; see ?499).** 7 monsters became units (dark or non-yellow eyes, human body) and 9 void bipeds unit-olent-*, all judged by eye on contact sheets, skin tone and eye colour. Anything wrong (a unit that should stay a monster, or the reverse)? Best guess: review the 16 renames listed in the plan.
Ref: `docs/plans/w33-sprite-recat.md`, `Assets/sorted/*-auto/names.csv`.
Answer: don't suppose these could be thrown into a .md file with integrated images visible in visual studio code so i can check more easily? probably not in which case text file for corrections and basic html with name image refs so I can lightning round make corrections to each set side by side

Answered 2026-12-08: built as ?569 (sprite review tool).

**F167. The lore of the void (wave 33; see ?503, ?505).** The glossary text on the void (no stars, gravity among the astral, no light escapes), the darkness levels (sky 1, pit 3, gloom 1.4), the nebulous placeholder art and the three-cloud ring layout are mine from your two sentences. Right in spirit? Best guess: keep.
Ref: `docs/g-glossary.md`, `Tuning/void.tres`.
Answer: probably keep? create a initial scenario / gamut tower entry for Olent Incursion

Answered 2026-12-08: built as ?563 (the Incursion in Gamut's Tower).

**F168. Licence and author for the addon (wave 34; see ?513).** `addons/smooth_pan_zoom/` is ready to publish but has no LICENSE and an empty `author` in `plugin.cfg`. Which licence (MIT is usual for Godot addons), and under what name? Best guess: leave it until you choose.
Ref: `addons/smooth_pan_zoom/plugin.cfg`, `addons/smooth_pan_zoom/README.md`.
Answer: cc0: no strings, hold off on publish until polish

Answered 2026-12-08: built as ?520 (CC0 licence).

**F169. Pan feel numbers and Android (wave 34; see ?510, ?511).** Slop 8 px mouse and 18 px finger, friction 5/s, glide min 40 and max 6000 px/s, trackpad scroll following the fingers 1:1 are guesses, tested with synthetic events only (no real trackpad or phone). Does it feel right on your Mac, and on a phone (does Android send touches as well as the pan gesture the 250 ms mute guards against)? Best guess: keep until you try it.
Ref: `addons/smooth_pan_zoom/pan_zoom_settings.gd`, `Tuning/camera.tres`.
Answer: mac scroll is way too slow, reasonably smooth I think?, can't speak on android but use best practice.

configurable pan and zoom sens from settings, zoom is pretty good / little high sens but ok default

Answered 2026-12-08: built as ?515 to ?517 (sensitivity, mouse drag, reset key).

**F170. The left panel at tall windows (wave 34; see ?514).** At a 480x293 design view (a big hi-DPI window) a unit's hotbar of five fits one column, so the panel is 74 px (15%) with names cut ("Working Knowl") and the title wrapped; at 480x270 it is two columns, 192 px. Should one column be as wide as its longest name instead, up to the cap? Best guess: keep.
Ref: `Scripts/HUD.gd` (`_fit_bar`, `BAR_SHARE`).
Answer: keep that's fine, marquee scroll names that are cut off though. there should be an exisisting component for that, if not make one / ensure it is easily reusable wherever it may be needed

Answered 2026-12-08: built as ?519 and ?521 to ?524 (marquee, Skills bar, Party, AP bar; the roster and title still clip, F174).

**F171. Pan and zoom curves (wave 35; see ?515, ?516).** Pan slider 0 = today (x1), x16 at 100, default 50 = x4; zoom 0 = x0.2, 75 = today, 100 = x1.5, default 60. Synthetic events only. Does the default pan and zoom feel right on your Mac? Best guess: keep.
Ref: `Tuning/camera_feel.tres`, `Scripts/CameraTuning.gd`.
Answer: [host 2026-12-12 default] keep; the curves are knobs in `Tuning/camera_feel.tres`, retune by feel.

**F172. The reset key and the long hold (wave 35; see ?517).** `\` short press resets pan and zoom; a hold of 0.5 s (a guess) goes back to the battle view and closes every window through cancel(), the same as Esc. You wrote "may confirm options / end skill uses": no option panel confirms anything today, so nothing is confirmed. Should a long hold confirm something? Best guess: keep as Esc.
Ref: `Scripts/HUD.gd` (`back_to_battle`), `docs/plans/w35-camera-settings.md`.
Answer: [host 2026-12-12 default] keep as Esc (the best guess); a long hold confirms nothing until some panel has something to confirm.

**F173. Leader selected by default and the left bar fade (wave 35; see ?518).** The leader is selected at start; Esc steps back to the leader then to nothing; the left bar fades when nothing is selected. A known wart: when the bar hides the camera's safe rect widens and the map shifts a little. Acceptable? Best guess: keep; a card could stop the shift.
Ref: `Scripts/HUD.gd`.
Answer: [host 2026-12-12 default] acceptable; keep. A card to stop the map shift is a polish item (HUD), backlogged in docs/plans/duet-backlog.md.

**F174. Names that still clip (wave 35; see ?519).** `MarqueeLabel` scrolls cut skill slot names only. The right column's party roster names and the unit card title (which wraps) still clip or wrap, so F170 is partly done. Should the title scroll rather than wrap? Best guess: roster names scroll in the Party window, the title keeps wrapping.
Ref: `Scripts/MarqueeLabel.gd`, `Scripts/SkillSlot.gd`.
Answer: [host 2026-12-10] closed: roster names and the card title marquee-scroll, built as ?544.

**F175. The Skills bar and Party window (wave 35; see ?521 to ?523).** Skill points light the Skills button with a count; heading is SKILLS; a Settings option puts the bar along the bottom (hotkey bottom left, muted); Party is its own panel beside the left panel (you said "left side"). The Guide page and code still say "hotbar", Party has no key of its own (P is invite), and the damage flash was only node-tested. Rename the Guide page? Best guess: yes, and keep P as it is.
Ref: `Scripts/HUD.gd`, `Scripts/SlotColumns.gd`, `docs/plans/w35-skills-bar.md`.
Answer: [host 2026-12-10, from your words in answers-2026-12-08.md: "rename hotbar to: skills"] Yes: rename the Guide page "Hotbar" to "Skills" (UI text only, code names stay); P stays invite.

Answered 2026-12-10: no change, see ?664 (the page is already 'The Skills bar'; asked as F237).

**F176. The integrated AP bar reading (wave 35; see ?524).** Read as one bar [skill | base | dex] with the planned pool at the front (full strength, others soft) and 25% of the neighbour fading in; planned spend drains the front pool first, then base. Colours #7cc4ff, #f0e08c, #f2b274. Matches your picture? Best guess: keep.
Ref: `Scripts/SegmentedBar.gd`, `Tuning/hud.tres`.
Answer: [host 2026-12-12 default] keep as built; colours and the 25% fade are knobs in `Tuning/hud.tres`.

**F177. Judgement tiers and "those stats" (wave 35; see ?525 to ?526).** Your text breaks off at "with middling wis units may only be able to evaluate certain stats, those stats": read as the viewer's own best stat plus its two ring neighbours (alternative: the physical three). Cut-offs by the level words: serviceable 12 full, middling 8 some, low 6 triad, negative 3 two adjectives, below that one. Two finer words, negative and dismal, now sit under "nonexistent". A low-wis ally still shows traits, not tiers (old rule). Which reading? Best guess: keep.
Ref: `Scripts/StatScale.gd`, `Scripts/Judgement.gd`, `Tuning/judgement.tres`.
Answer: [host 2026-12-12 default] keep the reading (own best stat plus its two ring neighbours); cut-offs are knobs in `Tuning/judgement.tres`. A low-wis ally keeps showing traits, not tiers.

**F178. Sycophant and poor charisma (wave 35; see ?527, ?528).** Skew 0.25 (allies and itself x1.25, foes x0.75, stats only), the leader's wis check at the standard DC, near 6 tiles; poor charisma drops shared detail one level per cha level below serviceable and shares nothing at low. No Sycophant unit exists yet (`unit.py --behaviour sycophant`). Numbers right, and should one be made? Best guess: keep; add a Sycophant unit when an encounter wants one.
Ref: `Tuning/judgement.tres`, `Scripts/AI.gd`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats; add a Sycophant unit when an encounter wants one.

**F179. Prediction blur and self-awareness (wave 35; see ?529 to ?531).** Spread = max(0.3 - 0.05 x wis mod, 0.05) + 0.15 per guess past the budget; self-aware = wis mod >= 1 (no property or tag yet); flash 6 -> 2 rad/s, strength 1 -> 0.4. Not built: blur on the likely/even/unlikely brackets, and target reserves taken (`Battle.foresee` is HP only). Should self-awareness be a tag, and blur the brackets? Best guess: a tag later; blur the brackets.
Ref: `Tuning/prediction.tres`, `Scripts/Prediction.gd`.
Answer: [host 2026-12-10, from your words in F184: "Ideally should be composed of the same system so improvements to one carry over to the other"] Blur the likely/even/unlikely brackets with the same spread, and take target reserves into the forecast. Self-awareness stays the wis-mod rule, with no tag until something else needs one.

Answered 2026-12-10: built as ?661 (brackets blur by Prediction's spread; reserves a hit takes).

**F180. Gossip, rest and "aggravated" (wave 35; see ?533 to ?535).** "Tea Time" read as Tea Talk; "aggravated but not outright hostile" read as the `avoid` attitude (very hard); a foe can never be gossiped with; combat Gossip at -1; flat DC; one charge per rank, at most cha mod. The in-battle prep uses (Surveyor etc.) are spendable through `Battle.prepare` only: the HUD click is not wired, as a click in battle already means walk, select or cast. Wire it? Best guess: a button on the card while the unit is rest-eligible.
Ref: `Scripts/Battle.gd` (`gossip`, `prepare`), `docs/plans/w35-gossip-rest.md`.
Answer: [host 2026-12-12 default] keep; a rest-eligible button on the unit card is a HUD item, backlogged in docs/plans/duet-backlog.md (the best guess).

**F181. Leaders' reach (wave 35; see ?532).** Read as: at end of turn, a leader (the player's unit and each squad commander) hears forces beyond its sight from allies within its cha mod, only those within its cha total tiles, kept at the ally's detail; forces only, not places. Right? Best guess: keep.
Ref: `Scripts/Memories.gd`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F182. The Siren's Sing look (wave 35; see ?536).** Sing now makes a tricked viewer read an ally Healer ?? with Heal in its kit (`shows_skills`), needing Alluring's persona to reach. Claimed tags were tried and dropped (they made the Siren easier to see through). Is Heal the right support skill to show, and is a skill list the right shape? Best guess: keep. Also undone: no HUD marker tells you an illusion is one once you see through it.
Ref: `Skills/sing.tres`, `Scripts/Perception.gd`.
Answer: I'ts fine if Sing presents as 'Sing' it has a support effect for allied units and that's how its percieved by tricked units. give skills that don't tip off tricked units 'Subtle', Sing has 'Subtle'.

Sirens present as 'Songstress' to tricked units rather than an actual healer

Answered 2026-12-10: built as ?600 (Sing is Subtle, Songstress; the tip-off rule).

**F183. The Illusion spells (wave 35; see ?537 to ?541).** Lure +2 movement a tile within rank - 1 (applies to the tricked only), duration 3 + 1 a rank, trickery rank + cast stat mod; Gamut stuns for 1 turn on a failed final look; Puck's stats are really 15 + rank (so "inflated BST" is literal). All three sit on the Illusion school tree, no prerequisite. Names for review: Cherub ??, Lure Siren ??, Perfect Person ??, Illusory ??, Convincing ??, Healer ??. Right? Best guess: keep; rename on your word.
Ref: `Tuning/illusion.tres`, `Trees/illusion.tres`, `docs/plans/w35-siren-illusions.md`.
Answer: Real names: Siren, Decoy, Distraction, adjective "Illusory" so detected display name would be Illusory X

rank scaling and fine details I leave to you, subject to balancing from collected statistics: spells and skills should have somewhat similar baseline WR%. details on that to come.

The fantasy we're actualizing here: illusions used to obstruct, distract, and front.

Puck's Perfect Person should be seen as Persona-trickery stat bluffing, perceptive units seeing through the front would reveal an illusory nature as opposed to an anxious or dishonest one.
^for statements like this that's just good to keep down for future feature reference / as it comes up, don't feel the need to literally write down "illusory nature as opposed to an anxious or dishonest one" to be displayed in UI" it's there to inform agents and implementors of intent, particularly main sessions and floaters. Don't implement anything that would be weird or over-concrete as a final product

Illusion spells: rank + cast mod makes detection more difficult. Lasts rank rounds
Projection: displace own image rank tiles in a different direction. it mirrors movements. units percieving caster get advantage determining whether there's an illusion present in general (vibe) add a ? to end of name for caster and projection.


if a mirror does something the caster can't do that is likely an immediate tip off (walking on void, swimming through air etc): check difficulty reduced when there is dissonance between caster action and projection location.

Hazard: Creates an illusory hazard. Unit can change the nature of created images by recasting instead of selecting a tile, otherwise it'll be either a biome/tileset/battle default if specified, or a pitfall.

Danger Zone: Populate a locale with illusory hazards. If outside of a locale a locale will be created: Point of Interest (PoI). Density determined by rank.

passive, Mentalist: Tricked units take Illusion Damage. Convincing a unit of something makes it more true in their mind: they percieve damage and healing as taken by illusionary creations to be real and when tricked by fronting units will take more or less damage as if the unit was honest.

illusion damage lasts rank rounds, if aware it is illusory damage, units may also recover wis mod HP from illusion damage on resting (usual rest recovery rules for HP but with wis: 0 and negative mods recover 1 every so many rests).

Ilussion damage looks normal to the unit itself, is more difficult for other units to percieve (unit HP will appear higher than normal). For units aware the source is an illusion, illusion damage appears as a ghastly pale white-blue recoverable HP segment on a unit's healthbar.

Units that attempt to use a healing skill but don't heal as much as they think they should have become suspicious: they get a free investigation check on the source and a ? will appear on unit's current health (same as numbness / situations where unit knowingly cannot accurately evaluate a unit's health)

^ use composition / if there are overly concrete systems make them more composable: a variety of situations may occur where a unit's actual HP is unknown (partial persona front success of unit putting on a brave face, numbing etc.).

Lunaire: Attack unit with illusory fire. `Blur` they'll still take illusory damage if they pass, just less of it and they'll be aware of the true damage type. Otherwise presents as fire damage.

Answered 2026-12-10: built as ?601 to ?607 and ?612 to ?617 (names, rank rounds, Projection, Hazard, Danger Zone, Mentalist, Illusion Damage, Lunaire); the win-rate baseline is ?628 (F212).

Answered 2026-12-10: Brave Face was already built in w42 (?662, a partial Persona front); verified in w43 (?666), nothing to wire.

**F184. Evaluation by stat and Trained Eye (wave 36; see ?546 to ?548).** Overage counts only above a wis mod of 0 (an average stat lends nothing); the lent wisdom is 1 score point a mod (2:1); Trained Eye 1:1 for mods up to rank; a SOME reader judges its best stat and the two ring neighbours; Prediction does not use Trained Eye. Right readings?
Ref: `Scripts/Insight.gd`, `Scripts/Judgement.gd`, `Skills/trained_eye.tres`.
Answer: Predicton should use trained eye: for all purposes unit is better at evaluating others, and can choose their battles with better accuracy. Ideally should be composed of the same system so improvements to one carry over to the other without undue consideration.

This is something we very much need to look out for as project complexity grows.

Predicting success / best actions should ideally be something ai is good at and something the player's units they are controlling can offer: just look at how many moves can be predicted ahead in chess.

Based on unit behavior and stats, player unit should indicate their preferred course of action via pulsing, subtle glow on tiles they want to move to and units they'd prefer to use offensive/supportive skills on. For commanded units their own analysis is throttled by their abilities / charisma as well as leader charisma / wisdom (what does a commanded unit want to do? what can they communicate to the leader as far as strategy in the heat of battle?) there may be benefits to trusting a unit's judgement, should it be sound.

Basically units plan moves like chess engines but to a dramatically limited extent (predicting enemy behavior and outcomes), and of course with many more variables at play. If we need a cap int mod prediction depth, wis mod prediction breadth. use existing prediction / behavior system, dumb / less analytical units really just act within their nature / around behaviors and feelings.

Anxiety: is a behavior modifier. Failing a cha-wis-wellbeing check units get anxious if an attack doesn't work on an enemy (immunity / successful defense with wide margin) or if a support spell doesn't work on an ally (can't physically heal illusion damage). this should present as a unit being dissapointed they weren't successful via emote, for units that percieve such a thing (radial squiggles, subtle unit jitter on gain). Anxiety restricts prediction depth and intelligence, and reduces weight of good behaviors for descision-making

Anxiety checks get harder the more of them a unit has to make / particularly the more of them a unit fails (emote radial sqiggles and jitter intensify), but units with a sound mind can keep their composure for quite a while

Wellbeing can be described as a units percieved HP, exhaustion, and debuff load. details up to you on how that converts into a mod that can be used for hybrid checks.

Answered 2026-12-10: built as ?608 to ?611 (Prediction shares Trained Eye, depth and breadth), ?618 to ?620 (Anxiety, wellbeing) and ?621 to ?624 (suggestion glow and trust).

Answered 2026-12-10: built as ?646 (partly: offensive suggestions were already covered by w38; boon support and a Settings toggle added).

**F185. Terrain numbers and temples (wave 36; see ?549 to ?552).** Tall grass 2, Weeds and Foliage 3 (identical but art), foliage where noise > 0.62, weeds where noise > 0.55, Energizing shrine +0.2 AP, the holy temple (5 shrines) and unholy temple (6 hidden spikes, 5 stew, 1 Energizing shrine) at (11,1,7,6) and (20,1,7,6). Should Weeds and Foliage differ in rules (sight, speed)? Other maps' Locales stay open (F154).
Ref: `Tuning/locale.tres`, `Terrain/`, `Scripts/Locale.gd`.
Answer: Whatever works, parametize it make it real easy to change later / in editor if need be. I should ideally be able to tune base resource properties / instance properties in godot editor for modular level design / procedural dungeon design, as well as painless balancing and tweaking during agent sessions later.

Answered 2026-12-10: built as ?594 (ranges on the tunings, `Battle.tile_ranks` per-instance rank; see F205 for the rest).

**F186. Gravity resist (wave 36; see ?553).** Gravity reach is its rank in tiles (void pit 9); a pulled unit resists on a Hybrid str_dex check (weakest mod, eased a rung) against a standard DC at rank 3. Right feel?
Ref: `Scripts/Terrain.gd`, `Tuning/void.tres`.
Answer: yes, reduce base rank of void tiles to 1 for most maps, it should mostly come up for traps and spells or set pieces revolving around it but otherwise it's a filler tile for void scenarios.

Answered 2026-12-10: built as ?595 (void pit gravity rank 1).

**F187. Rank-scaled behaviours, control modifiers, Defiant and the shared intent (wave 36; see ?554 to ?557).** Step sizes (craven_hp 0.1, craven_reach 0.34, others 0.25); control modifiers (loyal +0.25 to defiant -0.3); Defiant's guard fraction 0.5 and its edge on trickery; the guide read (leader, else nearest ally within 6). Not done: stoic, helpful and pragmatic have no numbers.
Ref: `Tuning/temper.tres`, `Tuning/judgement.tres`, `Scripts/AI.gd`.
Answer: make em parametized and subject to tweaks later, no opinions on the exact values until we have testing context. players should look at a behavior, think "ah if this ally has it, they'll do this more in fights" and be mostly correct. Being able to instill loyalty in an animal companion or party member should be coveted and non-trivial to achieve. Rangers get loyal companions on contingent they are respectful partners / devote skill points into developing their ability to work with their companions

Answered 2026-12-10: built as ?596 (Loyal and positive control are earned; see F205).

Answered 2026-12-10: built as ?647 (Loyal gained in play: rapport and devoted, the AI follow gated on it).

**F188. Army knobs, leads and draws (wave 36; see ?558 to ?562).** pick_power 0.5, tag_weights (summon 0, dangerous 0.5), army_pool_power 0.5, encounter_weight 0.25 (was 20%); leads and partner kinds per army; Hexbinder solos at 25%; and Reach Defenders can now draw an Olent Warden as general because armies are tag-driven. Limit armies to their own faction, or keep the mix?
Ref: `Scripts/ArmyTuning.gd`, `Armies/`, `Scripts/Meadows.gd`.
Answer: Army general election goes to most suitable leader. Generals give broad orders to their army leaders, and otherwise act within their own alignment / as part of their own strategy

Blitz: hard, mobile offense as defense
Turtle: Hold position and poke, rearrange defenses to keep front-liners safe and standing / freshly rotated.
Tactical: leaders and their parties do what they are best at with a greater level of independence.
- Quash: answer enemy forces in a certain place, reactive defense focus on disruption
- Logistics: support other squads from safety
- Harass: maintain presense / heavy poke, force attention and consideration of foes
- Mission: accomplish a goal such as eliminating a unit or occupying a certain area at all costs.
Survive: avoid conflict and hold ground when cornered / create space for safety
Subjigate: slow and steady, assault without overextending

^ units may need to calculate exposure of certain moves when following these strategies, these strategies apply a behavior to commanded units.

Specialist general: Order: issue strategy commands to rank + cha mod units, apply chosen behaviors (chose up to rank different behaviors) to up to rank + cha total units in army as part of this action. High AP cost low reserve cost.

Units targted by default are selected leaders and their reports, or individually selected reports.

Ranger / flex tamer: Heel: 

Caster general: Compel: Order, but for summons. Use rank + cha mod + int mod, limited to simple strategies (no Tactical)

These target rank + cha mod + int mod summons
Wrangle: Summons attempt to move towards caster
Roam: Summons spread out and explore
Haunt: Summons focus a single unit
Unleash: Summons initiate a relentless assault in a chosen direction. They accept no further commands, except to disincorperate.
Release: Summons dissappear. Cheap AP / reserve cost.

Martial general: these use rank + str mod + cha mod for scaling
Marshal:  Issue an aggressive strategy to units like Order. rank + cha mod + str mod units ordered, no limit on reports ordered when targeting leaders. Ordered units gain anxiety based on rank, aggressive strategy behavior given has increased weight based on rank.
Muster: Allies move towards unit.

Answered 2026-12-10: built as ?649 (strategies, generals and election) and ?650 (Order, Compel, Release, Marshal, Muster and the ranger beast skills).

**F189. The Incursion in Gamut's Tower (wave 36; see ?563).** The Olentian Incursion is the third portal of Gamut's Tower with no rewards listed; the Astral Envoy stays hand-placed. Rewards, and the Envoy as an Army?
Ref: `Dungeons/olentian_incursion.tres`, `Scripts/Incursion.gd`.
Answer: Envoy as an army sounds great. there are a *lot* of things listed statically that shouldn't be listed statically. monsters for each encounter should be shillouettes / hidden until discovered. same with drops. units may be able to discover knowledge via other means.

new dungeon Librarium: mazes of shelves guarded by crazed scholars and rogue creations. Rewards are invariably books, skill books, knowledge books etc.

Consumable drops
(place name) Brochure: rare, add rank to knowledge of dungeon drops
(place name) Dungeoneering/Exploration Guide, epic, add rank to knowledge of dungeon monsters and dungeon mechanics.
(place name) Atlas: legendary: add rank to knowledge of dungoen drops, dungeon monsters, dungeon mechanics, dungeon secrets.

Need a procedural maze algorithm that creates winding shelves separated by larger atriums. the atriums have setpieces / enemy spawns.

enemies: 
Battlestack: animated books, drop pool is *dramatically* reduced dungeon drop pool, players should be happy to basically get double drops from this dungeon now and then defeating 6+ stacks per run.
Battlestacks spawn riding eachother, one tile may have 5+ enemies on it (usually 1-3)

FIFO: books on top of the stack recieve damage. At low health a book may 'Pop' themselves from the stack away from attackers and hop onto a stack with less books on it.

Battlestacks have a wide variety of skills they can use, but aren't very good at using them. Players should feel surprised that they have access to a certain class skill and can use it in a good situation, but overall effect should still be that of rank-and-file chaffe.

Golems, appropriate for difficulty, at times stationed in pairs at mouths and entrances to hallways.

Statues, they look like golems, but don't animate by themselves.

Patrons of the Librarium:
Demonologist: Creates a meadow portal near enemies, summons demons from a distance and attacks with weak dark magic attack spells otherwise.
Trait: (tag) afficionado: Unit is familiar with a certain subject(s), and expect usual behaviors from tagged units and objects (add rank to investigation rolls, perceptive/size up ability etc.)

Basically Demonologists get to know what skills and stats different demons have access to, giving them an edge when avoiding being targeted or predicting whether a move or action puts them at risk of being targeted by demons.
Very rarely drops skill tomes on demon summoning (portals, individual summons etc)

Skill Tomes: May be used as a Trinket or weapon, allowing unit to use skill without slotting it or learning it at equipment rank. As a weapon: it's the leftmost skill. As trinket: rightmost (barring pillar skills / low prio).

rule of thumb: anything that imposes a condition as a punishment has high priority over anything elective unless very specific: pillar skills get disabled first for left-to-right disable effects.

trap hallway: Golem Exhibit: statues of various golems, including golems 1 rung above current difficulty. 



On auto: there should be an auto battle toggle (ui button, default bind medium hold .) toggling it has unit defer to behavior / whichever actions a player unit would take if not player controlled as if it were any other unit. parties with a good build for a specific scenario should be able to clear lower to medium difficulty dungeons with minimal oversight and risk.

Answered 2026-12-10: built as ?653 (discovery and charts, the Envoy as an Army), ?654 (the Librarium), ?655 (Battlestack), ?656 (the Demonologist, aficionado and Skill Tomes) and ?657 (auto battle).

**F190. Counter timings (wave 36; see ?564, ?565).** Tick out 0.22 s, in 0.3 s, drop 4 px; the guesses-left ring 3.6 and gap 3; 9+ from ten. Does the tick read right at speed (rapid skill uses)?
Ref: `Scripts/TickCounter.gd`, `Tuning/hud.tres`.
Answer: [host 2026-12-12 default] keep; timings are knobs in `Tuning/hud.tres`, retune by feel.

**F191. Pan default x8, one slider for drags (wave 36; see ?566).** The Pan sensitivity slider now also scales drags and the glide; the default went from 50 (x4) to 75 (x8). A saved choice is kept. Right default?
Ref: `Tuning/camera_feel.tres`, `addons/smooth_pan_zoom/pan_zoom_settings.gd`.
Answer: [host 2026-12-12 default] keep x8 default (the saved choice is kept); knob in `Tuning/camera_feel.tres`.

**F192. The compact left card (wave 36; see ?567).** Skill rows 11 px, item icons 10 px, the hexagon 36 to 40 px, long names marquee at full size, so HP to MV, the hexagon and six skills fit at 1440x810. The hexagon is a little small; trade a skill row for it?
Ref: `Scripts/UnitCard.gd`, `Scripts/SkillSlot.gd`.
Answer: [host 2026-12-12 default] keep as built; the hexagon size is a knob, no skill row traded until it reads small in play.

**F193. The sprite review tool (wave 36; see ?569).** `sprites.py review` writes cards (review.html, review.md) and a corrections.csv for you to fill in; `sprites.py name --corrections` applies it. Cards 160 px, ordered by name (`--low-first` for the doubtful ones). Try it on the three -auto folders and say if the layout helps.
Ref: `Util/sprites.py`, `Assets/sorted/`.
Answer: *settled by answers-2026-12-22-sheet.md E2: default holds; placeholder-art replacement continues, roughest first.*

**F194. Army knobs into Tuning/army.tres (wave 36; see ?559).** pick_power, tag_weights, army_pool_power and encounter_weight sit as defaults in the ArmyTuning script, not in a `Tuning/army.tres`, so they cannot be edited in the inspector like the other Tuning resources. Move them (a follow-up card, needs nothing from you unless you want different numbers)?
Ref: `Scripts/ArmyTuning.gd`.
Answer: [host 2026-12-10] closed: `Tuning/army.tres` made explicit in w38-tuning (?593).

**F195. Movement AP prices and the pace stat (wave 37; see ?570 to ?572).** Dex AP 1.0 and base AP 1.5 a movement point (`Tuning/move.tres`), the `movement` stat kept as pace (`pace_norm` 5; Haste and slows are an efficiency), a lucky unit squeezing the last fraction, AI reach = a whole fresh turn's pools + 1. Keep, or delete `movement` and give slows a flat `move_cost` multiplier? Undone: Glossary and skill text still say 'movement' for the pace; `walk_range()` is an upper bound with no share reserved for a blow.
Ref: `Tuning/move.tres`, `Scripts/Unit.gd`, `docs/plans/w37-movement-ap.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats; `movement` stays as pace.

**F196. Fights are shorter after Movement AP (wave 37; see ?573).** busy_fight 15 n=6 lead: rounds 9.7 to 7.7, alive at end 1.0 v 1.3 to 6.2 v 1.0, unit turn 25.7 to 29.5 ms. Units close faster, less attrition. Retune (prices, reach, army power) or keep?
Ref: `docs/plans/w37-movement-ap.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep; retune from the stats once they are collected, not by hand now.

**F197. The layered AP bar (wave 37; see ?574, ?575).** Con AP a third layer, the front pool full height and the rest soft, order dex, wis, Con, border 0.7, height 6 px. Undone: Guide and Glossary text untouched; Con AP has no front of its own (walking with Endurance Runner keeps dex in front). Look right in play?
Ref: `Scripts/SegmentedBar.gd`, `Scripts/HUD.gd`, `docs/plans/w37-ap-bar.md`.
Answer: [host 2026-12-12 default] keep as built; knobs in `Tuning/hud.tres`.

**F198. Athlete numbers (wave 37; see ?576 to ?579).** Con AP size rank x (1 + 0.5 x con mod), Con walking price 1.25, Sprint Energy 2 and debt share 1.0 as a cleansable 'Sprint Debt ??' status, tiers 1/2/3/3 on 'Athlete ??', only a negative `base_ap` and `winded` count as inorganic AP loss. Undone: no Glossary terms for Con AP and dex AP, no Guide text; Con AP refresh, regain and rest rules untouched; the AI plans around Con AP only through `strides()` for Sprint; Sprint Debt and Athlete names to review.
Ref: `Tuning/ap.tres`, `Behaviours/sprint.gd`, `Behaviours/load_bearing.gd`, `docs/plans/w37-athlete.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats; `Sprint Debt ??` and `Athlete ??` keep their marks until you review them.

**F199. Estimation skew numbers (wave 37; see ?580, ?581).** Modest cost +0.20, Insolent -0.15, Arrogant +0.15, Bleeding heart wounds +0.25; Insolent reads allies short too, Arrogant only its own blow, Modest makes its first action at true cost then holds back x1.2. Undone: no Modest, Insolent, Arrogant or Bleeding heart unit placed anywhere (`unit.py --behaviour modest`); no screenshot; no soak run for the AI-level shift. Keep?
Ref: `Scripts/Perception.gd`, `Tuning/temper.tres`, `docs/plans/w37-estimation.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F200. Prediction confirm times and the AI path cap (wave 37; see ?582 to ?585).** Confirm 0.12 s + 0.01 a guess + 0.3 x over^1.3, max 3 s (about 2 s at 5 over), only hazard walks count as move predictions, Trailblazer on Scout tier 2, a gold confirm ring. Not built: the AI path-check cap by wisdom and the stat (the AI spends no move guesses yet, so Trailblazer's foresight does not touch it). Hand-check the feel; and should the AI gain move guesses?
Ref: `Tuning/prediction.tres`, `Scripts/ConfirmRing.gd`, `docs/plans/w37-prediction-time.md`.
Answer: [host 2026-12-10, from your words in F184: "Basically units plan moves like chess engines but to a dramatically limited extent"] Yes, the AI spends move guesses through the shared Prediction/Anticipation budget (w42-self-foresight). The confirm-time numbers are knobs (F224).

Answered 2026-12-10: built as ?661 (the AI spends move guesses on hazard walks).

**F201. Neutral bond numbers (wave 37; see ?586 to ?588).** A blow on a neutral costs 15 bond (witnesses 0.5 within 4 tiles, a rung 25); turn limits by temper (1 to 3 rungs), side share 0.5, individualists turn alone, the whole striker faction becomes foes. Undone: witnesses ignore sight; no gossip or soothing to restore a neutral's bond; bonds with neutrals are not kept past the battle. Keep?
Ref: `Tuning/neutral.tres`, `Scripts/Bonds.gd`, `docs/plans/w37-neutral-bonds.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats.

**F202. Blinthe's own sprite (wave 37; see ?589).** Blinthe's own sprite was not found in the repo; the placeholder stands. Please point at it.
Ref: `Units/Blinthe.png`, `docs/plans/w37-art-names.md`.
Answer: *settled by answers-2026-12-22-sheet.md E2: default holds: Blinthe's placeholder stands until real art arrives; keep replacing rough placeholder art.*

**F203. Mercenary and Alloyed Golem rename (wave 37; see ?590).** Read 'Scrapper > Mercenary-chain-2h-sword', 'Bulwarker > Alloyed Golem' as those sprites not being a Scrapper or Bulwarker, so they were renamed and the two units went back to placeholders. Right reading, or should Scrapper and Bulwarker use them?
Ref: `Assets/sorted/`, `docs/plans/w37-art-names.md`.
Answer: [host 2026-12-12 default] right reading: those sprites are not a Scrapper or Bulwarker, so the renames and placeholders stand.

**F204. Dean and the camp, lattice, perch tags (wave 37; see ?591, ?592).** Dean: adventurer level 4, unaligned, pragmatic, Halfling/Wary, at meadows (3,2). Tags camp, lattice, perch exist on three Locales but no rule reads them. Keep, or give a rule?
Ref: `Scenes/dean.tscn`, `docs/plans/w37-art-names.md`.
Answer: [host 2026-12-12 default] keep Dean as built; the camp, lattice and perch tags stay markers until a rule reads them (composable tags, no rule forced).

**F205. Tuning leftovers and earned Loyal (wave 38; see ?593 to ?596).** Generals carry `source_<army id>` tags; ranges are on the Locale, Army and Void tunings only (not Hud, Camera, Judgement, Look, Swarm or Prediction); per-instance terrain overrides exist only for gravity rank (`Battle.tile_ranks`); Loyal is earned through `Partners.trusts()` (bond rung 1, Field Training rank 2) for every positive control temper. Not built: gaining Loyal as a temper through play, and gating the AI's Loyal follow (only partner control is gated); Loyal is still authored on the dog and dragon scenes. Keep? Which tunings next, and should Loyal be gainable?
Ref: `Scripts/Partners.gd`, `Tuning/army.tres`, `docs/plans/w38-tuning.md`.
Answer: [host 2026-12-10] closed: Loyal gainable and the follow gated, built as ?647; army knobs in `Tuning/army.tres` (?593).

Answered 2026-12-10: Loyal gainable and the AI's Loyal follow gated, built as ?647.

**F206. Sprite FX and death effects (wave 38; see ?597 to ?599).** Addon 'Sprite FX' (SpriteFXEffect, Tween, Shader, Group; composed supernova); resolution item, unit, type default, fade; astral faction retrieved, astral tag supernova, Olent Jelly burst, no slime tag; Gravedust Locket ?? (dust). Not built: any retreat hook (no retreat exists); Overlay speed-up does not reach effect tweens. Keep the name and the defaults?
Ref: `addons/sprite_fx/`, `Tuning/death_fx.tres`, `docs/plans/w38-sprite-fx.md`.
Answer: [host 2026-12-10] closed: the burst effect was retimed, built as ?648 (line below); the names and defaults stay.

Answered 2026-12-10: the burst effect retimed in ?648.

**F207. The illusion spells, Subtle and names (wave 38; see ?600 to ?607).** Siren, Distraction and Decoy read from Lure Siren ??, Cherub ?? and Perfect Person ??; 'Convincing ??' left as is (the user's Mentalist text says 'convincing a unit of something': rename?); tip-off rule 1 stack for a non-Subtle non-hostile skill outside the shown kit; Projection displaces the image by the caster's displacement (not a reflection); dissonance ease 2 and vibe edge 1; Hazard natures Pitfall, Spike Trap, Bramble, Void Pit with no biome default (`Battle.hazard_nature` only); Danger Zone 5% of tiles a rank, cap 24, PoI 7x7. Keep?
Ref: `Tuning/illusion.tres`, `Scripts/Illusion.gd`, `docs/plans/w38-illusion-spells.md`.
Answer: [host 2026-12-10, from your words in F183: "Convincing a unit of something makes it more true in their mind"] Keep; the numbers are knobs (F224). "Convincing" is your word, so it drops its `??` (w42-self-small).

Answered 2026-12-10: built as ?664 (Convincing ?? renamed Convincing).

**F208. Anticipation (wave 38; see ?608 to ?611).** Prediction now shares Trained Eye; depth = int mod (cap 3), breadth = 3 + 2 per wis mod + move guesses (cap 8); a reply priced 0.15 tiles an HP, x0.6 a ply. The AI still spends no move guesses (F200 stays open: should it?). The Wave 37 busy_fight shift was the sim's rosters, not a bug. Keep the numbers?
Ref: `Tuning/anticipation.tres`, `Scripts/Anticipation.gd`, `docs/plans/w38-anticipation.md`.
Answer: [host 2026-12-10] closed: built as ?608 to ?611 and ?648 (line below); the numbers are knobs (F224); the AI's move guesses are F200.

Answered 2026-12-10: the busy_fight roster shift closed as the sim's offsets, built as ?648.

**F209. Illusion Damage, Mentalist and Lunaire (wave 38; see ?612 to ?617).** Illusion Damage is real HP loss that fades after rank rounds; Mentalist 100% of illusion blows and 50% of fronting blows; Lunaire's Blur floor 25%; aware at 2 suspicion stacks; rest recovery wis mod or 1 in 3 rests; unsure HP merged into one state (numbness, Brave Face, suspected illusion damage). Not built: no skill or persona gives Brave Face; the AI does not weigh Illusion Damage; roster tooltips show no mark. Keep, and where should Brave Face come from?
Ref: `Tuning/illusion.tres`, `Behaviours/mentalist.gd`, `docs/plans/w38-illusion-damage.md`.
Answer: [host 2026-12-10, from your words in F183: "partial persona front success of unit putting on a brave face"] Keep; the numbers are knobs. Brave Face comes from a partial Persona front success and feeds the shared unsure-HP state (w42-self-social).

Answered 2026-12-10: built as ?662 (a partial Persona front is Brave Face).

**F210. Anxiety (wave 38; see ?618 to ?620).** Wide margin 5, difficulty standard (easy with 3 members), check rank 0.5 a check and 1.0 an unease, gain 1 cap 8, calm 0.5 a side turn; wellbeing hp 4, tired 0.5, debuff 1.0; combine = mean; int loss 0.5 an unease, good-behaviour damping 0.1 a point. Not built: only the leader sees the emote; anxiety is not carried between fights; damping only reaches `Partners.control`, not the AI's temper weights. Keep?
Ref: `Tuning/anxiety.tres`, `Scripts/Anxiety.gd`, `docs/plans/w38-anxiety.md`.
Answer: [host 2026-12-10, from your words in F184: "Anxiety restricts prediction depth and intelligence, and reduces weight of good behaviors for descision-making"] Keep the numbers as knobs. Unease should damp the AI's good-temper weights and Anticipation depth, not only `Partners.control` (w42-self-social).

Answered 2026-12-10: built as ?662 (Anxiety shortens foresight by depth_per_unease).

**F211. Suggestions (wave 38; see ?621 to ?624).** Gold tile, red foe, green friend at .28 opacity and 1.2 pulses a second; clarity = base + 0.5 own cha + 0.5 leader command + 0.25 leader wis; trust nudge of 3 bond points once a turn. Supportive covers heals only (not buffs) and there is no settings toggle (Tuning `enabled` only). Hand-check the feel; keep?
Ref: `Tuning/suggestion.tres`, `Scripts/Suggestion.gd`, `docs/plans/w38-suggestions.md`.
Answer: [host 2026-12-10] closed: buff suggestions and a Settings toggle, built as ?646 (line below).

Answered 2026-12-10: buff suggestions and a Settings toggle built as ?646.

**F212. Stats and the meta sim (wave 39; see ?625 to ?628).** Week buckets (Monday aligned) per patch under `user://stats/`, 8 weeks kept, 2048 KB total; 6 us an event, 2.4 KB a 150-fight bucket. Is a shared online meta wanted later (nothing networked built)? Is kill credit (the victim's last hitter plus that unit's last skill) right? Is the meta sim's random class mix, 5v5, 4 skills each, the baseline WR% you meant in F183? No Entry screen entry yet; the view is plain text.
Ref: `Scripts/Stats.gd`, `Tuning/stats.tres`, `Tests/sims/meta_sim.gd`, `docs/plans/w39-stats.md`.
Built as ?681 to ?683: assist credit (window 4 turn changes), healing done, mitigated, survived, and scenario and difficulty win rates, shown in the plain-text stats view.
Answer: kill / assist credit are useful metrics, survivability, raw healing/damage output, as well as scenario win rate.

**F213. Bedlam's leaders and gear (wave 39; see ?629 to ?634).** You wrote 'Lancin: Senator Erving, ' and the line broke off. Who leads Nemes (a placeholder 'Nemes Marshal ??' now), and the Olent (their strongest general by strength leads now), and should any other side join (Demons, Astral, Starmen are not in Bedlam)? What gear tiers should solo and leader generals wear (the item pool has almost no rare weapons)? Also timing: p95 unit turn 286 ms on target hardware (budget 200) and one Olent Brute turn took 4.9 s (an AI `_retreat` cost, unfixed).
Ref: `Tuning/bedlam.tres`, `Scripts/Bedlam.gd`, `docs/plans/w39-bedlam.md`.
Answer: *settled by answers-2026-12-22-sheet.md E3: no answer from the user, default holds: leaders and gear stay as built (names ` ??` on the review list per E2).*

Answered 2026-12-10: the Brute turn and Bedlam timing built as ?644 (p95 still over budget, F226).

**F214. Social weights (wave 39; see ?635 to ?637).** 0.1 a mod (cha and wis mean), clamp 0.25 to 2.0; the tagging of tempers as pro-social, anti-social and heroic; Sycophant trust 1.5 and waive 0.75; heroics damped from success under 0.5, 0.15 an int mod, max 0.9. Not scaled yet: `Partners.control`, craven and helpful heals, insolent and arrogant; Sycophant's reports do not outweigh its own shared reads. Keep?
Ref: `Tuning/social.tres`, `Scripts/Social.gd`, `docs/plans/w39-social-weights.md`.
Answer: [host 2026-12-10, from your words in answers-2026-12-10.md: "low wis / charisma suppress pro-social behaviors: they are weighted lower"] Keep the numbers as knobs. Extend the scaling to `Partners.control`, craven, helpful heals, insolent and arrogant (w42-self-social).

Answered 2026-12-10: built as ?662 (every temper weight through Social.weigh).

**F215. Arena (wave 39; see ?638 to ?640).** Tag-matched pieces (existing Locale set pieces and scatters), flood by level (depth = level - height, max 5, never drains), three presets. It did not reuse the Danger Zone / PoI generation (Locale and terrain tags instead). Heights show only through water. Not built: per-side gear or army musters. Should the Arena take the PoI route, and what modifier tags and pieces next?
Ref: `Scripts/Arena.gd`, `Tuning/arena.tres`, `docs/plans/w39-arena.md`.
Answer: [host 2026-12-10] closed: the Arena takes the set-piece (PoI) route and heights show, built as ?645 (line below).

Answered 2026-12-10: the Arena now takes the shared set-piece (PoI) route and heights show, built as ?645.

**F216. Meta advice and hunches (wave 39; see ?641 to ?643).** Source: this patch's last week if >= 20 own games, else shipped meta; skill rows need >= 10 games; int recommends 1 + 0.5 a mod above 1 (max 4), each beating average by >= 1%; wis plus skill-stat hunch, margin 10% less 1% a feel point (min 2%), violet ring. Covers the skills screen only (not class or tree choices, items or builds). Keep, and which screens next?
Ref: `Tuning/meta_advice.tres`, `Scripts/MetaAdvice.gd`, `docs/plans/w39-meta-advice.md`.
Answer: [host 2026-12-10, from your words in F224: "parametize it, we'll test and tweak it so it's configurable as part of build"] Keep as built; the guessed numbers are knobs to tune from play and stats. Other screens are F217.

**F217. Meta advice on other screens (waves 40, see ?646).** Suggestions' card skipped meta advice on the class, tree and unit-build screens: not cheap, as they have no shared choice list. Add one (a shared list of choices those screens could offer to MetaAdvice), or leave it to the skills screen?
Ref: `docs/plans/w40-suggestions.md`.
Answer: [host 2026-12-10, from your words in answers-2026-12-10.md: "can give player recommendations when completing builds"] Add one shared choice list that the class, tree and unit-build screens offer to MetaAdvice (w42-self-meta-screens).

Answered 2026-12-10: built as ?663 (class pick, tree pick and Party screen).

**F218. Subjugate (wave 41, see ?649).** You wrote 'Subjigate'; it is built as Subjugate (Strategies/subjugate.tres). Confirm the spelling?
Ref: `docs/plans/w41-strategies.md`.
Answer: [host 2026-12-12 default] keep the spelling "Subjugate" (a typo fixed: your word was "Subjigate").

**F219. Heel, Sic ?? and Stay ?? (wave 41, see ?650).** Your Heel note's text was empty, so Heel was built as 'ranger companions return to side' (keeps to the ranger, answers what comes within 3), with placeholders Sic ?? (focus a foe) and Stay ?? (hold post) beside it. What should Heel do, and what should the other two be called?
Ref: `docs/plans/w41-command-skills.md`.
Answer: *settled by answers-2026-12-22-sheet.md E3: default holds; Heel, Sic ?? and Stay ?? fold into the Dec 21 basic commands under Command and Marching Orders.*

**F220. The Nemes Marshal ?? unit (wave 41, see ?650).** Per your word the Nemes Marshal ?? unit stays unrenamed (the Marshal skill is separate from it). Note only; confirm?
Ref: `docs/plans/w41-command-skills.md`.
Answer: [host 2026-12-10, from your words in answers-2026-12-10b.md: "unit <-> skill clashes are fine"] Confirmed: the Nemes Marshal ?? unit and the Marshal skill keep their names.

**F221. Loyal persistence (wave 40, see ?647).** Rapport and devoted are not saved across battles; there is no HUD readout of rapport; the partner control bonus still uses `trusts()` rather than devoted. The innate Loyal dog and dragon must now earn it too. Keep, and should devotion persist and show?
Ref: `docs/plans/w40-loyalty.md`.
Answer: it's more of a build thing for now: is the ranger/tamer taking skills focusing on their pet? do they have items that deepen the bond?

trinkets, these grant `Bond`
Heavy-duty Grooming Kit: Divide pet non-specific skill exhaustion by rank. `Bond`
Friendship Disc: Pet gets rank dex AP turn 1, and rank dex AP on turn start if it landed an attack skill on an enemy on the previous turn.

Loyalty rank is constrained by cumulative `Bond`: bond unlocks higher weights and priority for loyalty

pets add bond to defensive wisdom checks, and to checks made to percieve events as they occur between unit and pet.

Answered 2026-12-10: built as ?652 (Bond, the Grooming Kit, the Friendship Disc, the loyalty cap and the Bond checks).


**F222. Orders and the AI's command skills (wave 41, see ?649, ?650).** Directives and orders are not saved across battles; there are no Glossary entries for the strategies; the AI never casts command skills on purpose (only the default choice on a quick cast). Should any of these be built?
Ref: `docs/plans/w41-strategies.md`.
Answer: probably. directives and orders from skills probably shouldn't save across battles, they are meant to modify unit behavior mid-battle.
Yup if a unit wants to attack an enemy, it should consider commanding aggressive, if a unit want sto support a unit or objective, it should consider commanding defensive/supportive. Leaders can take significantly longer to plan their actions, 200ms OK for now per leader, especially if they can consider moves in parallel (is godot multi-threaded?) don't go overboard on performance yet but a timeboxed sandboxed test might be interesting if we can get major performance gains with little effort.

Answered 2026-12-10: built as ?658 (the AI commands on purpose; 200 ms per leader; the thread spike was slower and is not merged).

**F223. Arena and Danger Zone leftovers (wave 40, see ?645).** Danger Zone's illusory hazards stay in the skill (they need a caster); Meadows' lakes are not routed through SetPieces; heights are display-only (no rule on high or low ground). Should heights get a rule, and should the lakes join SetPieces?
Ref: `docs/plans/w40-arena-gen.md`.
Answer: danger zone hazards should be configured general trap illusion tiles: they layer like other tiles but only last specified time / have specified traits (units roll investigation against cast rank / caster mod as modifier to check)

Illusions are at base, somewhat difficult to discover, but often have incidental related events that make them easier to dispel. Attacking an illusion makes it much easier to investigate, the attack will go right through it. Knowing an illusion is an illusion is still different from becoming immune to it, which is even harder, but unmasking it is a major step in reducing efficacy and check difficulty of illusion spells: units have a hard time walking over spikes, and may even get phantom pain etc walking on them, but once they are past the mental block they're good to go (use blur checks)

Make danger zone a setpiece in itself so arena configurations can use it.

Answered 2026-12-10: built as ?659 (illusion trap tiles, per-viewer unmasking, Danger Zone a set piece).

**F224. Turtle, Unleash and Release (wave 41, see ?649, ?650).** Turtle's rotation is approximated (a unit under 0.5 HP backs off and the anchor pull fills in; no explicit swap). Unleash's far cell is a point along a ray (20 tiles). Release sends a unit off the map with no XP. Right readings?
Ref: `docs/plans/w41-strategies.md`.
Answer: parametize it and we'll see, for any question like this regarding stats / mechaincs and balancing the answer will usually be "parametize it, we'll test and tweak it so it's configurable as part of build / completes the fantasy" in this case the fantasy is AI designed to rotate and maintain healthy fighter presence within the front lines / we're looking for players who want rp as a general or troop leader to be able to do so to great effect with the right build.

Answered 2026-12-10: built as ?651 (Turtle, Unleash reach and Release XP are knobs).

**F225. Marshal's unease (wave 41, see ?650).** Marshal unsettles each unit it commands by 0.5 unease a rank through the Anxiety hook, with no composure check, unit by unit. Does that match what you meant by Marshal's cost to the troops?
Ref: `docs/plans/w41-command-skills.md`.
Answer: basically marshal applies a temporary behavior like order does, with relaxed unit cap when targeting party leaders and higher weights / rank on the issued temporary behavior. Yes builds same anxiety that wasting a skill builds.

have all order commands build up small levels of anxiety / increased exhaustion cost when units are being ordered

Answered 2026-12-10: built as ?651 (Marshal as a temporary behaviour, small unease and exhaustion on every order).

**F226. Wait time p95 (wave 40, see ?644).** The p95 unit turn is still over budget (about 67 ms here, 270 on target against 200): a flat profile of 3 to 4 Strike turns. The next targets are `b.cast`, `score()`, `Unit.lends()` scans and `synergized`. Worth a deeper pass (a per-Unit structure-version cache), or is the budget wrong?
Ref: `docs/plans/w40-ai-perf.md`.
Answer: [host 2026-12-10, from your words in F222: "200ms OK for now per leader ... don't go overboard on performance yet"] The budget stands. No deeper pass for now beyond w42-ai-command's timeboxed thread spike.

**F227. Bond: loot, display and skills (wave 42, see ?652).** `bond` is only on two items: no skill carries it, neither item is in a loot table, and Bond is not shown on the HUD or saved with rapport. Where should Bond come from (which Tamer or Ranger skills, which loot tables), and should the rank show?
Ref: `docs/plans/w42-bond.md`.
Answer: [host 2026-12-12 default] Bond comes from Tamer and Ranger skills plus rare drops, and its rank shows on the unit card: backlogged in docs/plans/duet-backlog.md; nothing built now.

**F228. Discovery numbers and where charts show (wave 42, see ?653).** A chart adds item-rank entries, a win drops one 35% of the time, and entries are found by meeting, killing, drops, investigation, inspection, traps and spoils. Stash and HUD lists show 'Brochure' (the place only in the portal menu) and there is no in-battle Read button. Keep, and should the place show in the stash and a Read button join the HUD?
Ref: `docs/plans/w42-discovery.md`.
Answer: [host 2026-12-12 default] keep the numbers (knobs); show the place in the stash and add an in-battle Read button: backlogged in docs/plans/duet-backlog.md (HUD).

**F229. Librarium statues and the Golem Exhibit (wave 42, see ?654).** Statues are a plain unit with tag `statue` (`depicts` meta), told apart by a perception read of the vibe, not through the illusion and disguise read (no caster). Should they reuse `Read.deceived`, and should a statue ever animate (a trigger)? The golem rungs and maze numbers are guesses.
Ref: `docs/plans/w42-librarium.md`.
Answer: [host 2026-12-12 default] keep: statues are read by perception only; no animation trigger for now (a later composable hook if wanted).

**F230. Battlestack reading (wave 42, see ?655).** Riders stack bottom-up, only the top is targetable, Pop goes only to a smaller existing stack and the AI never picks Pop itself. Is that the Battlestack you meant, and should area skills hit every rider and the HUD show a stack's height?
Ref: `docs/plans/w42-battlestack.md`.
Answer: [host 2026-12-12 default] keep as built; area skills hitting every rider and a stack-height readout are backlogged in docs/plans/duet-backlog.md.

Answered 2026-12-10: built as ?666 (the AI now Pops on its own turn at the same threshold, no chance roll; a stack of 2 or more shows a count badge on its top unit). Area skills and a height readout are still open.

**F231. The Demonologist's portal and Tomes (wave 42, see ?656).** The Meadow Portal is a unit that carries Summon Demon (a portal that itself summons), only Meadows Dogs come, and a Skill Tome lends its skill free with no learning. Should the portal be terrain, which demons should come, and should a tome be learnable?
Ref: `docs/plans/w42-patrons-tomes.md`.
Answer: [host 2026-12-12 default] keep: the portal is a unit; no terrain rewrite; a Skill Tome is not learnable (the best guess).

Answered 2026-12-10: built as ?666 (Summon Demon draws from 'Demons ??': Meadows Dog x2, Bellows; summoned demons join the caster's side). Portal as terrain and learnable tomes are still open.

**F232. Auto battle keys, saving and what it covers (wave 42, see ?657).** Hold period 0.6 s toggles the party; the per-unit toggle is the Auto button; state is per battle and not saved; a lost seed in the sim is a whole party dead (25 of 30 won against four dogs). Right controls and persistence? Is 83% a fair bar for low difficulty?
Ref: `docs/plans/w42-auto-battle.md`.
Answer: [host 2026-12-12 default] keep the controls and no persistence; 83% is a fair bar for low difficulty, the number is a knob to retune from the sims.

**F233. AI command numbers and the thread spike (wave 42, see ?658).** The AI casts Order, Marshal and the rest when new units x weight x 6.0 x fit beats the cost; `unit_ms` is 50 (a guess of the 200 ms target) and only the retreat lookahead is gated. The thread spike (branch `w42-ai-command-spike`) was 3.5x slower with thousands of script errors; threading needs a per-job snapshot. Drop threads, or schedule a snapshot refactor to run whole leader plans in parallel?
Ref: `docs/plans/w42-ai-command.md`.
Answer: [host 2026-12-12 default] drop threads (the spike was 3.5x slower); a per-job snapshot refactor is backlogged in docs/plans/duet-backlog.md as an abstraction lift. `unit_ms` stays a knob.

**F234. Illusion tile numbers and readings (wave 42, see ?659).** Unmask ease 2, immunity hardness 4, blow-through bonus 5 with advantage, glance reach 3 and one glance per tile per viewer are guesses; unmasked is immune only by passing the Blur save or a harder look; set-piece illusions never expire. Mimicked bramble and void pit are not tiles. Keep, and should allies avoid the tile in AI pathing once they know?
Ref: `docs/plans/w42-illusion-tiles.md`.
Answer: [host 2026-12-12 default] keep the numbers (knobs); allies avoiding a known illusion tile in AI pathing: backlogged in docs/plans/duet-backlog.md.

**F235. Orders cost numbers (wave 42, see ?651).** Each ordered unit takes 0.25 unease and 0.25 uses of exhaustion, Marshal counts leaders at half against the cap and adds a composure check, Turtle's rotation is knobs (retreat pull, fresh and hurt poke) and Release pays no XP (`release_xp` 0). Right sizes?
Ref: `docs/plans/w42-orders-cost.md`.
Answer: [host 2026-12-12 default] keep the sizes (knobs); retune from the sims.

**F236. Which screen is the unit-build screen (wave 42, see ?663).** You wrote 'unit-build screen' for meta advice (F217); it was built on the Party screen, with the leader advising and a violet text on boxes it has a hunch for. Did you mean the Party screen, or another (an item build, a trainer, a roster editor)?
Ref: `docs/plans/w42-self-meta-screens.md`.
Answer: [host 2026-12-12 default] the Party screen (as built).

**F237. The Guide's hotbar page (wave 42, see ?664).** F175 asked for the Skills bar and Guide names to agree. The Guide page `hotbar` is already titled 'The Skills bar' and a tree page 'Skills' exists, so a bare 'Skills' would clash; built as no change. Rename the id too, merge the two pages, or leave it?
Ref: `docs/plans/w42-self-small.md`.
Answer: [host 2026-12-12 default] leave as no change (the best guess); renaming the id is churn.

**F238. Social damping reach (wave 42, see ?662).** Unease now damps every pro-social temper (Social.weigh), `timid` is pro-social, only the ally-seeking craven reach is weighed and Anxiety costs 0.25 plies of foresight per unease. Should craven_hp and the fear reach scale too, and should the AI weigh sycophant reports?
Ref: `docs/plans/w42-self-social.md`.
Answer: [host 2026-12-12 default] keep; scaling craven_hp and the fear reach with unease and weighing sycophant reports are backlogged in docs/plans/duet-backlog.md.

**F239. Foresight and Power Siphon readings (wave 42, see ?661).** AI move guesses are spent only on walks with hazards, one per path, from the shared MOVE budget; the Power Siphon wound is scaled by the real Con fail chance; hit brackets blur by the Prediction spread; the foresee note says 'Takes N Energy'. Should the Energy bar show a loss band, and should AI strike scoring use the reserves a hit takes?
Ref: `docs/plans/w42-self-foresight.md`.
Answer: [host 2026-12-12 default] keep as built; an Energy loss band and reserve-aware AI strike scoring are backlogged in docs/plans/duet-backlog.md.

**F240. The sim load guard is not in verify.sh (wave 43, see ?665).** `tooling_test.test_sims_load` loads every `Tests/sims/*.gd` cold, so the suite catches a load cycle, but `verify.sh` (under `.claude/`, off limits to builders) does not run it. Should verify.sh run `Tests/sims/load_only.gd` directly as an early quick check (about 4 s)?
Ref: `docs/plans/w43-load-cycle.md`.
Answer: [host 2026-12-10] closed: verify.sh already runs the full suite, which includes `tooling_test.test_sims_load`, so a load cycle fails the merge gate; no separate step needed.

**F241. Demonologist art (wave 43, see ?666).** The Demonologist, the Meadow Portal gate unit and the Skill Tomes use placeholder art. Do you have art or a direction for them (a robed summoner, a portal shape, a tome cover per skill)?
Ref: `docs/plans/w43-librarium-finish.md`.
Answer: append ?? to end of ai generated sprites. look at other sprites but scholars are humanoid, hooded
Built as ?703, ?704, ?705: sprite design doc, paperdoll addon, composed hooded Demonologist; shown " ??", files "-ai".

Design langauge for humans in gambeson: eyes are generally two pixels tall, one pixel for halfings / small units.

Goal is clean, shaded (but not overshaded) 32 - 16 bit composable and animatable trpg map sprites, so new units and custom desings can be created on the fly by players / procedurally as needed. look at the better of the unit / monster sprites to come up with a design language for new placeholders.

System for composed sprites for humanoids:

head, helmet/hair, accessories, armor, legs/leg armor, boots, gloves

most armor sets have defaults for armor, leg armor, boots, gloves, optional / as needed helmet.

**F242. Summon timing and strength (wave 43, see ?666).** Summon Demon reaches 2 scenes a rank (rank 1 dogs, rank 2 a Bellows too) and summoned demons act at the next turn through `_enlist` with one d20 for a late side. Should summoned demons act sooner or later, and should rank scale the pool or the count?
Ref: `docs/plans/w43-librarium-finish.md, docs/plans/w43-stalls.md`.
Answer: con check to overcome Portitis
Answered/built as ?690: Portitis status on summons, Con save each turn opens, difficulty in StackTuning.

**F243. Stack badge and overlays (wave 43, see ?666; minor).** The Battlestack count badge sits in the top right of the top unit's tile, pale violet, 4.4 px ring. Is it occluded by other overlays (status icons, health bars, marks)? Not checked on screen; move or resize it if it is.
Ref: `docs/plans/w43-librarium-finish.md`.
Answer: adjective suffix for unit name: "Thrice (etc.) Stacked Battlestack/Tome/Book (depending on unit's ability to identify monster)", stack unit sprite behind itself with very slight animation delay to give illusion of jiggling. Show a numbered heart next to unit's healthbar to indicate unit has "lives". use same life display for astral envoy
Answered/built as ?691, ?692, ?693: stacked names, jiggling echo, lives heart, and Identify with item mysteries.

Spell / specialist skill: Identify: unravel mysteries and concealed information on an item, up to rank level mysteries of rank quantity.


**F244. Long camp fights (wave 43, see ?667).** With the Olent camp now acting in the astral_envoy fight, camp seeds 1 to 42 take 23 to 114 turns (about 6 to 28 rounds of 4 sides). Left as the AI's pace, not a stall. Is a fight of that length fine, or should the camp's size, aggression or the turn count be tuned?
Ref: `docs/plans/w43-stalls.md`.
Answer: *settled by answers-2026-12-21-sheet.md D6: the envoy fight should be long as a test of endurance builds and exhaustion, so long camp fights are accepted.* The user, 2026-12-21: "envoy fight should be pretty long as a test of endurance builds, exhaustion mechanics etc."

**F245. CLAUDE.md and docs/help (wave 44, see ?672).** The Help pages in `docs/help/` double as project documentation. Should CLAUDE.md tell agents to read `docs/help/` first and keep it current when a rule changes? Builders cannot edit CLAUDE.md, so this needs you.
Ref: `docs/plans/w44-help.md`.
Answered by the host (2026-12-11): a CLAUDE.md line, commit 839f06e (read relevant Help pages only).
Answer: (from chat, 2026-12-11) f245 relevant files only, if any

**F246. Real trackpad pan feel (wave 44, see ?671).** Trackpad pan was tested only with synthetic InputEventPanGesture magnitudes, not real hardware. Try a real trackpad; if it feels slow, raise `PanZoomSettings.pan_gesture_unit` (also the curve: floor x1, hi 24, default 75 about x10.8, and whether the floor should go lower than x1).
Ref: `docs/plans/w44-settings.md`.
Built as ?679, ?680: the Settings panel is one shared scene; the Entry screen has an Options button; Pan and Zoom apply live and persist; pan default stays at 50.
Answer: (from chat, 2026-12-11) f246 way better, should be adjustable by slide setting in options

**F247. Exported builds need the help files (wave 44, see ?672).** `docs/help/*` are not Godot resources, so an exported build needs them in an export preset's include filter (no export preset exists yet). Add it when the first preset is made?
Ref: `docs/plans/w44-help.md`.
Built as ?674: a minimal `export_presets.cfg` (Desktop, Windows Desktop placeholder platform) with the include filter `docs/help/*`.
Answer: why can't they be godot resources I guess? must compile on mac windows ios android linux without too much issue, focusing on windows mac compile for now though
Answered/built as ?699: real macOS and Windows presets with the docs/help/* include filter; export untested (no templates, F262).

**F248. Doom is never chosen by the AI, and dark priest has no dark domain (wave 44, see ?670).** The AI treats a self-only non-hostile skill as a buff, so it never casts Doom (foresee only prices it). The Cleric (dark priest) has no dark tree or domain, so Doom is only on Shadow (Mage), Mortis Arcalis and Warlock. Should the AI cast Doom, and should a dark domain be made?
Ref: `docs/plans/w44-doom.md`.
Built as ?676: the AI casts Doom through a general `AI._radiate()` when `Doom.foresee` is worth it; the dark domain is still open (F255).
Answer: dark domain needs to be made. pricing calc might be tricky but we'll want a robust, composable, flexible system in the long run anyhow: units should be able to price anxiety and other usually negative effects as beneficial or neutral depending on context as part of their Next Best Action (NBA) / descision engine calculations
Answered/built as ?694, ?695, ?696: effect valuation hook, Doom pricing through it, and the dark domain on Garbulon.

**F249. Generated Help pages are not readable by agents (wave 44, see ?672).** Checks, Conditions, Ground and Terms are generated in game from Glossary.TERMS, so `docs/help/checks.md` and the others hold only a note. Should a Util tool dump them into the .md files (or a generated file) so agents can read them like a player?
Ref: `docs/plans/w44-help.md`.
Built as ?675: `Util/help.py gen|check` writes `docs/help/generated/*.md` and fails when stale.
Answer: can agents not read Glossary.TERMS? / perhaps help articles should be written in markdown or something like markdown? Makes me happy when software supports markdown but not a P1 feature
Answered/built as ?700: answer only; Glossary.TERMS is code, help.py gen writes docs/help/generated/*.md.

**F250. Resolve is not shown or saved (wave 44, see ?669).** Resolve stacks are not shown in the HUD, and neither the Resolve effect nor the earned Mutual Respect Bond (meta `bond_earned`) is saved across a save and load. Show Resolve (a badge or status line) and save both?
Ref: `docs/plans/w44-resolve.md`.
Built as ?678: Resolve was already a status icon; an 'Uneasy N' chip was added to the card. Not saved across battles, left as built (per battle by design).
Answer: indicate resolve through a radiant yellow halo glow. Divinity color can be configured as part of a unit's or god's bio, but default is holy yellow / gold tint. 
Answered/built as ?697: Resolve halo via Sprite FX with a divinity colour (unit, then god, then gold).

**F251. Drone art and AI details (wave 44, see ?668).** The four drones (Probe, Jammer, Scanner, Interdictor) use placeholder colour sprites. The Jammer does not hunt channelers first (it is aggressive, walks to foes), the AI does not spend the Scanner's preps, and the Scanner's edge against illusions is not shared with the Envoy. Art, and should any of these be built?
Ref: `docs/plans/w44-envoy-request.md`.
Built as ?677: the Jammer hunts channelers and casters (`Behaviour.pulls`), the Scanner's reads are shared with its side (Synergy pairing). Drone art is still a placeholder and the AI does not spend the Scanner's preps.
Answer: Scanner may full turn channel Transmit
Answered/built as ?698: Transmit on a new Automata tab; Scanner casts it after scanning.
transmit is a monster > automaton skill that shares all information with a unit in rank rnage

**F252. No anxiety-immunity concept (wave 45, see ?676).** The card asked the AI to cast Doom when the caster is 'immune'. The game has no anxiety immunity, so a clear save pass and Resolute stand in for it. Should a real immunity (a tag or an Effect stat) exist, and should the AI weigh it?
Ref: `docs/plans/w45-ai-skills.md`.
Answer: 'Cool' behavior suppresses anxiety gain for better or worse depending on rank, but reduces weight on reactive behavior choices (unit may be slower to put out fires so-to-speak)
Answered 2026-12-11: built as ?689 (Cool temper: unease gain shed 30% at rank 1, more per rank; reactive tempers weighed 30% less; guesses in docs/plans/w48-cool.md).

**F253. The unease chip has no screenshot (wave 45, see ?678).** 'Uneasy N' is a text chip in the existing card chip row (gold, red at half the cap), checked by `hud_test` only. Look at it in the game; are the colours and the leader-and-known-units rule right?
Ref: `docs/plans/w45-ai-skills.md`.
Answer: [host 2026-12-12 default] keep (leader and known units only); gold and red are knobs; a screenshot check is in the backlog.

**F254. Export presets are a placeholder (wave 45, see ?674).** `export_presets.cfg` has one preset with Windows Desktop as a guessed platform. Add your real presets (platforms, icon, version) in the editor and keep the include filter `docs/help/*`.
Ref: `docs/plans/w45-pan-and-help.md`.
Answer: yup I do want this on windows eventually, testing setup to come.

**F255. A dark domain for the Cleric (wave 45, see ?676).** Doom is still only on Shadow (Mage), Mortis Arcalis and Warlock; the dark priest has no dark tree or domain (part of F248, not built). Should a dark domain be made?
Ref: `docs/plans/w45-ai-skills.md`.
Answer: New deity Garbulon, illusion and dark, domain of pain. skills reward anxiety gain and help units build and leverage it without outright becoming incapacitated (or at least with good things happening while units have panic attacks) if a unit has more anxiety than their higher wis or con, they'll rest tapped until resting brings their anxiety to the lower of wis or con.
Built as ?687, ?688: Garbulon with Dread, Torment and Catharsis (all ??); the panic rest-lock reads wis or con as stat mods.

**F256. A harmless ConfigFile ERROR on an unsaved pan (wave 46, see ?680).** `Prefs.get_pref("pan_sens", null)` logs a ConfigFile ERROR in the log when nothing is saved yet. It is harmless but noisy; it needs a `has_pref` check or a quiet default read.
Ref: `docs/plans/w46-options.md`.
Answer: best keep logs clean, guard it minimally
Built as ?684: Prefs.get_pref guarded with has_section_key.

**F257. The stats view is still plain text (wave 46, see ?683).** The new counters (assists, healing, mitigated, survival, scenario and difficulty win rates) show in the existing plain-text view; there is still no Entry screen entry or chart for it. Should it get a real view?
Ref: `docs/plans/w46-stats-metrics.md`.
Answer: if we use web integration in godot, any trivial ways to do it with mainstream packages?
Built as ?686: no webview; a static Chart.js report.html and an Open report button in the stats view.

**F258. The meta sim and the per-event cost were not redone (wave 46, see ?682).** `Tuning/meta.json` was not re-simmed with the new counters, and the per-event cost (about 6 us) was not re-timed beyond the existing 100 us test.
Ref: `docs/plans/w46-stats-metrics.md`.
Answer: would it be terrbly dififcult to tweak those as needed and schedule them to run via scirpt nightly?
Built as ?685: Util/nightly.sh (niced, capped, reports/nightly/<date>/), plist template not installed.

would like my mac to do more heavy lifting, I don't exactly want it to pull 700w 8 hours a night but any task that can be done via scheduled script that saves tokens later / generates real insights is a positive. ideally finer skill details such as scaling / early power will be parametized and autoamtically adjusted such that skills can be considered for a wide variety of build and situations, with high and low investment

**F259. Install the nightly launchd job? (wave 47, see ?685).** `Util/nightly.plist` is a template, not installed. Install with the lines in `Util/NIGHTLY.md` when you want it; adjust the 3am time and the 75-minute cap (`NIGHTLY_CAP_MIN`).
Ref: `docs/plans/w47-nightly.md`.
Answer: [host 2026-12-12] closed: installed by the host on 2026-12-11 with your permission ("I give you permission to install *that* scheduler"), launchd com.gambeson.nightly at 3am; reports in reports/nightly/<date>/.

**F260. Garbulon is not yet in play (wave 47, see ?687).** The AI does not plan Dread, panic has no HUD emote, and no NPC unit or battle uses Garbulon. Should a Garbulon priest unit and an AI plan for Dread be built?
Ref: `docs/plans/w47-garbulon.md`.
Answer: [host 2026-12-12 default] yes, later: a Garbulon priest unit (name `??`) and a Dread plan are backlogged in docs/plans/duet-backlog.md.
Answered/built as ?695: Dread is planned through the valuation hook (Torment holders pick it, plain units do not).

**F261. Parametize skill scaling from the nightly sims (wave 47, see ?685).** Your wish: fine skill details (scaling, early power) parametized and automatically adjusted for low and high investment builds. The nightly only reports (meta, soak, timing); nothing auto-adjusts. Should a nightly step sweep skill scaling by rank and investment and propose knob changes in `summary.md`?
Ref: `docs/plans/w47-nightly.md`.
Answer: [host 2026-12-12 default] yes: a nightly step that sweeps skill scaling by rank and investment and proposes knob changes in `summary.md` (report only, never auto-applied); backlogged in docs/plans/duet-backlog.md. Per F224.

**F262. Export templates are not installed (wave 48, see ?699).** The macOS and Windows presets were never exported: Godot found no 4.7.2 templates. Install them (Editor > Manage Export Templates) so a `--export-debug` can confirm `docs/help/*` ships; macOS universal also wants `import_etc2_astc=true`. Install, and set that flag?
Ref: `docs/plans/w48-halo-transmit.md`.
Answer: please feel free to take care of housekeeping / attempt version upgrades yourself using brew, just make sure to leave the old version intact in-case the upgrade doesn't go well (test via real launch before discarding ol )

**F263. Should Luun offer the Dark domain too? (wave 48, see ?696).** Only Garbulon's pool offers it. Dark, Doom, Torment and Catharsis are evil-leaning; Luun is not. Keep Garbulon-only?
Ref: `docs/plans/w48-valuation.md`.
Answer: [host 2026-12-12 default] keep Garbulon-only (the best guess). 
**shoot how built out is luun? kind of built it out in my head lately that luun was a dark / moon god?

Garbulon domain might be shifted to *power* if luun is somewhat empty we can move dark spells to Luun's domain then

**F264. No item has mysteries yet (wave 48, see ?693).** Identify has nothing to unravel until items are authored with `mysteries`. Which items (enchanted, honed, unidentified) should hide what, and should unknown ones show '???' on the card?
Ref: `docs/plans/w48-stacks.md`.
Answer: [host 2026-12-12 default] author a few items with `mysteries` in a later content wave (enchanted and honed ones hide their bonus) and show "???" on the card for unknown ones: backlogged in docs/plans/duet-backlog.md.

**F265. Valuation numbers and who prices (wave 48, see ?694, ?695).** Torment +1.5, Catharsis +6, default unease -1.0 and panic -4.0 are guesses; valuation reads the unit being changed, not the caster. Right reading? Should other skills (Cool, Resolute traits, Brave Face) carry `values`?
Ref: `docs/plans/w48-valuation.md`.
Answer: [host 2026-12-12 default] keep the numbers as knobs; valuation reads the unit being changed (as built); other skills may carry `values` as they come.

**F266. Portitis scope and the divinity tint (wave 48, see ?690, ?697).** Portitis only hits `summon_per_rank` summons and is helpless, not weakened; no god has a halo tint and no unit a `divinity` colour yet. Which gods get which colours, and should Probes or reforms get Portitis?
Ref: `docs/plans/w48-stacks.md`, `docs/plans/w48-halo-transmit.md`.
Answer: *settled by answers-2026-12-22-sheet.md E4: build out god lore and skills next, as needed; the divinity tints ride that build-out.*
Answered/built as ?702: Portitis now only on `planar ??` external summons (Summon Demon), weakens AP and dex AP by an extreme blurred Con check (F268).

**F267. Streamlining questions and sprite scope (wave 49, see ?701, ?703, ?705).** Twelve HUD calls are open in `docs/plans/w49-streamline.md` (Q1 to Q12: orders chip, RE pips, triad percent, "SKILLS" header, turn bullet vs "Your turn", icon-only skill slots, placeholder abbreviations). For sprites: is a 24x32 cell right, should the doll be wired into `Unit.look` so players compose units live, and do small folk need their own body parts?
Ref: `docs/plans/w49-streamline.md`, `docs/plans/w49-sprite-language.md`.
Answer: [host 2026-12-12 default] streamline Qs: take the plan's lean reading per the streamline rule: drop the "SKILLS" header, the turn bullet, the placeholder abbreviations and the repeated unit name in the moving-through note; keep the rest (HUD items, backlogged in docs/plans/duet-backlog.md). Sprites: 24x32 is right; wiring the doll into `Unit.look` is a later wave (backlogged); small folk reuse the body parts for now.

**F268. Portitis numbers and the planar tag (wave 49, see ?702).** -25% AP and dex AP per rank, DC 30, two-turn cap are guesses; only Summon Demon is planar. Should astral and void arrivals, Probes or reforms be tagged `planar ??` too, and is "dex mod" the dex AP pool?
Ref: `docs/plans/w49-portitis.md`.
Answer: [host 2026-12-12 default] keep the numbers (knobs); tag astral and void arrivals `planar ??` when Portitis meets them; "dex mod" is the dex AP pool.

**F269. Battle flow redesigns and a Beasts tab (wave 50, see ?708, ?711).** Should the turn end on its own when no party unit can order (on by default with a cancellable delay, or opt-in)? Should a cause's follow-up blows (Pack Hunt, Opportunist) read as one grouped line? Should your allies resolve their orders together at turn end? Do you want a "Fast enemy turns" setting? And may the Monster tree get a "Beasts" path tab for Pack Hunt (name yours)?
Ref: `docs/plans/w50-battle-flow.md`, `docs/plans/duet-backlog.md`.
Answer: [host 2026-12-12 default] mostly built in the w52 duet polish (unspendable AP auto-end, fast enemy skips, follows beat, tooltips); allies resolving together at turn end stays opt-in later. A "Beasts" path tab on the Monster tree: yes, as "Beasts ??" until you name it.
Built as (wave 51, ?715-?717, ?722): auto-end on by default (Settings "End the turn when nothing is left to order", 0.9 s, any key cancels); follow-up blows read as one grouped line and one camera beat; "Fast enemy turns" setting, off by default (x3); a "Beasts ??" Monster path tab holds Pack Hunt (rename it freely). Allies resolving together is still open.

**F270. Wolf names and the rough-ground pet (wave 51, see ?721).** Are "Alpha Wolf ??" and "Wolf Pup ??" right, and should rough ground call the Ranger's Wolf instead of the Mole it used to?
Ref: `docs/plans/w51-pack-and-compose.md`.
Answer: *settled by answers-2026-12-21-sheet.md D6: most units see "Wolf" or "Dire Wolf"; wise or book-smart units may read a hunting role or a scientific-style name; a dumb unit on a failed read may call a big wolf "Alpha". Replaces "Alpha Wolf ??" and "Wolf Pup ??".*

**F271. Primed status and wolf sprites (wave 52, see ?729, ?732).** Is "Primed ??" the right name for the boost a waiting skill (Chant) stores, and do the placeholder `WolfAlpha-ai.png` and `WolfPup-ai.png` read well enough to keep until real art arrives?
Ref: `docs/plans/w52-compose.md`.
Answer: *settled by answers-2026-12-21-sheet.md D6: wolf names per F270's reading; Primed's name and the sprites stay as built until the user finishes them (also answers-2026-12-22-sheet.md E2).* The user, 2026-12-21: "F271: most units just see Wolf or Dire Wolf / wise / animal savvy units may differentiate by hunting role if it has one “flanker, initiation etc” or (faux fantasy?) scientific name if they’re book smart"

**F272. Concede or flee when hopeless (wave 53, see ?737).** When a side's every member reads the fight as lost (outnumbered, no kill in reach for some rounds), should it break and flee the map or yield, ending the battle early? It changes win conditions and loot. Also, should an Auto party stop chasing out-of-reach opportunists and let the turn clock end?
Ref: `docs/plans/w50-battle-flow.md` (round 3).
Answer: *settled by answers-2026-12-21-sheet.md D6: yes, hopeless units with the wherewithal surrender or flee (and answers-2026-12-22-sheet.md follow-up: surrendered units join neutral, named units only for now).* The user, 2026-12-21: "I do want units to surrender / flee if there’s no hope and they have the wherewithal / individuality to lay down their arms."

**F273. Try again after defeat (wave 59, see ?789).** Should defeat offer "Try again" (restart the battle), given Save/Game and Tower floor state? Default: not built until you say. Also: an hourglass icon on the turn clock instead of "24s" (?788)?
Ref: `docs/plans/w59-hud-flow.md`.
Answer: *settled by answers-2026-12-22-sheet.md E5: yes, build Try again after the cast rework, restarting from the battle's opening state, with an hourglass on the turn clock in place of "24s".* The user, 2026-12-22: "5: sure"

**F274. Accept the envoy fight's length, or tune the boss or party? (wave 60, see ?790).** The envoy fight runs a median 20 rounds (max 32) and a level-1 party loses 15 of 24, because of a level-18 reviving Astral Princess; the Olent camp never acts (so camp size is no lever). Accept it, make the party stronger, or weaken the Princess (HP, revives, Requests)? Default: left as is. Links F244 and F272.
Ref: `docs/plans/w60-pacing.md`.
Answer: *settled by answers-2026-12-21-sheet.md D6: the fight should be long; accepted.* The user, 2026-12-21: "envoy fight should be pretty long as a test of endurance builds, exhaustion mechanics etc."

**F275. Approve the sprite sample before full asset production (wave 61, see ?795 to ?799).** Look at `docs/sprite-ref/sample-review.png`. (1) Medium height 24 or 22 px? (2) Is the ramp recolor approved, and which skin ramps? (3) Is front-facing only OK for now? (4) Retire the AI-drawn `Parts/` set from w49/w59? (5) Are the duelist (`unit-duelist-sword`) and golem (`monster-golem-white`) picks right? (6) Hand-drawn diagonal slash frames? (7) The large body reads blocky; should it get hand-shaped variants? Default for all: no full asset production until you approve the sample (`docs/sprite-ref/sample-review.png`).
Ref: `docs/plans/w61-sprite-spec.md`, `docs/plans/w61-prefab.md`, `docs/sprite-components.md`.
Answer: (the user, 2026-12-14, verbatim in docs/agents/answers-2026-12-14.md) the archer and golem picks are right; the duelist is the rig sample; recolor approved, and they want a reusable recolor tool; no facings ever, so put that effort into emotes and actions (berserker roar); keep all four body types, reached by a runtime transform. [host 2026-12-14 default] Q1: 24 px. Q4: retire each AI part once it's replaced. Q6: hand-drawn blade diagonals.

**F276. Sprite scale (wave 64 probe).** You asked for 16x16 figures and 8x8 heads. `docs/sprite-ref/small-samples.png` and `small-walk.gif` show them beside the Journeyer. Pick one: (a) keep the spec, figures about 24 px in 32 px cells, like the Journeyer (17x24); (b) 16 px figures with 8 px heads (chibi, read by silhouette and one signature colour, weapons must stick out); (c) both, small for the map and 32 for close-ups. Default: (a) until you choose; nothing is produced at either scale before then.
Answer: (the user, 2026-12-16, verbatim in docs/agents/answers-2026-12-16.md) "24px is a fine default": (a).

**F277. Animation method (the user, 12-14 16:56 UTC: "what is the industry best practice ...").** The proposal is `docs/plans/animation-direction.md`:
- the body, armor, legs, boots and gloves are hand-animated once per body type as UV-mapped base frames, and an outfit is a small texture that re-dresses every frame;
- heads, hair, helmets and eyes (open, half, closed) are layers on per-frame anchors;
- weapons are one drawing each, moved by shared combat-style tables (light and medium: thrust, slash, slam, brandish, triumph, guard, off-keel; knife stab / backstab, sword slash / cleave, axe swing / chop; a flourish overlay on crits and long shots).
Approve the method, or point at what looks wrong. Default: build the proof first (the Journeyer walk UV-mapped, worn with two outfits, skins, heads and weapons, under 32x32), then the style tables and the downed set.
Answer: (the user, 2026-12-17, verbatim in docs/agents/answers-2026-12-16.md) "Animation method: approved for now."

**F278. Downed and death (the user, 12-14).** Every unit gets 4 frames:
- sword: to one knee, propped on the sword;
- staff: to both knees on the staff;
- berserker: a low hunch, weapon hanging;
- performer: a low bow;
- unarmed: propped on the hands.
Downed holds the last frame in a slow idle; dead collapses 1–2 frames more; eyes close just before the death effect. Defaults: a role or weapon without its own pose uses the sword pose (with its weapon) or the unarmed one. "Dazed" is the default idle for zombies and thralls and plays on potent stuns and drowsiness. "Twitchy" (enraged, unstable) jitters the existing layers 1 px, seeded, with no new art.
Answer: (the user, 2026-12-17) "yes. The unarmed one is knelt down, head cast downward, hands supporting weight."

**F279. What does the sprite tag 'Astera' mean? (the user, 2026-12-16).** Your message names `formal`, `messy`, `monster` and `Olent` (= formal monster), and then "'Astera'" with nothing after it. What rule does Astera carry? (Astrals in the lore, e.g. the Astral Princess?) Default: the tag isn't created until you say.
Answer: (the user, 2026-12-17) "discard it for now."

**F280. Is "great" approval of the UV walk proof? (the user, 2026-12-16).** It reads as approval of the latest samples (the UV walk on the hand-off page), with the fix "soften shoulders". If so, F277 (UV method) is approved too. Default: treated as approval for the proof and its shoulder fix only; style tables and the downed set wait for a plain yes on F277.
Answer: (the user, 2026-12-17) "settled by 1" (F277 approved).

**F281. The cast rework (review: `docs/plans/review-cast-composition.md`).** The review finds skills and effects half composed: behaviours, tags and signal hooks are good, but `Battle._cast` is 354 lines of skill-specific branches, 121 of 167 Effect stats serve one resource, and resolution and display share one call stack. Proposed stages, each with seeded results unchanged:
- A, a cast becomes a pure plan of effect components plus a cheap apply step that the forecast shares (fixes the forecast's drift);
- B, about 40 bespoke behaviours fold into about 9 parameterised components plus a "skill tweak" resource (the Ring of Blue Blazes becomes data);
- C, rendering and the turn clock never wait on a cast.
Approve the order A → C → B? Default: A then C, while B waits for F282.
Answer: b: great, c: correct if player is outta time they're outta time. try not to cause input delay as a result of rendering: if player clicks at 1 second mark, they did something at 1 second mark whether or not they are using a weaker device. *ideally* the rendering is optimized and caught up though. A that sounds fine as long as using a skill isn't too many clicks, default cast (retap / press 4 twice etc.) should use unit AI guess to targeting based on behavior of controlled unit, reduce universal exhaustion penalty for skills used this way (spam exhaustion penalty applies as usual)

**F282. Skill.gd and Effect changes for stage B.** (1) A new `Skill.gd`/Item field, "skill tweak" (retag, rank bonus, effect tint, matched by tag), replacing per-item code (a new field, per CLAUDE.md). (2) Remove one-skill fields and Effect stats as they fold into components (59 of 118 Skill fields are used by two skills or fewer). Default: neither until you say.
Answer: *settled by answers-2026-12-21-sheet.md D1: defaults as the sheet read them: yes to the one "skill tweak" field, and to deleting one-skill fields and Effect stats as each folds, each guarded by the soak digest.* The user, 2026-12-21: "defaults honestly look pretty solid"

**F283. Turn clock during a slow cast.** Pause the clock while a cast resolves, or keep it running and only not charge the player for the slow frame? Default: don't charge for the slow frame, so the clock still runs.
Answer: cast resolution should not cause frame hangs ideally: it should be under 0.25 seconds and processing shoud not impact fornt-en

**F284. Who sees a skill's numbers (the user, 2026-12-17: "high int to understand them, high wis to perceive them as applied by others, high cha to communicate them, and/or specialized training").** The summary line is shown to everyone. The host reading for the numbers and minutiae:
- your own skills: your int;
- an ally's: your int and the ally's cha (they explain it);
- a foe's: your int and your wis (you watch it);
- training (Tactician and Strategist skills, an `information` uplift) stands in for a missing stat.
Or should one stat alone be enough for each case (own: int; ally: cha; foe: wis)? Default: the host reading.
Answer: *settled by answers-2026-12-21-sheet.md D2: the host reading stands, as built in wave 70.* The user, 2026-12-21: "defaults honestly look pretty solid"

**F285. Skill summaries (wave 70, `docs/plans/w70-gist.md`).** Every skill now has a computed one-line summary (287 computed, 1 fixed: Ramut's Ire, 18 weak), and numbers are gated by F284's rule. Confirm:
- (1) the new `Skill.gist` override field (fixed text, set via `skill.py gist`; the flag ceiling rose 106 → 107);
- (2) AP and cost hide along with the numbers when the viewer lacks detail;
- (3) passives read "Empowers itself, ..." (e.g. "Backstab: Empowers itself, ambushing from behind"). Should passives use a different frame, e.g. "Always: ambushing from behind"?
- (4) the 18 weak summaries echo a one-skill stat's name ("somewhat improving self-evaluation", "respect", "level"); they're listed as refactor candidates for stage B (F281).
Defaults: keep 1 and 2; 3 stays until you say; 4 waits for F281/F282.
Answer: 3: for passivevs, use format (when) then: when a thing happens, this happens. for always on passives it's just: then: thing happens. "Greatly increases physical attack power"
Goal is fully descriptive skill descriptions 80% of players will fully appreciate, with 20% of power players likely somewhat dissapointed in the lack of detail for their builds: units with high intelligence are better at coming up with builds.

New feature: Library, allows players/units to come up with new builds.
Host reading (2026-12-20, wave 72, `docs/plans/w72-passive-gist.md`): (1), (2) and (4) keep their defaults. (3) is built:
- An always-on passive reads as what happens: "Somewhat increases orders given." (Tactician). Each phrase's leading verb turns finite, and "improving" reads "increases", as in your example.
- A passive whose behaviour names its trigger reads "When <trigger>, it <does>." Five do so far: Chaser ("When it lands a critical, it strikes again."), Final Act, Gallantry, Interject and Opportunist. A behaviour sets its trigger with one field (`Gist.Parts.when`), so more can follow.
- A passive with nothing to say still reads "Empowers itself." These are the weak ones, waiting on F281 and F282.
- The 80/20 goal is taken as the rule for summaries versus minutiae: summaries are full enough for most players, and the numbers stay F284's privilege (int, wis, cha, training).

**F286. Library (the user, 2026-12-20: "New feature: Library, allows players/units to come up with new builds").** Nothing is built yet. The host's reading ties it to the F285 note ("units with high intelligence are better at coming up with builds"). Decide:
- (1) **What it is:** a place between battles (a camp or town building), a skill, or a screen any unit opens? **library is a place a unit can go from home, home is where a unit decides what to do next, it's a spacious, though when starting out empty caravan carriage / wagon. only library and 'venture on' are home options at present. library will be locked later but leave it open for now.
- (2) **What "come up with a build" means:** suggest skill picks and hotbar loadouts for a unit, drawn from what it could learn? The nearest code is auto-spend (`Tests/autospec_test.gd`: units spend their own points). **select party unit options from roster, and create lettered builds for them to use as presets during preparation. available build options is unit int mod (lowest 0) + library level. A would be a units default build until swapped
- (3) **Whether int sets how good the ideas are:** for example, more options shown, or better ones, with the number of ideas gated like F284. **wis: more ideas, int: better ideas. use statistics / trends if those become available to simulate units own research. librarium drops studies / papers to boost knowledge of certain skill trees for build purposes**
Default: hold until you describe it. If you say "go", the host's guess is a between-battles screen that offers a unit 1 to 3 builds scored by the existing auto-spend weights, with more and better builds at higher int.
Answer: (the user, 2026-12-22) "librarium: rare drop from completion libranium: a precious metal used to enhance libraries. 2 to unlock library in home area (not demo menu its new kind of like gamut’s tower)" (with the 12-21 sheet notes: plan and save builds, simulations against bestiary entries, thin bestiary, dusty skill UI).
Host note (2026-12-20): Gambeson already has a **Librarium**: a dungeon of shelves, crazed scholars and book rewards (F189, `Scripts/LibrariumTuning.gd`). The Library above reads as a different thing, a build tool. If they're meant to be linked (for example, Librarium books feed the Library's ideas), say so.

**F287. Risk colour on estimates (Jackson, 2026-12-20, `docs/agents/answers-2026-12-20.md`).** A unit with a positive wis mod sees the risk of an action as one icon. Its colour runs forest green, light green, yellow, red, dark red, black. It works by the existing estimation rules: the check's rung against the unit's own ability to withstand it. The same look applies to every action and move forecast. Decide:
- (1) **What sets the colour:** only the chance of failing, or the chance times how bad failing is (a failed con check on an elixir versus a missed attack)? Default: the chance of failing, read through the unit's own blurred estimate (`Prediction`). Black is kept for F288 (believed death).
- (2) **Units with no positive wis mod:** do they see no icon, or a grey "unknown" one? Default: no icon. Their forecasts stay as they are now: one blurred range, no risk colour.
- (3) **Every forecast takes the ramp:** hit chance, skill checks, a walk's hazards. Should it replace today's forecast tints or sit beside them? Default: replace them, so there is one glanceable signal (streamline-player-info).
- (4) **Elixir channeling:** nothing like it exists yet. Default: it waits for part 2 (consumables, alchemist, rest and channeling), and the ramp is built on today's forecasts first.
Answer: (the user, 2026-12-22) "color / texture is failure risk, intensity / brightness (colorblind users need to be considered)"

**F288. Certain Death (Jackson, 2026-12-20).** A unit convinced an action, or doing nothing, will kill it sees a skull on the estimate and on its health bar, and it must pass a wis check to take that action anyway. Decide:
- (1) **"Convinced":** default: the unit's own forecast says death. For a self-aware unit that means its confirmed range reaches its HP; for any other unit, the middle of its blurred range does. It is never the hidden truth, so a unit can be wrong either way.
- (2) **Inaction:** ending the turn while believing it fatal (standing in fire, a doom timer) shows the skull on the health bar. Does ending the turn also need the wis check? Default: no. Only acting toward death needs the check; staying put just shows the skull.
- (3) **The check:** what difficulty, and what a failure does. Default: the standard rung. On a failure the unit balks: the action doesn't happen and nothing is paid, and it may do something else.
- (4) **The AI:** it already avoids death through its weights. Should it also roll the check when its orders send it to a believed death (command, group think)? Default: yes. The same check, so ordered troops can refuse.
Answer: (the user, 2026-12-22) "yeah units can be wrong, shouldnt be too often / under extenuating circumstances like paranoia"

**F289. Mindpalace (Jackson, 2026-12-20; Specialist general and Wizard).** Using the skill, or pressing the undo key (Backspace by default), undoes the unit's last move or action. Decide:
- (1) **The dice:** an undone attack has already rolled. When the unit tries again, does it get the same rolls (the outcome was "predicted with certainty", so it can only choose differently), or new ones? Default: the same rolls. Undo reveals the outcome, but re-rolling would invite save-scumming.
- (2) **The refund:** read as (rank × int mod)% of the turn-clock time the undone action took, returned to the clock. AP and resources spent on the undone action all come back. Confirm, or say what "1(rank * int mod)%" means.
- (3) **"Wis checks get one rung harder":** every wis check the unit makes for the rest of the turn (including F288's), one rung per undo? Default: yes, all of them, for the rest of that turn.
- (4) **What can be undone:** only the unit's own last move or action this turn, one step at a time, and nothing after another unit has acted (a reaction or an interrupt seals it)? Default: yes.
- (5) **The AI:** default: the AI doesn't use Mindpalace at first, since its foresight already plays that part.
answer: as policy AI should use all available skills in a reasonable / organic fashion at 20/80 effort (don't blow up performacne / token cost to make sure AI can use a specific skill). usage by AI is something we should track as part of nightly / weekly testing sessions in mock battles.

We need a rich analytics system, possibly even a database (stick to flat files, jsons, objects, CSVs etc. for right now). lean on python.


- (6) **The replay system it needs:** default: a battle-side action log with a snapshot at the start of each action. It is also used for the combat log and later replays, built first and on its own.
Answer: sounds good / ideally replay system should enable things like (the user, 2026-12-22: "yeah same seed / system to save outcomes / rolls may be useful later")
    - time travel
        - through item
        - through spell
        - as an accessibilty / difficulty feature
        - sharable replays

Host readings of the 2026-12-21 answers (wave 74, `docs/plans/w74-godot48.md`):
- **F254:** the Windows preset stays as the target for later; your testing setup is still to come.
- **F262:** done. Godot was upgraded with brew, 4.7.2 → 4.8. The old app is kept as `/Applications/Godot-4.7.2.app`. Under 4.8 the full suite passed (15479 checks, 0 failed) and a real windowed launch was clean.
  - Project changes: `config/features` now says 4.8; `import_etc2_astc=true` is set; 4.8 added default keys to every `.import` file.
  - The 4.8 export templates are installed. The macOS export check is in the plan.
  - Delete the 4.7.2 app whenever you're happy with 4.8; the host won't delete it.
- **F263:** Garbulon-only stands for now. Your question about how built out Luun is goes to F290 below.
- **F283:** the target is a cast resolving in under 0.25 s, with no frame hang and nothing blocking the front end. Measured today, a cast takes 17–96 ms but runs on the frame, so it causes hitches. Taking it off the frame is stage A of F281 (a cast as a plan), so F283 reads as support for F281 stage A. F281 itself is still unanswered.
- **F289 (1)–(4):** the host defaults stand: same rolls on a retry; (rank × int mod)% of the clock refunded; every wis check a rung harder per undo; only the unit's own last step.
- **F289 (5), as policy for all skills:** the AI uses every skill it has in a reasonable, organic way, at 20/80 effort: no performance or token cost spent just to make one skill usable. How often the AI uses each skill is tracked in the nightly and weekly mock battles. The rich analytics system starts as flat files (JSON, CSV), Python-first. Queued as w-analytics.
- **F289 (6):** the replay system is the base for time travel (by item, by spell, as an accessibility or difficulty setting) and for shareable replays. The w-replay card is widened to match: a deterministic action log plus a seed, saved to a file, so a replay can be shared and re-run.

**F290. Luun and Garbulon (the user, 2026-12-21: "how built out is luun? kind of built it out in my head lately that luun was a dark / moon god? Garbulon domain might be shifted to *power* if luun is somewhat empty we can move dark spells to Luun's domain then").** What exists today:
- **Luun:**
  - domains "dark, jovial"; tag `dark`;
  - own tree: Pray, Level Down, Death, Clairvoyance;
  - Prayer: lays a zone of darkness around the cleric (`Battle.pray()`);
  - pool: Havoc, Slayer, Shadow, Ruffianism;
  - lore: no Glossary entry.
  - So Luun is already a dark god in its tag and prayer, but thin: three skills, and its domains have no moon.
- **Garbulon:**
  - domains "illusion, dark, pain"; tag `dark`;
  - own tree: Pray, Dread, Torment, Catharsis;
  - pool: Dark (Dread, Doom, Torment, Catharsis), Shadow, Slayer, Ruffianism.
- **Ramut:** domains "war, power" already. Giving Garbulon *power* would overlap Ramut.
- Decide:
  - (1) Luun's domains: "dark, moon" in place of "dark, jovial"?
  - (2) Move the Dark tree from Garbulon's pool to Luun's?
  - (3) Garbulon's new focus: "illusion, pain, power", or something that doesn't overlap Ramut, such as illusion and pain only?
- Default: hold. These are lore and naming calls, so the host changes nothing until you answer.
Answer: *settled by answers-2026-12-22-sheet.md E4 follow-up: option 1: Luun becomes the dark moon god of complications and takes the Dark tree; Garbulon keeps illusion and pain.* The user, 2026-12-22: "yes to both 1. for gods"

**F291. Which UI bar goes? (the user, 2026-12-21: "lets decomission the left UI bar entirely / make log a modal with its own menu button, roll core buttons into left UI bar / no more right UI bar").** Your screenshot shows the *right* bar: Round, Turn, Order, LOG, Begin/End turn. Reading: the right bar goes. Its core buttons move into the left bar, and the log becomes a modal opened from a dock icon. The left bar (card, hotbar, Hold/Invite/Auto, dock) stays. Default: this reading (w77-one-bar builds it).
Answer: *settled by answers-2026-12-22-sheet.md E6: default, keep as built in wave 77.*

**F292. Mobile portrait.** "Mobile" is read as both landscape and portrait. Portrait gets the bottom hotbar (3×N square grid) with the card above it, and landscape behaves like widescreen but with touch controls. Default: both orientations are supported, and portrait is checked by screenshot only (there's no mobile export yet).
Answer: *settled by answers-2026-12-22-sheet.md E6: default, keep as built in wave 78.*

