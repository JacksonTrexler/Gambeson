# Context for the Supply ideas (Pourpointing, Supply chain, disruptive transfers)

Written 2026-12-17 for the user, who is turning these ideas into implementation notes. This is context only: nothing is built. Line numbers are as of main `7d313928`, so grep the function names if they've moved.

## 1. Process: idea to F### to done

- **Where ideas land:**
  - The user's own words are archived verbatim in `docs/agents/answers-<date>.md`.
  - Open questions are numbered `F###` in `follow-up.md`. Each has a `Ref:` line and an `Answer: ____` line. The file is append-only; answers are filled in as `(the user, date)` or `[host date default]`.
  - Builder-internal questions are numbered `?###`.
  - The backlog lives in `docs/queue.md` and `docs/plans/duet-backlog.md`.
  - Player-facing rules live in `docs/help/*.md`, lore in `docs/g-glossary.md`, preferred terms in `docs/g-dictionary.md`.
- **Plans:**
  - One file per piece of work, `docs/plans/<branch>.md`: readings and calls first, then "as built".
  - A design that spans waves gets its own plan, e.g. `animation-direction.md` or `perception-ui.md`.
- **Building:**
  - The host writes a card per builder and runs each builder in its own worktree.
  - `land.sh` merges, runs the whole suite plus the tool checks plus a launch, and pushes fast-forward only.
  - Each judgement call becomes an `F###` question.
  - Milestones are tagged `polish-NN` (`docs/milestones.md`).
- **Content goes through the tools:**
  - skills through `Util/skill.py new` (the `new-skill` skill);
  - tags, statuses and Effect stats through `Util/mechanic.py` (`new-mechanic`);
  - items through `Util/item.py` (`new-item`);
  - classes and trees through `Util/role.py`.
  - Names the user gives go in as written (`--human`); AI-invented shown names get ` ??`.
- **Best format for implementation notes** (what turns into cards fastest):
  1. Your rule in your words: the builder sees it as intent, not as literal text.
  2. Its numbers, each with "or best guess", so builders parametrize rather than ask.
  3. The tags it reads and adds.
  4. What it should interact with on purpose (synergies you want).
  5. Anything that must *not* happen.

  One idea per heading. Lines like "Supply: any skill-made item, distributed by hotbar selection" are ideal.

## 2. Glossary and current code state

| term | in code today |
|---|---|
| **Specialist** | A skill root and a tag (`specialist`). Classes list it under `general` and their trees carry `tag = &"specialist"` roots (`Roles/*.tres`, `Trees/general_specialist.tres`). Skill slots are tagged: `Skills/specialist_slot.tres` gives `slots +1` for `specialist` skills (Effect stat `slots`, tagged). |
| **"Flex" skill** | Not a code term yet. The nearest thing is a tagged skill slot: a slot that takes any skill with that tag. If "flex" means "a specialist skill any class can slot", it's already expressible as tag + slot; if it means something else, it needs a definition. |
| **Armorcraft, Caravener** | Neither exists (no trees, roles, tags or skills). The nearest: `Trees/smith.tres` (Scrap Plating) for armor work; nothing for logistics or caravans. New trees go through `Util/role.py tree`. |
| **Rank** | *Skill rank:* `Unit.rank(s)` (`Scripts/Unit.gd:752`), meaning learned rank + rank effects + primed + 1 if enchanted or honed. *Item rank:* `Item.rank` (`Scripts/Item.gd:20`), which scales the item's `per_rank` effects. *Unit:* has a level, not a rank. *Difficulty rank:* a check "at a rank" (below). "A gambeson of rank [rank]" maps naturally to copying `Items/gambeson.tres` with `rank` set to the caster's skill rank. |
| **Gambeson item** | `Items/gambeson.tres`, armor slot: Defense is the larger of 10 and level × 0.5 (`defense`, `per_level`). Armor takes `ARMOR_AP - dex mod` AP to put on (min 1, `Item.ap_cost()`, `Item.gd:164`); taking off is free. |
| **Preparation phase** | `Battle.Phase.PREP` (`Battle.gd:81`): the player looks the field over before initiative. **Equipping is not allowed in PREP today:** `Battle.outfitting()` (`Battle.gd:3891`) is true only after the battle or on the unit's own turn. Pourpointing in prep needs that rule widened, or a skill-made exception. |
| **Hotbar skills** | Skills sit in hotbar slots (`Unit.equip_skill`, `Unit.equipped`). Items already lend skills: `Item.skills`, and `Item.optional` (lent skills that take a hotbar slot). "Selecting a held item on the hotbar gives it away" has no precedent; the closest is a lent skill. |
| **Inventory and items** | Worn slots on the unit (armor, weapon, trinket, plate slots). `Unit.pack` (`Unit.gd:172`) is spare armor carried to put on later (the AI dresses from it). `Game.stash` is the party's won items. `Battle.equip`/`unequip` (`Battle.gd:3908`) pay `equip_ap` from AP. **No in-battle hand-to-hand transfer exists.** |
| **Temporary or skill-made items** | One precedent: `Skill.binds` (`Skill.gd:65`, Judgement's Shackles). On a hit it puts an item onto the target at the skill's rank and stows the displaced trinket until it comes off (`Item.binding`, `picks`, `prised`). There is no lifetime or "loaned" flag; the item stays until removed. |
| **Movement vs base AP** | `Scripts/AP.gd`: a unit has pools. Base AP (`only = ""`) pays for anything; dex AP (`&"move"`) only walks; wis AP (`&"skill"`) only casts; Con AP soaks penalties (`Unit._pools`, `Unit.gd:~4880`). `Unit.pay(n, use)` (`Unit.gd:5211`) draws the dedicated pool first, then base. So "1 movement/base AP" is just `pay(1, &"move")`. Negative dex or wis mods cut the base pool. |
| **Ability mods** | `Unit.mod(stat, tags)` (`Unit.gd:2770`) = floor((score − 10) / 2), with riders (anxiety dulls int). Charisma already sets order reach: "allies within your charisma reach take orders" (`docs/help/play.md`). |
| **The shared Check** | `Scripts/Check.gd`: one d20 model for attack, save, contest, check and last stand, resolved by `Battle.resolve()`, with contests via `Battle.beats()`. `Check.gd:90` already does "a check against a difficulty tag at a rank" (Difficulty rungs: approachable, standard, difficult, unfair…), which fits "a cha check against how disruptive, adding rank". |
| **Disruptive / antisocial** | No such unit trait. Related: `Faction.aloof` (a side-level "leave everyone be", the Olent); bond and grudge in `Bonds.gd`; vibe words and natures in `Perception.gd` (`NATURES`); Gossip's attitude-to-difficulty map (`Battle.GOSSIP_RUNGS`, `Battle.gd:603`). A unit-level `disruptive` tag (with a degree) would be new, via `mechanic.py`. |
| **Passing through allies** | `Battle.pass_cost` (`Battle.gd:4842`): moving through an ally's tile, eased by dex mods, and the Relay shove. This is the nearest existing ally-to-ally logistics rule. |

## 3. Fit with the cast review (`docs/plans/review-cast-composition.md`)

- **Where it plugs in cleanly:**
  - `Supply` is a tag (`mechanic.py tag supply`). Any skill-made item carries it, and Supply chain reads "skills tagged supply". That is the composable path the review recommends.
  - **The item-transfer component:** it generalizes `Skill.binds` into one effect, "put item X onto or into target Y". Its parameters:
    - **how:** wear, pack, or bind;
    - **lifetime:** permanent, until the battle ends, or N turns;
    - **source:** a template copied at the caster's rank, or an item the giver holds;
    - **cost:** AP per participant, by pool.
  - Pourpointing is then data: a gambeson template, wear-or-pack, lasting until the battle ends, at the caster's rank. Supply chain is a passive that lets that transfer run unit to unit, with range = dex mod and a count = rank + cha mod.
  - Disruptive is a Check at a difficulty rung chosen by the target's degree, plus rank.
- **What fights it today:**
  - **`Battle._cast`:** 354 lines of skill-specific branches with 16 exit paths. A new "give an item" skill would become the 17th branch, or a bespoke Behaviour. Stage A of the review (a cast as a plan of effect components) is what makes "transfer" one component instead of a branch.
  - **`outfitting()`:** equipping is locked to the unit's own turn. A transfer onto an ally mid-battle equips on *someone else's* turn, and in PREP on nobody's. The rule needs an explicit "received" path. The safe place for it is a `Battle` method, not `Unit`.
  - **No item lifetime:** temporary items need an owner and an expiry, so the loaner returns or vanishes, and isn't kept as loot in `Game.stash` or saved. Today nothing marks an item as on loan. The status `source` idea (`Unit.gd:113`: a status held while its source lives) is the pattern to copy.
  - **Raw tag reads:** the review counts 42 places that read a skill's raw tags. A Supply item that adds tags to a skill would miss those until the "skill tweak" or tag filter (F282) lands.
  - **The forecast:** if a loaner gambeson changes Defense mid-turn, the forecast must see it. The review found the forecast already drifts from the real formula, which stage A fixes.

## 4. Concerns and suggested tweaks

1. **Exploit: loaner as loot.** A skill-made gambeson must never reach the stash, a save or a sale. Mark it with one tag (e.g. `loaned`) that the spoils, save and stash code skip. Don't hand-check per item.
2. **Free re-equipping:** armor costs `10 − dex mod` AP to put on. If a transfer bypasses that, Pourpointing becomes a free armor swap. Suggest the receiver pays its normal equip AP, or a fixed share, and the giver pays the skill's cost. Supply chain's "1 move/base AP each" then sits on top as the handling cost.
3. **What happens to the receiver's current armor?** Stow it the way `binds` stows the trinket (it returns when the loaner leaves), or forbid giving armor to someone already wearing armor. The stow is more composable.
4. **"rank + cha mod units":** decide whether this counts *units who may pass* or *passes per turn*. Counting passes per turn is simpler to read and to show.
5. **Range by dex mod, negative = adjacent plus extra AP:** this reads cleanly with the existing pass_cost and dex-share idea. Show the range on the map like charisma reach, and add no text.
6. **Disruptive needs a scale:** reuse the difficulty rungs (`approachable`… `unfair`) as the degree, so the Check is one existing call. A `disruptive` tag with a rung on the unit, or adjectives mapped to rungs like `GOSSIP_RUNGS`, keeps it one system.
7. **Perception and the text-free UI** (`docs/plans/perception-ui.md`): a beast-minded unit can't take part in Supply chain (no fine-grained orders). That falls out for free if Supply transfer counts as an order.
8. **The AI:** the AI dresses from `Unit.pack` on a spare turn (`AI._dress`). If loaners land in the receiver's pack, the AI uses them with no new AI code. That's the cheapest route.
9. **Build order:**
   - The review's stage A first, or at least the transfer as one component alongside it, so this isn't the 17th `_cast` branch.
   - Supply is new content and new fields, so it needs your F282 answer before any `Skill.gd` field is added.
