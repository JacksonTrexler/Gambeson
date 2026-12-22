# Perception sets the UI: design rules (the user, 2026-12-16)

The user's words are verbatim in `docs/agents/answers-2026-12-16.md`. These rules extend `Scripts/Perception.gd`, which already decides what one unit knows about another: low-wisdom allies naming units by a standout trait, `kind_noun()`, `understands()`, and the numbing blur in `blur_of()`. The HUD shows the player only what the unit they control would perceive.

## The rules

1. **Less text is better, always.** A glanceable icon beats a word, and a word beats a sentence. Text appears only where nothing else carries the meaning.
2. **The HUD shows the controlled unit's mind, not the truth.** The player sees fine-grained information only if their character would think about it, or if something uplifts them into seeing it (a buff, a talent, a druid's training).
3. **Mind is a sliding scale, read from one place.** `Perception.mind(u)` returns a tier from the unit's intelligence and its tags (`beast`, a feral upbringing, uplift effects). Every HUD surface asks that one function; no surface keeps its own rule.
   - **Beast** (a dog, a polymorphed player, a person raised by wolves): no text at all except the controls a dog could use for critical functional play (move, attack, flee, wait). It knows no names and sees an icon for each person: their face or silhouette. It can't give fine-grained orders (no Invite, no plans, no Requests), because it can't speak.
   - **Dim** (the dumber ruffians): sees categories, not specifics. Every caster is "a wizard", the way a parent calls any console "a nintendo". Names show only for people it knows. Numbers become words or bars.
   - **Ordinary:** today's HUD.
   - **Keen:** today's HUD plus what Perception already gates behind checks.
4. **Uplift is an effect, not an exception.** A talented druid turned into a dog keeps their mind tier through a tag or status on the transform, so the rule stays one generic hook.
5. **Words come from the categories the unit has.** A dim unit's "wizard" is the coarse noun of a `kind_noun()` family, drawn from tags (`arcalis` → wizard). No per-unit strings.

## The mind reels (a new mechanic)

When a unit's intelligence drops (a debuff lands, or an intelligence buff ends), it makes a **blurred wisdom save**.
- "Blurred" means its odds show through `Perception.blur_of()`, so the unit doesn't know its exact chance.
- On a failure it loses wisdom AP for a number of turns, more the further it falls short (like `numbing`).
- One hook: Battle listens for any intelligence change through the unit's stat-change signal. Every source that lowers intelligence triggers it, with no per-skill flag.

## Ring of Blue Blazes (the user's item, their name)

**Epic.** While worn, the wearer's `fire` skills:
- draw their effects blue (the effect recolor below);
- gain the tag `water`;
- add the ring's rank to their own skill rank.

This is a generic **skill tweak** hook on items: retag, rank bonus and effect tint, matched by tag. Any later "your X skills become Y" item reuses it.

## Effect recolor

Effects tint through the same dye pass as sprites (`docs/sprite-components.md` section 11, "dye anything, live"). A skill, item or status can set a tint keyed by tag, and the effect player applies it when it draws the effect.
