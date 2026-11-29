# w26-bond-party-row (F124)
Goal: party-screen bond rows from Game.bonds; emote when Grievance dampens a rung.
Calls: (1) `Bonds.roster_lines(kept, names)` static: pairs >= 1 rung, "A: Close to B." via line(), strongest first. (2) PartyPanel shows all kept ties, no wis check (nobody hides a tie between battles; seen() stays the battle's rule). (3) muted labels named "Tie" like the sheet. (4) `dampen()` emits bond_shifted when whole rungs of mod() change; existing HUD emote path (seen() + EMOTES) shows it; lapse stays quiet.
Test: bonds_test.test_shift_and_sheet extended. Mutations caught: dampen emit off; sort reversed.
Visual: S/shot_party, rows sit above Done, fine. Suite 12153 checks, 0 failed (start: 12148 per ?410 note, not re-measured).
