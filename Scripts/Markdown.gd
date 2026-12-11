class_name Markdown

# A small Markdown to BBCode converter, for the Help pages (docs/help/*.md, shown by Guide in a RichTextLabel).
# Godot has no HTML or webview renderer, so the pages are plain Markdown in the repo: one source for the player's
# Help menu and for anyone reading the project's docs. Supported:
#   # / ## / ### headings; paragraphs (soft-wrapped lines join); "- " and "1. " lists; "> " quotes; ``` fences; "---"
#   **bold**, *italic*, `code`; [text](page.md) a page link, [text](term:save) a Glossary term, [text](https://...) the web
#   [color=#rrggbb]...[/color] passes through (a colour is the only BBCode a page may use); <!-- comments --> are dropped
# A "#fragment" on a page link is ignored (the page opens at its top). Link targets come out as "page:<id>", "term:<id>"
# or the URL itself - the `meta` of the label's meta_clicked.

const GOLD := "#e8c547"
const MUTED := "#9aa0ac"

static var _inline := RegEx.create_from_string("`([^`]+)`|\\[([^\\]]+)\\]\\(([^)\\s]+)\\)|(\\[/?color(?:=#[0-9a-fA-F]{3,8})?\\])|(\\[)")
static var _bold := RegEx.create_from_string("\\*\\*(.+?)\\*\\*")
static var _italic := RegEx.create_from_string("(?<![\\w*])\\*([^*\\s][^*]*?)\\*(?![\\w*])")
static var _link := RegEx.create_from_string("\\[[^\\]]+\\]\\(([^)\\s]+)\\)")
static var _comment := RegEx.create_from_string("(?s)<!--.*?-->")


# The page's BBCode.
static func to_bbcode(md: String) -> String:
	md = _comment.sub(md, "", true)
	var out: Array[String] = []
	var para: Array[String] = []
	var list: Array[String] = []
	var kind := ""  # "ul" / "ol" while a list is open
	var fence := false
	var code: Array[String] = []
	for raw in md.split("\n"):
		var line := raw.rstrip(" \t\r")
		if line.begins_with("```"):
			if fence:
				out.append("[code]%s[/code]" % "\n".join(code))
				code.clear()
			else:
				_flush(out, para, list, kind)
				kind = ""
			fence = not fence
			continue
		if fence:
			code.append(line.replace("[", "[lb]"))
			continue
		var t := line.strip_edges()
		var item := _item(t)
		if item[0] != kind:
			_flush(out, para, list, kind)
			kind = item[0] if item[0] != "" else ""
		if item[0] != "":
			list.append(inline(item[1]))
			continue
		if t == "":
			_flush(out, para, list, kind)
			continue
		if t.begins_with("#"):
			_flush(out, para, list, kind)
			var depth := t.length() - t.lstrip("#").length()
			out.append(_heading(depth, inline(t.substr(depth).strip_edges())))
		elif t == "---" or t == "***":
			_flush(out, para, list, kind)
			out.append("[hr]")
		elif t.begins_with(">"):
			_flush(out, para, list, kind)
			out.append("[indent][color=%s]%s[/color][/indent]" % [MUTED, inline(t.substr(1).strip_edges())])
		else:
			para.append(inline(t))
	_flush(out, para, list, kind)
	# a heading hugs its text; other blocks stand a blank line apart
	var text := ""
	for i in out.size():
		text += out[i]
		if i < out.size() - 1:
			text += "\n" if out[i].begins_with("[color=%s][b]" % GOLD) or out[i].begins_with("[color=#ffffff][b]") else "\n\n"
	return text


# Every link target in the page, as written ("play.md", "term:save", "https://...").
static func links(md: String) -> Array[String]:
	var out: Array[String] = []
	for m in _link.search_all(_comment.sub(md, "", true)):
		out.append(m.get_string(1))
	return out


# A link target as the label's meta: "page.md#x" -> "page:page"; others as written.
static func meta(target: String) -> String:
	if target.begins_with("http") or target.begins_with("term:"):
		return target
	var page := target.split("#")[0]
	return "page:" + page.trim_suffix(".md")


# A line of text: code, links, [color] and bold / italic; any other "[" is shown as itself.
static func inline(text: String) -> String:
	var out := ""
	var at := 0
	for m in _inline.search_all(text):
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		if m.get_string(1) != "":
			out += "[code]%s[/code]" % m.get_string(1).replace("[", "[lb]")
		elif m.get_string(3) != "":
			out += "[url=%s]%s[/url]" % [meta(m.get_string(3)), m.get_string(2).replace("[", "[lb]")]
		elif m.get_string(4) != "":
			out += m.get_string(4)
		else:
			out += "[lb]"
	out += text.substr(at)
	out = _bold.sub(out, "[b]$1[/b]", true)
	return _italic.sub(out, "[i]$1[/i]", true)


static func _heading(depth: int, text: String) -> String:
	match depth:
		1:
			return "[color=%s][b][font_size=9]%s[/font_size][/b][/color]" % [GOLD, text]
		2:
			return "[color=%s][b]%s[/b][/color]" % [GOLD, text]
	return "[color=#ffffff][b]%s[/b][/color]" % text


static func _item(t: String) -> Array:
	if t.begins_with("- ") or t.begins_with("* "):
		return ["ul", t.substr(2)]
	var m := RegEx.create_from_string("^\\d+[.)] (.*)$").search(t)
	return ["ol", m.get_string(1)] if m else ["", t]


static func _flush(out: Array[String], para: Array[String], list: Array[String], kind: String) -> void:
	if not para.is_empty():
		out.append(" ".join(para))
		para.clear()
	if not list.is_empty():
		out.append(("[ol type=1]%s[/ol]" if kind == "ol" else "[ul]%s[/ul]") % "\n".join(list))
		list.clear()
