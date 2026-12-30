extends "res://scripts/enemy.gd"
class_name ForestWolf

func _ready() -> void:
	max_health = 48
	move_speed = 56.0
	xp_reward = 24
	detection_radius = 220.0
	give_up_radius = 310.0
	attack_damage = 12
	attack_range = 74.0
	attack_cooldown_duration = 1.8
	attack_windup_duration = 0.42
	attack_lunge_duration = 0.22
	attack_lunge_speed = 270.0
	attack_hit_radius = 20.0
	elemental_multipliers = {"fire": 1.25, "ice": 0.8}
	sprite_sheet = "res://assets/sprites/enemies/forest_wolf_8dir.png"
	sprite_fps = 9.0
	super._ready()

## Pack tactics: with a packmate nearby, wolves do not run at the hero in a
## line — each takes its own side and they close in from two directions.
const PINCER_ANGLE := 0.75
const PACK_RANGE := 220.0

## Count only nearby packmates. Alternating by position in scene order
## keeps both flanks occupied even if every object ID has the same parity.
func _formation() -> Vector2i:
	var size := 1
	var rank := 0
	var before := true
	for node in get_tree().get_nodes_in_group("enemies"):
		if node == self:
			before = false
			continue
		if not node is ForestWolf or node.is_queued_for_deletion() or not node.visible:
			continue
		if global_position.distance_squared_to(node.global_position) > PACK_RANGE * PACK_RANGE:
			continue
		size += 1
		if before:
			rank += 1
	return Vector2i(size, rank)

func pack_size() -> int:
	return _formation().x

func pincer_side() -> int:
	return 1 if _formation().y % 2 == 0 else -1

func _shape_chase(direction: Vector2, delta: float) -> Vector2:
	var pack := _formation()
	if pack.x < 2:
		return super._shape_chase(direction, delta)
	var side := 1 if pack.y % 2 == 0 else -1
	return direction.rotated(PINCER_ANGLE * side)
