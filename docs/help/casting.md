# Cast time

Doing things in a turn takes time. A skill your unit casts fills before it goes off, and the fill runs on the turn clock: the seconds it takes come off your turn. The diamond on the target shows it ([The reticle](reticle.md)).

## Still two inputs
Select a skill and it aims itself where your unit would (the target Quick cast takes) and starts filling. Then either:
- click or tap a target: a one-target skill swaps its own pick for yours and goes; a skill that takes several sticks each one you click, and the click that fills its count sends it;
- or press the skill again (its key, its slot, or {pad:confirm} on your unit) to cast at what is stuck.

A self skill aims at your unit: press it again or click your unit. An area skill sticks the tile you click. Hovering a target fills it too, so a plain click on a foe, with no skill pressed, has often filled by the time you click.

## Held, never lost
Click before the fill is done and the click is held: the cast goes off by itself the moment every target is full. Right-click or {cancel} lets go of the last target stuck, then puts the skill away. What has filled stays filled for the rest of the turn, so switching skills, or moving the pointer away and back, costs nothing twice. Walking the unit lets go of what is stuck; the fill stays.

## How fast
A fill takes 0.45 seconds at a stat mod of +0, a little less for each point above (down to 0.12 s) and more for each below (up to 0.8 s). The stat is the skill's own, the one that colours its diamond; a skill of two stats takes the better. Each extra target slows them all: two fill at two thirds of the speed each, three at half. Settings > Gameplay > Target lock speed: Relaxed halves every fill.

## Half-baked
When the turn ends (the clock runs out, End turn, or the turn ends by itself) with a cast stuck and part filled, it goes off as it is, at a heavy cost to what it does. Each target counts by its own fill:
- **Full:** the whole cast.
- **99%:** about 78%.
- **90%:** about 57%.
- **75%:** about 28%.
- **Under 50%:** nothing reaches that target.

Only what the cast does shrinks (damage, healing, how strong its effects are); its chance to hit stays. A cast that lands pays its whole cost; one that reaches no one fizzles (the log says so) and costs nothing but the time. Rank doesn't soften the penalty, so a full cast is nearly always better.

With Slapdash ?? (a passive on the Caster tree) a unit can send a cast before it is full: it goes off at once, half-baked, as long as every target is at least half filled; otherwise the click is held as usual.

Only your own orders fill. Units acting on their own, yours and the other sides', cast whole at once, as before.
