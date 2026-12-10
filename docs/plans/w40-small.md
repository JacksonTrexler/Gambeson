# w40-small (Card E)
## Calls
- busy_fight: Nemes' roles now ROLES[i % 12], same as Lancin's (was offset 3, so the extras beyond 12 differed). Survivors (2 seeds): 15v15 was 8.0 v 0.0, now 0.0 v 3.0; 20v20 was 1.5 v 0.5, now 1.5 v 2.0 (noisy, 2 seeds: no side edge now).
- burst.tres (guesses, all editable sub-resources): swell x1.25 over 0.3 s; then 0.9 s expand x3.0 (sine out), fade 0.65 s after 0.25 s delay (ease in), 0.2 s bright flash. Was 0.18 s pop, gone at 0.48 s. Total 1.2 s. No new fields (existing SpriteFXTween knobs).
- Battle shot: foe with death_effect = burst, hp = 0 in a real battle (HUD._on_died -> Overlay.fade): swell, flash, expand, fade, bars hidden. S/shot_w40-small/{burst_sheet,death_sheet}.png.
## Tests
None changed; Tests/death_fx_test.gd covers resolution.
