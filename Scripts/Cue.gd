class_name Cue
extends Resource

# A moment's feedback (Cues/<name>.tres, fired by name: Feedback.fire(&"<name>", ctx)): the parts that play together when it happens -
# a sound, a buzz, later a flash or a shake - each a CueComponent with its own gate.

@export var components: Array[CueComponent] = []


func fire(hub: Feedback, ctx: Dictionary, now: float) -> void:
	for c in components:
		if c and c.open(ctx):
			c.play(hub, ctx, now)
