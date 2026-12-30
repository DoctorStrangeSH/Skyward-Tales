extends RefCounted

## Procedural channels on top of the owner's eight-direction animation.
## Positions are in 128 px cell space, angles in screen radians. The phase
## of a strike is measured from the combat wind-up, not a frame number.
const PIVOT := Vector2(0, -31)
const OCTANT := TAU / 8.0
const STEP_LENGTH := 43.0  # world pixels per left-right cycle
const LEAN := [
	Vector2(2, 4), Vector2(4, 6), Vector2(5, 7), Vector2(4, 9),
	Vector2(0, 10), Vector2(3, 7), Vector2(3, 9), Vector2(4, 9)
]
var clock := 0.0
var gait := 0.0
var drive := 0.0
var guard := 0.0
var speed := 0.0
var yaw := PI * 0.5
var row := 0
var facing := Vector2.DOWN
var aim := Vector2.DOWN
var action := ""
var age := 0.0
var duration := 0.0
var contact := 0.0
var phase := 0.0
var body := Transform2D.IDENTITY
var upper := Vector2.ZERO
var wind := 0.0
var flutter := 0.0
var attack := 0.0
var sweep := 0.0
var recoil := 0.0
var cast := 0.0
var charge := 0.0
var tuck := 0.0
var spin := 0.0
var _turn_speed := 0.0
var _cloth_velocity := 0.0
var _carry := Transform2D.IDENTITY
var _transition := 1.0

func begin(name: String, seconds: float, impact: float, direction: Vector2) -> void:
	_carry = body
	_transition = 0.0
	aim = direction
	action = name
	duration = seconds
	contact = impact if impact > 0 else minf(0.08, seconds * 0.32)
	age = 0.0

func end() -> void:
	if not action.is_empty():
		_carry = body
		_transition = 0.0
	action = ""
	age = 0.0

func advance(delta: float, direction: Vector2, pace: float, blocking: bool) -> void:
	clock += delta
	age += delta
	_transition += delta
	phase = clampf(age / maxf(duration, 0.01), 0.0, 1.0)
	speed = pace
	if action.is_empty() or action == "charge":
		aim = direction
	var heading := aim if not action.is_empty() and phase < 0.82 else direction
	var gap := angle_difference(yaw, heading.angle())
	var change := clampf(gap, -delta * 32.0, delta * 32.0)
	yaw = wrapf(yaw + change, -PI, PI)
	_turn_speed = lerpf(_turn_speed, change / maxf(delta, 0.001), 1.0 - exp(-20.0 * delta))
	var wheeling := action == "spin"
	spin = smoothstep(contact * 0.18, duration * 0.92, age) * TAU if wheeling else 0.0
	facing = Vector2.from_angle(yaw - spin)
	row = posmod(roundi((PI * 0.5 - yaw + spin) / OCTANT), 8)
	var pace_blend := smoothstep(0, 68, speed)
	if action in ["roll", "hit", "faint"]:
		pace_blend = 0.0
	if action != "roll":
		gait = fposmod(gait + delta * minf(speed, 190.0) / STEP_LENGTH, 1.0)
	drive = lerpf(drive, pace_blend, 1.0 - exp(-27.0 * delta))
	guard = lerpf(guard, float(blocking), 1.0 - exp(-23.0 * delta))
	_pose()
	# The hem follows changes in velocity later than the head. Integrate the
	# damped spring on short steps, including after a long render frame.
	var target := clampf(-facing.x * drive * 5 + _turn_speed * 0.26 - upper.x * 0.6, -8, 8)
	var remaining := minf(0.12, delta)
	while remaining > 0:
		var dt := minf(remaining, 1.0 / 120.0)
		_cloth_velocity += ((target - wind) * 260.0 - _cloth_velocity * 19.0) * dt
		wind += _cloth_velocity * dt
		remaining -= dt
	flutter = sin(clock * 3.8) * 0.78 + sin(gait * TAU * 2.0 - 0.7) * drive * 2.4

func _pose() -> void:
	var side := 1.0 if aim.x > -0.02 else -1.0
	var breathe := sin(clock * 3.25)
	var beat := gait * TAU
	var launch := sin(beat * 2.0 - 0.72)
	upper = Vector2(drive * (1.4 * cos(beat) + facing.x * 1.2), -breathe * 1.24 * (1.0 - drive) - drive * launch * 1.6 + guard * 2.1)
	var push := Vector2.ZERO
	var tilt := clampf(_turn_speed * 0.0025, -0.08, 0.08) + drive * 0.035 * sin(beat)
	var size := Vector2.ONE
	attack = 0.0
	cast = 0.0
	sweep = 0.0
	charge = 0.0
	recoil = 0.0
	tuck = 0.0
	match action:
		"slash1", "slash2":
			var reverse := 1.0 if action == "slash1" else -1.0
			var windup := smoothstep(0.0, contact * 0.63, age)
			var strike := smoothstep(contact - 0.057, contact + 0.048, age)
			var recovery := smoothstep(0.53, 1, phase)
			attack = windup * (1.0 - recovery)
			sweep = reverse * lerpf(-1.76, 1.36, strike)
			var lunge := (-3.0 * windup + 13.0 * strike) * (1.0 - recovery)
			push = aim * Vector2(1.0, 0.66) * lunge
			tilt += side * (-0.19 * windup + 0.39 * strike) * (1.0 - recovery)
			upper.y += 3.0 * attack
		"spin":
			attack = smoothstep(0, contact, age) * (1.0 - smoothstep(0.77, 1.0, phase))
			tilt += 0.11 * sin(spin)
			push.y = -4.1 * sin(spin * 0.5) + 2.8 * sin(phase * TAU)
			upper.y += 5.0 * attack
		"charge":
			charge = smoothstep(0, contact, age)
			upper += Vector2(-aim.x * 2.5, 3.0 + sin(clock * 6.0)) * charge
			tilt -= 0.084 * aim.x * charge
		"cast":
			cast = 1.0 - smoothstep(0.31, 1.0, phase)
			recoil = 1.0 - smoothstep(0, 0.46, phase)
			push = aim * (-4.2 * recoil + 3.0 * cast * sin(phase * PI))
			tilt += aim.x * (0.12 * cast - 0.25 * recoil)
		"roll":
			# Plant, tuck, turn in the air and unfold as the boots land.
			tuck = smoothstep(0.0, 0.23, phase) * (1.0 - smoothstep(0.69, 1.0, phase))
			var turn := -1.0 if absf(aim.x) < 0.25 and aim.y > 0.0 else side
			tilt = turn * TAU * lerpf(phase, smoothstep(0, 1, phase), 0.56)
			size = Vector2(1 - tuck * 0.10, 1 - tuck * 0.24)
			push.y = -7.0 * sin(PI * phase) + 4.0 * sin(TAU * phase) ** 2
			upper.y += 7 * tuck
		"hit":
			var kick := (1.0 - smoothstep(0.13, 1, phase)) * smoothstep(0.0, 0.11, phase)
			push = -aim * 7.0 * kick
			tilt -= 0.25 * kick * side
		"faint":
			var fall := smoothstep(0, 0.73, phase)
			tilt = side * fall * 1.51
			push = Vector2(9.0 * side, 14.0) * fall
	var target := Transform2D(tilt, PIVOT + push) * Transform2D(0.0, size, 0, -PIVOT)
	body = _carry.interpolate_with(target, smoothstep(0, 0.047, _transition)) if _transition < 0.047 else target
