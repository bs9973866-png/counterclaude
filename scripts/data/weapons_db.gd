class_name WeaponsDB
extends RefCounted
## Статические данные об оружии и скинах.
## Все названия скинов и их внешний вид придуманы для этого проекта (процедурные шейдеры).

const WEAPONS := {
	"knife": {
		"name": "Штык-нож M9", "short": "M9", "slot": 2, "damage": 40.0, "backstab": 150.0,
		"rate": 0.55, "mag": 0, "reserve": 0, "price": 0, "auto": false, "range": 2.4,
		"speed": 1.08, "kick": 0.0, "spread": 0.0, "spread_inc": 0.0, "pellets": 1,
		"reward": 1500, "reload": 0.0, "scope": false, "team": -1, "draw": 0.45,
	},
	"p9": {
		"name": "P9 Sidearm", "short": "P9", "slot": 1, "damage": 26.0, "rate": 0.16,
		"mag": 13, "reserve": 52, "price": 0, "auto": false, "range": 80.0,
		"speed": 1.0, "kick": 0.9, "spread": 0.006, "spread_inc": 0.004, "pellets": 1,
		"reward": 300, "reload": 1.9, "scope": false, "team": -1, "draw": 0.4, "snd": "p9",
	},
	"deagle": {
		"name": "Desert Eagle", "short": "DEAGLE", "slot": 1, "damage": 53.0, "rate": 0.24,
		"mag": 7, "reserve": 35, "price": 700, "auto": false, "range": 90.0,
		"speed": 0.98, "kick": 3.2, "spread": 0.004, "spread_inc": 0.012, "pellets": 1,
		"reward": 300, "reload": 2.2, "scope": false, "team": -1, "draw": 0.5, "snd": "deagle",
	},
	"ak47": {
		"name": "AK-47", "short": "AK-47", "slot": 0, "damage": 36.0, "rate": 0.1,
		"mag": 30, "reserve": 90, "price": 2700, "auto": true, "range": 120.0,
		"speed": 0.88, "kick": 1.15, "spread": 0.003, "spread_inc": 0.006, "pellets": 1,
		"reward": 300, "reload": 2.4, "scope": false, "team": 0, "draw": 0.6, "snd": "ak47",
	},
	"m4a1s": {
		"name": "M4A1-S", "short": "M4A1-S", "slot": 0, "damage": 33.0, "rate": 0.09,
		"mag": 20, "reserve": 80, "price": 2900, "auto": true, "range": 120.0,
		"speed": 0.9, "kick": 0.85, "spread": 0.002, "spread_inc": 0.005, "pellets": 1,
		"reward": 300, "reload": 2.3, "scope": false, "team": 1, "draw": 0.6, "snd": "m4a1s",
	},
	"awp": {
		"name": "AWP", "short": "AWP", "slot": 0, "damage": 115.0, "rate": 1.45,
		"mag": 5, "reserve": 30, "price": 4750, "auto": false, "range": 200.0,
		"speed": 0.76, "kick": 5.0, "spread": 0.05, "spread_inc": 0.0, "pellets": 1,
		"reward": 100, "reload": 3.4, "scope": true, "team": -1, "draw": 0.9, "snd": "awp",
	},
}

# Оружие, для которого есть скины в инвентаре (порядок = порядок вкладок).
const SKIN_WEAPONS := ["ak47", "m4a1s", "awp", "deagle", "knife"]

const RARITY_NAMES := ["Обычный", "Редкий", "Эпический", "Легендарный", "Тайный", "Золотой"]
const RARITY_COLORS := [
	Color(0.72, 0.76, 0.82), Color(0.30, 0.55, 1.0), Color(0.62, 0.32, 1.0),
	Color(0.95, 0.30, 0.85), Color(1.0, 0.25, 0.25), Color(1.0, 0.82, 0.25),
]
const RARITY_PRICES := [0, 800, 2000, 4500, 9000, 18000]

# pattern: 0 однотонный, 1 полосы, 2 камуфляж, 3 градиент (fade), 4 соты, 5 радуга, 6 молнии
const SKINS := {
	"ak47": [
		{"id": "default", "name": "Заводской", "rarity": 0, "base": Color(0.22, 0.21, 0.2), "accent": Color(0.35, 0.3, 0.25), "pattern": 0, "metal": 0.55, "rough": 0.5, "emit": 0.0},
		{"id": "crimson_web", "name": "Багровая паутина", "rarity": 2, "base": Color(0.08, 0.02, 0.03), "accent": Color(0.95, 0.1, 0.12), "pattern": 4, "metal": 0.6, "rough": 0.35, "emit": 0.15},
		{"id": "neon_circuit", "name": "Неоновая схема", "rarity": 3, "base": Color(0.03, 0.05, 0.1), "accent": Color(0.0, 1.0, 0.85), "pattern": 6, "metal": 0.7, "rough": 0.25, "emit": 0.9},
		{"id": "frostbite", "name": "Обморожение", "rarity": 1, "base": Color(0.75, 0.88, 0.98), "accent": Color(0.25, 0.5, 0.85), "pattern": 2, "metal": 0.4, "rough": 0.45, "emit": 0.0},
		{"id": "jungle_wrap", "name": "Джунгли", "rarity": 1, "base": Color(0.13, 0.25, 0.1), "accent": Color(0.34, 0.28, 0.12), "pattern": 2, "metal": 0.2, "rough": 0.7, "emit": 0.0},
	],
	"m4a1s": [
		{"id": "default", "name": "Заводской", "rarity": 0, "base": Color(0.18, 0.19, 0.22), "accent": Color(0.3, 0.32, 0.38), "pattern": 0, "metal": 0.6, "rough": 0.45, "emit": 0.0},
		{"id": "cyber_hex", "name": "Кибер-соты", "rarity": 3, "base": Color(0.05, 0.02, 0.12), "accent": Color(0.75, 0.2, 1.0), "pattern": 4, "metal": 0.7, "rough": 0.25, "emit": 0.8},
		{"id": "golden_coil", "name": "Золотая спираль", "rarity": 4, "base": Color(0.12, 0.09, 0.02), "accent": Color(1.0, 0.78, 0.2), "pattern": 1, "metal": 0.95, "rough": 0.2, "emit": 0.1},
		{"id": "nightfall", "name": "Сумерки", "rarity": 2, "base": Color(0.02, 0.02, 0.08), "accent": Color(0.2, 0.3, 0.9), "pattern": 3, "metal": 0.5, "rough": 0.35, "emit": 0.3},
		{"id": "sand_dune", "name": "Песчаная дюна", "rarity": 1, "base": Color(0.55, 0.45, 0.28), "accent": Color(0.7, 0.58, 0.36), "pattern": 2, "metal": 0.25, "rough": 0.65, "emit": 0.0},
	],
	"awp": [
		{"id": "default", "name": "Заводской", "rarity": 0, "base": Color(0.17, 0.22, 0.16), "accent": Color(0.28, 0.33, 0.22), "pattern": 0, "metal": 0.45, "rough": 0.55, "emit": 0.0},
		{"id": "venom_fade", "name": "Ядовитый градиент", "rarity": 4, "base": Color(0.05, 0.3, 0.05), "accent": Color(0.7, 1.0, 0.1), "pattern": 3, "metal": 0.65, "rough": 0.25, "emit": 0.4},
		{"id": "ice_shard", "name": "Ледяной осколок", "rarity": 3, "base": Color(0.55, 0.8, 1.0), "accent": Color(1.0, 1.0, 1.0), "pattern": 6, "metal": 0.8, "rough": 0.15, "emit": 0.3},
		{"id": "gilded", "name": "Позолоченная", "rarity": 5, "base": Color(0.9, 0.7, 0.15), "accent": Color(1.0, 0.9, 0.5), "pattern": 1, "metal": 1.0, "rough": 0.15, "emit": 0.1},
		{"id": "ember", "name": "Уголёк", "rarity": 2, "base": Color(0.1, 0.02, 0.0), "accent": Color(1.0, 0.4, 0.05), "pattern": 3, "metal": 0.5, "rough": 0.4, "emit": 0.6},
	],
	"deagle": [
		{"id": "default", "name": "Заводской", "rarity": 0, "base": Color(0.5, 0.5, 0.52), "accent": Color(0.65, 0.65, 0.68), "pattern": 0, "metal": 0.9, "rough": 0.3, "emit": 0.0},
		{"id": "blaze_fade", "name": "Пламенный градиент", "rarity": 4, "base": Color(1.0, 0.75, 0.05), "accent": Color(0.9, 0.1, 0.0), "pattern": 3, "metal": 0.8, "rough": 0.2, "emit": 0.35},
		{"id": "cobalt_disco", "name": "Кобальтовое диско", "rarity": 3, "base": Color(0.05, 0.1, 0.5), "accent": Color(0.5, 0.85, 1.0), "pattern": 5, "metal": 0.85, "rough": 0.2, "emit": 0.4},
		{"id": "carbon", "name": "Карбон", "rarity": 1, "base": Color(0.05, 0.05, 0.06), "accent": Color(0.2, 0.2, 0.24), "pattern": 4, "metal": 0.6, "rough": 0.35, "emit": 0.0},
	],
	"knife": [
		{"id": "default", "name": "Сталь", "rarity": 0, "base": Color(0.7, 0.72, 0.75), "accent": Color(0.85, 0.87, 0.9), "pattern": 0, "metal": 1.0, "rough": 0.25, "emit": 0.0},
		{"id": "fade_rainbow", "name": "Радужный градиент", "rarity": 5, "base": Color(0.9, 0.3, 0.6), "accent": Color(0.3, 0.6, 1.0), "pattern": 5, "metal": 0.9, "rough": 0.2, "emit": 0.25},
		{"id": "crimson_tiger", "name": "Багровый тигр", "rarity": 4, "base": Color(0.45, 0.02, 0.03), "accent": Color(0.05, 0.0, 0.0), "pattern": 1, "metal": 0.85, "rough": 0.3, "emit": 0.1},
		{"id": "obsidian", "name": "Обсидиан", "rarity": 3, "base": Color(0.03, 0.03, 0.05), "accent": Color(0.4, 0.1, 0.8), "pattern": 6, "metal": 0.9, "rough": 0.12, "emit": 0.5},
		{"id": "emerald_wave", "name": "Изумрудная волна", "rarity": 2, "base": Color(0.02, 0.35, 0.2), "accent": Color(0.4, 1.0, 0.7), "pattern": 3, "metal": 0.9, "rough": 0.18, "emit": 0.3},
	],
}


static func get_weapon(id: String) -> Dictionary:
	return WEAPONS[id]


static func skins_of(weapon: String) -> Array:
	if SKINS.has(weapon):
		return SKINS[weapon]
	return [{"id": "default", "name": "Заводской", "rarity": 0, "base": Color(0.2, 0.2, 0.22), "accent": Color(0.4, 0.4, 0.45), "pattern": 0, "metal": 0.6, "rough": 0.45, "emit": 0.0}]


static func get_skin(weapon: String, skin_id: String) -> Dictionary:
	var list: Array = skins_of(weapon)
	for s in list:
		if s["id"] == skin_id:
			return s
	return list[0]


static func skin_price(weapon: String, skin_id: String) -> int:
	var s: Dictionary = get_skin(weapon, skin_id)
	return RARITY_PRICES[s["rarity"]]
