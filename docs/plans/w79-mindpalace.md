# w79-mindpalace: Mindpalace (queue card w-mindpalace; F289)

Goal: the skill and the undo key (Backspace) take the holder's last move or action back, on `Battle.undo_last` (w79-replay). Uses = min(rank, wis mod, int mod); (rank x int mod)% of the step's clock time back; every wis check a rung harder per undo for the turn; own last steps only; AI leaves it.

## As built
- `Skills/mindpalace.tres` (`--human`, no ??): active, self-only, 0 AP / 0 cost (hand-priced: an undo that charged AP would charge it after the restore gave it back), tags specialist/int/wis. On `Trees/general_specialist.tres` (end) and `Roles/wizard.tres` options. `Behaviours/mindpalace.gd`: `rewinds() -> true`, `apply()` -> `mind.rewind`, describe, gist_parts.
- `Behaviour.rewinds()` (new generic hook, default false): `Battle.cast()` hands such a skill to `Battle.mind.rewind(caster)` before it is an action (an undo is not a step: it must not snapshot, seal or log as a cast). A later time-travel item or spell is one more behaviour answering it.
- `Scripts/Mindpalace.gd` (`Battle.mind`; in `Snapshot.SKIP`, so a restore doesn't give a use or the strain back): `uses(u)`, `share(u)`, `left(u)`, `keeps(u)` (= `Battle.undo_for`, set in `_ready`: a unit with an undo left keeps snapshots, nobody else pays), `rewind(u, force)`, signal `rewound(u, entry, share)`.
- `Effects/strained.tres` ("Strained ??", `check` -3 per rank, wisdom, either kind): put on after the restore, 1 turn (the end-of-turn tick takes it), rank = undos this turn (`mind.strain`, kept outside the snapshot). Every wis check reads it through `check_bonus`, Certain Death's balk check (`battle.check`) included.
- `Journal.undoer()` (whose step the key takes back), `Journal.undone_last`; an undo logged by Mindpalace carries `mind = true`, and `Journal.replay` runs it through `mind.rewind(force)` so a replay's strain and digest match.
- HUD: `journal.logged` -> `_stamp` (entry.took = clock run down since the last step), `journal.undone` -> `_on_undone` (clears picks/aim, redraws bar, plan, units), `mind.rewound` -> `_on_rewound` (clock + took x share, at most `turn_seconds()`), `undo_key()`, the `undo` input action (project.godot, Backspace), `KeyBinds.NAMES`. The skill's badge (`_charges`) is the undos left (a number, no text). Help: one line in `docs/help/controls.md`.

## Calls
- [T1] Active self-cast skill, not a passive: the player needs something to click, and the badge/hotbar route comes with it. The cast is intercepted (`rewinds()`), so it is never a journal entry.
- [T1] Uses per battle (the user's wording "uses per battle (or turn)"), not per turn.
- [T1] "The turn-clock time the undone action took" = the clock run down between the previous logged step (or the turn's start) and this one, i.e. the time the player took to decide it. Capped so the clock never passes a turn's seconds.
- [T1] The rung: `CheckTuning.rung_dc` (3) as a flat `check` penalty on wisdom checks, the engine's own "rung" for frailty (`Unit.check_bonus`); the effect's -3 per rank is a copy of that knob (set both).
- [T1] The refund and the strain apply once per undo, after the restore; replays run Mindpalace's undos through `mind.rewind(force=true)`.
- [T1] AI: not used at first (F289 (5)); nothing scores it (a 0-AP self skill with no effect). The user's policy says the AI should use skills organically at 20/80 and nightly mock battles track usage: left to w-analytics; `mind.spent` is the counter to read.
- [T1] On the Wizard role's `options` (what `skill.py new --role` writes), not an Arcane-root branch.
- [T2][taste] Name "Strained ??" for the effect (AI-named, so ??).
- [T0] `Strained` -3, 1 turn; Backspace; pad has no binding for undo yet (keys only in Help).

## Tests (Tests/mindpalace_test.gd, 6 tests, 29 checks)
test_uses, test_skill_undoes, test_refused_and_free, test_wis_rungs, test_ai_leaves_it, test_clock_and_key. `Tests/sweep_test.gd`: mindpalace in NOT_CAST (it takes a step back, not a cast).
Mutation spot-checks (each fails the named test, then reverted): no restore, uses max instead of min, no strain, key branch off, another unit's action not sealing, keeps() true for all, no clock refund.

## Not done
- Pad binding for undo; AI use; undoing a battle-ending blow (the HUD's victory screen); a visual capture of the redraw.
