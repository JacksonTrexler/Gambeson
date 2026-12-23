# w92-sound-lab: the Sound Lab

The user, verbatim: "set up a godot scene for sound testing and tweaks. sliders to adjust volume, pitch etc. as well as trimming sound itself or creating dead zones, fade. creates sound export files as well as godot materials / components etc that can be used in scenes directly. runnable via its own command. use best ui/ux practices power players should be able to use this tool to create custom skills"

Goal: `./gsound` (`Util/god sound`) opens Scenes/SoundLab/sound_lab.tscn: audition, shape (CueSound fields), preview in context, save the Cue, export WAV + Cue + player scene, review library sounds.

## Files
- `Scripts/SoundShape.gd` (class_name SoundShape): decode (any AudioStream via `instantiate_playback()` + `start()` + `mix_audio()`, verified on 4.8: QOA-imported WAVs decode, 44100 Hz, ends ~4 frames early so padded to the stream's length), `gain()`, `shape()` (walks only fade/zone spans), `to_wav()` 16-bit stereo, `bake()`, `peaks()`.
- `Scripts/CueSound.gd`: `pitch_variance` (-1 = FeedbackTuning.jitter), group Shaping: `trim_start`, `trim_end` (0 = end), `fade_in`, `fade_out`, `dead_zones` (PackedVector2Array of source seconds), `loop`; `shaping()`, `is_shaped()`, `shaped(stream)` (cached by a key of the fields), `variance()`. `play()` hands Feedback `shaped(stream)`.
- `Scripts/Feedback.gd`: `play_sound` jitter = `by.variance()`.
- `Scripts/SoundLab/SoundLab.gd` (the screen, built in code), `SoundWave.gd` (waveform + handles), `SoundLibrary.gd` (dirs, entries, stream loading, manifest review), `SoundExport.gd` (id, save_cue, write_all).
- `Scenes/SoundLab/sound_lab.tscn`, `gsound`, `Util/god` + `Util/god.ps1` (`sound`), `docs/help/sounds.md` + index link.
- `Tests/sound_lab_test.gd` (4 tests).

## Calls
- [T1] *Non-destructive shaping lives on CueSound* (host): fields as listed; one shaping path `SoundShape`; CueSound caches its shaped stream, so Feedback plays what the Lab previews; default shaping plays the stream untouched (no decode).
- [T1] *Dead zones are in source seconds* (they stay put when the trim moves); fades run from the trim's start and to its end.
- [T0] Dead-zone edges ramp over 4 ms (`SoundShape.DECLICK`) so a cut doesn't click; D key zone 50 ms (`SoundLab.DEAD_ZONE`); cue sweep 5 fires 0.18 s apart or the cooldown (`SWEEP`, `SWEEP_GAP`); draft saved 0.5 s after an edit; wheel zoom 1.25x; grab 4 design px.
- [T1] `loop` counts as shaping (a looping cue bakes so the WAV's loop is set); the pool frees a looping voice only when another sound takes it, as for any sound. No cue in the game loops today.
- [T1] Fades are linear in amplitude.
- [T1] *Export* (host): `SoundExport.write_all`: the Cue .tres (streams referenced by path, shaping as fields), a baked 16-bit WAV (`save_to_wav`), an AudioStreamPlayer .tscn. The scene embeds the baked stream (a raw WAV in user:// can't be loaded as a resource in an exported game, and a fresh res:// WAV isn't imported until the next import): it works the moment it's written, in both places.
- [T1] Folders (`SoundLibrary.dirs()`): a source run (`OS.has_feature("editor")`) writes `res://Assets/Audio/`, `res://Cues/`, scenes to `res://Scenes/Sounds/` (my pick); an exported game `user://sounds/` (WAVs and scenes), `user://cues/`. Draft in `user://sound_lab/`.
- [T1] A baked WAV never overwrites a stream its own cue shapes: `<name>_shaped.wav` then.
- [T1] OGG export waits on an encoder (no ffmpeg on this Mac): not added.
- [T1] Never writes in `Assets/Sounds/` except a Keep/Reject click setting `"review"` in `manifest.json`; JSON reads numbers as floats, so whole numbers are written back as integers (an id stays `1234`).
- [T1] A raw library file (not yet imported) loads from its bytes (`AudioStreamWAV/OggVorbis/MP3.load_from_file`).
- [T2][taste] Library model of a sample browser: arrows audition the row as it is, Enter (double-click) opens it into the editor; opening a cue edits a copy, the game's cue changes only on Save.
- [T2][taste] Review colour is the one signal in the list (gold unreviewed, green kept, red rejected); the second column is the kind (cue, wav, ogg).
- [T2][taste] Pitch variance shows the game's jitter dimmed while unset (-1); moving it sets the cue's own.
- [T1] Shortcuts are read in `_input` (before the focused button), off while a text field has focus: Space, I, O, D, Delete, K, X, 1/2/3 (UI, hit, cue), +/-, /, Ctrl+Z / Ctrl+Shift+Z (Ctrl+Y), Ctrl+S, Ctrl+E, Esc (closed signal; quits when run alone). Arrows on the focused wave nudge the playhead.
- [T1] Undo: Godot's UndoRedo; a drag (wave or slider) is one gesture merged with MERGE_ENDS; a typed number or a key is its own step. Opening another sound clears the history.
- [T1] Portrait: the library stacks over the editor (`BoxContainer.vertical` when taller than wide).
- [T1] Title "Sounds" (plain word, no ` ??`). Names typed in the Lab are the person's (no ` ??`).

## Tests and mutation spot-checks
- `sound_lab_test`: test_shape (trim count, zone silent, fades ramp), test_default_untouched (+ cache), test_export_round_trip (saved Cue's shaped stream == the Lab's preview == the WAV == the scene's stream; undo), test_review (manifest). 17 checks.
- Mutations (each failed, reverted): zone gain 0.5 -> "dead zone silent"; `is_shaped()` always true -> "default shaping: the stream itself"; save_cue dropping fade_out -> "the saved Cue plays what the Lab previewed"; manifest without `_whole` -> "review set, the rest kept".

- [T1] `Util/ui_check.gd` gains a `sounds` state (last in play order: it leaves the battle; the Lab's draft kept in `user://ui_check_sound_lab/`) and the `sound-lab` region.
- [T2][taste] Layout: top bar (title, name, last file written, Undo, Redo, Save, Export); library left (search, filter, list, review row); wave, scroll, transport (Play, time, As UI/hit/cue, streams, Loop, bus), sliders in one column, two from 560 design px of screen.

## Measure
Suite: 16163 checks, 0 failed (1587 tests) at start; 16183 checks, 0 failed (1591 tests) final.
`sfx.py check` ok, `skill.py check` ok. `help.py check` reports "stale: checks.md" before and after this work (not mine; left).
Launch log: only "11 resources still in use at exit". `./gsound --quit-after 180`: no errors.

## Shots
UI-CHECK `sizes=all states=sounds`: `.ui-check/sl1` (first) 1 error, 75 warnings -> `.ui-check/sl3` (final) 1 error, 75 warnings. The error is portrait `window` (the OS gave 1170x2104; known); the warnings are tap-small/text-small at landscape and portrait (the known 2x design draw, F292). Fixed between: wave bins drawn as design-px rects (thin lines vanished at 4x), the list's indent under the hidden root, previews moved onto the transport so all sliders show at four_three.
- UI sound-lab at wide, sounds: the last slider row (Fade out) sits under the scroll at 1920x1080. Left: the column scrolls. Seen: .ui-check/sl3/sounds-wide.png
- UI sound-lab at portrait, sounds: empty band under the sliders (the scroll fills). Left: harmless. Seen: .ui-check/sl3/sounds-portrait.png

## Undone
- Merge of PR #5's Util/god case list (waits on the host's word that it landed).
- OGG export (no encoder). Real-ear tuning (headless). The Crucible/forge hub embedding (the Lab is ready: a Control, `closed` signal, `dirs` settable).
- A pad shortcut for Play (pad reaches the Play button by focus).
