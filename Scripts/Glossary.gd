class_name Glossary

# The game's terms, each defined once (TERMS) and explained on its Guide page, so a skill or tile says
# "Save" or "Burning" rather than how the dice fall. Descriptions are written in a light markup naming
# what each piece is:
#   {k:attack}       a term, by its name ({k:attack|Attacks}: in other words)
#   {o:str mod}      a mod of whoever uses it - offense
#   {d:wis mod}      a mod of whoever it's used on - defense
#   {r:3}            a number that grows with rank
#   {t:3 turns}      how long
#   {x:fire}         a damage tag ({x:int|nearby}: other words in its colour)
#   {g:int|nearby}   a gradient from rank gold to the tag's colour: what grows with rank and a stat both (Gist.reach())
# plain() reads it as plain text (tests, the spellbook's lines); rich() as BBCode for a RichTextLabel:
# each kind in its colour, terms and tags in their own (Tags.color()), terms hoverable for their
# definition and clickable ("term:attack" meta: the Guide's page for it).

const OFFENSE := Color("#eba25e")  # warm: what the user brings
const DEFENSE := Color("#74b4e8")  # cool: what the target resists with
const RANK := Ui.GOLD
const TIME := Color("#9fd6c8")
const KINDS := {&"check": Color("#f0d48a"), &"damage": Color("#ff9e8a"), &"condition": Color("#d8a6e6"),
		&"ground": Color("#b9cf8a"), &"target": Color("#c8d0dc")}
const PAGES := {&"check": &"checks", &"damage": &"checks", &"condition": &"conditions", &"ground": &"ground", &"target": &"terms"}
# Each term's and tag's colour is Tags.COLOR's (Tags.color()); KINDS is the palette generic terms take.

# id -> [name, kind, definition]. Definitions keep clear of square brackets (BBCode).
const TERMS := {
	&"attack": ["Attack", &"check", "d20 + the attacker's mod, against the target's Defense: meeting it hits. A natural 20 is a Critical; one that would miss is a Glance."],
	&"strategy": ["Strategy", &"target", "A standing order on a unit (its directive): how it walks and what it goes for, until the battle ends or a later order replaces it (orders are not kept between battles). An army general gives them to its leaders and they to their reports; Order, Compel, Marshal, Muster and a ranger's Heel give them by skill. A unit under one still acts for itself within it; a person's order is never replaced by an AI general's."],
	&"blitz": ["Blitz", &"target", "A strategy (see {k:strategy}). Hard, mobile offence as defence."],
	&"harass": ["Harass", &"target", "A strategy (see {k:strategy}). Keep a presence and a heavy poke; force the foe's attention."],
	&"haunt": ["Haunt", &"target", "A strategy (see {k:strategy}). Focus a single unit."],
	&"heel": ["Heel", &"target", "A strategy (see {k:strategy}). Return to the side of whoever ordered it, and answer what comes near."],
	&"logistics": ["Logistics", &"target", "A strategy (see {k:strategy}). Support other squads from safety."],
	&"mission": ["Mission", &"target", "A strategy (see {k:strategy}). Accomplish a goal, a unit to remove or ground to hold, at all costs."],
	&"muster": ["Muster", &"target", "A strategy (see {k:strategy}). Move toward whoever ordered it."],
	&"quash": ["Quash", &"target", "A strategy (see {k:strategy}). Answer enemy forces in a place: reactive defence that disrupts."],
	&"release": ["Release", &"target", "A strategy (see {k:strategy}). Let them go: they disappear."],
	&"roam": ["Roam", &"target", "A strategy (see {k:strategy}). Spread out and explore."],
	&"subjugate": ["Subjugate", &"target", "A strategy (see {k:strategy}). Slow and steady: assault without overextending."],
	&"survive": ["Survive", &"target", "A strategy (see {k:strategy}). Avoid conflict; hold ground when cornered; make room to be safe."],
	&"tactical": ["Tactical", &"target", "A strategy (see {k:strategy}). Leaders and their parties do what they are best at, with more independence."],
	&"turtle": ["Turtle", &"target", "A strategy (see {k:strategy}). Hold position and poke; keep the front line safe, standing and freshly rotated."],
	&"unleash": ["Unleash", &"target", "A strategy (see {k:strategy}). A relentless assault in a chosen direction; it takes no further order but Release."],
	&"wrangle": ["Wrangle", &"target", "A strategy (see {k:strategy}). Move toward whoever ordered it, and stay near."],
	&"critical": ["Critical", &"check", "A natural 20 (or a roll in a wider crit range) on an attack that hits: double damage."],
	&"glance": ["Glance", &"check", "A roll in crit range on an attack that would otherwise miss: a hit, for half damage."],
	&"advantage": ["Advantage", &"check", "Two d20s rolled; the better counts."],
	&"disadvantage": ["Disadvantage", &"check", "Two d20s rolled; the worse counts."],
	&"save": ["Save", &"check", "The target rolls d20 + its own mod against d20 + the user's mod and the skill's rank. Failing, it takes the effects."],
	&"contest": ["Contest", &"check", "Both roll d20 + their mods; the higher wins."],
	&"check": ["Check", &"check", "d20 + the mod named, against what the skill says."],
	&"last_stand": ["Last Stand", &"check", "A foe's resistance to being undone: d20 + its average stat mod."],
	&"investigate": ["Investigate", &"check", "d20 + wis mod to see through a disguise, a persona or what's hidden."],
	&"defense": ["Defense", &"check", "What an attack must meet to hit: set by armor, plus what raises it."],
	&"mod": ["Mod", &"check", "A stat's modifier: (stat - 10) / 2, rounded down. Orange mods are the user's own; blue ones, the target's."],
	&"evadable": ["Evadable", &"check", "A dex check can dodge it: passing, none of it lands; failing by a quarter of the DC or less, half of it."],
	&"trivial": ["Trivial", &"check", "A check anyone makes: DC 1."],
	&"easy": ["Easy", &"check", "DC (rank + 1) + rank, or 4 without a rank."],
	&"approachable": ["Approachable", &"check", "DC (rank + 2) + rank x 2, or 8 without a rank. Picking a lock: a rogue of about its rank manages."],
	&"standard": ["Standard", &"check", "DC (rank + 3) + rank x 2, or 12 without a rank."],
	&"difficult": ["Difficult", &"check", "DC (rank + 4) + rank x 3, or 16 without a rank."],
	&"unfair": ["Unfair", &"check", "DC (rank + 5) + rank x 3, or 20 without a rank. Prying apart shackles built not to break."],
	&"impossible": ["Impossible", &"check", "DC (rank + 6) + rank x 3, or 30 without a rank."],
	&"intense": ["Intense", &"check", "Scales with rank: 2.5 x rank, rounded up."],
	&"severe": ["Severe", &"check", "Scales with rank: 3 x rank, rounded up."],
	&"true": ["True", &"damage", "Damage nothing reduces or redirects: it goes straight to HP."],
	&"unblockable": ["Unblockable", &"damage", "Damage mitigation doesn't reduce."],
	&"drain": ["Drain", &"damage", "Energy damage takes Energy (or Power) first; only what's past it reaches HP."],
	&"held": ["Held", &"condition", "Grappled: moving away first takes movement and a contest to break free. Each turn it ends held while submerged, it drowns (Drown)."],
	&"wound": ["Wound", &"condition", "A lasting hurt with a rank; a heal clearing at least that rank takes it off."],
	&"enraptured": ["Enraptured", &"condition", "Fooled by a unit's persona, with no suspicion of it."],
	&"suspicion": ["Suspicion", &"condition", "Stacks of doubt about a unit's persona: each makes it harder to fool."],
	&"dissonance": ["Dissonance", &"condition", "How far a unit's persona is from what it is, counting against its own lies. A claim it truly is costs nothing, one near what it is half, one far from it (a monster claiming harmless) 1.5, any other 1; rounded up."],
	&"pinged": ["Pinged", &"condition", "Sensed by a channeled Clairvoyance: a foe out of sight shown as a black shape where it was last sensed. Only where, not who or what side; gone once the channel ends."],
	&"concealment": ["Concealment", &"condition", "Levels of hiding: what's under it must be investigated past them to be seen."],
	&"disabled": ["Disabled", &"condition", "A skill slot switched off for some turns. A cursed one quivers."],
	&"exhaustion": ["Exhaustion", &"condition", "Using skills wears a unit out. The first use of a skill is nearly free; it bites from the 2nd use of the same skill, the 3rd skill of one kind (martial, specialist, magical) in a row, or the 4th different skill in a turn: from there each such use adds half that skill's AP and cost to its next, before that a tenth (and no cost under half a point). A turn's end takes one use off each; resting (not holding a channel) takes off the con mod more, or below 1 a part of one: 1 / (1 - con mod). Past the bite a worn skill also does less: a tenth less damage, healing and effect strength a unit of wear from its own repeats, its skill set (half) and the stat it scales on (half), never under half. Int skills wear harder: Burnout."],
	&"downed": ["Downed", &"condition", "Down but not out, on its last life: at 0 HP or below it lingers for a few of its side's turns. Healed above 0 it is saved. It dies when its HP passes its limit below 0, or its rounds run out."],
	&"blinded": ["Blinded", &"condition", "Grit in the eyes: its attacks and offensive checks come at a minus."],
	&"soaked": ["Soaked", &"condition", "Drenched and heavy: it moves less."],
	&"asleep": ["Asleep", &"condition", "Can't act. An ally ending the turn beside it wakes it for the next one."],
	&"self_knowledge": ["Self-knowledge", &"condition", "How well a unit knows itself, in levels: a Meditation shifts its stats no further than it knew itself before."],
	&"aura": ["Aura", &"condition", "Used on itself, it goes on allies within range too."],
	&"asphyxia": ["Asphyxia", &"condition", "Stacks of max HP gone; they start falling after a few turns."],
	&"burning_slot": ["Burning slot", &"condition", "A Skills slot on fire: using the skill in it burns its user."],
	&"perfect": ["Perfect", &"condition", "36 Strike hits in a row: 300 HP healed at once."],
	&"burning": ["Burning", &"ground", "Ground on fire: fire damage to whoever enters it or ends a turn there."],
	&"submerged": ["Submerged", &"ground", "Under water deeper than the unit's size (Medium is 3; a Pond is 5, Shallows 1, a Flood its rank), or engulfed by whoever holds it on its own tile. Only the submerged can be drowned."],
	&"flood": ["Flood", &"ground", "Water laid over a tile, its rank its depth: it slows movement, puts out fire, and drains away once its rounds are up."],
	&"drowning": ["Drowning", &"condition", "Held and submerged: damage each turn it ends that way, until it breaks free or gets its head above water."],
	&"trap": ["Trap", &"ground", "Hidden harm under a tile, sprung by whoever steps in. Its setter's side may know where."],
	&"sticky": ["Sticky", &"ground", "Ground that takes more movement to leave."],
	&"disturbed_earth": ["Disturbed earth", &"ground", "Ground that costs its maker's enemies 50% more to enter."],
	&"darkness": ["Darkness", &"ground", "Ground that conceals whoever stands in it."],
	&"starpane": ["Starpane", &"ground", "A pane of the star lattice, carrying starpower between sources. A bludgeoning blow breaks it."],
	&"on_enter": ["On entering", &"ground", "Put on whoever steps onto the tile."],
	&"layer": ["Layer", &"ground", "Laid over a tile's ground. A unit deals with the top layer only, unless it lets through."],
	&"lets_through": ["Lets through", &"ground", "Whoever is on it deals with what's beneath it too: leaves, an overlay starpane."],
	&"obscuring": ["Obscuring", &"ground", "What's beneath can't be made out until someone stands on it. Stepping in blind, checks the ground beneath imposes come at disadvantage."],
	&"cover": ["Cover", &"ground", "Advantage to concealment checks made on it."],
	&"brittle": ["Brittle", &"ground", "Blunt damage breaks it - aimed at it, over an area, or at whoever stands on it. Whoever stood on it lands on what's beneath."],
	&"unstable": ["Unstable", &"ground", "Ending a turn on it without resting, having moved more than your dex mod in tiles, breaks it. A dex check: fail and you drop to what's beneath; pass and you're spared it while you move off."],
	&"flammable": ["Flammable", &"ground", "Fire burns it away and sets the tile alight."],
	&"windswept": ["Windswept", &"ground", "Wind blows it away."],
	&"repairing": ["Repairing", &"ground", "Mending from a nearby power source: a round for each tile between them."],
	&"turn_end": ["At turn end", &"ground", "Put on whoever ends a turn on the tile."],
	&"foe": ["Foe", &"target", "Used on an enemy unit."],
	&"ally": ["Ally", &"target", "Used on a unit of its own side, itself too."],
	&"ally_or_foe": ["Ally or foe", &"target", "Used on anyone: what it does may differ by side."],
	&"self": ["Self", &"target", "Used on its user alone."],
	&"tile": ["Tile", &"target", "Aimed at a tile rather than a unit."],
	&"area": ["Area", &"target", "Aimed at a tile, working on the ground around it."],
	&"nearest": ["Nearest", &"target", "Used at once, landing on the nearest units in range."],
	&"range": ["Range", &"target", "How many tiles away it reaches, before reach and size. Gold parts grow with rank; orange ones are the user's mods."],
	&"stamina": ["Stamina", &"check", "A skill that does more when paid with Stamina (an Adventurer's Energy counts, for its martial, specialist and general skills)."],
	&"channeled": ["Channeled", &"condition", "Held by its caster from turn to turn. As each of its turns after the one it was cast in ends, it holds only if the caster met resting's requirements, no AP spent and no move past Meander; otherwise it ends. A channeling unit isn't resting: keeping the channel is what it gets instead of rest's benefits. Cast again to stop it, free."],
	&"jammed": ["Jammed ??", &"condition", "Interrupted, it has lost its reactions until its next turn is over: it can't dodge, so all of an evadable attack lands, it can't guard behind its shield, and it doesn't obstruct its foes."],
	&"siphon": ["Siphon", &"damage", "Its damage comes off the target's resources instead of its HP: its Overcharge first, then what it last paid from, then Energy, then its other reserves. Power is easier to siphon: half again as much."],
	&"overcharge": ["Overcharge", &"condition", "An extra buffer of Energy, spent before any of its own on a cost - and counted toward what it can afford. It decays to nothing over the turns it was given for, the turn it came not counting."],
	&"aquatic": ["Aquatic", &"condition", "At home in water: a step into water costs it 1 movement, however deep, and nothing slows it there; it can't be drowned. The Aquatic property gives it; so does a Druid's Pike form."],
	&"burnout": ["Burnout", &"condition", "Exhaustion on int skills: the same thresholds, a quarter harsher, and half as harsh again on a cost paid in Mana."],
	&"recovery_endurance": ["Recovery Endurance", &"condition", "RE: how many recoveries a unit takes before recovering wears it out - max(con mod, 0) as a battle starts, back in full after a resting turn ended at full Energy. It can run below 0. Recovering Energy or HP by any means but resting spends it: each Energy grant 1; with none left, every recovery asks a con check (DC 12), and failing cuts that pool's max by 10% x (1 + |RE|) of what came back, lasting. One heal of more than con mod x 20% of max HP asks a con check against the excess: failing costs 1 RE."],
	&"tapped": ["Tapped", &"condition", "Can't act and takes no orders: out of AP, ordered as far as its leader allows this turn, or helpless with nothing that lets it act. Not an effect: it lifts the moment its cause does."],
	&"helpless": ["Helpless", &"condition", "Can't act, move, take or give orders, dodge, guard or obstruct: tapped while it lasts, unless something lets it act in a reduced capacity. Stunned, asleep, and Downed without a will to fight on are helpless."],
	&"taps": ["Taps", &"check", "A check that can leave its loser tapped, such as resisting a stun. Whatever helps against such checks helps against every one of them."],
	&"reduced": ["Reduced capacity ??", &"condition", "Acting where it would otherwise be tapped, by a permit such as Mindless Fury or Drone: fewer actions, or its mental stats held down."],
	&"enchanted": ["Enchanted", &"condition", "Blessed gear (or a skill that is): rank +1. Pray makes it; honed is the material kind and never counts."],
	&"honed": ["Honed", &"condition", "Material perfection: rank +1, and none of what enchanted does. Never both."],
	&"bless": ["Bless", &"condition", "A divine buff: a Downed unit under it recovers HP each turn, executes against it go by its full HP, and checks that would tap or execute it get its rank. Intervention gives it."],
	&"execute": ["Execute", &"check", "An instant death check, cut by how hurt its target is: HP left over max HP, over its rank. Whatever helps against such checks helps against every one of them."],
	&"ambush": ["Ambush", &"check", "The first attack roll out of concealment (by one its target cannot see or place) since its side's turn began - a miss spends it too; later rolls are not (unless Ambush Fusillade). Effects and skills keyed on ambush count on it."],
	&"reaction": ["Reaction", &"check", "Done out of turn, in answer to a moment: an attack, a hit, a fall. Lost while Jammed or helpless; effects tagged reaction count on them."],
	&"rear": ["Rear ??", &"check", "An attack from behind the target, by the cone test of the way it faces: it needs 1 less to hit. Effects and skills tagged rear count on it."],
	&"flank": ["Flank ??", &"check", "An attack from the side of its target, by the cone test of the way it faces. Effects and skills tagged flank count on it."],
	&"shove": ["Shove", &"condition", "Driven straight away from whoever pushed it: a force on the unit, so it doesn't turn it. A shove that hits a unit or the map's edge does blunt damage. Ends a grapple either side of it. Effects, skills and reactions tagged shove count on it."],
	&"fear": ["Fear", &"condition", "Flees its source, a tile at a time, as it is put on and as each of its turns starts while it lasts: the unit moving itself, so it faces where it goes and spends movement AP. Ends a grapple either side of it. Effects, skills and reactions tagged fear count on it."],
	&"entrance": ["Entrance", &"condition", "Walks toward its source, a tile at a time, as it is put on and as each of its turns starts while it lasts: the unit moving itself, so it faces where it goes and spends movement AP. Ends a grapple either side of it. Effects, skills and reactions tagged entrance count on it."],
	&"trait": ["Trait", &"target", "What a unit is rather than what it has learned: always equipped, shown at the far right of the Skills bar, takes no slot, and can't be disabled the way skills are, nor reached by anything that counts Skills slots (Brainfog, a Sigil). Only a status that suppresses traits switches it off."],
	&"equipment": ["Equipment", &"target", "What a unit wears or carries lends it: a skill with this tag comes from an item and is part of what the item does (armor's Defense is one). It sits apart from the Skills bar and works while the item is worn."],

	&"summon": ["Summon", &"target", "A unit that was summoned or raised, not recruited: a summoner's skills that read it (the AP it keeps on arriving) find it by this tag."],
	&"cc": ["CC", &"condition", "Crowd control: a skill or status that takes from a unit's ability to act (stun, sleep, fear, entrance, a grapple, a jam, a disabled skill). Gear, skills and reactions tagged cc count on it: they make it easier or harder to deal with."],
	&"strike": ["Strike", &"target", "A Strike skill: one named for striking (Strike, Waterstrike, Silent Strike). Rules named Strike (Heavy Strike, Glancing Strike) act only on attacks made with one, even one used in another skill's wake (a Chaser's chase)."],
	&"friction": ["Friction", &"check", "Can loop: within one skill use and what it sets off (a Chaser's chases, a Jugular's recasts), each attack roll past the first rank once it loops is at disadvantage and -1 more for each roll after."],
	&"beta_up": ["β+", &"target", "A balance knob (visible only to a viewer with very high int): the skill's scaling is stronger, an outlier tweak. Its rank and stat scaling grow a quarter faster, on top of any modifier."],
	&"beta_down": ["β-", &"target", "A balance knob (visible only to a viewer with very high int): the skill's scaling is weaker, an outlier tweak. Its rank and stat scaling grow a fifth slower, on top of any modifier."],
	&"cohen_up": ["d+", &"target", "Cohen's d, a balance knob (visible only to a viewer with very high int): the skill's impact is stronger at low rank, the boost smoothing out as rank rises."],
	&"cohen_down": ["d-", &"target", "Cohen's d, a balance knob (visible only to a viewer with very high int): the skill's impact is weaker at low rank, the penalty smoothing out as rank rises."],
	&"rare": ["Rare", &"target", "A skill of rare power: it takes 2 Skills slots, unless it says otherwise. A skill that takes several sits in that many slots side by side, each fit for it, works while all of them do, and is disabled whole with one."],
	&"epic": ["Epic", &"target", "A skill of epic power: it takes 3 Skills slots, unless it says otherwise. See rare."],
	&"very_rare": ["Very Rare", &"target", "Another name for epic: a skill of it takes 3 Skills slots."],
	&"legendary": ["Legendary", &"target", "A skill of legendary power: it takes 4 Skills slots, unless it says otherwise. See rare."],
	&"mythic": ["Mythic", &"target", "A skill of mythic power: it takes 5 Skills slots, unless it says otherwise. See rare."],
	&"impact": ["Impact", &"target", "The intensity of an effect, usually damage dealt or amount healed. The impact mod is usually a stat mod plus bonuses; bonuses to impact can be stand-ins for or accompaniments to stat mods."],
	&"first_chair": ["First Chair", &"target", "The first unit of a side to use a skill in a turn. Harmony gives it bonus impact on that skill."],
	&"complexity": ["Complexity", &"condition", "How much a unit has going on: the distinct statuses on it, good or bad (one condition of several effects counts once). Luun's skills reward it."],
	&"survey": ["Survey", &"check", "A check made to learn more about a tile, such as looking it over for what hides there. Whatever helps with such checks helps with every one of them; a use of preparation by the same name spends a Survey on a tile for intel alone."],
	&"evaluate": ["Evaluate", &"check", "Sizing a unit up: how much of it a reader makes out, which recon counts. A use of preparation by the same name spends an Evaluation on a unit for intel alone, with no suspicion."],
	&"inquire": ["Inquire", &"check", "A check made to overcome trickery: looking harder at a unit that fools you, or at what a skill hid. A use of preparation by the same name spends an Inquisition on a unit for suspicion alone, at advantage."],
	&"flight": ["Flight", &"condition", "Aloft: every step costs it 1 movement whatever the ground below, and deep water neither slows nor drowns it. Hollow Bones gives it while switched on."],
	&"disturbed": ["Disturbed", &"condition", "Its mind is scrambled: it can't be commanded and issues no commands, and takes its turn on its own, acting by its behaviour alone, whichever side it is on."],
	&"generalist": ["Generalist", &"target", "Turns a hand to most things: a flex tree's base-stat prereqs are 2 lower for it (Rogue, Bard)."],
	&"jack": ["Jack", &"target", "Of all trades: every flex tree is offered to it, with no prereqs (Adventurer)."],
	&"floating": ["Floating", &"target", "Hovers just off the ground: astral void and other ground tagged void bears it up, so it crosses as if on firm ground. Floaty gives it."],
	&"jump": ["Jump", &"target", "A leap through the air to a tile in range, over whatever lies between: it must land where its jumper can stand (not void, unless it floats or flies). Floaty lengthens jumps."],
	&"void": ["Void", &"target", "Nothing underfoot: walkers can't enter it (it costs more movement than any turn holds), but a jump carries over it, never onto it. Floating and flying units cross it as firm ground. On a unit: it is of the void (every Olent)."],
	&"signal": ["Signal", &"ground", "Astral power as a field: sources (generators, live starpanes) radiate it, a tile less each tile away (a diagonal counts two). Star flooring needs it; Stardust regrows in it."],
	&"power": ["Power", &"target", "Exclusive to Power: only Power pays for it (a powered unit's Energy, or a reserve acting as Power: Starpower), never ordinary Energy."],
	&"exhausting": ["Exhausting ??", &"condition", "Each use wears its user out as four: the next costs far more, so it can be used about once a turn."],
	&"assault": ["Assault", &"target", "Lasts one Assault: a status bearing it that one participant gains is shared with every participant, and it ends with the Assault."],
	&"directional": ["Directional", &"check", "A skill whose effect reads which way its target faces: front, flank or rear (Unit.side_of())."],

	&"disarmed": ["Disarmed", &"condition", "Its weapon slot is disabled for a few rounds: the weapon lends it no effects, skills, tags, damage tag or weapon bonus, and weighs nothing, as if it hadn't one. A hit on whoever disarmed it, from it or a friend close by, ends it."],
	&"wary": ["Wary", &"condition", "Alert to a hidden presence nearby: it can't be ambushed, and rests half as well. A unit of high wisdom checks for one as its turn starts, against the least concealment of a hidden foe in its sight, at advantage; passing, it and its friends within its cha mod in tiles become Wary until its next turn ends. Checks tagged Wary are those."],
	&"lancin": ["Lancin", &"target", "Sworn to the Lancin: starts each battle bonded with every unit of that side or sworn to it."],
	&"nemes": ["Nemes", &"target", "Sworn to the Nemes: starts each battle bonded with every unit of that side or sworn to it."],
	&"blurry": ["Blurry", &"check", "A save that nearly came out the other way half-works: within a third of its DC either side, the effect lands in part (Check.blur)."],
	&"subtle": ["Subtle", &"condition", "Few notice it: only a unit passing an easy vibe (wis + cha) check sees what it was; the rest see a mood (Perception.noticed). It doesn't tip off those a trick fools: a caster presenting a kit (Sing) who uses a non-hostile skill outside it (a hostile one is an ambush already), unless Subtle, gives itself away (Perception.tips_off())."],
	&"fitness": ["Fitness", &"check", "A check in strength, dexterity and constitution at once: the weakest of their mods counts, and the difficulty is eased a rung for each stat past the first."],
	&"mindfulness": ["Mindfulness", &"check", "A check in charisma, wisdom and intelligence at once (weakest mod; eased two rungs)."],
	&"bodymind": ["Bodymind", &"check", "A check in all six core stats at once (weakest mod; eased five rungs)."],
	&"bst": ["BST", &"check", "A check in all six core stats by their base stat total: the mean mod counts, and the difficulty is eased five rungs."],
	&"endurance": ["Endurance", &"check", "A check in strength and constitution at once (weakest mod; eased a rung)."],
	&"vibe": ["Vibe", &"check", "A check in wisdom and charisma at once (weakest mod; eased a rung)."],
	&"memories": ["Memories ??", &"condition", "What a unit remembers: ground it explored, foes it sighted, what it noticed. Anything that holds such state lets go of it when the unit forgets, and gets it back as it remembers."],
	&"brainfog": ["Brainfog", &"condition", "Clouds the mind: an information effect carrying it can't lower the one it clouds below the level that still reads emotes (Brainfog ground)."],

	&"evade": ["Evade", &"check", "Moving out of an area to escape its blow: a dex check in place of the usual one, rank rungs easier and a rung harder for each tile it must travel; the movement is paid, and what goes past its allowance is owed against its next turn's."],
	&"gaseous": ["Gaseous", &"target", "Made of gas, not flesh: a body with no solid shape. Dark Form gives it; no rule reads it yet, so later skills can."],
	&"hybrid": ["Hybrid check", &"check", "A check that names several stats at once, by a group name (Fitness, Vibe, Endurance, Mindfulness, Bodymind, BST) or the stats themselves. Its bonus is the weakest of their mods (BST: the mean), and its difficulty eases a rung for each stat past the first. How much of a group's name and stats a viewer sees of it grows with its int."],
	&"information": ["Information", &"condition", "How much a unit takes in: the mean of its int, wis and cha, or the one stat a read leans on, plus any Information bonus, never below 0. Its levels, by score: {levels} (StatScale); what a read needs is set against them. Brainfog and Numbed take from it."],
	&"numbed": ["Numbed", &"condition", "Dulled senses: it lowers Information, so a numbed unit reads less of the world and makes out its own HP only roughly, rounded to coarser steps the more it is numbed."],
	&"dex_dodge": ["Dex-dodge", &"check", "A blow that missed by no more than the dex part of the target's armor only missed because it is nimble, and nimble means moving: the target must Evade out of the way. If it does, the miss stands; if it is caught or cannot move at all, the dex part of its armor stops counting (Dex armor lost) and the near miss is a hit."],
	&"rest_efficiency": ["Rest Efficiency", &"condition", "How well a resting turn restores: Energy, reserves and HP come back by 2 to the power of it, so +1 doubles and -1 halves. Wary and Hypervigilance lower it."],
	&"short_memory": ["Short-term memory", &"condition", "What a unit holds fresh: the places it saw and the forces it sighted, up to its wisdom and intelligence (places) or wisdom and charisma (forces) mods, plus its Recall ??, Surveyor or Spy ranks. A rest consolidates it into long-term memory; Brain Drain takes only this tier."],
	&"long_memory": ["Long-term memory", &"condition", "What a rest has settled out of short-term memory: five times as many slots, kept when a unit forgets. A new look updates a remembered place or force rather than replacing it, and dread and pull read both tiers."],
	&"locale": ["Locale", &"ground", "A set piece within a larger map, such as a shrine and its yard, that a unit remembers as one place however many of its tiles it saw. It carries tags for what kind of place it is."],
	&"squad": ["Squad", &"target", "A combat group: a party, an allied faction's or a foe's. Off screen it is one entity moving as one; it breaks into its units when someone it is not friends with comes near or an information skill reaches it. Its member highest in charisma commands it and sets its plan; if the commander falls, is held or is crowd controlled, the next highest in charisma takes over, and with no one left each member takes its own turns."],
	&"judgement": ["Judgement", &"condition", "What a unit makes of another's stats, by its wisdom (Information) against the levels ({levels}): serviceable or more, the whole hexagon (STR DEX CON on top, INT WIS CHA below); middling, only the stats nearest its own best, and reads them short; low, only the triad (specialist, caster, martial); negative, an adjective or two (smart, dumb, strong, weak); dismal, one word (scary, annoyance, friend, liability). A stat of its own beyond its wisdom lends it half the difference (2:1) to judge that stat in others, so a fighter with middling wisdom sizes up a fighter; Trained Eye makes the first mods of it 1:1. A poor charisma passes on less of what it knows to others."],
	&"sycophant": ["Sycophant", &"target", "A temper: it guesses whom a nearby ally or its leader would strike and goes for them, and tells its leader its side is stronger and its foes weaker than they are, until the leader's wisdom check sees through it."],
	&"opportunistic": ["Opportunistic", &"target", "A temper: it keeps just out of its foes' reach and dashes in to strike only when a kill looks safe, bolder the longer it has lived. It also grants a Curious persona and trickery."],
	&"surge": ["Surge", &"target", "A Slayer's passive: the first skill used each turn gains rank and costs less AP and reserve (a rung of Skill Cost Efficiency per rank), but counts as that many uses toward exhaustion."],
	&"lurch": ["Lurch", &"target", "A Skirmisher's strike at footing: the target saves with wisdom, and failing it loses the dex part of its armor (Dex armor lost) for a couple of turns. It costs a lot of AP and little reserve."],
	&"dark_form": ["Dark Form", &"target", "A trait of dark, gaseous things: floating, hurt more by light (Frail), and helped more by dark support used on it (Boon)."],
	&"frail": ["Frail ??", &"condition", "Its defensive checks and saves against effects carrying the tags named are a rung harder per rank, and light damage hits harder (Dark Form). Each rung is a step of the check difficulty set in Tuning/check.tres."],
	&"cost_efficiency": ["Skill Cost Efficiency", &"condition", "Rungs on what a skill costs: below 0 it costs more AP and reserve, a rung of the price table for each; above 0, less. Surge lowers it for the first skill of a turn."],
	&"exhaust": ["Exhaustion weight ??", &"condition", "A use of a skill counts as this many uses toward exhaustion, instead of one (Surge: its rank). Exhaustion bites sooner for it."],
	&"boon": ["Boon ??", &"condition", "Rank added to a beneficial skill used on its holder, if the skill carries one of the tags it names (Dark Form: dark support)."],
	&"dex_lost": ["Dex armor lost ??", &"condition", "The share of the dex part of its armor that stops counting while it lasts, 1 being all of it. Lurch puts it on; a unit that cannot Evade suffers it as well (Dex-dodge)."],
	&"predator": ["Predator", &"condition", "Hunts what it can overcome and seeks the fight: a challenge-seeking trait. A band with one is likelier to come at a luckless party (spawn luck)."],
	&"brush": ["Brush", &"ground", "Thick growth that hides what stands in it: it blocks sight from beyond it, drags at whoever wades through, adds to concealment, and a unit that rests in it tries to hide."],
	&"dex_ap": ["Dex AP", &"condition", "A pool of action points from dexterity that pays for walking and nothing else. Walking is paid in AP only: a point of movement costs less from dex AP than from base AP, and a unit's pace (its movement stat) makes each point cheaper or dearer. Planning a walk drains dex AP first."],
	&"con_ap": ["Con AP", &"condition", "A pool of action points from constitution that spends on nothing: it soaks up AP penalties (a Sprint's debt, a wound's toll) before they reach the other pools, and walks only for a unit with Endurance Runner. It is shown as its own layer of the AP bar."],
	&"weeds": ["Weeds", &"ground", "Reeds that grow on dry ground (the user's tile): {k:brush} that screens sight and hides whoever rests in it, but wets no one and is not water."],
	&"foliage": ["Foliage", &"ground", "Leafy undergrowth, like reeds but on dry ground (the user's tile): {k:brush} that screens sight and hides whoever rests in it, but wets no one and is not water."],
	&"sting": ["Sting", &"condition", "A Sting skill: a small, sharp jab that lays a toxin or a numbness (Sting). Rules named Sting (Venomous Sting, a Blowgun's reach) act on any skill carrying it."],
	&"gravity": ["Gravity", &"ground", "Ground that pulls: a void cloud draws loose and floating units, and any unit without footing, a tile a turn toward it from within its rank in tiles. A pulled unit may hold fast with a strength-dexterity check. Only the void has it."],
	&"illusion": ["Illusion", &"target", "Not there: a unit or spell that is only a trick. Those it fools take it for real; those who see through it pass through it, and it can't hurt or be hurt by them."],
	&"rest": ["Rest", &"target", "A skill that takes a resting unit: one that has not moved or attacked this turn. Using it commits the unit to resting that turn; once it has done otherwise the skill is tapped."],
	&"gossip": ["Gossip", &"check", "A check made to get word from another unit: Tea Talk's. Whatever helps with such checks helps with every one of them; a use of preparation by the same name spends a Gossip on a unit for what it knows."],
	&"defiant": ["Defiant", &"target", "A temper: it goes for what its leader (or a near ally) would want least, and for the enemy leaders it makes out and their guard, bold as the brave are. It rolls trickery checks at advantage, and is the hardest of partners to keep."],
	&"modest": ["Modest", &"target", "A temper: it habitually over-reports what its actions will cost in AP, so its forecast shows more spent than will be, and it keeps some AP back rather than spend the last of it."],
	&"insolent": ["Insolent", &"target", "A temper: it underestimates other units, allies and foes alike: their stats and their armor read short, so it takes on a blow it should not and misjudges what comes back."],
	&"arrogant": ["Arrogant", &"target", "A temper: it overestimates itself, so the blows it plans read as stronger than they are."],
	&"cool": ["Cool", &"target", "A temper: it gains less unease (more the higher its rank), but is slower to put out fires: it weighs its reactive behaviours (heeding threats, mending an ally in trouble, grudges) less."],
	&"pious": ["Pious", &"target", "A temper: it leans on its faith - it weighs a prayer more, and prays even where its god has little to act on."],
	&"spiteful": ["Spiteful", &"target", "A temper: it hinders and curses whom it dislikes or fears (a foe whose side struck its own, one it holds a grudge against, the foe whose blows it dreads) rather than trading blows with them."],
	&"fanatic": ["Fanatic", &"target", "A temper: it presses on when the fight looks hopeless, where others fall back to support and escape, leans on its faith, and strikes hardest at whom it dislikes."],
	&"bleeding_heart": ["Bleeding heart", &"target", "A temper: it sees its allies as more wounded than they are, and so leans toward mending and guarding them."],

	&"general": ["General", &"target", "A unit that leads an army: its general. An army draws its general from the units carrying this tag, and one that suits it by its other tags."],
	&"commander": ["Commander", &"target", "A unit that leads a squad of an army. An army draws its commanders from the units carrying this tag. A commander may also stand in a squad's ranks, or alone."],
	&"camp": ["Camp", &"ground", "A place where a band has made itself at home: tents, fires and watchers."],
	&"lattice": ["Lattice", &"ground", "A place of interwoven starpanes: panes carry starpower between them."],
	&"perch": ["Perch", &"ground", "A high or watched spot a unit can rest on and see from."],
	&"illusory": ["Illusory", &"damage", "Its damage is Illusion Damage: it hurts as if real but is only in the mind, held for a few rounds and recoverable (Unit.illusory)."],
	&"pro_social": ["Pro-social", &"target", "A behaviour that looks after others: helping, following, sparing. High wisdom and charisma weigh it more, low ones less."],
	&"anti_social": ["Anti-social", &"target", "A behaviour that works against others: grudges, plunder, defiance, contempt. High wisdom and charisma weigh it less, low ones more."],
	&"reactive": ["Reactive", &"target", "A behaviour that answers what is happening to it or its own: backing off a threat, mending the wounded, settling a grudge. A Cool unit weighs these less."],
	&"heroic": ["Heroic", &"target", "A behaviour that charges in whatever the odds. A unit that reads the fight well weighs it less when the chips are down."],
	&"bond": ["Bond", &"condition", "What deepens the tie between a keeper and its pet. Worn gear and known skills that carry it add their rank to the keeper's cumulative Bond: it caps how high the pet's loyalty rank can climb, and adds to wisdom checks the pair makes."],
	&"stacking": ["Stacking ??", &"condition", "Rides other stacking units on one tile (up to the Stack tuning's height): the top one takes the blows, the next takes its place as it falls, and a hurt one may Pop off to a smaller stack."],
	&"aficionado": ["Aficionado", &"check", "Familiar with a subject: it knows what the tagged units and things usually do, which adds to its investigation and size-up checks on them, and what skills and stats they have. The subject is the tag on the skill's effects; the skill carries this tag."],
	&"tome": ["Tome", &"target", "A book that lends its skill to whoever wields or wears it, at its rank, with no slot and no learning: a Skill Tome."],
	&"evil": ["Evil", &"target", "Of the dark casters (the warlock, the dark mage and wizard, the dark priest): a unit, a tree or a spell that is theirs. Evil spells and what reads them find the dark casters by this tag."],
	&"friendly_fire": ["Friendly Fire", &"target", "It lands on everyone in its reach, its caster's allies and its caster too, not only its foes."],
	&"dangerous": ["Dangerous", &"target", "Hazardous to be near: a unit or a skill that can harm or unsettle everyone around it, its own side too, so its holder is given room."],

	&"drone": ["Drone", &"target", "A machine an Envoy's Request calls up to do one job in the fight (Probe, Jammer, Scanner, Interdictor): a summon, so what reads summons reads it, and only so many are out at once."],
	&"unease": ["Unease", &"target", "What a unit is unsettled by: Anxiety. An effect that values it (Torment, Resolute) re-prices it in the AI's planning."],
	&"panicked": ["Panicked", &"target", "A panic attack: the rest-lock a unit's unease past its wis and con mods brings on. An effect that values it (Catharsis) re-prices it in the AI's planning."],
	&"dazed": ["Dazed", &"condition", "A summon's thin hold on this world: less AP, strength and dexterity, the deeper the more its summoner holds in hand. A higher-rank summoning or a quality item eases it; a bonded companion has none."],
	&"planar": ["Planar ??", &"condition", "Arrived from another plane (a demon through a portal, an astral or void arrival): the shock of it is Portitis, which holds back its AP and dex on its first turns."],
	&"pack": ["Pack", &"condition", "Runs with a pack: its packmates (allies of the same tag) follow up its blows with Pack Hunt, and move and strike together."],
	&"trained": ["Trained", &"target", "Specialized training in reading a fight: it stands in for one stat a unit is short of when making out the numbers behind skills and statuses (int, an ally's cha, or wis)."],
	&"routine": ["Routine", &"target", "Practised until it is second nature: its rank divides the wear of using it, on its user and on those it orders."],
	&"core": ["Core", &"target", "Part of how a unit works: it cannot be disabled, and no slot-based effect or skill touches it, wherever it sits on the bar."],
	&"psychopathic": ["Psychopathic", &"condition", "A computed temperament (never set by hand): high charisma and low wisdom. Others read it as more trustworthy the duller they are and less the wiser they are, and it weighs its anti-social behaviours more."],
	&"anxious": ["Anxious", &"condition", "A computed temperament (never set by hand): high wisdom and low charisma. It builds unease faster, and a bonded ally may give it slack."],
	&"place": ["Place ??", &"condition", "Which memory a Recall rank adds to: tiles and locales (Surveyor)."],
	&"force": ["Force ??", &"condition", "Which memory a Recall rank adds to: units and squads (Spy)."],
	&"recon_rank": ["Recon rank", &"target", "How well a unit sees through things: its wisdom mod plus its recon. Every look at a hidden or lying unit, and every wisdom check on perception, goes by it."],
	&"trickery_rank": ["Trickery rank", &"target", "How convincingly a unit lies: its charisma mod plus its trickery, clout, Conspire and temper. It counts only while the unit has something to lie with, and a viewer whose recon rank is higher sees through it."],
	&"glare": ["Glare", &"check", "A gaze delivered with no attack roll: armor does not stop it landing. A target that noticed the cast may try a very hard dex dodge; then it makes a very hard save, usually wis; failing, a hard con check, blurry and wide, sets how much builds up, which armor Dampens; a clean pass is rare."],
	&"dampens": ["Dampens", &"check", "Armor against the con check of a glare's impact: armor above its difficulty lowers it by a blurred share of the gap. Even sturdy armor usually falls a little short."],
	&"dread": ["Dread", &"condition", "Stacks of a conviction of death: each makes the unit believe its harm is worse. Past its wis mod by enough it is convinced it will die, a skull with no harm in sight, and must pass a wis check to walk. A stack fades each turn."],
	&"guard": ["Guard ??", &"check", "A blow from the front cone of a unit holding its shield up (Shields Up!). Effects tagged guard count on it."],
	&"key": ["Key", &"target", "A Key Item: held, never worn or used up. Owning one opens something, a forge's expanded options or the Stash's gameplay limit."],
	&"soulforge": ["Soulforge", &"target", "Opens the expanded options of the Soulforge, where units are made. A key carries it."],
	&"skillforge": ["Skillforge", &"target", "Opens the expanded options of the Skillforge, where skills are made. A key carries it."],
	&"worldforge": ["Worldforge", &"target", "Opens the expanded options of the Worldforge, where maps, set pieces and tiles are made. A key carries it."],
	&"journeyforge": ["Journeyforge", &"target", "Opens the expanded options of the Journeyforge, where campaigns and ways to play are made. A key carries it."],
	&"allforge": ["Allforge", &"target", "Opens the expanded options of the Allforge, where equipment and items are made. A key carries it."],
	&"stash": ["Stash", &"target", "Of the Stash. Its key lifts the limit on gameplay items stored there: armor, trinkets and the like."],
	&"beard": ["Beard", &"target", "Wears facial hair, whatever its species or presentation would allow by default. The Bearded property gives it."],
}

# Terms registered while the game runs (a mod's, a test's throwaway tag): id -> [name, kind, definition],
# read wherever a term's kind is asked (kind()), so a rule keyed on kinds takes them with no code change.
static var added := {}


# What a blow is made of, damage in kind though they have no Glossary term: elements and blows (Tags.COLOR's
# first group).
const DAMAGE_TAGS: Array[StringName] = [&"fire", &"water", &"earth", &"light", &"dark", &"energy", &"love", &"ice",
		&"wind", &"air", &"nature", &"sound", &"star", &"astral", &"magical", &"physical", &"slash", &"pierce", &"blunt", &"bludgeon"]


# A term's kind (check, damage, condition, ground, target): TERMS first, then added; a blow's stuff
# (DAMAGE_TAGS) is damage; "" for a word it doesn't know.
static func kind(id: StringName) -> StringName:
	if id in TERMS:
		return TERMS[id][1]
	if id in added:
		return added[id][1]
	if id in DAMAGE_TAGS:
		return &"damage"
	if Hybrid.is_hybrid(id):  # every group of stats (Hybrid) is a check word
		return &"check"
	return &""


static var _token := RegEx.create_from_string("\\{([kodrtxg]):([^}|]+)(?:\\|([^}]+))?\\}")


# A term's token: "{k:save}", or "{k:save|saves}" shown as other words.
static func term(id: StringName, shown := "") -> String:
	assert(id in TERMS, "no term %s" % id)
	return "{k:%s%s}" % [id, "|" + shown if shown else ""]


static var viewer: Unit  # whose int a readout reads by when no one is named (the HUD sets it to the unit it sees through)


# A stat's mod, by its full or short name: "{o:str mod}" (the user's), "{d:wis mod}" (the target's).
# A group of stats (Hybrid) reads as its name (and stats, by the viewer's int: Hybrid.label()) plus "mod".
static func mod(stat: StringName, defending := false, seen_by: Object = null) -> String:
	if Hybrid.is_hybrid(stat):
		return "%s mod" % Hybrid.label(stat, seen_by if seen_by else (viewer if is_instance_valid(viewer) else null), "check")
	return "{%s:%s mod}" % ["d" if defending else "o", String(stat).left(3)]


static func name_of(id: StringName) -> String:
	return TERMS[id][0] if id in TERMS else String(id).capitalize()


static func define(id: StringName) -> String:
	return TERMS[id][2].replace("{levels}", StatScale.text()) if id in TERMS else ""


static func colour(id: StringName) -> Color:
	return Tags.color(id)


# The Guide page a term is explained on.
static func page(id: StringName) -> StringName:
	return PAGES[TERMS[id][1]] if id in TERMS else &""


static func plain(text: String) -> String:
	var out := ""
	var at := 0
	for m in _token.search_all(text):
		out += text.substr(at, m.get_start() - at) + _shown(m)
		at = m.get_end()
	return out + text.substr(at)


static func rich(text: String) -> String:
	var out := ""
	var at := 0
	for m in _token.search_all(text):
		out += _escape(text.substr(at, m.get_start() - at)) + _bbcode(m)
		at = m.get_end()
	return out + _escape(text.substr(at))


static func _shown(m: RegExMatch) -> String:
	if m.get_string(3):
		return m.get_string(3)
	return name_of(StringName(m.get_string(2))) if m.get_string(1) == "k" else m.get_string(2)


static func _bbcode(m: RegExMatch) -> String:
	var shown := _escape(_shown(m))
	var what := m.get_string(2)
	match m.get_string(1):
		"k":
			return "[url=term:%s][hint=\"%s\"][color=#%s]%s[/color][/hint][/url]" % [what, define(StringName(what)).replace("\"", ""), colour(StringName(what)).to_html(false), shown]
		"o":
			return "[color=#%s]%s[/color]" % [OFFENSE.to_html(false), shown]
		"d":
			return "[color=#%s]%s[/color]" % [DEFENSE.to_html(false), shown]
		"r":
			return "[color=#%s]%s[/color]" % [RANK.to_html(false), shown]
		"t":
			return "[color=#%s]%s[/color]" % [TIME.to_html(false), shown]
		"g":
			var plain := _shown(m)
			var out := ""
			for i in plain.length():
				var c := RANK.lerp(Tags.color(StringName(what)), float(i) / maxf(plain.length() - 1, 1))
				out += "[color=#%s]%s[/color]" % [c.to_html(false), _escape(plain[i])]
			return out
	return "[color=#%s]%s[/color]" % [Tags.color(StringName(what)).to_html(false), shown]


static func _escape(s: String) -> String:
	return s.replace("[", "[lb]")


# A rich-text tooltip for markup (SkillGrid, SkillWheel, SkillSlot, SkillEntry: _make_custom_tooltip).
static func tooltip(text: String) -> Control:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	var long := text.length() > 48 or "\n" in text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = 180 if long else 0
	l.text = rich(text)
	return l
