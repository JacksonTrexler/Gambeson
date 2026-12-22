# w79-replay: action log, snapshots, undo, replays (queue card w-replay; F289 (1), (4), (6))

Goal: a battle-side action log plus seed; a snapshot at the start of each move or action, restorable (undo one step, same rolls on a retry); replays saved as a flat file that re-run to the same end state. A thin base for w-mindpalace (undo key, uses, clock refund, wis rungs: not here) and the combat log.

## As built
- `Scripts/Journal.gd` (`Battle.journal`): the log. Each outermost call of a Battle action method is one entry `{k: method, a: encoded args, rng: state as it began, by: actor name, turn, ok, sub, sealed, undone, gap}`. 20 methods wrapped (bodies renamed `_act_<name>`): travel, cast, cast_at, attempt, use_item, study, equip, unequip, respec, unshackle, prepare, gossip, end_interrupt, together_begin, together_end, looks_done, look_ahead, begin, end_turn, end_turn_paced (logged as end_turn). Nested calls and other units' reactions/interrupts go in the entry's `sub`. Signals: `journal.logged(entry)`, `journal.undone(entry)` (the combat log and the HUD's undo redraw hook here). `start`: scene, seed, rng state, Game.starter/roster/party/difficulty (Save's forms).
- `Scripts/Snapshot.gd`: the whole battle state by reflection: from Battle, every script variable and every object reached that is battle state (Units, PortalMarks, runtime objects with no file: AP, Applied, Layer, Item copies, Bonds...), containers deep-copied, read with `inst_to_dict()` (14x faster than `get()` each). Plus rng state, map `tile_map_data`, state nodes' tree place, position/visible/modulate, metadata. `restore()` writes it back into the same objects; side-effecting setters store quietly while `Snapshot.restoring`; nodes made since are freed; `Unit.invalidate()` drops effect caches; `Unit.restored()` redraws bars and pose. `lines()/diff()/digest()` give a plain, id-free reading for checks.
- `Battle.undo_last(u = null) -> bool` and `Battle.undo_for: Callable` (unit -> bool: whose actions keep a snapshot; unset: nobody's).
- Replays: `journal.save(path = "")` (JSON, default `user://replays/<datetime>.json`), `Journal.read(path)`, `Journal.play(data, parent) -> Battle` (rebuilds from start, re-runs entries, rng set per entry, `drift` counts real divergence), `Journal.digest(b)` (end state from the game's own fields, independent of Snapshot). `Util/replay.gd`: `godot --headless --path . -s Util/replay.gd -- [file]` plays one and prints entries, drift, digest.

## Calls
- [T1] Save.gd serializes between-battle progress only (Unit.to_dict's persistent fields); mid-battle state (AP, timed effects, layers, perception, bonds...) isn't in it. So the snapshot is a generic reflective walker, not hand copies, and new state joins without being listed. Save's forms are reused where they fit: items in log args (`Save.item_out/item_in`), the roster dicts in a replay's start.
- [T2] Snapshots are opt-in per unit (`Battle.undo_for`), the log always on. Measured: 2.0 ms a snapshot on the museum (79 objects), 6.8 ms on a 15v15 busy fight; a snapshot for every action raises the busy fight's mean AI unit turn 28.1 -> 39.1 ms (+40%), too much to pay for nobody. Mindpalace sets `undo_for` (a unit with undo uses), so only it pays.
- [T1] What undo may take back (F289 (4)): a stack of one unit's actions in a row. Cleared by another unit's action, an actor-less one (turn end), or an action sealed by another unit's reaction, interrupt or nested action inside it. Opening looks (looks_done, look_ahead) are neutral. Once another unit acted (even if that was undone), the earlier steps stay sealed.
- [T1] Same rolls on a retry (F289 (1)): the snapshot holds the rng state; restore puts it back.
- [T2] An undo is logged as its own entry and the undone entry flagged `undone` (time travel is part of the record; a replay re-does it, F289 (6) "system to save outcomes").
- [T1] Replays re-run the concrete actions, not the AI: AI turns read the wall clock (AiTuning.unit_ms 50, leader_ms 200), so a re-run AI could decide differently on another machine. The AI's own draws between actions (AI._make_way's partner check, cast_at's random landing pick) are re-synced: each entry sets the rng to its recorded state; an entry with a draw before it is marked `gap`, and `drift` counts only entries off without one.
- [T1] Effect caches (`Unit._fx`, `_fx_old`, `_fx_keep`, `_key_kept`, `_lend`, `_lend_keep`) are not copied; they are found afresh after a restore (`Unit.invalidate()`: the stretch epoch and Slot.version move on). `verify` run clean.
- [T1] Setters that cascade store quietly while restoring: Unit hp, energy, overcharge, max_hp, max_energy, channel; Battle phase, turn. Equipment and facing setters still run (they only redraw).
- [T1] A restore refuses, changing nothing, if a state node it holds was freed since (an illusion faded, a release, a reform, a pocket ended): undo returns false.
- [T0] `Snapshot.STATE_NODES` (Unit, PortalMark), `NODE_PROPS`, `SKIP`; `Journal.DIR`, `Journal.NEUTRAL`.
- [T1] Determinism: no new leak found. A replay across processes with the AI's wall-clock budgets on (seed 5, 59 entries) gave the same digest; combat_test digest (1789257028) and busy_fight digest (3417910928) unchanged by this branch. Recorded, not fixed: AI budgets steer AI decisions by machine speed (replays unaffected); `Unit._pick_alias` uses global `pick_random` (persona text; w26's open call); `Dungeon.gd:100` global `randf()` (chart drop, outside battles); Bonds keys and Ranks tie-breaks use instance ids (consistent within a run, same creation order in a replay).

## Tests (Tests/replay_test.gd, 4 tests, 20 checks)
- test_round_trip: museum seed 7, 8 side turns; from turn 2 every unit's turn is played, restored and played again; matches the plain fight (AI log + digest each turn), and every restore matches its snapshot (diff). Mutations: restore skips rng -> fails; Units not walked -> fails.
- test_undo_same_roll: Strike, undo, Strike again: same HP, rng, AP; log cast/undo/cast. Mutation: rng not restored -> fails.
- test_undo_refused: other unit's step, after another acted (and undid), after turn end, a unit undo_for doesn't name, sealed by another's reaction. Mutations: another unit doesn't clear the stack -> fails; seal ignored -> fails.
- test_replay_from_file: seed 11, 4 turns by the AI with an undo and redo of every unit's turn 1, saved, freed, read and played: same digest, drift 0, same entry kinds. Mutation: replay doesn't re-sync rng -> fails (drift 38, digest off).
- Metadata copy: removing it fails nothing (AI scratch reset each turn); kept, cheap.

## Timings
- Suite: 15418 checks, 139.4 s before; 15437 checks / 0 failed, 137.4 s after (139.8 s on a first run) (the log on, no snapshots).
- busy_fight 15v15 n=2 rounds=8: mean unit turn 27.6 -> 28.1 ms (noise; same digest). Snapshots for all: 39.1 ms (see the T2 call).

## Not done / next (w-mindpalace and later)
- The HUD's redraw on undo (listen to `journal.undone`) and Mindpalace itself (undo key, uses, refund, wis rungs).
- State changed outside Battle's action methods isn't logged: HUD Command orders (order caps), AI memories/metadata. Replays of the tested AI fights match; a commanded battle's replay is untested.
- Untested: undoing a summon (new node freed), undoing a battle-ending blow (phase restored quietly; the HUD's victory screen is the HUD's).
- A replay's start doesn't hold Game.stash or Knowledge; a stash item in an entry is found by index.
