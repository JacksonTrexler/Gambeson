# Sounds

The Sound Lab auditions sounds, shapes them into cues the game plays, and exports them for use anywhere. Open it with `./gsound` (or `Util/god sound`). Shaping never changes the sound file: it is kept on the cue, so a cue stays editable and the game plays exactly what the Lab plays.

## The library
- **Search** filters as you type; **/** jumps to it, **Down** goes to the list, **Enter** opens the first match.
- **Filter:** all, cues, sounds, or the review marks.
- **Arrows** step through the list and play each sound as it is; **Enter** (or a double-click) opens it in the editor. Opening a cue edits a copy: the game's cue changes only when you save.
- **Review:** sounds picked for you arrive unreviewed (gold). **Keep** (**K**) or **Reject** (**X**) marks the selected one (green, red) in the library's manifest. The row under the list shows its author and license; hover it for the source.

## The wave
- **Click** to move the playhead; **Left** and **Right** nudge it (Shift: further).
- **Trim:** drag the gold lines, or press **I** and **O** to set the start and end at the playhead.
- **Fades:** drag the gold squares on the top edge.
- **Dead zones** (silenced spans): drag across the wave, or press **D** for a short one at the playhead. Drag an edge or the middle to move one; **Delete** removes the selected one.
- **Zoom:** the wheel (or **+** and **-**); Shift+wheel or a sideways swipe scrolls.

## Shaping
Each slider has a number box: type a value or drag. **Volume dB**, **Pitch** (and **Pitch to**, for a cue pitched by what triggers it), **Variance** (how much each play wanders in pitch; dimmed while it uses the game's own), **Trim**, **Fades**, **Loop**, and the **bus** it plays on (UI, SFX, Music: each has its volume in Settings).

## Hearing it
- **Space** plays and stops from the playhead.
- **As UI** (**1**): on the UI bus, with no wander, as a button would.
- **As hit** (**2**): on the SFX bus with its variance.
- **As cue** (**3**): the cue fired as the game fires it, several times across its pitch range.

## Saving
- **Ctrl+Z** undoes, **Ctrl+Shift+Z** redoes; a drag is one step.
- **Ctrl+S** saves the cue under its name. **Ctrl+E** exports three files: the cue, a baked WAV (the shaping applied), and a scene holding a ready sound player to drop into any scene.
- From the project they go to `Cues/`, `Assets/Audio/` and `Scenes/Sounds/`; in a released game, to your user folder (`sounds/`, `cues/`).
- Your work is kept as a draft as you go and comes back when the Lab opens again. **Esc** closes it.
