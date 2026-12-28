class_name Guide

# How the game is played, a page at a time (the Help menu). The pages are Markdown files in docs/help/ - one
# source, read in game (Markdown turns them into BBCode) and by anyone working on the project. index.md lists
# them, in menu order: "- [Title](id.md)". Panels link to their page with an "i" in a corner (GuideLink); a term
# clicked in a description opens the page defining it. A page whose file holds "<!-- glossary: check damage -->"
# is generated instead: every Glossary term of those kinds (Checks, Conditions, Ground, Terms).
# In a page: {action} reads as the key that action is bound to now, {tempers} as the list of tempers.

const DIR := "res://docs/help/"
const INDEX := &"index"


static func source(id: StringName) -> String:
	var f := FileAccess.open("%s%s.md" % [DIR, id], FileAccess.READ)
	return f.get_as_text() if f else ""


# The page ids, in menu order: the contents first, then each page it lists.
static func ids() -> Array:
	var out: Array = [INDEX]
	for target in Markdown.links(source(INDEX)):
		if target.ends_with(".md"):
			out.append(StringName(target.get_basename()))
	return out


static func has(id: StringName) -> bool:
	return id in ids()


# A page's title: its first "# " line.
static func title(id: StringName) -> String:
	for line in source(id).split("\n"):
		if line.begins_with("# "):
			return line.substr(2).strip_edges()
	return ""


# A page's text as BBCode: its own, or its Glossary terms, each a paragraph.
static func text(id: StringName) -> String:
	var md := source(id)
	if md == "":
		return ""
	if not kinds(id).is_empty():
		var paras: Array = terms(id).map(func(t: StringName) -> String:
			return "[color=#%s]%s[/color]  %s" % [Glossary.colour(t).to_html(false), Glossary.name_of(t), Glossary.rich(Glossary.define(t))])
		for e in extras(id):
			paras.append("[color=#%s]%s[/color]  %s" % [Glossary.KINDS[&"ground"].to_html(false), e[0], Glossary.rich(e[2])])
		return "\n\n".join(paras)
	var body := "\n".join(Array(md.split("\n")).filter(func(l: String) -> bool: return not l.begins_with("# ")))  # the title is the menu's
	return keys(Markdown.to_bbcode(body)).replace("{tempers}", ", ".join(Bio.BEHAVIOURS.map(func(t: StringName) -> String: return "%s (%s)" % [t, Bio.TEMPERS[t]])))


# `{action}` in a page's text, spelled as the key that action is bound to now (hurry, party, hold, end_turn...), or the pad's button
# while the last input was a pad's; `{key:action}` and `{pad:action}` are always the key and always the button (the Controls page).
static func keys(text: String) -> String:
	for a in KeyBinds.actions():
		text = text.replace("{key:%s}" % a, KeyBinds.key_of(a)).replace("{pad:%s}" % a, Pad.glyph(a) if Pad.glyph(a) != "" else "-").replace("{%s}" % a, Pad.key(a))
	return text


# The Glossary kinds a generated page lists (none: a page of its own).
static func kinds(id: StringName) -> Array:
	var m := RegEx.create_from_string("<!--\\s*glossary:([^>]*?)-->").search(source(id))
	if not m:
		return []
	return Array(m.get_string(1).split(" ", false))


# What a generated page lists besides Glossary terms: [name, kind, Glossary markup] each (the Ground page, marked "<!-- tiles -->": TileHelp).
static func extras(id: StringName) -> Array:
	return TileHelp.entries() if "<!-- tiles -->" in source(id) else []


# The terms a Glossary page lists, in order.
static func terms(id: StringName) -> Array:
	var k := kinds(id)
	return Glossary.TERMS.keys().filter(func(t: StringName) -> bool: return Glossary.TERMS[t][1] in k)


# The links in a page's BBCode, in reading order, for a pad to step through (a label has no way to): [{meta, from, to}], the span of each [url=...]...[/url]
# (the meta as the label's meta_clicked gives it: "page:id", "term:id", a web address) and `para`, the paragraph it sits in (scroll_to_paragraph()).
static func links(bbcode: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var open := RegEx.create_from_string("\\[url=([^\\]]*)\\]")
	for m in open.search_all(bbcode):
		var end := bbcode.find("[/url]", m.get_end())
		if end >= 0:
			out.append({meta = m.get_string(1), from = m.get_start(), to = end + 6, para = bbcode.count("\n", 0, m.get_start())})
	return out


# The BBCode with link i of links() marked (a tinted ground behind it); unchanged for none.
static func marked(bbcode: String, i: int, color: Color) -> String:
	var all := links(bbcode)
	if i < 0 or i >= all.size():
		return bbcode
	var l: Dictionary = all[i]
	return "%s[bgcolor=#%s]%s[/bgcolor]%s" % [bbcode.substr(0, l.from), color.to_html(true), bbcode.substr(l.from, l.to - l.from), bbcode.substr(l.to)]


# A link target in a page resolves: a page in the index, a Glossary term, or the web.
static func resolves(target: String) -> bool:
	if target.begins_with("http"):
		return true
	if target.begins_with("term:"):
		return StringName(target.trim_prefix("term:")) in Glossary.TERMS
	return has(StringName(target.split("#")[0].trim_suffix(".md")))
