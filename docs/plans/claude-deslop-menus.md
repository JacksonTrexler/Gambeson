# claude/deslop-menus: slop pass on the Library, skills screen, Character, Party and Settings

Card: proposed by the "Feature branch merges to main" session (2026-12-23): "Deslop audit outside the forges and the HUD: find menu text
that is only a sentence describing or instructing (the user, 2026-12-21: "that's slop") in Library, SkillTree, CharacterSheet,
PartyPanel and SettingsPanel; move how-to text into Help; one glanceable signal instead." Rules: `forges-requirements.md` R18,
`quality-bars.md` UI bar ("No refusals as sentences", "a tooltip that gives instructions"), w77-deslop (what was already cut).
Rule applied: cut instructions, refusals said in words, and tooltips that restate a visible label or number; move descriptions of
what a setting does into Help; keep data readouts (names, counts, ranks, the "Recommends:" line).

## Calls
1. [T1] **Skills screen footer (`SkillDetail`, `SkillTree.opens`)**
   - "Not equipped: drag it onto the Skills bar" -> "Not equipped" (how to equip is in `hotbar.md`; `skills.md` now says it too).
   - The Unlock / Rank button's tooltips are gone: "Learn X for N points" and "Raise X to rank R for N points" restated the button
     and its cost square; "Needs N skill points" repeated the unlit square and the header's count; a missing prerequisite repeated
     the state line ("T2 · Learn Snare first"). The button keeps its disabled state.
   - "Only your party's skills can be chosen" (a refusal sentence) -> no button at all when the unit isn't one the player can spend
     on (`can_spend` false), as the Auto button already hides; same for Pick and an inverted page's stat buttons.
   - A tree offered by a choice: "Opens the X tab: a, b" -> the skill names only (the title already names the tab); "A guest tree:
     its skills rank at -1 Affinity" -> a chip "-1 Affinity"; "Its first skills come free, at rank I; skill points rank them up" ->
     a chip "First rank free" (both explained in `skills.md`, Tabs). "Pick X: its tab opens" and "Pay 2 Str, for good: the X tab
     opens" tooltips cut (the buttons read "Pick" and "Str 12>10"). Chips reuse the spec line's chip (`SkillDetail._chip`).
2. [T1] **Settings (`SettingsPanel.gd`, `settings.tscn`)**: tooltips cut, each now a line in `controls.md` under a new "Settings"
   section: Adjust UI (how to drag and resize), Skills bar's Default (already in `hotbar.md`), Target lock speed's Relaxed, Hard,
   the auto end-turn countdown, Allies resolve together, Reduce motion, Timer ticks, Haptics. Stick deadzone's tip "Percent:
   raise it if the view drifts" -> "Percent" (the advice moved to Help). Kept: unit tips ("Percent", "Pixels between panels",
   "Tiles a second") and "Close (Esc)".
3. [T1] **Library (`LibraryDesk.gd`)**: the greyed Sims button's "Needs an upgrade" cut (the Upgrade button with its Libranium
   count sits beside it). Kept: the Sims spin boxes' one-word or short name tips (they have no label of their own), "Level, skill
   points spent" (a legend for "Lv 3 · 12"), the results' legends.
4. [T1] **Character and Party: listed, not changed.** `CharacterSheet.gd` and `PartyPanel.gd` are in w96-stash's Owns column
   (`forges.md` section 7), so this branch doesn't touch them. Found:
   - `PartyPanel._advise`: a hunch member's tooltip "A hunch: it does well" repeats its gold tint and the "Recommends:" line above. Cut it.
   - `CharacterSheet`: nothing that only describes or instructs. "Nothing yet" (empty stash) and "Take off" are state and action;
     the rank rows' tips are `StatScale.MEANING`, the user's own words (hud_test checks them). Keep.
5. [T1] Not touched, for the HUD's own pass: the party header's long tooltip in `HUD.gd` (hud_test `test_party_help` asserts it).
   `SkillDetail.state()` for a stub ("Not built yet. Waits on open questions...") stays: it's a dev marker on unbuilt skills.
6. [T3] none. No `??` names.

## Tests
- `hud_test` (skills screen): the Unlock button with no point is greyed with an empty tooltip (was the sentence "Needs 1 skill point").

## Shots
See the PR: `Util/ui_check.sh` before (origin/main) and after, states skills, settings, sheet.
