class_name HueLayer
extends Resource

# One state's change to a colour (Hue.paint()): a boost, a curse, whatever comes next. HueTuning lists them in the order they apply, so a
# colour that is both boosted and cursed takes both, the later on top of the earlier. A new state is a new entry in Tuning/hue.tres, no code.
# *The numbers are first guesses (the user asked that boosted stats pulse and that a boosted or cursed skill adapt; how far each one shifts
# a colour is a tuning call).*

@export var state := &""  # the state it answers to (Hue.BOOSTED, Hue.CURSED, ...)
@export_range(0.0, 2.0, 0.05) var saturation := 1.0  # times the colour's saturation
@export_range(0.0, 2.0, 0.05) var value := 1.0  # times its brightness
@export var mix := Color(1, 1, 1, 0)  # laid over it, by this colour's alpha
@export_range(0.0, 1.0, 0.05) var pulse := 0.0  # how far it swings toward white and back while it lasts (0: steady)
@export_range(0.1, 4.0, 0.1) var pulse_hz := 1.0  # swings a second
