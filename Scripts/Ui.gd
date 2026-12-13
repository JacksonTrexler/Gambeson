class_name Ui
extends RefCounted

# The UI's shared look, one place: colours that scripts alias (`const GOLD := Ui.GOLD`) rather than each
# restating the hex, so a re-tint is one edit, and the one Theme every screen draws with (theme()).
# Scenes/UI/theme.tres holds the same colours as theme values (its gold is the hover border, its muted the
# Muted variation): keep them in step.

const THEME := "res://Scenes/UI/theme.tres"
const GOLD := Color("#e8c547")  # the accent: selection, the player's turn, badges, costs
const MUTED := Color("#9aa0ae")  # secondary text
const FOE := Color("#ff6b5e")
const FRIEND := Color("#6fdc8c")
const MOVE := Color("#7cc4ff")  # movement and AP blue
const INK := Color("#1d1a12")  # dark text on a gold or light ground
const BACKDROP := Color(0.12, 0.13, 0.16)  # the menu screens' ground
const PANEL := Color(0.075, 0.082, 0.106)  # a panel's fill (the theme's Panel)

# The font size scale, in design pixels (480x270, x2 at 720p: nothing under SMALL reads). The theme's sizes are these (Chip, Muted and Small SMALL, the
# default BODY, Title TITLE, Display DISPLAY); a size a node must set itself (a label in the world, a number on a card) takes one of them, never a bare literal.
const SIZE_SMALL := 6
const SIZE_BODY := 7
const SIZE_TITLE := 8
const SIZE_HEADING := 10
const SIZE_LARGE := 12
const SIZE_DISPLAY := 14


# The shared Theme: a screen sets `theme = Ui.theme()` (a scene can instance Scenes/UI/theme.tres directly).
static func theme() -> Theme:
	return load(THEME)
