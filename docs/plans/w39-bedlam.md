# w39-bedlam (Card C)
Goal: Entry scenario Bedlam (user, 2026-12-10): "looking for a sample of high level combat ... Highest leaders lead parties of generals. Solo generals have quality equipment, leader generals may have 1-6 reports of varying power". "Lancin: Senator Erving, " (list breaks off).
## Calls (guesses; all in Tuning/bedlam.tres, editable in the Inspector)
- Free-for-all of 3 sides on a 48x36 grass field (rough 7%, bramble 2%, none within 7 tiles of a party): Lancin, Nemes, Olent (`Bedlam.sides`, editable). Sides on an ellipse at 0.34 of the map. Olent fight as a stance copy (aloof/neutral off), as in the Incursion.
- Highest leader = the strongest unit of the side's pool tagged `general` (Army.profile strength): Senator Erving (Lancin, new, human-named: bard L16, power_hungry, tag general), Nemes Marshal ?? (Nemes, placeholder, berserker L16), Olent: Reach Paladin ?? / Olent Warden ?? by strength. No `leader` tag, no per-faction list: a stronger general added later leads.
- Generals 2-4 a side (leader excluded), drawn by tag from the pool without repeats, then class units (BedlamTuning.roles, general_level 14 +-2, NPC readied by auto_spec). Lancin and Nemes have no unit scenes of their own, so everything past their leader is class units; Olent's four generals are used up, then class units ("Olent General n").
- Leader generals: leader always (leader_report_chance 1.0), other generals 0.5 (report_chance); 1-6 reports (the user's range). Report power varies: pool units at most 0.5 of the general's strength (report_power), weaker commoner (Army.pick); class reports at level general x 0.6 +-25%.
- Gear: leader generals and the leader at least uncommon, solo generals at least rare (the user: quality), slot by slot, best tier the pool has where none is that good; `unique_gear`: an item goes once while another of the tier is left, then lower tiers, then repeats. Items/ is thin (1 epic weapon, rare armor 3, rare/epic/legendary trinkets 10) so weapons fall to common fast: a content gap, not a rule.
- Parties are laid in the Bedlam node's `_ready`, before Battle's, so the battle starts as any scene (initiative, first sightings, line-up). Units carry `squad` ids `bedlam_<side>_<n>`; generals follow the leader, reports follow their general (Unit.follows).
- Player: picks Lancin or Nemes (Entry sides) and joins behind that side's leader (Battle.spawns), companions off; the player's saved party joins beside, as anywhere.
- Names: "Bedlam", "Senator Erving" are the user's (no ??). "Nemes Marshal ??" is mine (placeholder leader). Entry label "Bedlam".
## F-item for the host (not added: todo files are off limits)
F: Bedlam's leaders. You wrote "Lancin: Senator Erving, " and it breaks off. Who leads Nemes, the Olent (a placeholder "Nemes Marshal ??" now; Olent use their strongest general), and any other side (Demons, Astral, Starmen are not in Bedlam)? What gear tiers should solo vs leader generals wear (the item pool has almost no rare weapons)?
## Timing (target = M3 x 4, budget 200 ms a unit turn; Tests/sims/bedlam.gd, ~45 units, 10 rounds, n=3)
Seeds 1-3 (49/34/40 units, 10 rounds, 1131 unit turns): here mean 27.5 / p95 71.5 / max 210 ms; target mean 110 (within 200), p95 286 (OVER, as busy_fight 30v30 p95 260 pre-existing), max 839. Earlier runs of seed 2 hit one Olent Brute turn of 4.9 s here (20 s on target): AI._retreat via _claimed (each ally yet to move runs its own _retreat; scales with side size), "keeps away" path. Not fixed (AI, outside the card): a finding.
Suite: 13811 checks, 0 failed (1246 tests). Launch log: only "resources still in use at exit".
## As built
Files: Scripts/Bedlam.gd, Scripts/BedlamTuning.gd, Tuning/bedlam.tres, Scenes/bedlam{,_play}.tscn, Scenes/senator_erving.tscn, Scenes/nemes_marshal.tscn (+Units/*.png), Scripts/Entry.gd (scenario), Tests/sims/bedlam.gd (not in the suite).
No new test (no new rule: Army.profile/pick, Battle.from_role, Unit.equip are tested; sweep covers the units).
Screenshots: scratchpad/shots-w39-bedlam/{wide,player}.png (three parties round the field; the player's Lancin party with Erving's column).
## Encounter-feature table rows (docs/plans/w32-encounter-polish.md audit; new column Bedlam)
| System | Bedlam |
|---|---|
| Hybrid checks | Y (class units of every kind) |
| Fog looks / fog of war | Y (default sight; sides sighted at the start in the open) |
| Brainfog | - F |
| Evasion, Rest | Y (default) |
| Memories / Locales | Y squad ids per party; no Locales |
| Squads | Y NEW (a party is a squad id; none muster off screen) |
| Armies | Y NEW (leaders/generals drawn by tag from the Army pool; reports by Army.pick) |
| Bellows | - |
| Scout | Y (Olent Scout may report) |
| Sting (Venomous) | Y (Olent Brute/Jelly reports) |
| Olent (aloof void) | Y (stance copy, at war) |
| Darkness / light | - |
| Forced movement / fall-through void | - |
| Objectives / exits | - (last side standing) |
| Reeds / brush screen | - |
| Leaders and bonds (follows) | Y NEW (leader > generals > reports) |
