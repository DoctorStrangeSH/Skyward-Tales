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
const PARTY := {
	"cartographer": {"sprite": "red_cloak", "height": 32},
	"hunter": {"sprite": "blacksmith", "coat": "pine", "height": 33},
	"captain_raina": {"sprite": "guard", "height": 33},
}
## Greenreach and Haven are dressed by their daily routines. Residents
## stationed on the other islands have their own colours and work tools.
const RESIDENTS := {
	"herald": {"sprite": "mage", "coat": "azure", "hair": "a05229", "item": "lost_letter"},
	"grove_warden": {"sprite": "guard", "coat": "pine", "hair": "945737", "item": "keeper_staff"},
	"root_keeper": {"sprite": "herbalist", "coat": "sage", "item": "healroot"},
	"grove_herbalist": {"sprite": "merchant", "coat": "pine", "item": "earth_star"},
	"miner": {"sprite": "blacksmith", "coat": "slate", "item": "copper_pickaxe"},
	"caves_miner_senya": {"sprite": "merchant", "coat": "rust", "item": "amethyst", "height": 30},
	"archivist": {"sprite": "mage", "coat": "iris", "item": "ancient_tome"},
	"order_novice": {"sprite": "red_cloak", "coat": "ivory", "height": 30},
	"archive_scribe": {"sprite": "merchant", "coat": "azure", "item": "song_scroll"},
	"spires_keeper": {"sprite": "blacksmith", "coat": "azure", "item": "guard_spear"},
	"rift_runaway": {"sprite": "mage", "coat": "slate", "hair": "473751", "height": 30},
	"herbalist": {"sprite": "herbalist", "coat": "iris", "item": "marsh_lantern", "height": 30},
	"vedana_walking": {"sprite": "herbalist", "coat": "iris", "height": 30},
	"keeper": {"sprite": "mage", "coat": "tide", "hair": "96b7bf", "item": "keeper_sigil"},
	"smith_master": {"sprite": "guard", "coat": "rust", "hair": "b64324", "item": "mountain_maul"},
	"pass_miner": {"sprite": "red_cloak", "coat": "slate", "item": "copper_pickaxe"},
	"ash_hermit": {"sprite": "mage", "coat": "rust", "hair": "b5a383", "item": "ember_coal"},
	"mirage_keeper": {"sprite": "red_cloak", "coat": "iris", "item": "memory_crystal"},
	"port_quartermaster": {"sprite": "blacksmith", "coat": "tide", "item": "planks"},
	"port_captain_vorn": {"sprite": "merchant", "coat": "slate", "item": "treasure_map"},
	"port_lookout": {"sprite": "guard", "coat": "tide", "hair": "65404a", "item": "crystal_lens"},
	"forester": {"sprite": "merchant", "coat": "sage", "item": "copper_axe"},
	"keeper_olva": {"sprite": "red_cloak", "coat": "tide", "item": "ancient_tome"},
	"keeper_saim": {"sprite": "mage", "coat": "ivory", "hair": "6e3540", "item": "flame_heart"},
}
const DYES := {
	"pine": Color("206b4a"), "sage": Color("72944b"), "rust": Color("ab4730"),
	"azure": Color("316099"), "slate": Color("43435e"), "tide": Color("2c8292"),
	"iris": Color("694896"), "ivory": Color("e4cfaf"),
}
const CUTS := ["blacksmith", "guard", "merchant", "herbalist", "mage", "red_cloak"]
const BOW := preload("res://assets/world_hd/travellers/longbow.png")
const VIAL := preload("res://assets/icons/mana_potion.png")
var _travelling := false
var _recoil := 0.0
var _aim := Vector2.RIGHT

func setup_traveller(actor: WorldNpc) -> void:
	if not PARTY.has(actor.npc_id):
		return
	setup(actor, PARTY[actor.npc_id], false)
	_travelling = true
	texture_filter = TEXTURE_FILTER_LINEAR

func fire(toward: Vector2) -> void:
	_aim = toward.normalized()
	_recoil = 1.0
	if not is_zero_approx(_aim.x):
		_turn = signf(_aim.x)
	queue_redraw()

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
	var extent := 12.0 if _on_watch or item in ["smith_hammer", "hunting_bow"] else 8.5
	_item.scale = Vector2.ONE * (extent / _item.texture.get_width())
	_item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if RESIDENTS.has(npc.npc_id):
		_working_time = fmod(_breath, 4.6)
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
		# One shared version at the same detail level as the traveller.
		# This preserves the small gold borders and eyes at the main zoom.
		var pixels := source.get_image()
		if pixels.is_compressed():
			pixels.decompress()
		pixels.resize(roundi(72.0 * pixels.get_width() / pixels.get_height()), 72, Image.INTERPOLATE_LANCZOS)
		pixels.fix_alpha_edges()
		_figures[key] = ImageTexture.create_from_image(pixels)
	var figure: Texture2D = _figures[key]
	var base := npc.visual
	var cell := base.texture.get_size() / Vector2(base.hframes, base.vframes)
	var height := float(job.get("height", 32))
	_outfit = ShaderMaterial.new()
	_outfit.shader = OUTFIT
	_outfit.set_shader_parameter("figure", figure)
	_outfit.set_shader_parameter("cell", cell)
	_outfit.set_shader_parameter("foot", Vector2(0.5, 0.5) - base.offset / cell)
	_outfit.set_shader_parameter("size", figure.get_size() * height / figure.get_height())
	_outfit.set_shader_parameter("red_hood", key == "red_cloak")
	var dye := str(job.get("coat", ""))
	if DYES.has(dye):
		_outfit.set_shader_parameter("cut", CUTS.find(key))
		_outfit.set_shader_parameter("dye", DYES[dye])
		if job.has("hair"):
			_outfit.set_shader_parameter("hair", Color(job["hair"]))
	base.scale = Vector2.ONE
	base.material = _outfit
	_breath = float(posmod(hash(npc.npc_id), 100)) * 0.06
	npc.marker_height = height + 8.0

func _animate(delta: float) -> void:
	var direction := npc.visual.direction_index
	if _recoil <= 0.0:
		if direction in [1, 2, 3]:
			_turn = 1.0
		elif direction in [5, 6, 7]:
			_turn = -1.0
	_breath += delta * 2.7
	var walking := npc.visual.is_moving if _travelling else npc.is_walking() and not npc.attending
	_stride = _stride + npc.walk_speed * delta * (0.39 if _travelling else 0.27) if walking else 0.0
	_outfit.set_shader_parameter("look", _turn)
	_outfit.set_shader_parameter("stride", sin(_stride))
	_outfit.set_shader_parameter("breath", sin(_breath))

func tick(delta: float, on_shift: bool) -> void:
	if npc == null:
		return
	visible = not npc.asleep
	if not visible:
		return
	if _outfit != null:
		_animate(delta)
	if _item != null:
		_present_item(delta, on_shift)
	if _travelling:
		_recoil = maxf(0.0, _recoil - delta * 3.2)
		modulate = npc.visual.modulate
		queue_redraw()

func _draw() -> void:
	if not _travelling:
		return
	var side := -1.0 if _turn < 0.0 else 1.0
	var hand := Vector2(side * 6.5, -12.0 + sin(_breath) * 0.35 + sin(_stride) * 1.2)
	var lift := smoothstep(0.0, 0.7, _recoil)
	hand += Vector2(side * 1.3, -4.5) * lift
	var angle := atan2(_aim.y, absf(_aim.x))
	match npc.npc_id:
		"cartographer":
			# The flask leaves her hand and stays gone until the throw ends.
			if not npc.visual.is_playing_action():
				draw_set_transform(hand, -0.23 * side)
				draw_texture_rect(VIAL, Rect2(-4, -6, 8, 8), false)
		"hunter":
			hand.x += 3 * side * lift
			draw_set_transform(hand, side * lerpf(0.62, angle, lift), Vector2(side, 1))
			draw_texture_rect(BOW, Rect2(-13, -12, -22, 22), false)
		"captain_raina":
			# Brass-and-blue pistol. Kick the muzzle up and flash on firing.
			draw_set_transform(hand, side * lerpf(0.75, angle - _recoil * 0.25, lift), Vector2(side, 1))
			draw_arc(Vector2(2, 0), 1.4, 0, PI, 7, Color("ffbb57"), 0.5)
			draw_line(Vector2(-1, 2), Vector2(0, -1), Color("43252b"), 2.6)
			draw_rect(Rect2(-1, -3, 10, 3.4), Color("231828"))
			draw_rect(Rect2(-0.5, -2.5, 9, 1.9), Color("5b5883"))
			draw_rect(Rect2(2, -2.5, 6, 0.5), Color("adcbf7"))
			draw_rect(Rect2(-0.5, -1.5, 7, 1.3), Color("945630"))
			draw_rect(Rect2(7, -3, 1.5, 3.2), Color("c58435"))
			draw_rect(Rect2(7, -2.6, 1.5, 0.7), Color("ffdf80"))
			draw_line(Vector2(0.4, -1.5), Vector2(-1.0, -4.1), Color("ffc062"), 0.7)
			draw_circle(Vector2(1, -1.4), 1.3, Color("e4a349"))
			draw_circle(Vector2(1, -1.4), 0.8, Color("59ceff"))
			if _recoil > 0.58:
				draw_circle(Vector2(10, -1), 5.0 * _recoil, Color(0.30, 0.68, 1.0, 0.35))
				draw_circle(Vector2(10, -1), 2.6 * _recoil, Color("fff7ec"))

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
