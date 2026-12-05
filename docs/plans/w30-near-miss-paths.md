# w30-near-miss-paths
Goal: ?442 - Battle._near on the drag contest, engulf contest and each Strike-chain blow (was: skill check + attack roll only).
As built (Scripts/Battle.gd): drag and engulf contests: lost + _near -> lands at Check.NEAR_RANK (r, ri) instead of _miss; _chain(): a missed blow + _near -> hit, power/stat/dice from skill.tier(NEAR_RANK) (blow_tier), the rest of the chain unchanged.
Calls: (1) near chain blow lands at rank-1 tier, chain goes on (row/penalty as a normal hit); (2) no new tags: only skills tagged `blurry` take the path (no skill gains it here); (3) near drag/engulf land at rank 1 like the skill-check path.
Test: Tests/fireball_test.gd test_near_paths (table: drag/engulf/chain x blurry/plain over 40 seeds). Mutation: reverting Battle.gd fails all 3 blurry rows.
