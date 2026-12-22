extends Behaviour

# Spike: a heavy, deliberate blow. The foe adds the AP it left unspent as its side's last turn ended
# (Unit.unspent) to its Defense against it; landing, it deals + rank damage.


func guard(c: Cast) -> int:
	return floori(c.target.unspent) if c.foe else 0


func bonus(c: Cast) -> int:
	return c.impact_rank() if c.foe else 0


# Its terms: + rank damage; the foe's unspent AP on its Defense is a major penalty.
func terms(t: SkillTerms) -> void:
	t.damage_per_rank = 1.0
	t.add(&"rank_impact", "damage")
	t.penalty = &"major"



func describe_as(c: Cast) -> String:
	return "The foe adds the AP it left unspent last turn to its Defense against it. A hit deals {r:%d} more damage" % c.impact_rank()


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("punishing unspent AP")
