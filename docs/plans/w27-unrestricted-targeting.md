# w27-unrestricted-targeting (card D, F31)
Found already built (wave 18 E): Ctrl-click strike-at-tile (HUD force), Ctrl-landing a jump on void (`footing(fall)`, falls via slay), tests hud/hop.
## Calls (best guesses)
1. New input action `unrestricted_targeting` ("Unrestricted Targeting (hold)"), default Ctrl, in KeyBinds; HUD click force = that action held or Meta (was e.ctrl_pressed). Rebinding it moves the force key.
2. Fall = `Battle._fall_through(u,c)`: after displace() steps and place() (teleport, jump), a unit on a tile where `footing()` is false (void, not floating/flying) is slain as at 0 HP (same route as `_restack` for lapsing ground: downed/lives apply). Signal `Battle.fell_through(u)`; HUD logs "X falls through the void". A forced push stops at the void tile.
3. Walking never enters void (cost 99), AI pathing untouched.
4. Kept existing Ctrl-click guide text ("Ctrl-click") as the default.
## Tests
hop_test: test_unrestricted_targeting_key, test_forced_onto_void_falls (push falls; floater stays). Existing test_ctrl_lands_on_void covers the force target. Mutation: forcing _fall_through false fails the fall test.
