# w53-flow-and-compose (track G, polish-04)

Start: full suite 14837 checks, 0 failed (1344 tests).

## Done
1. `Battle.can_act(side)` (3a0c05e): a member not stopped/asleep with AP or a channel. HUD `_band_secs` (another side that cannot act: band 0, seen or not) and `nothing_to_order` (auto-end) read it. Test `autoend_test.test_can_act` (mutation: can_act -> true fails 3 checks). Two existing autoend tests now refresh units first (staged units have no AP until their turn refills).
2. Pack Hunt forecasting (4774aaa): `Battle.standing_at(u, c, read)` (unseen_at lifted onto it); the forecast prices a follower from `closing()`'s last tile (flank pull). Test `pack_hunt_test.test_forecast_from_flank` (mutation: price from o.cell fails).
3. Wolf art: Wolf, WolfAlpha-ai, WolfPup-ai get -left (recoil: head up, body back), -right (lunge: head down, rump up), -1 (base), -2 (sniff) from a scratch script, then `Util/anim.py setup`; frames in S/shot_w53wolf (meadows_play with wolves brought in).

## Calls
- Neutral pose = the plain Wolf.png (a plain X.png beats X-neutral.png in anim.py); no -neutral files.
- Band skip applies to any other side that cannot act, not only unseen ones.
