class_name Tags

# Child tags also count as their parent: a slash is a physical hit. recon is a parent that is never shown (no Glossary term): one
# "+1 to recon checks" reaches inquire, survey, evaluate and wary (Perception.recon_rank()).
const PARENT := {&"drone": &"summon", &"evade": &"evadable", &"very_rare": &"epic", &"slash": &"physical", &"pierce": &"physical", &"blunt": &"physical", &"foundation": &"pillar", &"inquire": &"recon", &"survey": &"recon", &"evaluate": &"recon", &"wary": &"recon"}

# enchanted and honed: each gives rank +1 to the item or skill carrying it (Item.ranked(), Unit.rank()), and
# never both (mechanic.py check, Tests/items_test.gd). Only enchanted is what Pray, Smite and the rest ask
# about; honed is material perfection and triggers none of it.
const QUALITIES: Array[StringName] = [&"enchanted", &"honed"]


# Every tag's colour (mechanic.py tag --color; mechanic.py color retunes one): where its word is drawn
# (Glossary links, damage floaters, the hotbar stripe) and as trim on what carries it (Item.trim()). A
# child without its own takes its parent's (PARENT). One system: elements by convention, disciplines,
# resources and factions in the colours the UI already gives them, generic terms in their Glossary
# kind's colour (Glossary.KINDS). Read it with color(). Any key a rule asks about may join: a modifier
# symbol too.
const COLOR := {
	# elements and what blows are made of
	&"fire": Color("#f08a55"), &"water": Color("#68aee8"), &"earth": Color("#c49a66"), &"light": Color("#f2e39a"),
	&"dark": Color("#9d8fe0"), &"energy": Color("#6fd8e4"), &"love": Color("#ee95c0"), &"ice": Color("#a8e0f0"),
	&"wind": Color("#cfe8d8"), &"air": Color("#cfe8d8"), &"nature": Color("#7fb85a"), &"sound": Color("#4fc1b0"),
	&"sight": Color("#62b6e8"), &"star": Color("#bfe3ff"), &"astral": Color("#f0cf5a"), &"physical": Color("#d0d0d0"),
	&"bludgeon": Color("#d0d0d0"), &"elemental": Color("#e0b070"), &"energized": Color("#6fd8e4"),
	# disciplines (SkillTab.GENERAL) and resources (Reserves/)
	&"martial": Color("#d27a70"), &"specialist": Color("#82b86e"), &"magical": Color("#a98bdb"),
	&"stamina": Color("#cce04d"), &"channeled": Color("#a86bf2"), &"overcharge": Color("#6fd8e4"),
	&"siphon": Color("#8f9ef0"), &"drain": Color("#8fd0e8"),
	# the divine and the damned (SkillTab.GODS, CLASSES, Factions/)
	&"divine": Color("#e3c873"), &"holy": Color("#f5e6a8"), &"radiant": Color("#fff0a0"), &"sol": Color("#f08a55"),
	&"bless": Color("#f2d27a"), &"shrine": Color("#e3c873"), &"idealism": Color("#e8dcb0"), &"lawful": Color("#c8d4e8"),
	&"curse": Color("#9a4f8a"), &"malevolent": Color("#8a3a5a"), &"warlock": Color("#9a7bd1"), &"demon": Color("#d94073"),
	&"abyssal": Color("#6a2a5a"), &"shade": Color("#5a5a78"), &"siren": Color("#3fa8a0"), &"undine": Color("#68c8d8"),
	# what units are
	&"monster": Color("#a0705a"), &"beast": Color("#b08a5a"), &"construct": Color("#a7b1bd"), &"fish": Color("#7ab8c8"),
	&"boss": Color("#c04a6a"), &"aquatic": Color("#68aee8"), &"rotting": Color("#8a9a5a"), &"tall": Color("#b8c0cc"),
	# stats: Hue's (color() asks Hue.stat_color(), so Settings > Visual and Tuning/hue.tres win); kept here, the same, for the tools that read this table
	&"str": Color("#ff8a1f"), &"dex": Color("#f2d43a"), &"con": Color("#5fd068"), &"int": Color("#3fb8e8"),
	&"wis": Color("#6f7dff"), &"cha": Color("#d06be0"),
	# what a skill is for
	&"offensive": Color("#ff9e8a"), &"defensive": Color("#74b4e8"), &"supportive": Color("#8fdc8c"),
	&"beneficial": Color("#6fdc8c"), &"detrimental": Color("#ff6b5e"), &"damage": Color("#ff9e8a"),
	&"dangerous": Color("#e8665a"), &"environmental": Color("#b9cf8a"), &"unique": Color("#e8c547"),
	&"ambush": Color("#5b4a6e"), &"bracing": Color("#a7b1bd"), &"finesse": Color("#c9ced8"), &"dubious": Color("#b39ddb"),
	# materials, forms, weights, qualities (PLAIN: never trim)
	&"metal": Color("#a7b1bd"), &"iron": Color("#8a8f9c"), &"cloth": Color("#c8b89a"), &"padded": Color("#c8b89a"),
	&"mail": Color("#a7b1bd"), &"wood": Color("#a0784a"), &"stone": Color("#9a948a"), &"rock": Color("#8a847a"),
	&"glass": Color("#cfeaff"), &"gem": Color("#d06a9a"), &"blade": Color("#c9ced8"), &"book": Color("#b59a78"),
	&"potion": Color("#c8a0e0"), &"ring": Color("#e8c547"), &"shackles": Color("#8a8f9c"), &"treat": Color("#f0b0c8"),
	&"stew": Color("#c08a5a"), &"heavy": Color("#8a8f9c"), &"medium": Color("#a7b1bd"),
	&"enchanted": Color("#b49ae6"), &"honed": Color("#d6dbe4"),
	# ground (Glossary kind ground: #b9cf8a)
	&"grass": Color("#7d9a3c"), &"shrubbery": Color("#5f7d33"), &"bramble": Color("#6a7a3a"), &"leaves": Color("#a3842f"),
	&"moist": Color("#7ab8a0"), &"wet": Color("#68aee8"), &"shallow": Color("#8ac8e8"), &"flowing": Color("#68aee8"),
	&"rough": Color("#9a8a6a"), &"outdoors": Color("#b9cf8a"), &"pillar": Color("#cfd4dc"),
	&"burning": Color("#f08a55"), &"submerged": Color("#4f8fd0"), &"flood": Color("#68aee8"), &"drowning": Color("#4f8fd0"),
	&"trap": Color("#d9a05a"), &"sticky": Color("#b9cf8a"), &"disturbed_earth": Color("#8a6a45"), &"darkness": Color("#7b6fe0"),
	&"starpane": Color("#bfe3ff"), &"on_enter": Color("#b9cf8a"), &"layer": Color("#b9cf8a"), &"lets_through": Color("#b9cf8a"),
	&"obscuring": Color("#b9cf8a"), &"cover": Color("#7d9a3c"), &"brittle": Color("#cfeaff"), &"unstable": Color("#c9a66b"),
	&"flammable": Color("#f0a070"), &"windswept": Color("#cfe8d8"), &"repairing": Color("#ffe48a"), &"turn_end": Color("#b9cf8a"),
	# checks (Glossary kind check: #f0d48a); the difficulties run green to red
	&"attack": Color("#f0d48a"), &"critical": Color("#ffd75e"), &"glance": Color("#e6c98a"), &"advantage": Color("#9fe08a"), &"disadvantage": Color("#ff8a7a"),
	&"save": Color("#f0d48a"), &"contest": Color("#f0d48a"), &"check": Color("#f0d48a"), &"last_stand": Color("#f0d48a"),
	&"investigate": Color("#62b6e8"), &"defense": Color("#74b4e8"), &"mod": Color("#f0d48a"), &"evadable": Color("#f0d48a"),
	&"trivial": Color("#9fe08a"), &"easy": Color("#c6e07a"), &"approachable": Color("#e8d870"), &"standard": Color("#f0c060"),
	&"difficult": Color("#f0985a"), &"unfair": Color("#e8665a"), &"impossible": Color("#c04a6a"),
	&"intense": Color("#f0985a"), &"severe": Color("#e8665a"), &"taps": Color("#f0d48a"), &"execute": Color("#c8323c"),
	# damage (Glossary kind damage: #ff9e8a)
	&"true": Color("#f4f4f4"), &"unblockable": Color("#ff9e8a"),
	# conditions (Glossary kind condition: #d8a6e6)
	&"held": Color("#d8a6e6"), &"wound": Color("#d0605a"), &"enraptured": Color("#ee95c0"), &"suspicion": Color("#b07ae8"),
	&"pinged": Color("#62b6e8"), &"concealment": Color("#8a86b8"), &"disabled": Color("#9aa0ae"), &"exhaustion": Color("#c8a87a"),
	&"downed": Color("#ff6b5e"), &"blinded": Color("#e8d8a0"), &"soaked": Color("#68aee8"), &"asleep": Color("#9db4ff"),
	&"self_knowledge": Color("#d8a6e6"), &"aura": Color("#d8a6e6"), &"asphyxia": Color("#8fa3b8"), &"burning_slot": Color("#f08a55"),
	&"perfect": Color("#e8c547"), &"jammed": Color("#d8a6e6"), &"burnout": Color("#c0704a"), &"recovery_endurance": Color("#d8a6e6"),
	&"tapped": Color("#9aa0ae"), &"helpless": Color("#9aa0ae"), &"reduced": Color("#d8a6e6"),
	# whom a skill is used on (Glossary kind target: #c8d0dc; foe and ally as the HUD draws them)
	&"foe": Color("#ff6b5e"), &"ally": Color("#6fdc8c"), &"ally_or_foe": Color("#c8d0dc"), &"self": Color("#c8d0dc"),
	&"tile": Color("#c8d0dc"), &"area": Color("#c8d0dc"), &"nearest": Color("#c8d0dc"), &"range": Color("#c8d0dc"),
	&"rho_up": Color("#e0a040"),
	&"rho_down": Color("#f0d890"),
	&"sigma_down": Color("#c060d0"),
	&"sigma_up": Color("#e0b0f0"),
	&"lambda_up": Color("#4080d0"),
	&"lambda_down": Color("#a0c8f0"),
	&"sigil": Color("#c9b48a"),
	&"insignia": Color("#c9b48a"),
	&"crest": Color("#c9b48a"),
	&"badge": Color("#c9b48a"),
	&"reaction": Color("#e0a75e"),
	&"rear": Color("#8a5a7e"),
	&"flank": Color("#7e6a9a"),
	&"shove": Color("#9a7b4f"),
	&"fear": Color("#6b5b95"),
	&"entrance": Color("#b565a7"),
	&"dissonance": Color("#c9a0dc"),
	&"undead": Color("#9aa98a"),
	&"trait": Color("#d6c8a0"),
	&"equipment": Color("#a7a79a"),

	&"summon": Color("#8fb0c8"),
	&"cc": Color("#a5a1c9"),
	&"strike": Color("#c9915a"),
	&"friction": Color("#9a8f84"),
	&"beta_up": Color("#b8a9e8"),
	&"beta_down": Color("#b8a9e8"),
	&"cohen_up": Color("#a9d8e8"),
	&"cohen_down": Color("#a9d8e8"),
	&"rare": Color("#5aa0e8"),
	&"epic": Color("#b06ae0"),
	&"legendary": Color("#f0a030"),
	&"mythic": Color("#e05a5a"),
	&"impact": Color("#f2a56b"),
	&"first_chair": Color("#e8c547"),
	&"survey": Color("#b9cf8a"),
	&"evaluate": Color("#9fd6c8"),
	&"inquire": Color("#e8c547"),
	&"flight": Color("#b8d8f0"),
	&"disturbed": Color("#b58fd6"),
	&"void": Color("#2a1a5e"),
	&"generator": Color("#ff9a2e"),
	&"generalist": Color("#9fb08a"),
	&"jack": Color("#c9a66b"),
	&"floating": Color("#cfe4fa"),
	&"jump": Color("#e0c890"),
	&"signal": Color("#ffe48a"),
	&"power": Color("#f2a93b"),
	&"mana": Color("#4080f2"),
	&"starpower": Color("#26b89a"),

	&"portal": Color("#7fd4e8"),
	&"debt": Color("#c0504d"),
	&"exhausting": Color("#c47a3a"),
	&"assault": Color("#c8503c"),
	&"directional": Color("#8a6f4e"),

	&"disarmed": Color("#b08a5a"),
	&"wary": Color("#e8d26a"),
	&"lancin": Color("#2e5cd6"),
	&"nemes": Color("#b0303a"),
	&"blurry": Color("#9aa7c7"),
	&"subtle": Color("#8a8f9a"),
	&"fitness": Color("#e0a35a"),
	&"mindfulness": Color("#8fb8e0"),
	&"bodymind": Color("#c8c8d8"),
	&"bst": Color("#b0b0c0"),
	&"endurance": Color("#d9935e"),
	&"vibe": Color("#d6a8d0"),
	&"memories": Color("#b48ad0"),
	&"brainfog": Color("#f2b6d0"),
	&"gaseous": Color("#b9b4c9"),
	&"hybrid": Color("#e0b870"),
	&"information": Color("#8fc7e8"),
	&"numbed": Color("#c9a0a0"),
	&"dex_dodge": Color("#7fd0a0"),
	&"rest_efficiency": Color("#8fd6a8"),
	&"short_memory": Color("#b48ad0"),
	&"long_memory": Color("#9a6cc0"),
	&"locale": Color("#a8c08a"),
	&"squad": Color("#d6b36a"),
	&"opportunistic": Color("#d0a05a"),
	&"surge": Color("#e8704a"),
	&"lurch": Color("#c8883a"),
	&"dark_form": Color("#7a62a0"),
	&"frail": Color("#c08aa0"),
	&"cost_efficiency": Color("#e8c547"),
	&"exhaust": Color("#d8905a"),
	&"boon": Color("#e8d890"),
	&"dex_lost": Color("#7fb4d8"),
	&"predator": Color("#b5532f"),
	&"brush": Color("#5f8a3a"),
	&"sting": Color("#8fc95a"),
	&"gravity": Color("#4a3a8e"),
	&"pit": Color("#3a2a70"),
	&"illusion": Color("#c58fd0"),
	&"rest": Color("#8aa7c7"),
	&"gossip": Color("#c79a8a"),
	&"judgement": Color("#8fc7e8"),
	&"sycophant": Color("#d09ab8"),
	&"weeds": Color("#7aa845"),
	&"foliage": Color("#4f8a3c"),

	&"defiant": Color("#c75a4a"),

	&"general": Color("#d4af37"),
	&"commander": Color("#c9a24a"),
	&"modest": Color("#9ab8d0"),
	&"insolent": Color("#d0a04a"),
	&"arrogant": Color("#c76a9a"),
	&"bleeding_heart": Color("#d05a6a"),
	&"cool": Color("#6ab0d0"),
	&"pious": Color("#e8d28a"),
	&"spiteful": Color("#9a5ab8"),
	&"fanatic": Color("#d8643a"),

	&"camp": Color("#c89a62"),
	&"lattice": Color("#9ad0e8"),
	&"perch": Color("#9bb0a0"),
	&"con_ap": Color("#f4eeb4"),
	&"dex_ap": Color("#9fd68a"),
	&"source_voidriders": Color("#a8a8b8"),
	&"source_witch_corp": Color("#a8a8b8"),
	&"source_hexbinder": Color("#a8a8b8"),
	&"source_olent_vanguard": Color("#a8a8b8"),
	&"source_reach_defenders": Color("#a8a8b8"),
	&"illusory": Color("#bfe3f5"),
	&"pro_social": Color("#7fd0a0"),
	&"anti_social": Color("#d0707f"),
	&"heroic": Color("#e0c060"),
	&"reactive": Color("#d09a5a"),
	&"golem": Color("#a89878"),
	&"scholar": Color("#8a6fb0"),
	&"shelf": Color("#8a5a2e"),
	&"statue": Color("#b8b8c0"),

	&"bond": Color("#e58fb0"),
	&"strategy": Color("#c9b8e8"),
	&"blitz": Color("#c9b8e8"),
	&"harass": Color("#c9b8e8"),
	&"haunt": Color("#c9b8e8"),
	&"heel": Color("#c9b8e8"),
	&"logistics": Color("#c9b8e8"),
	&"mission": Color("#c9b8e8"),
	&"muster": Color("#c9b8e8"),
	&"quash": Color("#c9b8e8"),
	&"release": Color("#c9b8e8"),
	&"roam": Color("#c9b8e8"),
	&"subjugate": Color("#c9b8e8"),
	&"survive": Color("#c9b8e8"),
	&"tactical": Color("#c9b8e8"),
	&"turtle": Color("#c9b8e8"),
	&"unleash": Color("#c9b8e8"),
	&"wrangle": Color("#c9b8e8"),

	&"stacking": Color("#b08a4a"),
	&"aficionado": Color("#8aa0d8"),
	&"tome": Color("#b58a5a"),
	&"evil": Color("#8a3f6e"),
	&"friendly_fire": Color("#d98a4a"),
	&"unease": Color("#9a7bb8"),
	&"panicked": Color("#9a7bb8"),
	&"planar": Color("#8a6fd8"),
	&"pack": Color("#8a7a5a"),
	&"trained": Color("#c8d4e8"),
	&"routine": Color("#8a9bb0"),
	&"core": Color("#c8b070"),
	&"psychopathic": Color("#b04a6a"),
	&"anxious": Color("#6a8fb0"),
	&"recon": Color("#a9c9a0"),

	&"place": Color("#8fbf7a"),
	&"force": Color("#c98a6a"),
	&"recon_rank": Color("#a9c9a0"),
	&"trickery_rank": Color("#c4a0a9"),
	&"dazed": Color("#9a8fb8"),

	&"glare": Color("#9a6fd0"),
	&"dampens": Color("#9a6fd0"),
	&"dread": Color("#6b3fa0"),
	&"complexity": Color("#8f7fd6"),
	&"guard": Color("#9fb4c8"),
	&"key": Color("#d4af37"),
	&"soulforge": Color("#9a9cff"),
	&"skillforge": Color("#ffa040"),
	&"worldforge": Color("#74c774"),
	&"journeyforge": Color("#74c0ff"),
	&"allforge": Color("#e88fd0"),
	&"stash": Color("#b59a78"),
	&"beard": Color("#a0764a"),
}
const NEUTRAL := Color("#c9ccd4")  # a word with no colour, nor a parent with one

# Words too plain to mark what carries them: materials, forms, weights, qualities, stats and generic
# categories. mark() passes over them, so a Metal Ring of fire is trimmed fire, and a plain one not at all.
const PLAIN: Array[StringName] = [&"metal", &"iron", &"cloth", &"padded", &"mail", &"wood", &"stone", &"rock", &"glass",
		&"gem", &"blade", &"book", &"potion", &"ring", &"shackles", &"treat", &"stew", &"heavy", &"medium", &"enchanted",
		&"honed", &"str", &"dex", &"con", &"int", &"wis", &"cha", &"offensive", &"defensive", &"supportive", &"beneficial",
		&"detrimental", &"damage", &"unique", &"finesse", &"bracing", &"tall", &"sigil", &"insignia", &"crest", &"badge", &"trait", &"strike", &"friction", &"beta_up", &"beta_down", &"cohen_up", &"cohen_down", &"rare", &"epic", &"very_rare", &"legendary", &"mythic"]
# Words too broad to say what a blow is made of: a damage floater (HUD) passes over them too.
const BROAD: Array[StringName] = [&"martial", &"magical", &"specialist", &"physical"]


# A tag's colour: a stat's from Hue (its short tag or full name: the one source of stat colours, the hexagon's, a reticle's, a
# summary's), else its own, else its parent's (a slash is physical's), else NEUTRAL.
static func color(word: StringName) -> Color:
	var st := Hue.stat_of(word)
	if st != &"":
		return Hue.stat_color(st)
	if word in COLOR:
		return COLOR[word]
	if word in PARENT and PARENT[word] in COLOR:
		return COLOR[PARENT[word]]
	return NEUTRAL


# Whether it has a colour, its own or its parent's (mechanic.py check asks the same of every tag).
static func coloured(word: StringName) -> bool:
	return word in COLOR or (word in PARENT and PARENT[word] in COLOR)


# The tag that marks what carries these: the first with a colour that isn't PLAIN (nor in skip, nor a
# child of something in skip). &"" if none. Item.trim(), the hotbar stripe, damage floaters.
static func mark(tags: Array, skip: Array = []) -> StringName:
	for t: StringName in tags:
		if coloured(t) and t not in PLAIN and t not in skip and PARENT.get(t, &"") not in skip:
			return t
	return &""


static func quality_rank(tags: Array[StringName]) -> int:
	return 1 if &"enchanted" in tags or &"honed" in tags else 0


static func exclusive(tags: Array[StringName]) -> bool:
	return not (&"enchanted" in tags and &"honed" in tags)


static func expand(tags: Array[StringName]) -> Array[StringName]:
	var out := tags.duplicate()
	for t in tags:
		if t in PARENT and PARENT[t] not in out:
			out.append(PARENT[t])
	return out
