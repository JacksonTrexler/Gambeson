extends Test

# Unit animation states (Unit.ANIMS, animate(); frames from Util/anim.py, requirements.md "Animation"):
# a state plays its animation, else waiting, else default (a lone base image); a one-shot comes back
# to waiting. Its pace (anim_pace(), moods()): wounded and slowed play slower, hasted and frightened faster.


func frames(names: Array) -> SpriteFrames:
	var f := SpriteFrames.new()
	var tex: Texture2D = v(1).sprite.sprite_frames.get_frame_texture(&"default", 0)
	for n: StringName in names:
		if n != &"default":
			f.add_animation(n)
		f.set_animation_loop(n, n in [&"default", &"waiting"])
		f.add_frame(n, tex)
	return f


func test_state_picks_animation() -> void:
	villagers_only()
	var u := soak(v(1))
	var was := u.sprite.sprite_frames
	var lone := frames([&"default"])
	u.sprite.sprite_frames = lone
	ok(u.animate(&"attacking") == &"default" and u.animate() == &"default", "a lone base image plays for every state")
	u.sprite.sprite_frames = frames([&"default", &"waiting", &"attacking", &"hit"])
	ok(u.animate(&"investigating") == &"waiting", "a state its frames lack: it waits")
	ok(u.animate(&"attacking") == &"attacking", "attacking plays its own")
	u.hit(3.0, [])
	ok(u.sprite.animation == &"hit", "a blow that lands plays hit")
	u.sprite.animation_finished.emit()
	ok(u.sprite.animation == &"waiting", "a one-shot over: back to waiting")
	v(3).learned.append(slot(strike)); v(3).sync_bar()
	stage(nemes, {u: Vector2i(4, 3), v(3): Vector2i(5, 3)})
	ok(b.cast(v(3), strike, u) and u.sprite.animation in [&"hit", &"waiting"], "cast on: it reels or waits")
	v(3).sprite.sprite_frames = u.sprite.sprite_frames
	v(3).refresh()
	ok(b.cast(v(3), strike, u) and v(3).sprite.animation == &"attacking", "a cast: the caster strikes")
	u.sprite.sprite_frames = was
	v(3).sprite.sprite_frames = was


func test_pace_from_moods() -> void:
	villagers_only()
	var u := soak(v(2), 20)
	u.timed.clear()
	ok(u.moods().is_empty() and is_equal_approx(u.anim_pace(), 1.0), "fresh: plain pace")
	u.hp = 9
	ok(u.moods() == [&"wounded"] and u.anim_pace() < 1.0, "under half its HP: wounded, slower")
	u.hp = 20
	u.afflict(effect("movement", -2), 3)
	ok(u.moods() == [&"slowed"] and u.anim_pace() < 1.0, "a status lowering movement: slowed, slower")
	u.timed.clear()
	u.afflict(Unit.HASTE, 3)
	ok(u.moods() == [&"hasted"] and u.anim_pace() > 1.0, "Haste: hasted, faster")
	u.afflict(effect("fear", 1), 1)
	ok(&"frightened" in u.moods() and u.anim_pace() > AnimTuning.current().pace[&"hasted"], "frightened on top: faster still")
	u.animate()
	ok(is_equal_approx(u.sprite.speed_scale, u.anim_pace()), "the sprite plays at its pace")
	u.timed.clear()


# The animation manager (DollLook.state, resolve; anims.json fallbacks): every state and action a unit can be asked to play resolves to one
# its frames have, through the declared chain (a UV figure's roar casts; posed art's walk waits), and frames with none leave it be.
func test_manager_falls_back() -> void:
	villagers_only()
	var u := soak(v(1))
	var was := u.sprite.sprite_frames
	var asks: Array = PartData.unit_states().keys() + PartData.table("anims").get("fallbacks", {}).keys() + ["no_such_dance"]
	u.sprite.sprite_frames = frames([&"default", &"waiting", &"attacking"])
	ok(asks.all(func(s: String) -> bool: return u.sprite.sprite_frames.has_animation(u.animate(StringName(s)))), "posed art: every ask plays one it has")
	ok(u.animate(&"walk") == &"waiting" and u.animate(&"no_such_dance") == &"attacking", "walk waits, an unknown action strikes")
	var none := SpriteFrames.new()
	none.remove_animation(&"default")
	u.sprite.sprite_frames = none
	ok(DollLook.resolve(none, &"walk") == &"" and asks.all(func(s: String) -> bool: return u.animate(StringName(s)) == u.sprite.animation), "no frames at all: nothing plays, nothing errors")
	u.doll = load("res://Dolls/uv_journeyer.tres")
	u._show_look()
	ok(u.animate(&"roar") == &"cast" and u.animate(&"walk") == &"walk" and u.animate(&"investigating") == &"investigating", "a UV figure: roar falls back to cast; walk and investigating are its own")
	u.afflict(effect("movement", -1), 2)
	ok(u.animate() == &"waiting", "a mild status: it waits")
	u.afflict(load("res://Effects/stunned.tres"), 2)
	ok(u.animate() == &"dazed", "waiting under a potent stun (helpless): dazed")
	u.timed.clear()
	u.doll = null
	u.sprite.sprite_frames = was
	u.animate()


# Combat styles (anims.json uv.styles, uv.attacks; weapons.json style, attacks): a weapon class picks its style and its family's attacks, so a
# dagger stabs in the light style, a sword slashes and an axe chops (flourished) in the medium; a class without a style falls back to the
# plain strike; agile is the light style with any weapon; and a name a figure lacks resolves through its stem.
func test_style_lookup() -> void:
	var uv: Dictionary = PartData.table("anims")["uv"]
	var dagger := UvDoll.tables(&"dagger")
	var blade := UvDoll.tables(&"blade")
	var axe := UvDoll.tables(&"axe")
	ok(dagger["attacking"]["frames"] == uv["styles"]["light"]["thrust"]["frames"], "a dagger's attack is the light thrust (stab)")
	ok(blade["attacking"]["frames"] == uv["styles"]["medium"]["slash"]["frames"], "a sword's attack is the medium slash")
	ok(blade["agile"]["frames"] == uv["styles"]["light"]["slash"]["frames"], "agile: the sword's slash in the light style")
	var chop: Array = axe["heavy"]["frames"]
	ok(chop.size() > 4 and chop[0] == uv["styles"]["medium"]["slam"]["frames"][0] and chop.any(func(f: Dictionary) -> bool: return f.get("gleam", false)), "an axe's heavy is the slam, flourished (chop)")
	ok(UvDoll.tables(&"no_such_class")["attacking"] == uv["animations"]["attack"], "a class with no style: the plain strike")
	var f := SpriteFrames.new()
	f.add_animation(&"attacking")
	ok(DollLook.resolve(f, &"light.thrust") == &"attacking" and DollLook.resolve(f, &"heavy!") == &"attacking", "posed art without the styles strikes")


# The flourish (anims.json flourish): an attack plays flourished on a critical or an unlikely hit, not on a likely one. Battle notes each
# hit's outcome and chance as it rolls (roll_attack) and passes them with the action (Unit.animate), so the sprite never reads Battle.
func test_flourish_trigger() -> void:
	ok(DollLook.flourish({"crit": true}) and DollLook.flourish({"chance": 0.1}), "a critical, or a hit at 10%: flourished")
	ok(not DollLook.flourish({"crit": false, "chance": 0.9}) and not DollLook.flourish({}), "a likely hit, or nothing passed: plain")
	villagers_only()
	var u := soak(v(1))
	var t := soak(v(2))
	stage(nemes, {u: Vector2i(4, 3), t: Vector2i(5, 3)})
	var hit: Check.Roll = null
	for i in 400:
		hit = b.roll_attack(u, t, Check.attack(-30, 10))  # only a natural 20 lands: 5%, and a critical
		if hit.hit:
			break
	var f: Dictionary = b._flair.get(u, {})
	ok(hit.hit and f.get("crit", false) == hit.crit and is_equal_approx(f.get("chance", 1.0), 0.05), "Battle notes the hit's crit and chance: %s" % [f])
	var was := u.sprite.sprite_frames
	u.doll = load("res://Dolls/uv_duelist.tres")
	u._show_look()
	ok(u.animate(&"attacking", f) == &"attacking!", "passed with the action, the unlikely hit plays flourished")
	ok(u.animate(&"attacking", {"chance": 0.8}) == &"attacking", "a likely hit plays plain")
	b._flair.clear()
	u.doll = null
	u.sprite.sprite_frames = was
	u.animate()


# Downed versus dead (anims.json uv.downed): Downed plays its pose once, then holds the last frame in a slow loop; falling for good plays the
# same collapse further and ends, eyes closed. A drawn pose kneels: the old sideways tilt is for figures without one.
func test_downed_vs_dead() -> void:
	villagers_only()
	var u := soak(v(1))
	var was := u.sprite.sprite_frames
	u.doll = load("res://Dolls/uv_duelist.tres")
	u._show_look()
	var fr := u.sprite.sprite_frames
	u.dbno = Downed.State.new()
	u._lie()
	ok(u.sprite.animation == &"downed.sword" and is_zero_approx(u.sprite.rotation), "a sword figure Downed kneels on its sword, untilted: %s" % u.sprite.animation)
	var n := fr.get_frame_count(&"downed.sword")
	u.sprite.frame = n - 1
	u.sprite.animation_finished.emit()
	ok(u.sprite.animation == &"downed.sword.idle" and fr.get_animation_loop(&"downed.sword.idle")
		and fr.get_frame_texture(&"downed.sword.idle", 0) == fr.get_frame_texture(&"downed.sword", n - 1), "then holds its last frame in a slow loop")
	u.sprite.animation_finished.emit()
	ok(u.sprite.animation == &"downed.sword.idle", "...and stays there")
	ok(not fr.get_animation_loop(&"defeated.sword") and fr.get_frame_count(&"defeated.sword") > n, "dead: the collapse goes further and ends")
	ok(UvDoll.tables(&"blade")["defeated.sword"]["frames"][-1].get("eyes") == "closed", "...its eyes closed last")
	u.dbno = null
	u._lie()
	u.doll = null
	u.sprite.sprite_frames = was
	u.animate()
