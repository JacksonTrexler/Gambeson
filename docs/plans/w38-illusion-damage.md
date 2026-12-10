# w38-illusion-damage (B2; F183)

## Built
- Illusion Damage: `Unit.illusory` (HP of what it lost that is only in the mind), `illusory_turns`, `illusory_by`, `illusory_aware`. `Unit.hit()` takes a `rounds` arg; blow dict gains `illusory` (share 0..1) and `rounds`. Held by `hold_illusory()`, fades whole when `tick()` runs the rounds out (`mend_illusory`).
- Source 1, generic tag `illusory` (mechanic.py tag, human word): any blow tagged so is Illusion Damage in full. Source 2, passive Mentalist (`Behaviours/mentalist.gd`, new hook `Behaviour.illusory()`, called by `Battle._make_illusory` for the holder and for an illusion it raised): illusion blows on a victim it fools (share `damage_share` 1.0), its own blows while fronting to a victim it fools (`front_share` 0.5), rank rounds.
- Lunaire (skill, user's name, `illusory fire blurry`, data only): `_make_illusory` gives a blurry illusory blow a wis save (`blur_difficulty` hard at the skill's rank); pass: damage x max(blur, `blur_floor` 0.25) and `blow.aware` (victim knows the true measure); fail: unaware. Rounds = skill rank (via `use_of`).
- Healing: `Unit.heal()` caps a heard heal at HP missing besides Illusion Damage; the excess fires `healed_short`; `Battle._on_healed_short` gives the healer (`healed_by`) +1 suspicion of the source and a free `doubt()`.
- Rest: `Battle.recover_illusory()` at a rest: aware units recover wis mod of it, wis mod <= 0: 1 every `rest_every` (3) rests.
- Awareness `Perception.illusory_known(b, o, t)`: t itself once `illusory_aware`; the source's side; suspicion >= `aware_stacks` (2); or sees through a tricky source (`not fools`). Unaware: others read HP higher by it (Perception.unit r.hp, healthy), the unit itself reads plain. Aware: `Read.pale` -> pale segment (`Unit._show_pale`, `UnitCard` HP bar via `info.hp_doubt`), colour `pale_color`.
- Unsure HP, one state: `Perception.hp_unsure(b, o, t)` = numbness (own read, was `blur_of` only), a brave face (new Effect stat `hp_doubt`, Effects/brave_face "Brave Face", others read it coarser: `doubt_step`) and suspected Illusion Damage. `Read.unsure`; "?" next to the map bar, "N?" on the card HP (`Perception.marked`). `felt()` unchanged (numbness rounding), now one source of it.
- All numbers in `IllusionTuning` (Inspector): damage_share, front_share, damage_rounds, blur_difficulty, blur_floor, rest_every, pale_color, unsure_mark, unsure_step, aware_stacks.
- Skills on Trees/illusion: Mentalist after Disguise Self, Lunaire after Mentalist.

## Calls (for questions)
1. Illusion Damage = real HP loss that fades back after rank rounds (a recoverable HP segment); an unaware/aware split by viewer. A unit dying of it dies.
2. Mentalist shares: illusion blows 100%, fronting own blows 50% (guess), rounds = rank. "more or less damage as if honest" only as the illusory share, not a damage scale.
3. Lunaire: wis save, hard DC, floor 25% of the blow on a pass, rounds = rank; tags illusory, fire, magical, blurry, int, offensive; moderate d10 tier, +1 a rank; placed on the Illusion tree (not a prerequisite chain with Blur).
4. Awareness threshold 2 suspicion stacks; a healer short-healing gets 1 stack + a free look (so "?" at 1 stack against a strong enough trick, pale at 2 or on seeing through).
5. Rest recovery: wis mod, or 1 every 3 rests at <= 0; only when aware.
6. Brave face: only as the `hp_doubt` stat + status; no skill or persona gives it yet (a partial persona front would set it).
7. Suspicion of one's own Illusion Damage shows "?" for the viewer, not "on the healer's own health".
8. Names: Mentalist, Lunaire, Illusion Damage, Brave Face: user's words, no ??.

## Tests
- Tests/illusion_damage_test.gd: test_illusion_damage (share, rounds, reads, fade), test_aware_rest, test_unsure_hp_sources (three sources), test_lunaire. Mutations: heal cap off (suspicion check fails). Updated: none.
- Screenshots: scratchpad shots-w38-illusion-damage (frame.png pale segment, frame-unsure-crop.png "?").

## Undone
- No AI weighs Illusion Damage; Anxiety (sibling) owns the "healing fails" mood. Unit roster tooltips don't show the mark. No brave-face source skill.
