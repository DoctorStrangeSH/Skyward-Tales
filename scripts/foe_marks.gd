extends RefCounted

## Times, widths, angles and radii come directly from the damage zones.
## Coral is the danger boundary; the pale stroke completes on the hit.
const Pattern := preload("res://scripts/foe_pattern.gd")
const INK := Color("30142c")
const DANGER := Color("ff6953")
const LIGHT := Color("fff7c6")
const AFTER := 0.33

static func paint(canvas: Node2D, zone: Pattern.Zone, t: float, lead: float, tint: Color) -> void:
	var progress := minf(1.0, t / lead)
	var hit := (t - lead) / AFTER
	var alpha := 1.0 - smoothstep(0.1, 1.0, hit)
	var rim := Color(DANGER.lerp(tint, 0.17) if hit < 0.0 else tint, alpha)
	var fill := Color(tint.lerp(DANGER, 0.22), alpha * (0.10 + progress * 0.15 + 0.14 * maxf(0.0, 1.0 - absf(hit) * 3.0)))
	var flash := Color(LIGHT, alpha)
	var shadow := Color(INK, 0.75 * alpha)
	canvas.draw_set_transform(zone.centre, zone.axis.angle())
	match zone.shape:
		"circle":
			_circle(canvas, zone, progress, rim, fill, flash, shadow)
		"fan":
			_fan(canvas, zone, progress, rim, fill, flash, shadow)
		"lane":
			_lane(canvas, zone, progress, rim, fill, flash, shadow)
	canvas.draw_set_transform(Vector2.ZERO)

static func burst(canvas: Node2D, zone: Pattern.Zone, hit: float, element: String, tint: Color) -> void:
	var alpha := 1.0 - smoothstep(0.1, 1.0, hit)
	canvas.draw_set_transform(zone.centre, zone.axis.angle())
	_burst(canvas, zone, hit, element, Color(tint, alpha), Color(LIGHT, alpha))
	canvas.draw_set_transform(Vector2.ZERO)

static func gather(c: Node2D, at: Vector2, progress: float, tint: Color, boss: bool) -> void:
	var radius := 23.0 if boss else 13.0
	var count := 8 if boss else 5
	var alpha := minf(1.0, progress * 5.0)
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
	for i in count:
		var angle := TAU * float(i) / count + progress * 1.5
		var point := Vector2.from_angle(angle) * radius
		c.draw_arc(Vector2.ZERO, radius, angle - 0.22, angle + 0.22, 8, Color(INK, 0.7 * alpha), 3.0, true)
		c.draw_arc(Vector2.ZERO, radius, angle - 0.22, angle + 0.22, 8, Color(tint, alpha), 1.8, true)
		_star(c, point, 2.7 + progress, Color(LIGHT, alpha))
	c.draw_set_transform(Vector2.ZERO)

static func _circle(c: Node2D, z: Pattern.Zone, p: float, rim: Color, fill: Color, flash: Color, ink: Color) -> void:
	var r := z.radius
	var steps := maxi(24, ceili(r * 0.94))
	var mid := (r + z.inner) / 2.0
	if z.inner > 0.0:
		c.draw_arc(Vector2.ZERO, mid, 0, TAU, steps, fill, r - z.inner)
		c.draw_arc(Vector2.ZERO, z.inner, 0, TAU, steps, ink, 2.2, true)
		c.draw_arc(Vector2.ZERO, z.inner, 0, TAU, steps, rim, 1.2, true)
	else:
		c.draw_circle(Vector2.ZERO, r, fill)
	c.draw_arc(Vector2.ZERO, r, 0, TAU, steps, ink, 2.7, true)
	c.draw_arc(Vector2.ZERO, r, 0, TAU, steps, rim, 1.4, true)
	var start := -PI * 0.5
	if p > 0:
		c.draw_arc(Vector2.ZERO, r - 2.1, start, start + p * TAU, steps, flash, 1.3, true)
	for i in 4:
		var ray := Vector2.from_angle(PI * 0.5 * i + p * 0.6)
		var pin := ray * (r - 3.8)
		var side := ray.orthogonal() * 2.3
		c.draw_colored_polygon(PackedVector2Array([ray * (r + 2.2), pin - side, pin + side]), rim)
		c.draw_line(ray * (r - 2.0), ray * r, flash, 1.2, true)
	if z.inner <= 0.0:
		_star(c, Vector2.ZERO, 3.6 + p * 1.7, flash)
	elif p < 1:
		c.draw_arc(Vector2.ZERO, lerpf(r - 2.0, z.inner, p), 0.0, TAU, steps, Color(flash, 0.52), 0.8, true)

static func _fan(c: Node2D, z: Pattern.Zone, p: float, rim: Color, fill: Color, flash: Color, ink: Color) -> void:
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 25:
		points.append(Vector2.from_angle(lerpf(-z.radius, z.radius, float(i) / 24)) * z.reach)
	c.draw_colored_polygon(points, fill)
	points.append(Vector2.ZERO)
	c.draw_polyline(points, ink, 2.7, true)
	c.draw_polyline(points, rim, 1.5, true)
	c.draw_arc(Vector2.ZERO, (0.1 + 0.9 * p) * z.reach, -z.radius, z.radius, 24, flash, 1.45, true)
	c.draw_arc(Vector2.ZERO, (0.06 + 0.76 * p) * z.reach, -z.radius, z.radius, 24, rim, 1.0, true)

static func _lane(c: Node2D, z: Pattern.Zone, p: float, rim: Color, fill: Color, flash: Color, ink: Color) -> void:
	var area := Rect2(0, -z.radius, z.reach, 2.0 * z.radius)
	c.draw_rect(area, fill)
	c.draw_rect(area, ink, false, 2.3, true)
	c.draw_rect(area, rim, false, 1.25, true)
	if is_equal_approx(z.reach, 2.0 * z.radius):
		# A checkerboard beat: the outline closes in on each individual cell.
		var gap := 2.0 + 10.0 * (1.0 - p)
		c.draw_rect(area.grow(-gap), flash, false, 1.0, true)
		_star(c, area.get_center(), 3.0, flash)
		return
	for side: int in [-1, 1]:
		var edge := Vector2(0.0, side * (z.radius - 1.9))
		c.draw_line(edge, edge + Vector2(z.reach * p, 0), flash, 1.0, true)
	var at := Vector2(z.reach * lerpf(0.13, 0.94, p), 0)
	c.draw_dashed_line(Vector2.ZERO, Vector2(z.reach, 0), Color(flash, flash.a * 0.59), 0.8, 4.0, true, true)
	var chevron := PackedVector2Array([at + Vector2(-4, -3), at, at + Vector2(-4, 3)])
	c.draw_polyline(chevron, ink, 2.8, true)
	c.draw_polyline(chevron, flash, 1.4, true)
	_star(c, Vector2(z.reach, 0), 3.1, rim)

static func _star(c: Node2D, at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.from_angle(PI * i / 4.0) * (radius if i % 2 == 0 else radius * 0.29))
	c.draw_colored_polygon(points, color)

static func _burst(c: Node2D, z: Pattern.Zone, t: float, element: String, tint: Color, flash: Color) -> void:
	var rise := sin(PI * (0.26 + 0.7 * t))
	if z.shape == "lane":
		if is_equal_approx(z.reach, z.radius * 2.0):
			var centre := Vector2(z.reach * 0.5, 0)
			_star(c, centre, 11 * rise, flash)
			c.draw_arc(centre, 10.0 + t * 5, 0, TAU, 20, tint, 1.2, true)
			return
		_ribbon(c, z, t, element, tint, flash)
		return
	if z.shape == "fan":
		if element == "claw":
			for i in range(-1, 2):
				var root := Vector2(13, 5 * i)
				var end := Vector2(62 - absf(i) * 9.0, i * 19)
				var along := root.lerp(end, 0.55)
				c.draw_colored_polygon(PackedVector2Array([root, along + Vector2.UP * 5, end, along]), tint)
				c.draw_line(along, end, flash, 1.6, true)
		else:
			for i in 4:
				c.draw_arc(Vector2.ZERO, z.reach * (0.25 + 0.2 * i + 0.15 * t), -z.radius, z.radius, 20, tint if i % 2 else flash, 2.5, true)
		return
	var mid := (z.inner + z.radius) * 0.5
	var count := clampi(roundi(z.radius / 4.0), 5, 12)
	for i in count:
		var angle := TAU * i / count
		var point := Vector2.from_angle(angle) * mid
		var jitter := 0.85 + 0.15 * sin(float(i) * 7.5)
		match element:
			"echo", "stone", "bone", "vine":
				_shard(c, point, 16.0 * jitter * rise, tint, flash, element == "bone")
			"fire", "forge":
				_fire(c, point, 18.0 * jitter * rise, t, tint, flash)
			"sap", "tide", "wind":
				var arc := Vector2.from_angle(angle) * lerpf(3.0, z.radius, t)
				var drop := point.lerp(arc, 0.5) + Vector2.UP * 8.0 * jitter * rise
				c.draw_circle(drop, 3.5 * rise, tint)
				c.draw_circle(drop + Vector2(-0.7, -0.7) * rise, 1.25 * rise, flash)
			_:
				_star(c, point + Vector2.UP * 10.0 * rise, 5.0 * jitter * rise, flash)
	c.draw_arc(Vector2.ZERO, lerpf(mid, z.radius, t), 0.0, TAU, 32, flash, 1.8 * rise, true)

static func _shard(c: Node2D, point: Vector2, height: float, tint: Color, flash: Color, bone: bool) -> void:
	var peak := point + Vector2(0.13, -1.0) * height
	var mid := point + Vector2.UP * height * 0.27
	var edge := Vector2.RIGHT * height * 0.26
	c.draw_colored_polygon(PackedVector2Array([peak, mid - edge, point, mid + edge]), tint)
	c.draw_colored_polygon(PackedVector2Array([peak, mid - edge, point]), flash)
	if bone:
		c.draw_circle(peak - edge * 0.27, 1.5, flash)
		c.draw_circle(peak + edge * 0.27, 1.5, flash)

## Flames always rise in world space, even on a diagonal attack. Each
## profile narrows around a swaying centre and a smaller, hotter core.
static func _fire(c: Node2D, point: Vector2, height: float, t: float, tint: Color, flash: Color, up := Vector2.UP) -> void:
	var right := -up.orthogonal()
	var seed := point.dot(Vector2(0.73, 1.19))
	var length := height * (0.77 + 0.28 * sin(seed + 6.0 * t))
	var flicker := cos(seed - 9.0 * t)
	var base := point + right * flicker * 1.7
	c.draw_circle(point, length * 0.58, Color(tint, tint.a * 0.20))
	c.draw_circle(base, length * 0.36, Color("ff5700", tint.a * 0.44))
	for layer in 2:
		var left := PackedVector2Array()
		var back := PackedVector2Array()
		var scale_ := length * (1.0 if layer == 0 else 0.68)
		for j in 7:
			var v := j / 6.0
			var wave := sin(6.7 * v + seed + t * 9.0)
			var centre := base + (up * v + right * v * (0.28 * wave + 0.13 * flicker)) * scale_
			var half := right * scale_ * (0.05 + sin((v * 0.63 + 0.26) * PI) * 0.3) * (1.0 - v)
			left.append(centre - half)
			if j < 6:
				back.append(centre + half)
		back.reverse()
		left.append_array(back)
		c.draw_colored_polygon(left, tint if layer == 0 else flash)
	var ember := base + up * (length + 8.0 * t) + right * 4.0 * flicker
	c.draw_line(ember, ember + up * 1.8, flash, 1.1, true)

static func _ribbon(c: Node2D, z: Pattern.Zone, t: float, element: String, tint: Color, flash: Color) -> void:
	var points := PackedVector2Array()
	var count := maxi(5, ceili(z.reach / 11.0))
	var lift := sin((0.2 + t * 0.75) * PI)
	for i in count + 1:
		var along := float(i) / count
		var point := Vector2(along * z.reach, 0.0)
		match element:
			"spark", "void", "wind":
				point.y = sin(i * 3.78 + floorf(t * 9.0)) * z.radius * 0.64
			"vine", "tide", "sap":
				point.y = sin(i * 1.47 + t * 5.0) * z.radius * 0.46
				if element == "vine":
					var stem := Vector2(5.5, 6 if i % 2 == 0 else -6) * lift
					var leaf := stem.orthogonal() * 0.3
					var centre := point + stem * 0.5
					c.draw_colored_polygon(PackedVector2Array([point, centre - leaf, point + stem, centre + leaf]), tint)
					c.draw_line(point, point + stem, flash, 0.95, true)
			"stone", "bone":
				_shard(c, point, 14.0 * lift, tint, flash, false)
			"fire", "forge":
				_fire(c, point, 17.0 * lift, t, tint, flash, Vector2.UP.rotated(-z.axis.angle()))
			"gold":
				_star(c, point, 4.0 * lift, flash)
		points.append(point)
	c.draw_polyline(points, Color(tint, tint.a * 0.42), z.radius * 0.94, true)
	c.draw_polyline(points, tint, 3.8 * lift, true)
	c.draw_polyline(points, flash, 1.4 * lift, true)
	_star(c, points[-1], 6.0 * lift, flash)
