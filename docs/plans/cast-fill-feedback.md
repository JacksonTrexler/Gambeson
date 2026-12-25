# Cast fill, half-baked casts, feedback (sound and visual effects): master plan (2026-12-23)

The host's split of the user's 2026-12-23 request into builder cards. Each builder keeps its own `docs/plans/<branch>.md`; this file holds the user's words, the spec's numbers, the shared interfaces and the readings every card follows.

## The user's words (verbatim)

> Please plan, build and push the following in Gambeson. Design reference: the target lock and turn clock spec at https://claude.ai/artifact/3piHENBPjGrekt1AtnVJJg
>
> 1. Sound system: build a component-based audio system now, so it can support high-quality sound work later (turn start/end stingers, countdown ticks, lock fill and confirm sounds, music tension layers).
> 2. Visual effects system to match: the targeting reticle (a light diamond whose inner lines expand outward and take the skill's stat colour on confirm), the lock fill indicator, and the menu tint that shifts subtly from normal to amber to red as the turn clock runs out.
> 3. Cast time: use the same fill system for casting, since doing things in a turn takes time. Fill speed scales with the unit's stats. Clicking or fast tapping "sticks" a target. Multiple targets are fine, but each extra target slows how fast each one fills.
> 4. Half-baked cast: when the turn ends (or if a unit has a skill that lets it half-bake a cast), the cast completes as is, with a hefty nonlinear % penalty, even at high proficiency, so a full cast is usually better. Example: about 80% impact at 99% charge. Pick a sensible threshold below which the cast fails outright.
> 5. Input rule: no additional clicks compared with today's flow. Select the skill (it auto-targets), then either click the last available target or recast the skill to confirm and use it.

## The spec, condensed (the user's artifact "Target lock, reticle and turn clock")

**Lock / fill**
- The reticle shows at once. The fill is a visible, stat-driven cost charged to the turn clock in real time (TurnClock already charges real time). Only the commit waits for the fill. An early click is held and fires when the fill completes: no input is lost.
- `fill = clamp(0.45 s × 0.85^m, 0.12 s, 0.8 s)`; all four numbers are exports in a tuning resource.
- One wait, not two: when a forecast guess also waits (`Prediction.confirm()`, HUD `_confirmed()` / `tick_confirm()` / `_show_ring()`), the wait is the longer of the two, shown on the reticle only. ConfirmRing hides while the reticle shows; it stays for planning move paths.
- Progress is kept per unit and target for the turn: wobbling the pointer or switching skills costs nothing extra. Leaving a target pauses its fill.
- Touch: the first tap focuses and starts the fill, a second commits (today's rule: a tap on the focused tile acts at once). Pad: the cursor on a target fills, confirm commits or holds.
- Quick cast pays the lock at the target the unit's judgement picks. AI units have no lock (no clock), as they skip the forecast confirm.

**Reticle** (Overlay, beside `_odds_brackets()`, drawn above the odds brackets): a light diamond about 22 px across inside the 32 px tile; 1 px lines, 2 px with High contrast.
| State | Look | When |
|---|---|---|
| Hover | thin white diamond at 60%, short inner ticks near the centre | first frame on a valid target |
| Filling | outline traces clockwise from the top corner in the stat colour; inner lines grow toward the corners | until full |
| Held click | as filling, brighter outline | clicked before full |
| Locked | full diamond and corner lines in the stat colour, one flash, then a gentle pulse | full, not committed |
| Commit | scales to 125% and fades over 0.15 s | commit |
| Cancel | shrinks and fades grey over 0.1 s, progress kept | pointer leaves, right-click disarms |
| Invalid | dashed grey diamond, no fill, the reason shown as today | out of range, no LoS... |
Colour from `Skill.stat()` and `Tags.color()`; a two-stat skill splits the diamond into both colours. Reduce motion: commit and cancel change colour only, no scale or pulse.

**Sound** (none exists yet): buses Master → UI, SFX, Music (`default_bus_layout.tres`); a pooled player autoload, volumes from `Prefs`; placeholder WAVs at fixed paths that real sounds replace later, as placeholder art works.
| Cue | When | Feel |
|---|---|---|
| lock_fill | during a fill, from 0.08 s in (quick passes silent) | soft rising tone, pitch 0.9 → 1.3 with progress, quiet |
| lock_ready | fill completes | small glassy chime |
| confirm | commit | crisp click plus a tone pitched by the skill's stat (six variants) |
| held | an early click is held | muted tick |
| cancel | right-click disarm | soft downward swoop |
| invalid | click on an invalid target | dull thud |
| turn_start | your turn / the enemy's | short stinger, one per side |
| tick | at 7 s left, then each second from 3 | soft tick, rising pitch |
| heartbeat | last 3 s, under the ticks | low pulse |
| out_of_time | clock hits zero | short low tone |
| turn_end | the player ends the turn | whoosh |
Phones: `Input.vibrate_handheld()` 20 ms on lock_ready and the last three ticks, when haptics are on.

**Clock tint**: panel borders warm to amber at 7 s (#f0a830, pulse each second) and red at 3 s (clock red #e8305a, its own colour, not `Ui.FOE`; pulse each tick). Only borders and the clock change (the shared Panel stylebox in `Scenes/UI/theme.tres`). The clock label's red moves from 5 s to these thresholds; the pulse plus a 1 px grow on the clock label carry it for colour-blind players; High contrast adds 1 px border. Resets at turn end; plain while Settings or Help is open (the clock pauses). Reduce motion: steady colours.

**Settings**: an Audio tab (volumes, timer ticks on/off, phone haptics); Reduce motion; Target lock speed.

## Readings (host calls, by tier in `docs/direction/autonomy.md`; *italics* = interpreted, for the user's light later review)

- **R1 (T1) Which stat sets the fill speed:** *the skill's own stat modifier, the one that colours its reticle (a two-stat skill takes the better), instead of the spec's better of DEX and WIS: WIS already sets turn length, and this gives every stat its own speed. A knob in the tuning resource switches to max(DEX, WIS).*
- **R2 (T0) Fill time:** the spec's formula and numbers.
- **R3 (T0) Extra targets:** *each stuck target fills at `rate / (1 + extra_slow × (n − 1))`, `extra_slow` 0.5 (two targets: each at 2/3 speed; three: half).*
- **R4 (T1) Half-baked impact:** *charge c in 0..1. c = 1 is full (100%). Below the fail threshold `t` = 0.5 the cast fails outright. Otherwise impact = `cap × ((c − t) / (1 − t))^p`, `cap` 0.8, `p` 1.5: about 78% at 99%, 28% at 75%, 0% at 50%. Proficiency (rank) does not lift the cap (the user: "even at high proficiency"); a knob `rank_cap_bonus` defaults to 0. Impact multiplies the cast's payoff (`Modifiers.potency`: damage, healing, effect strength), not its hit chance; each target uses its own charge.*
- **R5 (T1) What a half-baked cast costs:** *a half-baked cast that lands pays its full cost; one under the threshold fails and pays nothing: the turn's time was the cost. Logged, a later tuning look.*
- **R6 (T1) When a cast half-bakes:** *when the turn ends (clock out, End turn, auto-end) with targets stuck and partly filled, the cast resolves at once at each target's charge. A unit with the half-bake ability may commit before full: the commit resolves at once at the current charge instead of being held.*
- **R7 (T1) The half-bake ability:** *a shared mechanic (new-mechanic: an Effect stat or unit property the fill reads, not a per-skill flag), granted by one passive skill on the tree that fits best (its name gets ` ??`), so items, statuses and gods can grant it too.*
- **R8 (T1) Input, no extra clicks:** *selecting a skill sticks the auto target (today's quick-cast pick, the unit's own judgement) and starts its fill. A click or tap on another valid target sticks it too. A click that brings the stuck count to the skill's target limit (a one-target skill: any click on a valid target, which replaces the auto target), or pressing the skill again (slot or key), commits. A commit before every stuck target is full is held and fires when they are (unless R6's ability). Right-click (and pad back) unsticks the last target, then disarms, keeping progress. Today: select + click = 2 inputs, quick cast = 2 presses; both stay 2.*
- **R9 (T2) Target lock speed setting:** *Normal and Relaxed; Relaxed halves fill time, matching the spec's "Relaxed (half time)" (pref `lock_speed` multiplies fill speed: 1.0 Normal, 2.0 Relaxed). No Off: the fill is now a game rule (cast time, half-baking), not only a UI delay.*
- **R10 (T0) AI:** no fill and no half-baking (no clock); AI casts stay whole as today.
- **R11 (T1) Sound paths:** *placeholder WAVs go under `Assets/Audio/`. `Assets/Sounds/` belongs to the user's sound-library pipeline (untracked, `side-orders/sound-library`): never write there. Cues name their streams by path, so a promoted sound replaces a placeholder by changing one path.*

## Cards

Wave 1 (parallel, split by file):

1. **w89-feedback** (Opus): the component-based feedback system.
   - `Feedback` autoload: `Feedback.fire(cue: StringName, ctx := {})`, `Feedback.set_param(name: StringName, value: float)`.
   - `Cue` resource (`Cues/<name>.tres`) holding `CueComponent`s: `CueSound` (stream variants, bus, volume, pitch range, a param that maps to pitch such as ctx.progress or ctx.stat, cooldown, voice limit), `CueHaptic`, and room for visual components. A pooled player set.
   - `MusicLayers`: synced layer streams whose volumes follow a `tension` param, crossfaded.
   - Buses; `Util/sfx.py` (placeholder tones per cue, `check`: every cue's streams exist, every `Feedback.fire(&"x")` in Scripts has a cue).
   - All the spec's cues as `.tres` with placeholders (lock_fill, lock_ready, six confirm variants or one stat-pitched, held, cancel, invalid, turn_start_ally / turn_start_foe, tick, heartbeat, out_of_time, turn_end).
   - Wired now: the clock cues (turn_start, tick, heartbeat, out_of_time, turn_end) and the tension param from the clock.
   - The clock tint and thresholds (HUD `_tick_clock()`, `Ui.gd`, `theme.tres`).
   - Settings: the Audio tab, Reduce motion (`reduce_motion` pref), Target lock speed (`lock_speed` pref: 1.0 Normal, 2.0 Relaxed = half the fill time). This card owns every SettingsPanel / SETTING_DEFAULTS edit in the wave.
2. **w89-cast-fill** (Opus): the fill as cast time.
   - `CastFill` (per-turn progress per unit + target, the formula, R1 to R6) with `Tuning/cast_fill.tres` (`CastFillTuning`).
   - HUD input (R8): select, stick, commit, held clicks through the `_pending` / `TARGET_HOLD` path, quick cast, touch and pad, merged with the forecast wait; ConfirmRing off while the reticle shows.
   - Half-baking at turn end and through the ability (R6, R7) via `Modifiers.potency`; the passive skill through `Util/skill.py new`.
   - The reticle data handed to Overlay through the shared interface below; a `fill_event(kind: StringName, ctx: Dictionary)` signal on HUD (kinds: started, progress, ready, held, committed, cancelled, invalid, half_baked, fizzled) for the cue card.
   - Reads `Prefs.get_pref("lock_speed", 1.0)`; edits no SettingsPanel.
3. **w89-reticle** (Sonnet): `Scripts/Reticle.gd` plus its Overlay hookup: every state in the table, stat colours, two-stat split, High contrast, Reduce motion (reads the `reduce_motion` pref), commit burst and cancel shrink, invalid dashed. Every size and timing a `HudTuning` export (or its own tuning). A test drives the states without the fill.

Wave 2: **w90-cast-cues** (Sonnet): wire `fill_event` to cues (lock_fill pitch by progress from 0.08 s, lock_ready, stat-pitched confirm, held, cancel, invalid, a half-baked and a fizzled cue) and haptics; tune volumes; ui-check.

### Shared interface (Overlay ↔ cast fill)
`Overlay.reticles: Array[Dictionary]`, each `{cell: Vector2i, fill: float (0..1), colors: Array[Color], state: StringName}` with state one of `&"hover"`, `&"filling"`, `&"held"`, `&"locked"`, `&"invalid"`; plus `Overlay.reticle_burst(cell: Vector2i, colors: Array[Color])` (commit) and `Overlay.reticle_cancel(cell: Vector2i)` (cancel), which play once and clear themselves. Setting `reticles` redraws. w89-reticle owns Overlay.gd and Reticle.gd; w89-cast-fill only assigns `reticles` and calls the two functions.
