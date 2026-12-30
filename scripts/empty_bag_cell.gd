extends Control
class_name EmptyBagCell

## An empty square in the bag grid (also a drop target for worn items).

func _init() -> void:
	custom_minimum_size = InventoryItemButton.CELL
	mouse_filter = Control.MOUSE_FILTER_PASS

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, InventoryItemButton.CELL)
	draw_rect(rect, Color("0f152875"))
	draw_rect(rect, Color("7e809e54"), false, 1.0)
	draw_rect(Rect2(1, 1, rect.size.x - 2, 2), Color("080b2390"))

func _bag() -> BagDropArea:
	var node := get_parent()
	while node != null and not node is BagDropArea:
		node = node.get_parent()
	return node as BagDropArea

func _can_drop_data(at: Vector2, data: Variant) -> bool:
	var bag := _bag()
	return bag != null and bag._can_drop_data(at, data)

func _drop_data(at: Vector2, data: Variant) -> void:
	_bag()._drop_data(at, data)
