# w28-hypervigilance-rest (Card 8, F125 + F128)
## Calls (guesses, for questions)
1. Rest Efficiency (user's name, no ??): stat `rest_efficiency`; multiplier Vigil.REST_RUNG^e (2: +1 doubles, -1 halves). Scripts/Vigil.gd holds every number.
2. Wary's old "half as well" is now Rest Efficiency -1 (Vigil.WARY_REST) via Unit.rest_efficiency(); Wary + Hypervigilance = -2 = a quarter (Paranoia gives both).
3. Resting did not heal HP: now a resting turn heals Vigil.REST_HP (5%) of max HP x the multiplier. Guess.
4. Hypervigilance -1 Rest Efficiency (Skills/hypervigilance.tres). Perks, thresholds in Vigil: PROOF (no ambush), HOSTILE (every non-side unit a foe, Read.attitude), DISTRUST (trusts no one, Battle._trusts: no orders/party). All 1.0, i.e. any Hypervigilance.
## Done / tests
