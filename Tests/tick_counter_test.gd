extends Test

# TickCounter (Scripts/TickCounter.gd): a change ticks (the old number drops and fades, the new fades in), a run of rapid changes
# stacks its ghosts and clears them as they finish, a count first shown or reset is shown without a tick.


func test_tick() -> void:
	var c := TickCounter.new()
	tree.root.add_child(c)
	c.set_value(3, false)
	ok(not c.ticking() and c.text_for(3) == "3" and c.text_for(12) == "9+" and c.text_for(0) == "", "a count first shown just shows (9+ from ten, nothing at 0 for a badge)")
	c.value = 2
	c.value = 1
	c.value = 0
	ok(c._ghosts.size() == 3 and c._ghosts[0].text == "3" and c._ghosts[2].text == "1" and c.ticking(), "three uses in rapid sequence: three numbers on their way out")
	c.advance(HudTuning.current().tick_out * 0.5)
	ok(c._ghosts.size() == 3 and c._ghosts[0].age > 0.4 and c._ghosts[0].age < 0.6, "mid-tick they are still dropping")
	c.advance(HudTuning.current().tick_out + HudTuning.current().tick_in)
	ok(not c.ticking() and c._ghosts.is_empty(), "then they are gone and it rests")
	c.hide_zero = false
	c.set_value(5, false)
	c.value = 4
	c.set_value(1, false)
	ok(not c.ticking() and c.text_for(0) == "0", "a reset shows without a tick, and a counter that keeps its zero shows it")
	c.free()
