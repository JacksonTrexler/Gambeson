class_name Emotes
extends RefCounted

# What an emote over a unit looks like (docs/plans/w28-emote-symbols.md; the user, F124: symbols, not words: ":)", ">:(", ":o",
# turned on their side where they read as a face; later short animations or icons for agitated, happy, relieved, startled,
# sleepy). One table, word -> look; Overlay.float_emote() draws it. The words stay what Perception.emote() and Bonds.emote()
# return, so a source never knows how it is drawn. Placeholders in the default font; to swap in art, add `icon` (a Texture2D
# path) or `anim` (a SpriteFrames path) to a row and teach Overlay.float_emote() to prefer it: nothing else changes.
# symbol: the text drawn. turn: degrees clockwise (90 puts a sideways face upright). col: its colour.
const LOOKS := {
	"mad": {symbol = ">:(", turn = 90, col = Color(0.95, 0.3, 0.25)},
	"frustrated": {symbol = ">:/", turn = 90, col = Color(0.95, 0.55, 0.25)},
	"upset": {symbol = ":o", turn = 90, col = Color(0.95, 0.75, 0.3)},
	"sick": {symbol = ":S", turn = 90, col = Color(0.55, 0.8, 0.35)},
	"cursed": {symbol = "x_x", turn = 0, col = Color(0.7, 0.4, 0.85)},
	"anxious": {symbol = "~", turn = 0, col = Color(0.75, 0.8, 0.95)},  # drawn as squiggles (Overlay.float_anxiety); the word is for a reader of emotes
	"friendly": {symbol = ":)", turn = 90, col = Color(0.5, 0.9, 0.5)},
	"loving": {symbol = "<3", turn = 0, col = Color(1.0, 0.45, 0.65)},
	"no": {symbol = "-_-", turn = 0, col = Color(0.8, 0.82, 0.88), shake = true},  # an order it won't take (Command.convince(); the user, 2026-12-28: "unit shakes their head and closes their eyes"): eyes shut, its head shaking
}
const FALLBACK := {symbol = "?", turn = 0, col = Color(0.8, 0.8, 0.8)}


# The look of `word` (an unknown word shows a "?").
static func look(word: String) -> Dictionary:
	return LOOKS.get(word, FALLBACK)


static func symbol(word: String) -> String:
	return look(word)["symbol"]
