# w44-resolve (card C; F245 on, user 2026-12-10d)

User: Mutual Respect (ranger/tamer): +1 Bond each time Ranger and companion take their preferred action, up to rank; neither stressed when the other is hit. General: pets/units get anxiety when their partner takes high damage. Resolute (marital prot / paladin general): not organically anxious; up to rank times per combat stack Resolve where it would stack anxiety. Resolve: more order/pro-social weight, less exhaustion from skills in service of orders / pro-social targets. Leader among men: units in rank range share Resolve gain, each up to rank - distance.

## Built
- `Scripts/Resolve.gd` (Battle.resolved; name `resolve` is Battle's own func): Effects/resolve.tres (stat `resolve`, rank = stacks, lasting for the battle; `begin(u)` clears at join). `boost(u)` (pro-social weight x), `easing(u)`/`kept(w)` (wear share kept when `serves(w)`: a command skill, a non-hostile skill on an ally, or the target its leader is after), `gain(u,n)` (+ Leader share), `convert(u)` (Resolute).
- Effect stats (mechanic.py): `resolve`, `resolute`, `leader`, `respect`; Effect.describe lines.
- Skills (skill.py, --human; Leader Among Men needs Coordinate first): Mutual Respect (Ranger Forester root after Field Training), Resolute (Trees/protector after Shields Up), Leader Among Men (Paladin Idealism: Chivalry after Coordinate). Passives, data only.
- Anxiety: `note()` fail and `unsettle()` go through `Resolve.convert` first; `on_hit` (Unit.taking_hit, connected after Battle's) tests the mate when a blow >= partner_hit (0.3) of max HP, spared if either has `respect`.
- Social.weigh: pro_social x Resolve.boost. Battle._settle_wear: uses x resolved.kept(w).
- Partners: per pair with Mutual Respect, Suggestion pick refreshed at turn start and after each action (`_pick`); a used/traveled that matches (target+skill, or tile) marks it; both in a turn earn `respect_gain` (1) Bond into meta `bond_earned` of the holder, capped at its respect rank, read by Unit.bond_points() while respect is known.
- Tuning: AnxietyTuning (partner_hit, Resolve group), PartnerTuning.respect_gain.

## Calls (guesses)
1. partner_hit 0.3 of max HP; resolve_cap 8; pro_per_stack 0.1 (max x2); ease_per_stack 0.1 (max 0.5 off); respect_gain 1.
2. "Marital prot" = Martial, protector tree. "paladin general" read as the Paladin's own Idealism: Chivalry root (Leader Among Men sits there; Resolute on the Fighter protector tree). Not on general_martial.
3. Skill name "Leader Among Men" (title-cased; user wrote "Leader among men").
4. Resolve lasts the battle (no fade), reset per battle; Resolute conversion = 1 stack each, also for order unease (unsettle), not just failed checks.
5. Leader range: source and receiver must stand within rank-1 tiles (room = rank - distance > 0); shares the n requested, each receiver capped by its distance; no re-sharing; distance = Command.tiles (rounded Euclid). Leader itself is d 0 (cap rank).
6. Preferred action = Suggestion pick (target + skill, or tile), the unit's own say; a pair earns once each time both follow in one side turn. Earned bond kept in unit meta, not saved.
7. In service = command skill, non-hostile skill at an ally, or the leader's aim.
8. Names: Resolve, Resolute, Mutual Respect, Leader Among Men are the user's (no ??). Stat ids resolute/leader/respect are code ids.

## Tests
- Tests/resolve_test.gd (new seam): Resolute conversion + Resolve weights/ease; Leader cap (user's example).
- anxiety_test.test_partner_hit; army_test.test_mutual_respect_bond.
