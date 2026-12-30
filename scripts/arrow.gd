extends Node2D
class_name Arrow

## A bow shot (ranger). Flies straight and lands a "strike" on the first foe
## it touches (main._strike: crits, ripostes, combos, the imbued element and
## the hit streak all work for arrows too). Aimed shots pierce.

const Pixels := preload("res://scripts/combat_pixels.gd")
var _travel := 0.0
var game: SkywardGame
var direction: Vector2 = Vector2.RIGHT
var speed: float = 330.0
var damage: int = 8
var pierce_left: int = 0
var lifetime: float = 0.9
var aimed: bool = false
var precise := false
var _hit: Array = []
## A companion's arrow (Toren): provokes, and is not the hero's hit.
var shooter: Node2D = null

func setup(owner_game: SkywardGame, flight: Vector2, arrow_damage: int, pierces: int = 0, is_aimed: bool = false) -> void:
	game = owner_game
	direction = flight.normalized()
	damage = arrow_damage
	pierce_left = pierces
	aimed = is_aimed
	rotation = direction.angle()
	z_index = 20

func _physics_process(delta: float) -> void:
	var start := global_position
	global_position += direction * speed * minf(lifetime, delta)
	_travel += global_position.distance_to(start)
	queue_redraw()
	lifetime -= delta
	# Sweep the travelled segment. A quick shot hits the first body along
	# the path, even if an enemy farther away was spawned first.
	var blocked := game.combat.wall_between(start, global_position)
	var radius := 17.0 if aimed else 11.0
	var contacts: Array[SlimeEnemy] = []
	for enemy: SlimeEnemy in game._living_enemies():
		if _hit.has(enemy):
			continue
		var point := Geometry2D.get_closest_point_to_segment(enemy.global_position, start, global_position)
		if enemy.global_position.distance_squared_to(point) > radius * radius:
			continue
		if not game.combat.wall_between(start, enemy.global_position):
			contacts.append(enemy)
	if contacts.size() > 1:
		contacts.sort_custom(func(a: SlimeEnemy, b: SlimeEnemy) -> bool:
			return a.global_position.dot(direction) < b.global_position.dot(direction))
	for enemy in contacts:
		if enemy.health <= 0 or enemy.is_queued_for_deletion():
			continue
		_hit.append(enemy)
		if is_instance_valid(shooter):
			game.crew_strike(enemy, damage, direction, shooter)
		else:
			game._strike(enemy, damage, direction, 120.0 if aimed else 60.0)
		Vfx.sparkle(game, enemy.global_position + Vector2.UP * 8.0)
		if pierce_left <= 0:
			queue_free()
			return
		pierce_left -= 1
	if blocked or lifetime <= 0.0:
		queue_free()

func _draw() -> void:
	# Rotation changes the shaft direction, never its height above ground.
	draw_set_transform(Vector2.UP.rotated(-rotation) * 11.0)
	var color := Color("ffcb58") if precise else Color("75e7ff")
	var element: String = game.combos.imbue_element if game != null and game.combos.imbued() else ""
	if not element.is_empty() and not precise:
		color = ElementalCombos.ELEMENT_COLORS.get(element, color)
	if aimed or not element.is_empty():
		Pixels.wake(self, Vector2.ZERO, Vector2.RIGHT, _travel, color, "star" if precise else "sky")
	Pixels.stamp(self, "arrow", Vector2(-1, 0), 1.0)
	if precise:
		Pixels.glow(self, Vector2(6, 0), 13, Color(color, 0.89))
		Pixels.stamp(self, "star", Vector2(6, 0), 0.93)
