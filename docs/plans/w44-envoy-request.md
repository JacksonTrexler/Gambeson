# w44-envoy-request (card A; user 2026-12-10d "Request")

## Readings
- "Envoy" = the Astral Princess (`Scenes/astral_princess.tscn`, the Astral Envoy scenario's boss, "she"; her `summons` Probe is the Regeneration Probe, unrelated). Request goes on her `learned`.
- Drones are new units (not the Regeneration Probe): ids `drone_probe|jammer|scanner|interdictor`, shown Probe, Jammer, Scanner, Interdictor (user's names, --human).
- Existing passive skill "Drone" (command-limit permit) is a different thing; no clash (unit vs skill).
- Cap: `Game.difficulty` if > 0 (Gamut's Tower pick) else the scene's `Battle.difficulty`; cap = max(1, ceil(d)): 0.5 and 1 -> 1, 1.5 -> 2.
- New request at cap retires the oldest drone (Battle.release), so the AI can swap jobs.
## Plan
1. units via unit.py (existing skills: Observe, Jam, Obstruct+Interdict, Evaluator/Inquisitor/Read the Room)
2. skill Request + Behaviours/request.gd (subclass summon_per_rank, choices = drone names, cap by difficulty)
3. generic hook Behaviour.worth(c, now); AI._summon uses it; AI.situation(b,u,reads) signals; Drone fits as data (weights per signal) in DroneTuning
4. Princess learns Request
5. tests: drone cap follows difficulty; AI choice table
## Calls (questions)
