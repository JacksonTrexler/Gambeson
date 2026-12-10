class_name StrategyTuning
extends Resource

# The numbers generals and strategies run on (Generalship, Strategy; Tuning/strategy.tres: edit in the Inspector, F185). All guesses until
# tuned in play (the user, F188: "Army general election goes to most suitable leader ... these strategies apply a behavior to commanded
# units"; "units may need to calculate exposure of certain moves"). The strategies' own numbers are on their files (Strategies/*.tres).
@export_group("Suitability: who an army elects its general, a squad its leader")
@export var level_weight := 1.0  # per level (a unit's rank)
@export var charisma_weight := 2.0  # per point of its command charisma mod (Command.cha_of())
@export var leadership_weight := 1.0  # per point of its strategy and tactics stats (Strategist, Tactician, a Strategy Guide)
@export var tag_weights: Dictionary[StringName, float] = {&"general": 6.0, &"commander": 3.0, &"leader": 3.0}  # for each leadership tag it carries (Unit.has_tag())
@export_group("Orders")
@export_range(0.0, 2.0, 0.05) var general_weight := 0.5  # the share of a strategy's pull the general itself keeps (it leads from behind the line it commands)
@export_range(0.0, 2.0, 0.05) var report_weight := 1.0  # ...a leader's reports (and the leaders themselves)
@export_range(0.0, 4.0, 0.05) var switch := 0.4  # a general changes strategy only when another's fit beats the standing one's by this
@export_group("Choosing: how an AI general reads the field")
@export_range(0.0, 4.0, 0.05) var odds_weight := 1.0  # how much the odds (own strength to the foes it knows) count against what suits its army and its nature
@export_range(0.0, 4.0, 0.05) var suits_weight := 1.0  # ...and what suits (Strategy.suits: the share of its army of each kind, comp or temper)
@export_group("Exposure: what a tile's danger costs, in tiles of walking (Exposure)")
@export var count_tiles := 1.0  # per foe that could strike the tile
@export var damage_tiles := 4.0  # per full HP of the blows they would deal there
@export_group("Standing")
@export_range(0.0, 1.0, 0.01) var step := 0.05  # tiles of price a tile of walking: of equal tiles, the nearer
@export var mission_want := 8.0  # how much more a unit on a Mission wants its target (AI._hunted())
@export var react_want := 3.0  # ...a unit answering an intruder (Quash) the foes inside its radius
@export var roam_tiles := 12.0  # tiles from its post a roaming unit still wants to be further (Roam: it explores out to here)
@export var ray_tiles := 20  # how far along its direction a directional order sends its units (Unleash)

static var _current: StrategyTuning


static func current() -> StrategyTuning:
	if _current == null:
		_current = load("res://Tuning/strategy.tres")
	return _current
