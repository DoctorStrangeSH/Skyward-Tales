extends SceneTree

## Exercise the same motion controller as the renderer, with deterministic
## clocks and without input, a mouse or a particular monitor refresh rate.
const Rig := preload("res://scripts/hero_motion.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("HERO MOTION FAILED: " + reason)
	quit(1)

func _run() -> void:
	# Two characters covering equal distances must land on the same foot.
	var jog := Rig.new()
	var sprint := Rig.new()
	for i in 60:
		jog.advance(1.0 / 60, Vector2.RIGHT, 82.0, false)
		sprint.advance(1.0 / 120, Vector2.RIGHT, 164.0, false)
	if not is_equal_approx(jog.gait, sprint.gait):
		return _fail("stride rate depends on refresh rate")
	jog.advance(1.0 / 60, Vector2.LEFT, 82.0, false)
	if jog.row == 6 or jog.gait == 0.0:
		return _fail("a reversal skipped its intermediate direction or reset the stride")
	for i in 10:
		jog.advance(1.0 / 60, Vector2.LEFT, 82.0, true)
	if jog.row != 6 or jog.guard < 0.9:
		return _fail("turn and guard")
	for gender in ["m", "f"]:
		var hero := DirectionalSprite.new()
		root.add_child(hero)
		hero.configure_chibi("hero_" + gender)
		for calling in ["blade", "ranger", "mystic"]:
			hero.set_calling(calling)
			var rig := hero.attire.rig
			hero.set_direction_vector(Vector2.RIGHT)
			hero._process(0.20)
			hero.play_named("charge", 30.0, 0.55)
			hero._process(0.275)
			if not is_equal_approx(rig.charge, 0.5):
				return _fail("charge must track aim time, not the 30 s safety timeout")
			if calling == "ranger" and not is_equal_approx(hero.attire._bow_pull, 0.5):
				return _fail("the bowstring does not follow the hand")
			hero.play_named("cast", 0.32)
			hero._process(0.04)
			if rig.cast < 0.95 or rig.recoil <= 0.0:
				return _fail("casting recoil")
			hero._process(0.29)
			for duration in [0.08, 0.13]:
				hero.play_named("slash1", 0.28, duration)
				hero._process(duration)
				if rig.attack < 0.99 or absf(rig.sweep) > 0.06:
					return _fail("the blade missed the combat wind-up")
			hero.play_named("spin", 0.42, 0.10)
			var angles := {}
			for frame in 32:
				hero._process(0.42 / 32.0)
				angles[rig.row] = true
			if angles.size() != 8:
				return _fail("the spin skipped a facing")
			hero.play_named("roll", 0.2)
			hero._process(0.1)
			if rig.tuck < 0.95 or absf(rig.body.get_rotation()) < 2.8:
				return _fail("midair tuck")
			hero._process(0.11)
			if not rig.action.is_empty() or absf(rig.body.get_rotation()) > 0.08:
				return _fail("a slow render frame left the actor inverted")
		hero.play_named("charge", 30.0)
		hero.configure_chibi("hero_" + gender)
		if not hero.attire.rig.action.is_empty():
			return _fail("wardrobe changes must drop interrupted poses")
		hero.free()
	print("HERO MOTION OK: gait, turning, guard, contact timing, bow, cast, spin and landing in six outfits")
	quit()
