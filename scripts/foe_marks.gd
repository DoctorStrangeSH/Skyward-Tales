extends RefCounted

## Times, widths, angles and radii come directly from the damage zones.
## Cinders mark the perimeter and turn gold in order as the hit approaches.
## Small elemental buds inside it distinguish a dangerous ring from its hole.
const Pattern := preload("res://scripts/foe_pattern.gd")
const Pixels := preload("res://scripts/combat_pixels.gd")
const LEAVES := preload("res://assets/world_hd/vfx/emerald_spiral.png")
const SEAL := preload("res://assets/world_hd/vfx/arcane_sphere.png")
const STAR := preload("res://assets/world_hd/vfx/heal_burst.png")
const BOLT := preload("res://assets/world_hd/vfx/lightning.png")
const FIRE := preload("res://assets/world_hd/vfx/fireball.png")
const AFTER := 0.33
const DANGER := Color("f44122")

static func paint(c: Node2D, z: Pattern.Zone, t: float, lead: float, tint: Color, element: String) -> void:
	var p := minf(1.0, t / lead)
	var alpha := 1.0 - smoothstep(0.0, 0.15, t - lead)
	if alpha <= 0.0:
		return
	match z.shape:
		"circle":
			_rim(c, z.centre, z.radius, -PI * 0.5, TAU, p, alpha)
			if z.inner > 0.0:
				_rim(c, z.centre, z.inner, -PI * 0.5, TAU, p, alpha)
			if z.radius <= 25.0 and z.inner == 0.0:
				_seed(c, z.centre, p, element, tint, alpha)
			else:
				var count := clampi(roundi(z.radius / 6), 4, 12)
				for i in count:
					var direction := Vector2.from_angle(TAU * (i + 0.3) / count)
					var r := lerpf(z.inner, z.radius, 0.52 + 0.09 * sin(i * 5.2))
					_seed(c, z.centre + direction * r, p, element, tint, alpha, i)
		"fan":
			var angle := z.axis.angle()
			_rim(c, z.centre, z.reach, angle - z.radius, z.radius * 2.0, p, alpha)
			for side: int in [-1, 1]:
				_edge(c, z.centre, z.axis.rotated(side * z.radius) * z.reach, p, alpha)
			for i in range(-1, 2):
				_seed(c, z.centre + z.axis.rotated(i * z.radius * 0.57) * z.reach * 0.72, p, element, tint, alpha, i)
		"lane":
			var along := z.axis * z.reach
			var across := z.axis.orthogonal() * z.radius
			if is_equal_approx(z.reach, 2.0 * z.radius):
				# Alternating cells are marked individually, leaving a clear
				# gap in the middle of the four adjacent safe cells.
				var at := z.centre + along * 0.5
				_seed(c, at, p, element, tint, alpha)
				for i in 4:
					var ray := Vector2.from_angle(PI * 0.5 * i)
					var half := z.radius - 1.5
					for side: int in [-1, 1]:
						_coal(c, at + (ray + ray.orthogonal() * side * 0.65) * half, (i + 0.5) / 4.0, p, alpha)
				return
			for side: int in [-1, 1]:
				_edge(c, z.centre + across * side, along, p, alpha)
			_edge(c, z.centre - across, across * 2.0, p, alpha)
			_edge(c, z.centre + along - across, across * 2.0, p, alpha)
			var count := maxi(2, roundi(z.reach / 22.0))
			for i in count:
				var at := z.centre + along * (i + 0.55) / count + across * 0.29 * sin(i * 4.1)
				_seed(c, at, p, element, tint, alpha, i)

## An ordinary dash is a swept circle. Round both caps, even on short dashes.
static func dash(c: Node2D, direction: Vector2, length: float, radius: float, p: float) -> void:
	var tip := direction * length
	for side: int in [-1, 1]:
		_edge(c, direction.orthogonal() * side * radius, tip, p, 1.0)
		var origin := Vector2.ZERO if side < 0 else tip
		_rim(c, origin, radius, direction.angle() - PI * 0.5 * side, PI, p, 1.0)
	Pixels.glow(c, tip * p, 15, Color(DANGER, 0.78), 0.7)
	Pixels.stamp(c, "star", tip * p, 0.8)

static func _edge(c: Node2D, start: Vector2, span: Vector2, p: float, alpha: float) -> void:
	var count := maxi(1, roundi(span.length() / 8.0))
	for i in count:
		var step := (i + 0.28 + 0.08 * sin(7.7 * i)) / count
		_coal(c, start + span * step, step, p, alpha)

static func _rim(c: Node2D, centre: Vector2, radius: float, start: float, angle: float, p: float, alpha: float) -> void:
	var count := maxi(3, roundi(radius * angle / 8.0))
	for i in count:
		var step := (i + 0.5) / count
		_coal(c, centre + Vector2.from_angle(start + angle * step) * radius, step, p, alpha)

static func _coal(c: Node2D, at: Vector2, step: float, p: float, alpha: float) -> void:
	var flare := 1.0 - smoothstep(0.0, 0.09, absf(p - step))
	Pixels.glow(c, at, 13.0 + flare * 5.0, Color(DANGER, alpha * (0.50 + flare * 0.37)), 0.81)
	Pixels.stamp(c, "ember" if step <= p else "coal", at, 0.55 + 0.18 * flare, 0.93 * alpha)
	if flare > 0.83:
		Pixels.stamp(c, "star", at, 0.7, alpha * flare)

static func _seed(c: Node2D, at: Vector2, p: float, element: String, tint: Color, alpha: float, i := 0) -> void:
	var pulse := sin(p * 9.0 + i * 5.0)
	var energy := 0.47 + 0.31 * p + 0.06 * pulse
	Pixels.glow(c, at, 21, Color(Color("3c1722"), 0.86 * alpha), 0.62)
	Pixels.glow(c, at, 16, Color(tint, alpha * energy))
	match element:
		"void":
			_painting(c, SEAL, at, 14.0 * energy, alpha)
		"vine":
			Pixels.stamp(c, "leaf", at, energy * 0.85, alpha, i % 2 == 0)
		"fire", "forge":
			Pixels.stamp(c, "fire" if pulse > 0 else "flicker", at - Vector2(0, 1), energy * 0.74, alpha)
		"claw":
			Pixels.stamp(c, "bone", at, energy, alpha)
		_:
			Pixels.stamp(c, element, at, energy, alpha, i % 2 == 0)
	if p > 0.68:
		var offset := Vector2(2 * pulse, -5 - (p - 0.68) * 13.0)
		Pixels.stamp(c, "ember", at + offset, 0.52, alpha)

static func gather(c: Node2D, at: Vector2, progress: float, tint: Color, boss: bool) -> void:
	var radius := 21.0 if boss else 12.0
	var count := 6 if boss else 4
	for i in count:
		var t := fposmod(progress * 1.55 + i * 0.39, 1.0)
		var a := sin(PI * t)
		var offset := Vector2.from_angle(i * 2.4 + t * 1.1) * Vector2(radius, radius * 0.45)
		var point := at + offset * (1.2 - t * 0.35) + Vector2.UP * t * 7
		Pixels.glow(c, point, 13, Color(tint, a * 0.72))
		Pixels.stamp(c, "star", point, 0.45 + 0.31 * a, a)

## These brief bursts live on the upper effects layer. All flames, leaves
## and splashes grow up in world space even along a diagonal attack.
static func burst(c: Node2D, z: Pattern.Zone, t: float, element: String, tint: Color) -> void:
	var alpha := 1.0 - smoothstep(0.28, 1.0, t)
	if z.shape == "lane":
		if is_equal_approx(z.reach, 2.0 * z.radius):
			var at := z.centre + z.axis * z.reach * 0.5
			Pixels.glow(c, at, 36, Color(tint, alpha))
			_painting(c, SEAL, at, 16.0 + t * 11.0, alpha)
		else:
			_lane_burst(c, z, t, element, tint, alpha)
	elif z.shape == "fan":
		_sweep(c, z, t, element, tint, alpha)
	else:
		var count := clampi(roundi(z.radius * 0.32), 3, 18)
		for i in count:
			var ray := Vector2.from_angle((i + 0.18) * TAU / count)
			var distance := lerpf(z.inner, z.radius, 0.48 + 0.17 * sin(4.7 * i) + t * 0.3)
			_bloom(c, z.centre + ray * distance, i, t, element, tint, alpha)
		if z.inner == 0.0:
			match element:
				"vine":
					_painting(c, LEAVES, z.centre - Vector2(0, 11), 24 + 6 * t, alpha)
				"spark":
					_painting(c, BOLT, z.centre - Vector2(0, 16), 38 + 9 * t, alpha)
				"gold":
					_painting(c, STAR, z.centre, 19.0, alpha)

static func _painting(c: Node2D, texture: Texture2D, at: Vector2, height: float, alpha: float) -> void:
	var size := texture.get_size() * height / texture.get_height()
	c.draw_texture_rect(Pixels.effect(texture), Rect2(at - size * 0.5, size), false, Color(Color.WHITE, alpha))

static func _bloom(c: Node2D, at: Vector2, i: int, t: float, element: String, tint: Color, alpha: float) -> void:
	var rise := sin(PI * (0.22 + 0.73 * t))
	var sway := sin(4.1 * i + t * 5.6)
	var size := (1.07 + 0.28 * cos(4.2 * i)) * rise
	var flip := i % 2 == 0
	var tip := at + Vector2(sway * 3, -7.0 * size - t * 7)
	Pixels.glow(c, at, 20, Color(Color("381f2d"), alpha * 0.82), 0.41)
	Pixels.glow(c, at + Vector2.UP * 4, 22 * size, Color(tint, alpha * 0.8))
	match element:
		"vine":
			var side := -1.0 if flip else 1.0
			Pixels.stamp(c, "leaf", at + Vector2(3.5 * side, -3) * size, size * 0.81, alpha, flip)
			Pixels.stamp(c, "leaf", at + Vector2(-2.5 * side, -1) * size, size * 0.52, alpha, not flip)
		"fire", "forge":
			# The hot head of the fireball plants at the fissure. The
			# trailing sparks point up and ripple sideways as it vents.
			var height := (18.0 + 5.0 * sin(i * 6.72 + t * 9.0)) * size
			c.draw_set_transform(at, PI * 0.5 + 0.25 * sway)
			c.draw_texture_rect(Pixels.effect(FIRE), Rect2(-height * 0.88, -height * 0.29, height, height * 0.58), false, Color(Color.WHITE, alpha))
			c.draw_set_transform(Vector2.ZERO)
			Pixels.stamp(c, "ember", tip + Vector2.UP * 8, 0.55, alpha)
		"echo", "stone", "bone":
			Pixels.stamp(c, element, at + Vector2.UP * 5.0 * size, 1.3 * size, alpha, flip)
			Pixels.stamp(c, element, tip + Vector2(sway * 4, -4), 0.41, alpha, not flip)
		"sap", "tide", "wind":
			Pixels.stamp(c, element, tip.lerp(at, 0.43), 1.25 * size, alpha, flip)
			Pixels.stamp(c, element, tip + Vector2(5 * sway, -3), 0.55, alpha, not flip)
		_:
			Pixels.stamp(c, element, tip, size, alpha, flip)
			Pixels.stamp(c, "sky" if element != "gold" else "star", tip + Vector2(3, -4), 0.78, alpha)

static func _lane_burst(c: Node2D, z: Pattern.Zone, t: float, element: String, tint: Color, alpha: float) -> void:
	var normal := z.axis.orthogonal()
	var count := maxi(3, ceili(z.reach / 13.0))
	var path := PackedVector2Array()
	for i in count * 2 + 1:
		var along := float(i) / (count * 2)
		var drift := sin(i * 1.28 + t * 3.2)
		if element == "spark":
			drift = sin(i * 2.7 + floorf(t * 8.0))
		var at := z.centre + z.axis * z.reach * along + normal * drift * z.radius * 0.47
		path.append(at)
	if element in ["vine", "spark", "sap", "void", "wind", "tide", "gold"]:
		var ink := Color("343224") if element == "vine" else tint.darkened(0.45)
		var base := Color("78bc1b") if element == "vine" else tint
		var edge := Color("f4ff96") if element == "vine" else tint.lightened(0.7)
		# A broken, twisting root or bolt with a narrow, bright edge.
		c.draw_polyline(path, Color(ink, alpha * 0.85), 3.4)
		c.draw_polyline(path, Color(base, alpha), 2.2)
		for i in range(1, path.size()):
			if i % 4:
				c.draw_line(path[i - 1], path[i], Color(edge, alpha), 0.86)
	for i in count:
		var point := path[2 * i + 1]
		_bloom(c, point, i, t, element, tint, alpha)
		if element == "vine" and i % 3 == 2:
			_painting(c, LEAVES, point - Vector2(0, 7), 15 + t * 7, alpha)
		elif z.radius >= 18 and i % 2 == 0:
			_bloom(c, point - normal * (point - z.centre).dot(normal) * 2 + z.axis * 5, i + 3, t, element, tint, alpha * 0.71)

static func _sweep(c: Node2D, z: Pattern.Zone, t: float, element: String, tint: Color, alpha: float) -> void:
	if element == "claw":
		for i in range(-1, 2):
			var ray := z.axis.rotated(0.43 * i)
			for j in 28:
				var step := j / 28.0
				var at := z.centre + ray * z.reach * (0.17 + step * 0.69 + t * 0.14)
				at += ray.orthogonal() * 7.0 * sin(step * PI)
				Pixels.stamp(c, "ember", at, 0.32 + sin(step * PI) * 0.58, alpha)
			Pixels.stamp(c, "star", z.centre + ray * z.reach * (0.86 + t * 0.14), 1.0, alpha)
		return
	var count := maxi(5, roundi(z.reach * z.radius * 2.0 / 14))
	for i in count:
		var dir := z.axis.rotated(z.radius * ((i + 0.5) / count * 2.0 - 1.0))
		var at := z.centre + dir * z.reach * (0.7 + t * 0.3)
		if element == "echo":
			for j in 3:
				Pixels.stamp(c, "wind", z.centre.lerp(at, 1.0 - 0.26 * j), 0.96, alpha, i % 2 == 0)
		else:
			_bloom(c, at, i, t, element, tint, alpha)
