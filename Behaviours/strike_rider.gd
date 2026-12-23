extends Behaviour

# A Strike upgrade (Brutal Strike, Brutal Mastery, Strike Out, Striking Features, Record Striker, Decisive Strike and Mastery,
# Strike!, Elemental Mastery): what it adds to how its holder's chain skill hits (riding(): Behaviour.StrikeRider, read by
# chain.gd chain_hits()). The numbers are a rank's, at rank impact through its holder's modifiers; the switches are on or off.

@export var single := false  # one attack only (Brutal Strike)
@export var steady := 0.0  # a rank: its first this hits take no penalty, and a miss among them doesn't end it (Strike Out)
@export var featured := 0.0  # a rank: its first this hits add cha mod, up to this (Striking Features)
@export var recording := 0.0  # a rank: its first this hits try to curse the target's leftmost skill (Record Striker)
@export var decisive := false  # after a critical the rest land; damage by the higher of dex and str mod (Decisive Strike)
@export var brutal := 0.0  # a rank: its first hit adds its weapon's rank + this (Brutal Strike, Brutal Mastery)
@export var elemental := false  # it carries its element; its first hit adds its highest mental mod (Elemental Mastery)
@export var restrike := 0.0  # a rank: landing 12 hits in one use, it strikes again with this - 1 more (Strike!)


func riding(holder: Unit, rank: int, sr: StrikeRider) -> void:
	var r := holder_rank(holder, rank)
	sr.single = sr.single or single
	sr.steady += steady * r
	sr.featured += featured * r
	sr.recording += recording * r
	sr.decisive = sr.decisive or decisive
	sr.brutal += brutal * r
	sr.elemental = sr.elemental or elemental
	sr.restrike += restrike * r


func describe_as(c: Cast) -> String:
	var r := c.impact_rank()
	var lines: PackedStringArray = []
	if decisive:
		lines.append("Decisive: after a critical, the rest of Strike's hits land; damage by the higher of dex and str mod")
	if single:
		lines.append("Single: Strike is a single attack")
	if brutal:
		lines.append("Brutal: Strike's first hit adds its weapon's rank + %s" % Skill.num(brutal * r))
	if steady:
		lines.append("Steady: Strike's first %s hits take no penalty, and a miss among them doesn't end it" % Skill.num(steady * r))
	if featured:
		lines.append("Featured: Strike's first %s hits add cha mod, up to %s" % [Skill.num(featured * r), Skill.num(featured * r)])
	if recording:
		lines.append("Recording: Strike's first %s hits try to curse the target's leftmost skill a rank down (its wis against your highest mental mod)" % Skill.num(recording * r))
	if restrike:
		var x := restrike * r
		lines.append("Restrike: landing 12 Strike hits in one use strikes again at once%s, up to three times; 36 in a row is a Perfect: %d HP healed" % [", with %s more" % Skill.num(x - 1.0) if x > 1.0 else "", Battle.PERFECT_HEAL])
	if elemental:
		lines.append("Elemental: Strike carries your element; its first hit adds your highest mental mod")
	return "\n".join(lines) if not lines.is_empty() else "Upgrades Strike (none set)"


func terms(t: SkillTerms) -> void:
	if steady or featured or recording or brutal or restrike:
		t.add(&"rank_impact", "effects")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("upgrading Strike")


func impact() -> StringName:
	return &""  # priced as the Effect stats it was (no rider impact)
