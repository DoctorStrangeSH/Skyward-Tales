extends Node2D

## A villager's illustrated outfit and work props. The original sprite still
## controls direction. Its walk/idle transitions also work without an outfit.
var npc: WorldNpc
var _lamp: PointLight2D
var _anvil: Sprite2D
var _item: Sprite2D
var _working_time := 0.0
var _on_watch := false
var _outfit: ShaderMaterial
var _stride := 0.0
var _breath := 0.0
var _turn := 0.0
static var _figures: Dictionary = {}
const OUTFIT := preload("res://assets/shaders/villager.gdshader")

func setup(actor: WorldNpc, job: Dictionary, watch: bool) -> void:
	npc = actor
	_on_watch = watch
	if job.has("sprite") and npc.visual != null:
		_dress(job)
	var item := str(job.get("item", ""))
	if item.is_empty():
		return
	_item = Sprite2D.new()
	_item.texture = WorldArt.texture("icons/%s.png" % item)
	_item.scale = Vector2.ONE * (12.0 / _item.texture.get_width())
	_item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_item)
	if _on_watch:
		_lamp = PointLight2D.new()
		_lamp.texture = GroundShadows.blob()
		_lamp.color = Color("ffb060")
		_lamp.texture_scale = 1.7
		add_child(_lamp)
	elif item == "smith_hammer":
		# The stump stands beside Borin on the forge apron, clear of the lane.
		_anvil = Sprite2D.new()
		_anvil.texture = WorldArt.texture("world_hd/greenreach/npc/anvil_on_stump.png")
		_anvil.scale = Vector2.ONE * (15.0 / _anvil.texture.get_height())
		_anvil.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_anvil.position = Vector2(-11, -4)
		add_child(_anvil)

func _dress(job: Dictionary) -> void:
	var key := str(job["sprite"])
	if not _figures.has(key):
		var source := WorldArt.texture("world_hd/greenreach/npc/%s.png" % key)
		if source == null:
			return
		# The full illustration is displayed at 25–36 px. Generate the
		# mip chain once per design even in projects with default imports.
		var pixels := source.get_image()
		if pixels.is_compressed():
			pixels.decompress()
		pixels.generate_mipmaps()
		_figures[key] = ImageTexture.create_from_image(pixels)
	var figure: Texture2D = _figures[key]
	var base := npc.visual
	var cell := base.texture.get_size() / Vector2(base.hframes, base.vframes)
	var height := float(job.get("height", 34))
	_outfit = ShaderMaterial.new()
	_outfit.shader = OUTFIT
	_outfit.set_shader_parameter("figure", figure)
	_outfit.set_shader_parameter("cell", cell)
	_outfit.set_shader_parameter("foot", Vector2(0.5, 0.5) - base.offset / cell)
	_outfit.set_shader_parameter("size", figure.get_size() * height / figure.get_height())
	_outfit.set_shader_parameter("coat", ["", "pine", "rust"].find(job.get("coat", "")))
	base.scale = Vector2.ONE
	base.material = _outfit
	_breath = float(posmod(hash(npc.npc_id), 100)) * 0.06
	npc.marker_height = height + 8.0

func _animate(delta: float) -> void:
	var direction := npc.visual.direction_index
	if direction in [1, 2, 3]:
		_turn = 1.0
	elif direction in [5, 6, 7]:
		_turn = -1.0
	_breath += delta * 2.7
	var walking := npc.is_walking() and not npc.attending
	_stride = _stride + npc.walk_speed * delta * 0.27 if walking else 0.0
	_outfit.set_shader_parameter("look", _turn)
	_outfit.set_shader_parameter("stride", sin(_stride))
	_outfit.set_shader_parameter("breath", sin(_breath))

func tick(delta: float, on_shift: bool) -> void:
	visible = not npc.asleep
	if not visible:
		return
	if _outfit != null:
		_animate(delta)
	if _item != null:
		_present_item(delta, on_shift)

## A book or product in hand while working. The watch carries a moving torch.
func _present_item(delta: float, on_shift: bool) -> void:
	if not _on_watch and (not on_shift or npc.is_walking() or npc.attending):
		_working_time = 0.0
		_item.visible = false
		return
	_working_time += delta
	if _on_watch:
		_item.position = Vector2(-11, -15 + roundf(sin(_working_time * 7.0)))
		_lamp.position = _item.position + Vector2.UP * 4
		_lamp.energy = 0.78 + sin(_working_time * 13.0) * 0.07
	elif _anvil != null:
		_strike(delta)
	else:
		var t := fmod(_working_time, 4.6)
		_item.visible = t >= 0.25 and t < 3.4
		_item.position = Vector2(8 if _turn >= 0 else -8, -11 + roundf(sin(t * 3.0)))
		_item.rotation = sin(t * 2.0) * 0.18

func _strike(delta: float) -> void:
	var stroke := fmod(_working_time, 1.6)
	var lift := smoothstep(0.0, 0.65, stroke) * (1.0 - smoothstep(0.65, 0.84, stroke))
	_item.visible = true
	_item.position = Vector2(-10 - lift, -13 - lift * 7)
	_item.rotation = -1.65 + lift * 1.5
	if stroke >= 0.84 and stroke - delta < 0.84 and npc.is_visible_in_tree():
		var contact := _anvil.global_position + Vector2.UP * 6
		var sparks := Vfx.burst(self, contact, Vfx.SPELL_COLORS["fireball"], 6, 43.0, 0.35)
		if sparks != null:
			sparks.spread = 65.0
