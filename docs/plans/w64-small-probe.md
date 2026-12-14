# w64-small-probe: 16x16 figures, 8x8 heads (art probe)

Output: `Assets/parts-sample/small/*-ai.png` (6 heads at 8x8, 4 figures at 16x16, 4 walk frames), sheet `docs/sprite-ref/small-samples.png`, walk `docs/sprite-ref/small-walk.gif` (6x). Drawn pixel by pixel from char grids (script kept in the host scratchpad, not the repo); palettes sampled from the references.

Learned:
1. **Eyes and one signature colour carry identity.** At 8x8, a 1 px eye pair (cols 2 and 5) and the hair, hood or hat colour are all that read; the Journeyer's low-contrast skin and red-brown eyes still read only because the eyes are the darkest face pixel.
2. **Silhouette beats shading at 16 px.** Hat cone, helmet dome, hood spikes, bow arc and sword line read at 1x; inner shading (belt, shirt light) is just texture. 2 tones per material is enough, 3 only on hair or helm crowns.
3. **Colour budget is tight:** the first pass used 16 colours per figure. Folding light tones into base (arms into face skin, guard and boots into helm dark) got each to 9 with little loss, so 9 is a fair cap at 16 px.
4. **Proportions go chibi:** head 6 rows of 16 (1:2.7, vs 1:3.4 at 24 px); legs 4 rows, arms 1 to 2 px, hands a single pixel. Weapons must stick out of the silhouette (sword up-right, bow left) or they vanish.
5. **Animation still works:** a 4-frame walk (contact with body down 1 px, passing with legs together, then both mirrored) reads at 1x; the 1 px bob and the feet carry it, arm swing is 1 px and barely shows.
