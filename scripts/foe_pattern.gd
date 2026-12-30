extends RefCounted

## Everything is measured in world units from the caster's original position.
## The renderer and hit test both consume the same frozen geometry. Aim never
## snaps to the target after a tell has appeared.
class Zone:
	var shape: String
	var centre: Vector2
	var axis := Vector2.RIGHT
	var radius: float
	var inner := 0.0
	var reach := 0.0
	var delay: float
	var fired := false

	func _init(form: String, at: Vector2, width: float, after: float) -> void:
		shape = form
		centre = at
		radius = width
		delay = after

	func contains(point: Vector2) -> bool:
		var offset := point - centre
		match shape:
			"lane":
				var along := offset.dot(axis)
				return along >= 0.0 and along <= reach and absf(offset.cross(axis)) <= radius
			"fan":
				return offset.length() <= reach and (offset.is_zero_approx() or absf(axis.angle_to(offset)) <= radius)
			_:
				var distance := offset.length()
				return distance >= inner and distance <= radius

var zones: Array[Zone] = []
var last := 0.0

func _disc(at: Vector2, radius: float, delay := 0.0, inner := 0.0) -> void:
	var zone := Zone.new("circle", at, radius, delay)
	zone.inner = inner
	zones.append(zone)

func _lane(start: Vector2, end: Vector2, radius: float, delay := 0.0) -> void:
	if start.distance_squared_to(end) < 1.0:
		return
	var zone := Zone.new("lane", start, radius, delay)
	zone.axis = start.direction_to(end)
	zone.reach = start.distance_to(end)
	zones.append(zone)

func _fan(aim: Vector2, reach: float, degrees: float) -> void:
	var zone := Zone.new("fan", Vector2.ZERO, deg_to_rad(degrees * 0.5), 0.0)
	zone.axis = aim
	zone.reach = reach
	zones.append(zone)

func _petals(at: Vector2, direction: Vector2, radius: float, count: int, size: float, delay: float) -> void:
	for i in count:
		_disc(at + direction.rotated(TAU * i / count) * radius, size, delay)

func _spokes(at: Vector2, direction: Vector2, count: int, reach: float, width: float, delay: float) -> void:
	for i in count:
		var ray := direction.rotated(PI * i / count) * reach
		_lane(at - ray, at + ray, width, delay)

func build(kind: String, target: Vector2, lead: Vector2, furious: bool, turn: int, fierce := false) -> void:
	zones.clear()
	last = 0.0
	var o := Vector2.ZERO
	var aim := target.normalized() if not target.is_zero_approx() else Vector2.DOWN
	var side := aim.orthogonal()
	var stride := lead.normalized() if lead.length_squared() > 1.0 else side
	var sweep := 1.0 if turn % 2 == 0 else -1.0
	match kind:
		"slime":
			_disc(target, 18)
		"wolf":
			_fan(aim, 65, 98)
		"windtail":
			for sign_: float in [-1, 1]:
				_lane(o + side * sign_ * 22, target - side * sign_ * 12 + aim * 25, 7)
		"shaman":
			_disc(target, 17)
			_disc(target + stride * 28, 16, 0.33)
		"bat":
			_fan(aim, 91, 48)
		"wisp":
			_disc(target - aim * 24, 36, 0, 14)
		"shade":
			_spokes(target, Vector2(1, 1).normalized(), 2, 54, 7, 0)
		"sentinel":
			_lane(o, aim * 265, 8)
		"toad":
			_lane(o, aim * 105, 9)
			_disc(aim * 105, 12)
		"crab", "stone_crab":
			var reach := 94.0 if kind == "stone_crab" else 60.0
			for sign_: float in [-1, 1]:
				_lane(side * sign_ * 25, aim * reach, 12)
			if kind == "stone_crab":
				_lane(o, aim * 111, 15, 0.55)
		"golem":
			_disc(o, 46)
		"ore_golem":
			_petals(target, aim, 31, 6, 12, 0.0)
			_disc(target, 17, 0.54)
		"skeleton":
			_lane(o, aim * 53, 17)
		"ember_hound":
			for i in 5:
				_disc(aim * (18 + 22 * i), 14, 0.11 * i)
		"magma_golem":
			_disc(o, 74, 0, 38)
			_disc(o, 38, 0.52)
		"ash_cultist":
			for i in [-1, 0, 1]:
				_disc(target + side * 32 * float(i), 17)
		"loot_imp":
			_lane(o, -aim * 41, 5)
		"guardian":
			for i in range(-1, 2):
				var root := target + side * 40 * i + aim * 14
				_lane(o, root, 6)
				_disc(root, 21 if furious else 16, 0.54)
		"echo":
			_disc(target, 25)
			_disc(target, 63, 0.55, 27)
			if furious:
				_disc(target, 24, 1.12)
		"tempest":
			for i in (3 if furious else 2):
				_spokes(target, aim.rotated(sweep * PI * i / 4.0), 2, 100, 8, i * 0.6)
		"vail":
			var diagonal := Vector2(1, sweep).normalized()
			for i in 2:
				var axis := diagonal.rotated(PI * 0.5 * i)
				for edge: int in [-1, 1]:
					var anchor := target + axis.orthogonal() * 18 * edge
					_lane(anchor - axis * 91, anchor + axis * 91, 11 if furious else 8, i * 0.52)
			if furious:
				_disc(target, 22, 1.04)
		"bog_king":
			_petals(target, side, 39, 6 if furious else 5, 17, 0.0)
			_disc(target, 22, 0.62)
		"crab_king":
			for i in 3:
				for edge: int in [-1, 1]:
					if i == 2 and edge == 1:
						continue
					var anchor := target + side * (64 - 32 * i) * edge
					_lane(anchor - aim * 72, anchor + aim * 72, 18 if furious else 15, 0.37 * i)
		"giant":
			for i in (6 if furious else 4):
				_disc(target + stride * (i - 1) * 28, 21 if furious else 18, 0.22 * i)
		"crypt_lord":
			_petals(target, aim, 65, 8 if furious else 6, 14, 0.0)
			_disc(target, 51, 0.47, 21)
			_disc(target, 22, 0.94)
		"ash_lord":
			for i in 7:
				var ray := aim.rotated(TAU * i / 7.0)
				_lane(target + ray * 26, target + ray * 90, 8 if furious else 6)
			_disc(target, 35, 0.59)
		"forge_titan":
			_lane(target - aim * 88, target + aim * 88, 24)
			_lane(target - side * 99, target + side * 99, 22, 0.67)
			if furious:
				_disc(target, 73, 1.28, 41)
		"pattern_voice":
			_spokes(target, aim, 3, 113, 7, 0)
			if furious:
				_spokes(target, aim.rotated(PI / 6), 3, 113, 7, 0.61)
		"pattern_shade":
			# The second beat hits exactly the cells that were safe on the first.
			for x in range(-2, 3):
				for y in range(-2, 3):
					var cell := target + Vector2(x, y) * 32
					var beat := posmod(x + y + turn, 2)
					_lane(cell - Vector2(16, 0), cell + Vector2(16, 0), 16, beat * 0.66)
					if furious and beat == 0:
						_lane(cell - Vector2(16, 0), cell + Vector2(16, 0), 16, 1.32)
		"slime_king":
			_disc(target - aim * 25, 41, 0, 14)
			_petals(target, aim, 55, 7, 15, 0.51)
		"dusk_wolf":
			for i in range(-1, 2):
				_lane(side * i * 52, target + aim * 10, 8, absf(float(i)) * 0.32)
		"giant_toad":
			for i in range(-1, 2):
				_lane(o, aim.rotated(i * 0.58) * 128, 9)
		"rock_breaker":
			_lane(o, aim * 126, 14)
			_lane(target - side * 69, target + side * 69, 13, 0.55)
		"spark_hound":
			for i in 4:
				_disc(target + stride * i * 27 + side * sin(i * 2.4) * 13, 15, 0.17 * i)
		"adit_guardian":
			for i in 6:
				var a := aim.rotated(sweep * i * TAU / 6.0)
				var b := aim.rotated(sweep * (i + 1) * TAU / 6.0)
				if i != turn % 6:
					_lane(target + a * 42, target + b * 42, 9)
			_disc(target, 34 if furious else 29, 0.66)
		"tower_champion":
			_fan(aim, 127, 154)
			_disc(o, 76 if furious else 63, 0.61)
			if furious:
				_disc(o, 115, 1.22, 79)
		"pattern_anchor":
			_lane(o, target, 8)
			_disc(o, 35, 0.45)
		"abyss_mirror":
			for edge: int in [-1, 1]:
				var start := target + side * 12 * edge
				_lane(start - aim * 42, start + aim * 21, 13)
		"devourer":
			_disc(target, 42)
			_disc(target, 92, 0.62, 44)
			if furious:
				_petals(target, aim, 53, 6, 14, 1.14)
		"abyss":
			for i in 2:
				var axis := aim.rotated(PI / 2 * i)
				for j in range(-1, 2):
					var centre := target + axis.orthogonal() * 50 * j
					_lane(centre - axis * 85, centre + axis * 85, 10, 0.63 * i)
		"vault_warden":
			_disc(target, 58, 0, 33)
			_lane(o, target + aim * 10, 11)
		"cistern_keeper":
			for i in 3:
				_disc(target, 28 + i * 26, i * 0.45, i * 26)
		"storm_warden":
			_lane(o, aim * 260, 12)
			for edge: int in [-1, 1]:
				_lane(side * edge * 35, aim * 260 + side * edge * 35, 14, 0.56)
	for zone in zones:
		last = maxf(last, zone.delay)
	# Fierce elites leave one extra mark where their prey first stood.
	if fierce:
		last += 0.48
		_disc(target, 16, last)
