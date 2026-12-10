class_name SpriteFXGroup
extends SpriteFXEffect

# Other effects composed: one after another, or all at once (`parallel`). Groups hold groups, so a supernova is a swirl and a
# collapse together, then a flash. Its own `duration` is ignored: it lasts as long as its members.

@export var effects: Array[SpriteFXEffect] = []
@export var parallel := false


func total() -> float:
	var t := 0.0
	for e in effects:
		t = maxf(t, e.total()) if parallel else t + e.total()
	return delay + t


func _run(target: CanvasItem) -> Tween:
	var tw := target.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	for e in effects:
		if e == null:
			continue
		tw.tween_callback(e.play.bind(target))
		if not parallel:
			tw.tween_interval(e.total())
	if parallel:
		tw.tween_interval(total() - delay)
	return tw
