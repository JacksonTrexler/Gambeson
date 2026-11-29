# w25-starpower-regen (F80)

User answer: "Rather has the better regenerative qualities of both (can be recharged like power from items and abilities, tiles, but otherwise regenerates like Mana)".

## Readings
- Starpower = `Reserves/starpower.tres` (powered, only [power]), the Mana pool viewed through `acts_as` (`Unit.view`). w22: no with_energy, so `_recover_reserves` skipped it; refilled only by `Unit.grant_power` from `Battle._starlight`, and reserve restores.
- Power (Energy of a `powered()` unit): never regens (`recover()` returns 0); every grant (items `Battle` restore &"energy", Starblade `_refill`, energize/energy_transfer/poach behaviours, `_siphon` tile, `_starlight`) goes through `Unit.grant_energy`. So "items, abilities, tiles" = `grant_energy`.
- Mana regen = Reserve fields `with_energy` (Energy's rate by activity) + `rest_rank` x `giver_rank(r)` on rest, `steady` share otherwise; `Unit._recover_reserves` reads `view(r)`. Data only.

## Calls
1. Regen: `starpower.tres` gets `with_energy = true`, `steady = 0.5` (Mana's values; rest_rank default 1.0). No code: `_recover_reserves` reads the view. Rank source is the Mana passive's rank (`giver_rank(mana)`), as the pool is the Mana one.
2. Grants: `grant_energy(n)` forwards n to `grant_power(n)` (every reserve whose view is `powered`). One hook, so any current/future Power source (item, ability, tile) refills Starpower. A unit with Energy and Starpower gets both from one potion (w22 worried about doubling; Energy still pays non-power skills, so both being topped up is the "Power-like" reading). Forwarded points are the raw n (Starblade's `share x max_energy` is in Energy points, not Starpower's share: undone/open).
3. `_starlight`: Starpower still gets the whole boost k*m: grant_energy now forwards n (the Energy share), `grant_power(k*m - n)` adds the rest (no double).
4. Text: Reserve.powered comment, Effect.describe for acts_as starpower.

## Tests
- Updated (encoded "no own regen"): `resources_test.test_pool_conversion` ("a rested turn brings none back" -> comes back as Mana does, then zeroed before the grant_power check).
- Extended: `stars_test.test_starlight` +1 check (Energy grant reaches Starpower).
- Mutations: grant_power in grant_energy off -> 2 stars fails (grant check, and lattice x5 check since n subtracted); with_energy false -> resources_test regen check fails.

## As built
Files: Reserves/starpower.tres, Scripts/Unit.gd (grant_energy), Scripts/Battle.gd (_starlight), Scripts/Reserve.gd, Scripts/Effect.gd, Tests/resources_test.gd, Tests/stars_test.gd.
