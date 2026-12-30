extends Button
class_name EquipSlot

## Equipment slot on the hero doll. Drop a fitting item from the bag to wear
## it, click or drag it back to the bag to take it off.

signal equip_requested(item_id: String, slot: String)
signal unequip_requested(slot: String)
signal hovered(slot: String)

const Trim := preload("res://scripts/hud_trim.gd")
const SIZE := Vector2(30, 30)
## Short captions that fit an empty slot.
const SHORT := {"blade": "Меч", "offhand": "Щит", "armor": "Латы", "cloak": "Плащ", "amulet": "Шея", "earrings": "Уши",
	"ring1": "Кольцо", "ring2": "Кольцо", "relic": "Рел.", "weapon": "Меч"}
const NAMES := {"blade": "Оружие", "offhand": "Щит", "armor": "Броня", "cloak": "Плащ", "amulet": "Амулет", "earrings": "Серьги",
	"ring1": "Кольцо", "ring2": "Кольцо", "relic": "Реликвия", "weapon": "Оружие"}
const SILHOUETTES := {
	"blade": "iron_sword", "offhand": "iron_shield", "armor": "steel_mail", "cloak": "travel_cloak",
	"amulet": "mana_amulet", "earrings": "silver_earrings", "ring1": "copper_ring", "ring2": "copper_ring", "relic": "ancient_relic",
}

var slot: String = ""
var item_id: String = ""
var _accepting: bool = false
var _player: PlayerCharacter
var _silhouette: Texture2D
## The shield hand is taken by a two-handed weapon.
var blocked: bool = false

func setup(player: PlayerCharacter, slot_id: String) -> void:
	slot = slot_id
	_player = player
	item_id = str(player.equipment.get(slot, ""))
	blocked = slot == "offhand" and item_id.is_empty() and player.two_handed()
	custom_minimum_size = SIZE
	size = SIZE
	focus_mode = Control.FOCUS_NONE
	expand_icon = false
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var definition := player.get_item_definition(item_id) if not item_id.is_empty() else {}
	var rarity := str(definition.get("rarity", "common"))
	var border: Color = InventoryItemButton.RARITY_COLORS.get(rarity, UiStyle.GOLD) if not item_id.is_empty() else UiStyle.SLOT_EDGE
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := UiStyle.inset(Color("20384c") if state == "hover" else Color("101a2d"), border, 1)
		if not item_id.is_empty():
			box.border_width_bottom = 2
		add_theme_stylebox_override(state, box)
	var icon_id := str(definition.get("icon", item_id))
	icon = UiStyle.Atlas.icon("icons/%s.png" % icon_id) if not item_id.is_empty() and ResourceLoader.exists("res://assets/icons/%s.png" % icon_id) else null
	UiStyle.fit_icon(self, 24)
	disabled = item_id.is_empty()
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	if disabled and SILHOUETTES.has(slot):
		_silhouette = UiStyle.Atlas.icon("icons/%s.png" % SILHOUETTES[slot])
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tooltip_text = "%s: %s" % [NAMES.get(slot, slot), player.get_item_name(item_id) if not item_id.is_empty() else ("занята двуручным оружием" if blocked else "пусто — перетащите сюда предмет")]
	queue_redraw()

func _ready() -> void:
	pressed.connect(func() -> void: unequip_requested.emit(slot))
	mouse_entered.connect(func() -> void: hovered.emit(slot))

func _make_custom_tooltip(_for_text: String) -> Object:
	if _player == null or item_id.is_empty():
		return null
	return ItemTooltip.make(_player, item_id, "%s · клик или перетащите в сумку — снять" % NAMES.get(slot, slot))

func _draw() -> void:
	# An empty slot names itself inside the frame.
	if item_id.is_empty():
		var font := Trim.FONT
		var caption: String = "2 руки" if blocked else str(SHORT.get(slot, NAMES.get(slot, slot)))
		if _silhouette:
			draw_texture_rect(_silhouette, Rect2(7, 2, 16, 16), false, Color("a5bebc95"))
		draw_string(font, Vector2(0, 26), caption, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 9, UiStyle.MUTED)
		if blocked:
			draw_line(Vector2(5, 5), SIZE - Vector2(5, 5), Color(0.6, 0.35, 0.3, 0.6), 1.0)
	if _accepting:
		draw_rect(Rect2(Vector2(1, 1), SIZE - Vector2(2, 2)), UiStyle.TEAL, false, 2.0)

func _get_drag_data(_at: Vector2) -> Variant:
	if item_id.is_empty():
		return null
	InventoryItemButton.show_drag_preview(self)
	return {"kind": "slot", "slot": slot}

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	var kind := str(data.get("slot", "")) if data is Dictionary else ""
	if kind == "weapon":
		kind = "blade"
	var ok: bool = data is Dictionary and data.get("kind", "") == "item" and kind == PlayerCharacter.slot_kind(slot)
	if ok != _accepting:
		_accepting = ok
		queue_redraw()
	return ok

func _drop_data(_at: Vector2, data: Variant) -> void:
	_accepting = false
	queue_redraw()
	equip_requested.emit(str(data.get("item_id", "")), slot)

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		if _accepting:
			_accepting = false
			queue_redraw()
