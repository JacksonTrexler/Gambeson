class_name Mystery
extends Resource

# A piece of an item's concealed information (F243, Identify: "unravel mysteries and concealed information on an item, up to rank level mysteries of
# rank quantity"): `text` is what it says once unravelled, `level` how deep it lies (a rank-r Identify unravels those of level r or less). Items hold
# them in Item.mysteries; which are unravelled is the item's own (Item.unravelled), so a shared .tres stays as authored.

@export_multiline var text := ""
@export var level := 1
