extends RefCounted

## Each background teaches one opening technique. Gear and subsequent
## lessons remain interchangeable. Loading a save never grants a second kit.
const Tableau := preload("res://scripts/hero_tableau.gd")
const IDS := ["blade", "ranger", "mystic"]
const PATHS := {
	"blade": {
		"title": "Мечник", "color": Color("ffac73"),
		"kit": ["traveler_sword", "wooden_shield"], "equipment": "Меч и щит",
		"skill": "lunge", "technique": "Выпад",
		"action": "Пронзает врагов в рывке.",
		"hint": "F — парирование и ответный удар.",
	},
	"ranger": {
		"title": "Следопыт", "color": Color("75e7b5"),
		"kit": ["hunting_bow"], "equipment": "Охотничий лук",
		"skill": "snare", "technique": "Капкан",
		"action": "Обездвиживает врага на 2,5 с.",
		"hint": "Удерживайте ЛКМ для точного выстрела.",
	},
	"mystic": {
		"title": "Мистик", "color": Color("b0baff"),
		"kit": ["apprentice_staff"], "equipment": "Посох ученика",
		"skill": "shockwave", "technique": "Сотрясение",
		"action": "Оглушает врагов вокруг героя.",
		"hint": "До пробуждения магии ПКМ отталкивает врага.",
	},
}

static func valid_id(id: String) -> String:
	return id if PATHS.has(id) else "blade"

static func title(id: String) -> String:
	return PATHS[valid_id(id)].title

## Draw the same costume as the creation cards. Keep one still per hero
## and gender, so opening the journal and dialogue never spins up extra
## animations. The window owns these six small, one-shot canvases.
static var _portraits := {}

static func portrait(id: String, gender: String) -> AtlasTexture:
	id = valid_id(id)
	gender = "f" if gender == "f" else "m"
	var key := id + gender
	if not _portraits.has(key):
		var view := SubViewport.new()
		view.size = Vector2i(320, 320)
		view.disable_3d = true
		view.gui_disable_input = true
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		var stage := Tableau.new()
		stage.scale = Vector2.ONE * 3.36
		stage.position = Vector2(-104, 0)
		view.add_child(stage)
		stage.setup(id, gender, true)
		var tile := AtlasTexture.new()
		tile.atlas = view.get_texture()
		tile.region = Rect2(0, 0, 320, 320)
		_portraits[key] = tile
		var tree := Engine.get_main_loop() as SceneTree
		tree.root.add_child.call_deferred(view)
	return _portraits[key]

## At a milestone choose one of the three disciplines. Each row is independent
## of both the opening kit and the points spent in the original talent tree.
const MILESTONES := [2, 4, 7, 10]
const TRAITS := {
	2: {
		"blade": ["Натиск", "Урон в ближнем бою +2", "skill_slash"],
		"ranger": ["Острое перо", "Урон стрел +2", "skill_volley"],
		"mystic": ["Искра", "Урон заклинаний +3", "skill_ball_lightning"],
	},
	4: {
		"blade": ["Кольчуга", "Броня +2", "skill_toughness"],
		"ranger": ["Быстрый шаг", "Перезарядка переката −15%", "skill_dodge"],
		"mystic": ["Источник", "Восстановление маны +2/с", "mana_potion"],
	},
	7: {
		"blade": ["Кровь за кровь", "Удар мечом лечит на 2 ОЗ", "skill_lifeblood"],
		"ranger": ["Зоркий глаз", "Шанс критического удара +6%", "skill_keen_eye"],
		"mystic": ["Ритм", "Перезарядка заклинаний −12%", "skill_imbue"],
	},
	10: {
		"blade": ["Рубеж", "Парирование лечит на 6% ОЗ", "guard_shield"],
		"ranger": ["Рывок ветра", "После переката урон оружия +20% на 2 с", "wind_rune"],
		"mystic": ["Звёздный щит", "Поглощает 25% урона от 4 ед. за 5 маны", "sky_seal"],
	},
}

static func restored_choices(raw: Variant, level: int) -> Dictionary:
	var choices := {}
	if raw is Dictionary:
		for tier in MILESTONES:
			var id: Variant = raw.get(str(tier), "")
			if level >= tier and id is String and id in IDS:
				choices[str(tier)] = id
	return choices
