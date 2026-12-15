extends Node
## Инвентарь: скины, монеты, статистика игрока. Сохраняется в user://save.json

signal changed

const PATH := "user://save.json"
const CASE_PRICE := 500

var coins := 6000
var xp := 0
var equipped := {"ak47": "default", "m4a1s": "default", "awp": "default", "deagle": "default", "knife": "default"}
var owned := {}
var stats := {"kills": 0, "deaths": 0, "damage": 0, "headshots": 0, "matches": 0, "wins": 0, "rounds": 0, "shots": 0, "hits": 0}
var player_name := "Агент"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for w in WeaponsDB.SKIN_WEAPONS:
		owned["%s/default" % w] = true
	load_data()


func level() -> int:
	return 1 + int(xp / 600)


func level_progress() -> float:
	return float(xp % 600) / 600.0


func is_owned(weapon: String, skin: String) -> bool:
	return owned.has("%s/%s" % [weapon, skin])


func skin_of(weapon: String) -> String:
	return str(equipped.get(weapon, "default"))


func equip(weapon: String, skin: String) -> bool:
	if not is_owned(weapon, skin):
		return false
	equipped[weapon] = skin
	save_data()
	changed.emit()
	return true


func buy(weapon: String, skin: String) -> bool:
	if is_owned(weapon, skin):
		return true
	var price := WeaponsDB.skin_price(weapon, skin)
	if coins < price:
		return false
	coins -= price
	owned["%s/%s" % [weapon, skin]] = true
	save_data()
	changed.emit()
	return true


## Открывает кейс: возвращает {"weapon","skin"} или пустой словарь, если не хватает монет.
func open_case() -> Dictionary:
	if coins < CASE_PRICE:
		return {}
	var pool: Array = []
	for w in WeaponsDB.SKIN_WEAPONS:
		for s in WeaponsDB.skins_of(w):
			if s["id"] == "default":
				continue
			# редкость влияет на шанс выпадения
			var weight := int(pow(3.0, 5 - int(s["rarity"])))
			for i in weight:
				pool.append({"weapon": w, "skin": s["id"]})
	var pick: Dictionary = pool[randi() % pool.size()]
	coins -= CASE_PRICE
	if is_owned(pick["weapon"], pick["skin"]):
		# дубликат -> возврат части стоимости
		coins += int(WeaponsDB.skin_price(pick["weapon"], pick["skin"]) * 0.4)
		pick["duplicate"] = true
	else:
		owned["%s/%s" % [pick["weapon"], pick["skin"]]] = true
	save_data()
	changed.emit()
	return pick


func add_match_result(kills: int, deaths: int, damage: int, headshots: int, won: bool, rounds: int) -> Dictionary:
	stats["kills"] += kills
	stats["deaths"] += deaths
	stats["damage"] += damage
	stats["headshots"] += headshots
	stats["matches"] += 1
	stats["rounds"] += rounds
	if won:
		stats["wins"] += 1
	var gained_xp := kills * 12 + damage / 20 + (120 if won else 40)
	var gained_coins := kills * 60 + (900 if won else 350)
	xp += gained_xp
	coins += gained_coins
	save_data()
	changed.emit()
	return {"xp": gained_xp, "coins": gained_coins}


func kd() -> float:
	return float(stats["kills"]) / maxf(1.0, float(stats["deaths"]))


func save_data() -> void:
	var d := {"coins": coins, "xp": xp, "equipped": equipped, "owned": owned.keys(), "stats": stats, "name": player_name}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()


func load_data() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	coins = int(d.get("coins", coins))
	xp = int(d.get("xp", xp))
	player_name = str(d.get("name", player_name))
	if d.has("equipped") and typeof(d["equipped"]) == TYPE_DICTIONARY:
		for k in d["equipped"]:
			equipped[k] = str(d["equipped"][k])
	if d.has("owned") and typeof(d["owned"]) == TYPE_ARRAY:
		for k in d["owned"]:
			owned[str(k)] = true
	if d.has("stats") and typeof(d["stats"]) == TYPE_DICTIONARY:
		for k in d["stats"]:
			stats[k] = int(d["stats"][k])
