extends Test

# Flat-file analytics (Scripts/Analytics.gd, Util/ANALYTICS.md): the AI-skill-use recorder counts what is held and cast, and costs nothing
# while off; the Python reader's layout check (Util/analytics.py) runs with the suite.


func test_off_costs_nothing() -> void:
	Analytics.rec = null
	var before := b.used.get_connections().size()
	Analytics.watch(b)
	Analytics.begin(v(1))
	Analytics.finish(v(1))
	ok(b.used.get_connections().size() == before and Analytics.rec == null, "off: no listener on the battle, nothing recorded")


func test_records_cast_and_idle_turns() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	Analytics.rec = Analytics.new()
	Analytics.watch(b)
	Analytics.begin(v(1))
	ok(b.cast(v(1), strike, v(3)), "Strike lands")
	Analytics.finish(v(1))
	Analytics.begin(v(1))  # a turn holding Strike and not casting it
	Analytics.finish(v(1))
	var r: Dictionary = Analytics.rec.rows.get("strike", {})
	ok(r.get("held") == 2 and r.get("cast") == 1 and r.get("idle") == 1 and r.get("units") == 1, "Strike: held 2 turns, cast 1, idle 1, one unit (%s)" % [r])
	var line: Dictionary = JSON.parse_string(Analytics.rec.flush(7).filter(func(s: String): return '"strike"' in s)[0])
	ok(line.keys().size() == 9 and line.table == "ai_skill_use" and line.seed == 7 and line.skill == "strike" and line.cast == 1, "flushed as one ai_skill_use line (%s)" % [line])
	ok(Analytics.rec.rows.is_empty(), "a flush starts the next seed clean")
	Analytics.rec = null


func test_wiring() -> void:
	tool_check("analytics")
