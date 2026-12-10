class_name BuildChoice
extends RefCounted

# One thing a build screen offers (the class pick, a flex tree, a party member's class): the shared row any screen hands to MetaAdvice
# (docs/plans/w42-self-meta-screens.md). kind is the meta's row kind (&"role", &"unit", &"item") or &"tree", which has no row of its own and
# reads as its skills' rows together (skills).
var kind := &""
var id := &""  # the meta row's id (Stats.key_of), or the tree's name
var label := ""  # what the screen shows it as
var skills: Array = []  # a tree: the skills whose rows stand for it
var ref: Variant = null  # what the screen needs back: the Role, the SkillTab


static func of(k: StringName, i: StringName, text: String, what: Variant = null) -> BuildChoice:
	var c := BuildChoice.new()
	c.kind = k
	c.id = i
	c.label = text
	c.ref = what
	return c


static func role(r: Role) -> BuildChoice:
	return of(&"role", StringName(Stats.key_of(r)), r.name, r)


# A tree (SkillTab): its centre, core and every root's skills stand for it.
static func tree(t: SkillTab) -> BuildChoice:
	var c := of(&"tree", StringName(t.name), t.title(), t)
	if t.center:
		c.skills.append(t.center)
	c.skills.append_array(t.core.filter(func(s: Skill): return s != null))
	for r in t.roots:
		if r:
			c.skills.append_array(r.skills())
	return c
