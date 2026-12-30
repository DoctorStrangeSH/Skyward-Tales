extends Area2D
class_name EnemyMagicOrb

const Pixels := preload("res://scripts/combat_pixels.gd")
const FIRE := preload("res://assets/world_hd/vfx/fireball.png")
const SEAL := preload("res://assets/world_hd/vfx/arcane_sphere.png")
const GOLD := preload("res://assets/world_hd/vfx/heal_burst.png")
const LEAVES := preload("res://assets/world_hd/vfx/emerald_spiral.png")

## Orbs are spells: the hero's magic defence (resist) meets them.
var magic_attacks: bool = true
var direction: Vector2 = Vector2.RIGHT
var speed: float = 150.0
var damage: int = 9
var lifetime: float = 3.0
var consumed: bool = false
var _travel := 0.0
var outer_color := Color(0.46, 0.86, 0.62)
var core_color := Color(0.87, 1.0, 0.79)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 20
	collision_layer = 0
	collision_mask = 5 # player 1, world 4; never hit another enemy
	monitoring = true
	body_entered.connect(_on_body_entered)
	var shape := CircleShape2D.new()
	shape.radius = 5.0
	var collider := CollisionShape2D.new()
	collider.shape = shape
	add_child(collider)
	queue_redraw()

func _draw() -> void:
	var spell: Texture2D = LEAVES
	var glint := "leaf"
	var angle := direction.angle() - PI * 0.5
	var rect := Rect2(-7, -9, 14, 18)
	if outer_color.b > outer_color.g:
		spell = SEAL
		glint = "void"
		angle = _travel * 0.03
		rect = Rect2(-7, -7, 14, 14)
	elif outer_color.r > outer_color.g:
		if outer_color.g > 0.8:
			spell = GOLD
			glint = "star"
			angle = _travel * -0.024
		else:
			spell = FIRE
			glint = "ember"
			rect = Rect2(-14, -6, 20, 12)
			angle = direction.angle()
	# Keep the leafy and golden orbs visible on sunlit grass and roads.
	Pixels.glow(self, Vector2.DOWN, 26, Color("331524e8"))
	Pixels.wake(self, Vector2.ZERO, direction, _travel, outer_color, glint)
	Pixels.glow(self, Vector2.ZERO, 12, core_color)
	draw_set_transform(Vector2.ZERO, angle)
	draw_texture_rect(Pixels.effect(spell), rect, false)
	draw_set_transform(Vector2.ZERO)
	Pixels.stamp(self, "coal", direction * 5.0, 0.72)

## Fire orbs of the Ashen Waste.
func make_fire() -> EnemyMagicOrb:
	outer_color = Color(1.0, 0.45, 0.15)
	core_color = Color(1.0, 0.9, 0.5)
	return self

func setup(travel_direction: Vector2, orb_damage: int = 9) -> void:
	direction = travel_direction.normalized() if travel_direction.length_squared() > 0.0001 else Vector2.RIGHT
	damage = orb_damage

func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	_travel += speed * delta
	queue_redraw()
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if consumed:
		return
	if body.is_in_group("player") and body.has_method("take_damage"):
		consumed = true
		body.take_damage(damage, self)
		queue_free()
	elif body is StaticBody2D:
		consumed = true
		queue_free()
