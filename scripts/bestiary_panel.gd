extends PanelContainer
class_name BestiaryPanel

## The field guide shares paintings and move descriptions with combat.
## A rare encounter adds a leaf to the book only after it has been seen.
const Beasts := preload("res://scripts/beast_atlas.gd")
const Moves := preload("res://scripts/foe_moves.gd")
const Trim := preload("res://scripts/hud_trim.gd")
const LEGENDS := {
	"slime_king": "slime", "dusk_wolf": "wolf", "giant_toad": "toad",
	"stone_crab": "crab", "rock_breaker": "golem", "spark_hound": "ember_hound",
}
const FIXED_FORMS := {
	"adit_guardian": "golem", "pattern_anchor": "wisp", "devourer": "shade",
	"cistern_keeper": "toad", "storm_warden": "sentinel",
}
const SPECIAL := {
	"adit_guardian": ["Старая штольня", "Кристаллы вырастают вокруг героя. В шестиугольнике остаётся проход."],
	"tower_champion": ["Башня испытаний", "Получает свойства этажа. На исходе сил добавляет внешнее кольцо после взмаха."],
	"pattern_anchor": ["Глубокие разломы", "Питает щит Пожирателя. Разбейте все три якоря, чтобы снова ранить босса."],
	"abyss_mirror": ["Легендарная экспедиция", "Одно из двух отражений Хранителя Бездны. Прозрачные доспехи выдают копию."],
	"abyss": ["Легендарная экспедиция", "На половине здоровья призывает два отражения. Следите за молниями у ног."],
	"devourer": ["Глубокие разломы", "Сломайте три якоря, чтобы снять щит. На поле падают кристаллы."],
	"vault_warden": ["Хранилище экспедиции", "В разных хранилищах стражи получают силу разных стихий."],
	"cistern_keeper": ["Подземная цистерна", "Заманивает к себе в последнем зале цистерны."],
	"storm_warden": ["Грозовой остров", "Пока страж атакует, на острове продолжают бить молнии."],
}

var entry_list: VBoxContainer
var selected := ""
var painting: TextureRect
var weakness: Label
var _catalog: Dictionary
var _seen: Dictionary
var _filter := 0
var _tabs: Array[Button] = []
var _rows := {}
var _clock := 0.0
var _book: Control
var _scroll: ScrollContainer
var _count: Label
var _title: Label
var _kind: Label
var _region: Label
var _resistance: Label
var _move: Label
var _hint: Label
var _attack: Label
var _stage: Label
var _accent := UiStyle.GOLD

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(false, 9))
	var page := Control.new()
	add_child(page)
	_count = _line(page, 4, 0, 184, 20, 14, UiStyle.TITLE)
	for i in 3:
		var tab := Button.new()
		tab.text = ["Все", "Открыты", "Боссы"][i]
		tab.toggle_mode = true
		tab.add_theme_font_size_override("font_size", 10)
		UiStyle.small_toggle(tab)
		tab.pressed.connect(_show_filter.bind(i))
		page.add_child(tab)
		tab.position = Vector2([1, 49, 127][i], 24)
		tab.size = Vector2([44, 74, 62][i], 23)
		_tabs.append(tab)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(1, 52)
	_scroll.size = Vector2(189, 263)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	page.add_child(_scroll)
	entry_list = VBoxContainer.new()
	entry_list.size_flags_horizontal = SIZE_EXPAND_FILL
	entry_list.add_theme_constant_override("separation", 2)
	_scroll.add_child(entry_list)

	_book = Control.new()
	page.add_child(_book)
	_book.position = Vector2(199, 1)
	_book.size = Vector2(397, 314)
	var sky := MenuTabs.landscape(Rect2(90, 110, 1250, 495), 153, Color("978bb2"))
	_book.add_child(sky)
	sky.size = Vector2(397, 153)
	sky.draw.connect(_draw_sky.bind(sky))
	Trim.mount(sky)
	painting = TextureRect.new()
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	painting.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	painting.mouse_filter = MOUSE_FILTER_IGNORE
	painting.size = Vector2(128, 119)
	_book.add_child(painting)
	_stage = _line(_book, 4, 130, 143, 17, 10, UiStyle.TITLE)
	_stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kind = _line(_book, 153, 10, 234, 14, 11, UiStyle.TEAL)
	_title = _line(_book, 152, 26, 236, 26, 18, UiStyle.TITLE)
	_region = _line(_book, 153, 53, 232, 29, 11, UiStyle.TEXT)
	weakness = _line(_book, 153, 83, 232, 29, 11, Color("a6f2cb"))
	_resistance = _line(_book, 153, 113, 232, 29, 11, Color("b5defc"))
	_move = _line(_book, 10, 161, 376, 23, 16, UiStyle.TITLE)
	_hint = _line(_book, 10, 184, 376, 43, 13, UiStyle.TEXT)
	_attack = _line(_book, 10, 232, 376, 77, 12, UiStyle.MUTED)
	_book.draw.connect(_draw_lines)
	hide()

func _line(parent: Control, x: int, y: int, w: int, h: int, px: int, tint: Color) -> Label:
	var line := Trim.label("", px, tint)
	parent.add_child(line)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.position = Vector2(x, y)
	line.size = Vector2(w, h)
	line.add_theme_constant_override("line_spacing", 0)
	line.add_theme_color_override("font_outline_color", Color("100c22cc"))
	line.add_theme_constant_override("outline_size", 2)
	return line

func _draw_lines() -> void:
	_book.draw_rect(Rect2(0, 157, 397, 68), Color(_accent, 0.07))
	_book.draw_rect(Rect2(0, 157, 1.5, 68), _accent)
	_book.draw_line(Vector2(15, 310), Vector2(382, 310), Color(UiStyle.GOLD, 0.32))
	Trim.crest(_book, Vector2(198, 309), 37)

func _draw_sky(sky: Control) -> void:
	sky.draw_rect(Rect2(0, 0, 397, 153), Color("160f2588"))
	sky.draw_rect(Rect2(146, 0, 251, 153), Color("100e23c9"))
	var at := Vector2(76, 72)
	for r in [53, 59, 62]:
		sky.draw_arc(at, r, 0, TAU, 96, Color("fbd99d94"), 0.7, true)
	for i in 24:
		var ray := Vector2.UP.rotated(i * TAU / 24)
		sky.draw_line(at + ray * 55, at + ray * 58, UiStyle.GOLD, 0.65, true)
		if i % 6 == 0:
			Trim.jewel(sky, at + ray * 60, 3.5)

func populate(entries: Dictionary, discovered: Dictionary) -> void:
	_catalog = entries.duplicate()
	_seen = discovered
	for id in Beasts.SPECIAL_NAMES:
		if not discovered.get(id, false):
			continue
		var leaf: Dictionary = entries.get(LEGENDS.get(id, FIXED_FORMS.get(id, "")), {}).duplicate()
		leaf.name = Beasts.SPECIAL_NAMES[id]
		if SPECIAL.has(id):
			leaf.habitat = SPECIAL[id][0]
			leaf.attack = SPECIAL[id][1]
		_catalog[id] = leaf
	_show_filter(0)

func _show_filter(index: int) -> void:
	_filter = index
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == index)
	for child in entry_list.get_children():
		entry_list.remove_child(child)
		child.queue_free()
	_rows.clear()
	var known := []
	var hidden := []
	for id in _catalog:
		if _seen.get(id, false):
			known.append(id)
		else:
			hidden.append(id)
	_count.text = "Встречено   %d  /  %d" % [known.size(), _catalog.size()]
	for id in known + hidden:
		var seen := bool(_seen.get(id, false))
		if (_filter == 1 and not seen) or (_filter == 2 and not id in Moves.BOSSES):
			continue
		if not seen:
			var label := Trim.label("   ?     Не обнаружен", 11, Color("978da9"))
			label.custom_minimum_size.y = 23
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			entry_list.add_child(label)
			continue
		var button := Button.new()
		button.text = str(_catalog[id].get("name", id))
		button.toggle_mode = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.clip_text = true
		button.add_theme_font_override("font", Trim.FONT)
		button.add_theme_font_size_override("font_size", 11 if button.text.length() > 19 else 12)
		UiStyle.small_toggle(button)
		button.icon = Beasts.portrait(id)
		UiStyle.fit_icon(button, 25)
		button.custom_minimum_size.y = 32
		button.pressed.connect(select.bind(id))
		entry_list.add_child(button)
		_rows[id] = button
	if _rows.is_empty():
		select("")
		return
	select(selected if _rows.has(selected) else _rows.keys()[0])
	_reveal_selection.call_deferred()

func _reveal_selection() -> void:
	# A second filter change in this frame may have replaced every button.
	if _rows.has(selected):
		_scroll.ensure_control_visible(_rows[selected])

func select(id: String) -> void:
	if not id.is_empty() and not _rows.has(id):
		return
	selected = id
	_clock = 0.0
	for key in _rows:
		_rows[key].set_pressed_no_signal(id == key)
	if id.is_empty():
		_accent = UiStyle.GOLD
		painting.texture = null
		_kind.text = "ПОЛЕВОЙ ДНЕВНИК"
		_title.text = "Следы в небе"
		_region.text = "Здесь появятся записи о встреченных противниках."
		weakness.text = ""
		_resistance.text = ""
		_move.text = "Как открыть запись"
		_hint.text = "Подойдите к противнику. Достаточно увидеть его вблизи."
		_attack.text = "У каждого противника свой замах. После встречи здесь можно изучить его движения, уязвимости и способы уклонения."
		_stage.text = "Не обнаружен"
	else:
		var entry: Dictionary = _catalog[id]
		var move: Array = Moves.MOVES[id]
		_accent = Moves.TINTS[move[2]]
		_kind.text = "ЛЕГЕНДА" if LEGENDS.has(id) else ("БОСС" if id in Moves.BOSSES else "СУЩЕСТВО")
		_title.text = str(entry.name)
		_title.add_theme_font_size_override("font_size", 16 if _title.text.length() > 20 else 18)
		_region.text = str(entry.get("habitat", ""))
		weakness.text = "Слабость   " + str(entry.get("weakness", "Зависит от облика"))
		_resistance.text = "Защита   " + str(entry.get("resistance", "Зависит от облика"))
		_move.text = "%s   ·   %s с" % [move[0], ("%.2f" % float(move[4])).replace(".", ",")]
		_hint.text = move[1]
		_attack.text = str(entry.get("attack", ""))
		_animate()
	_move.add_theme_color_override("font_color", _accent)
	_book.queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or selected.is_empty():
		return
	_clock += delta
	_animate()

func _animate() -> void:
	var windup := float(Moves.MOVES[selected][4])
	var t := fmod(_clock, 2.4 + windup)
	var pose := 0
	if t > 1.4 and t < 1.4 + windup:
		pose = 2
	elif t >= 1.4 + windup and t < 1.8 + windup:
		pose = 3
	elif t > 0.95 and t <= 1.4 or t >= 1.8 + windup and t < 2.05 + windup:
		pose = 1
	painting.texture = Beasts.pose(selected, pose)
	painting.position = Vector2([12, 12, 17, 7][pose], 10 + 2.0 * sin(t * 4.0))
	_stage.text = ["Стойка", "Шаг", "Замах", "Удар"][pose]
