extends Node
## Матч: мир, акторы, раунды (до 8, смена сторон после 4-го), закладка/обезвреживание бомбы,
## экономика, закупка ботов, режим «Полигон».

const MAX_ROUNDS := 8
const WIN_ROUNDS := 5
const FREEZE_TIME := 8.0
const ROUND_TIME := 100.0
const BUY_EXTRA := 12.0
const BOMB_TIME := 35.0
const PLANT_TIME := 3.0
const DEFUSE_TIME := 10.0
const DEFUSE_KIT_TIME := 5.0
const END_DELAY := 5.0
const BOT_NAMES := ["Рекс", "Вега", "Лис", "Орион", "Тень", "Шторм", "Ворон", "Искра", "Север", "Атлас", "Мираж", "Комета"]

var polygon := false
var map: MapBuilder
var world: Node3D
var fx_root: Node3D
var player: Player
var actors: Array = []
var bots: Array = []
var hud: Hud

var score := [0, 0]            # по отрядам: 0 — игрок, 1 — противник
var squad_side := [0, 1]       # сторона отряда: 0 = атака, 1 = оборона
var round_no := 0
var phase := "none"            # select | freeze | live | ended | over
var phase_t := 0.0
var time_left := ROUND_TIME
var loss_streak := [0, 0]
var round_over := false
var plan_site := "A"
var _rush_done := false

var bomb_planted := false
var bomb_dropped := false
var bomb_pos := Vector3.ZERO
var bomb_time_left := BOMB_TIME
var bomb_node: Node3D
var _bomb_led: StandardMaterial3D
var _bomb_light: OmniLight3D
var _beep_t := 0.0
var plant_prog := 0.0
var defuse_prog := 0.0
var defuser: Actor = null

var use_prompt := ""
var use_action_name := "ДЕЙСТВИЕ"
var use_progress := 0.0

var _clock := 0.0
var _sun: DirectionalLight3D
var _name_pool: Array = []


func _ready() -> void:
	polygon = GameState.mode == "polygon"
	_name_pool = BOT_NAMES.duplicate()
	_name_pool.shuffle()
	_build_world()
	apply_graphics()
	Sfx.prewarm(["ak47", "m4a1s", "awp", "deagle", "p9", "knife", "hit", "step", "reload", "hurt", "death", "kill", "headshot", "empty", "draw", "swap", "buy"])
	Sfx.play_music("match")
	if polygon:
		_start_polygon()
	else:
		_create_player(1)
		hud = _make_hud()
		var t := GameState.player_team
		if t == 2:
			phase = "select"
			hud.open_team_select(false)
		else:
			choose_side(t)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	var vp := get_viewport()
	if vp:
		vp.scaling_3d_scale = 1.0
		vp.msaa_3d = Viewport.MSAA_DISABLED
	Sfx.play_music("menu")


func clock_now() -> float:
	return _clock


func side_of(squad: int) -> int:
	return squad_side[squad]


func apply_graphics() -> void:
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = Settings.render_scale
	var modes := [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
	vp.msaa_3d = modes[clampi(Settings.msaa, 0, 2)]
	if _sun:
		_sun.shadow_enabled = Settings.shadows
	Engine.max_fps = Settings.fps_cap


# ------------------------------------------------------------------ построение мира

func _build_world() -> void:
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	fx_root = Node3D.new()
	fx_root.name = "Fx"
	world.add_child(fx_root)

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.45, 0.82)
	sky_mat.sky_horizon_color = Color(0.86, 0.78, 0.64)
	sky_mat.ground_horizon_color = Color(0.86, 0.78, 0.64)
	sky_mat.ground_bottom_color = Color(0.45, 0.38, 0.28)
	sky_mat.sun_angle_max = 25.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.84, 0.76, 0.62)
	env.fog_density = 0.004
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-48, -35, 0)
	_sun.light_color = Color(1.0, 0.93, 0.8)
	_sun.light_energy = 1.35
	_sun.shadow_enabled = Settings.shadows
	_sun.directional_shadow_max_distance = 70.0
	world.add_child(_sun)

	map = MapBuilder.new()
	if polygon:
		map.build_polygon(world)
	else:
		map.build_dune(world)


func _make_hud() -> Hud:
	var h := Hud.new()
	h.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(h)
	h.setup(self, player, polygon)
	h.touch_layer.process_mode = Node.PROCESS_MODE_PAUSABLE
	return h


func _create_player(side: int) -> void:
	player = Player.new()
	player.setup(side, Inventory.player_name, fx_root)
	player.squad = 0
	world.add_child(player)
	player._ready_player()
	player.died.connect(_on_actor_died)
	actors.append(player)


func _create_bot(squad: int, side: int) -> Bot:
	var b := Bot.new()
	var nm: String = _name_pool.pop_back() if _name_pool.size() > 0 else "Бот"
	b.setup(side, nm, fx_root)
	b.squad = squad
	b.map = map
	b.diff = Settings.difficulty
	b.get_enemies = Callable(self, "enemies_of")
	for w in WeaponsDB.SKIN_WEAPONS:
		var list: Array = WeaponsDB.skins_of(w)
		b.skins[w] = list[randi() % list.size()]["id"]
	world.add_child(b)
	b.died.connect(_on_actor_died)
	actors.append(b)
	bots.append(b)
	return b


func enemies_of(a: Actor) -> Array:
	var out: Array = []
	for x in actors:
		var o: Actor = x
		if o.alive and o.team != a.team:
			out.append(o)
	return out


# ------------------------------------------------------------------ матч «Закладка бомбы»

func choose_side(side: int) -> void:
	squad_side = [side, 1 - side]
	score = [0, 0]
	round_no = 0
	loss_streak = [0, 0]
	if bots.is_empty():
		for i in 4:
			_create_bot(0, side)
		for i in 5:
			_create_bot(1, 1 - side)
	else:
		for a in actors:
			var act: Actor = a
			act.set_team(squad_side[act.squad])
			act.kills = 0
			act.deaths = 0
			act.damage_total = 0
			act.headshots = 0
			act.shots_fired = 0
			act.shots_hit = 0
	player.kills = 0
	player.deaths = 0
	player.damage_total = 0
	player.headshots = 0
	player.shots_fired = 0
	player.shots_hit = 0
	_start_round()


func _start_round() -> void:
	round_no += 1
	round_over = false
	phase = "freeze"
	phase_t = FREEZE_TIME
	time_left = ROUND_TIME
	bomb_planted = false
	bomb_dropped = false
	plant_prog = 0.0
	defuse_prog = 0.0
	defuser = null
	_rush_done = false
	if bomb_node and is_instance_valid(bomb_node):
		bomb_node.queue_free()
		bomb_node = null
	Fx.clear_decals()
	plan_site = "A" if randf() < 0.5 else "B"
	var half_reset := (round_no == 1 or round_no == MAX_ROUNDS / 2 + 1)
	var idx := [0, 0]
	for a in actors:
		var act: Actor = a
		var side: int = squad_side[act.squad]
		if act.team != side:
			act.set_team(side)
		if half_reset:
			act.money = 800
		var spawn := map.spawn_for_team(side, idx[act.squad])
		idx[act.squad] += 1
		var face := -PI * 0.5 if side == 0 else PI * 0.5
		var keep := (not half_reset) and bool(act.get_meta("survived", false))
		act.reset_round(spawn, face, keep)
		act.frozen = true
		act.set_meta("survived", false)
	# бомбу получает случайный атакующий
	var attackers: Array = actors.filter(func(x): return x.team == 0)
	if attackers.size() > 0:
		var carrier: Actor = attackers[randi() % attackers.size()]
		carrier.has_bomb = true
	for a in bots:
		_bot_buy(a)
	_assign_goals()
	if player.has_bomb:
		hud.show_banner("У ВАС БОМБА", UI.ACCENT, 2.5)
	else:
		hud.show_banner("РАУНД %d" % round_no, Color.WHITE, 2.5)
	Sfx.play("round_start")


func _go_live() -> void:
	phase = "live"
	for a in actors:
		(a as Actor).frozen = false
	hud.show_banner("В БОЙ!", UI.ACCENT, 1.5)


func can_buy() -> bool:
	if polygon:
		return player != null and player.alive
	if player == null or not player.alive:
		return false
	if phase == "freeze":
		return true
	return phase == "live" and (ROUND_TIME - time_left) < BUY_EXTRA and not bomb_planted


func buy(item: String) -> bool:
	if not can_buy():
		return false
	var cost := 0
	match item:
		"kevlar":
			cost = 650
		"kevlar_helmet":
			cost = 1000
		"kit":
			cost = 400
		_:
			cost = int(WeaponsDB.get_weapon(item)["price"])
	if not polygon and player.money < cost:
		return false
	match item:
		"kevlar":
			player.armor = 100
		"kevlar_helmet":
			player.armor = 100
			player.has_helmet = true
		"kit":
			player.has_kit = true
		_:
			player.give_weapon(item)
	if not polygon:
		player.money -= cost
	Sfx.play("buy")
	return true


func _bot_buy(b: Actor) -> void:
	var side: int = b.team
	var money: int = b.money
	var primary := ""
	if b.weapons[0] == "":
		if money >= 4750 and randf() < 0.2:
			primary = "awp"
		elif side == 0 and money >= 2700:
			primary = "ak47"
		elif side == 1 and money >= 2900:
			primary = "m4a1s"
	if primary != "":
		b.give_weapon(primary)
		b.money -= int(WeaponsDB.get_weapon(primary)["price"])
	elif b.weapons[0] == "" and b.money >= 700 and randf() < 0.45 and not b.has_weapon("deagle"):
		b.give_weapon("deagle")
		b.money -= 700
	if b.armor < 100:
		if b.money >= 1000 and randf() < 0.85:
			b.armor = 100
			b.has_helmet = true
			b.money -= 1000
		elif b.money >= 650:
			b.armor = 100
			b.money -= 650
	if side == 1 and not b.has_kit and b.money >= 400 and randf() < 0.6:
		b.has_kit = true
		b.money -= 400


# ------------------------------------------------------------------ цели ботов

func _site_pos(id: String) -> Vector3:
	return map.sites[id]["pos"]


func site_at(pos: Vector3) -> String:
	for sid in map.sites:
		var s: Dictionary = map.sites[sid]
		var sp: Vector3 = s["pos"]
		if Vector2(pos.x - sp.x, pos.z - sp.z).length() < float(s["radius"]):
			return sid
	return ""


func _assign_goals() -> void:
	var ci := 0
	var nearest_def: Bot = null
	var nearest_d := 1e9
	var nearest_pick: Bot = null
	var pick_d := 1e9
	for x in bots:
		var b: Bot = x
		if not b.alive:
			continue
		if b.team == 1 and bomb_planted:
			var d := b.global_position.distance_to(bomb_pos)
			if d < nearest_d:
				nearest_d = d
				nearest_def = b
		if b.team == 0 and bomb_dropped:
			var d2 := b.global_position.distance_to(bomb_pos)
			if d2 < pick_d:
				pick_d = d2
				nearest_pick = b
	for x in bots:
		var b: Bot = x
		if not b.alive:
			continue
		b.watch_yaw = -PI * 0.5 if b.team == 0 else PI * 0.5
		if b.team == 0:
			if bomb_planted:
				b.set_goal(map.random_point_near(bomb_pos + Vector3(-4, 0, 0), 9.0), 3.0)
			elif b.has_bomb:
				b.set_goal(map.random_point_near(_site_pos(plan_site), 2.5), 3.0)
			elif bomb_dropped and b == nearest_pick:
				b.set_goal(bomb_pos, 1.2)
			elif randi() % 5 == 0:
				b.set_goal(map.random_point_near(Vector3(-4, 0, 0), 4.0), 3.0)
			else:
				b.set_goal(map.random_point_near(_site_pos(plan_site) + Vector3(-5, 0, 0), 7.0), 3.0)
		else:
			if bomb_planted:
				if b == nearest_def:
					b.set_goal(bomb_pos, 1.6)
				else:
					b.set_goal(map.random_point_near(bomb_pos + Vector3(7, 0, 0), 6.0), 3.0)
			else:
				var k := ci % 3
				ci += 1
				if k == 0:
					b.set_goal(map.random_point_near(_site_pos("A") + Vector3(9, 0, 0), 5.0), 2.5)
				elif k == 1:
					b.set_goal(map.random_point_near(_site_pos("B") + Vector3(9, 0, 0), 5.0), 2.5)
				else:
					b.set_goal(map.random_point_near(Vector3(12, 0, 0), 6.0), 2.5)


func _rush_attackers() -> void:
	for x in bots:
		var b: Bot = x
		if b.alive and b.team == 0 and not b.has_bomb:
			b.set_goal(map.random_point_near(_site_pos(plan_site), 6.0), 3.0)
		elif b.alive and b.team == 0 and b.has_bomb:
			b.set_goal(map.random_point_near(_site_pos(plan_site), 2.0), 3.0)


# ------------------------------------------------------------------ игровой цикл

func _physics_process(delta: float) -> void:
	_clock += delta
	if polygon:
		_poly_tick()
		return
	match phase:
		"freeze":
			phase_t -= delta
			if phase_t <= 0.0:
				_go_live()
		"live":
			if not bomb_planted:
				time_left -= delta
				if time_left < 45.0 and not _rush_done:
					_rush_done = true
					_rush_attackers()
			_bot_actions()
			_bomb_logic(delta)
			_check_round_end()
		"ended":
			phase_t -= delta
			if phase_t <= 0.0:
				_after_round()
	_update_prompt()


func timer_text() -> String:
	if phase == "freeze":
		return "ЗАКУП 0:%02d" % maxi(0, int(ceil(phase_t)))
	var t := bomb_time_left if bomb_planted else time_left
	t = maxf(t, 0.0)
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


func _bot_actions() -> void:
	for x in bots:
		var b: Bot = x
		if not b.alive:
			continue
		if b.team == 0 and b.has_bomb and not bomb_planted:
			b.use_held = site_at(b.global_position) != "" and b.target == null
		elif b.team == 1 and bomb_planted:
			b.use_held = b.global_position.distance_to(bomb_pos) < 2.3 and b.target == null
		else:
			b.use_held = false


func _bomb_logic(delta: float) -> void:
	# подбор брошенной бомбы
	if bomb_dropped:
		for a in actors:
			var act: Actor = a
			if act.alive and act.team == 0 and act.global_position.distance_to(bomb_pos) < 1.6:
				act.has_bomb = true
				bomb_dropped = false
				if bomb_node and is_instance_valid(bomb_node):
					bomb_node.queue_free()
					bomb_node = null
				Sfx.play("beep")
				_assign_goals()
				break
	if not bomb_planted:
		var planter: Actor = null
		for a in actors:
			var act: Actor = a
			if act.alive and act.has_bomb and act.team == 0 and act.use_held and act.is_on_floor() and act.hspeed < 1.4 and site_at(act.global_position) != "":
				planter = act
				break
		if planter:
			plant_prog += delta
			if plant_prog >= PLANT_TIME:
				_plant(planter)
		else:
			plant_prog = 0.0
		return
	# бомба заложена
	bomb_time_left -= delta
	_beep_t -= delta
	if _beep_t <= 0.0:
		_beep_t = lerpf(0.12, 1.0, clampf(bomb_time_left / BOMB_TIME, 0.0, 1.0))
		if bomb_node and is_instance_valid(bomb_node):
			Sfx.play3d("beep", fx_root, bomb_pos + Vector3(0, 0.3, 0), 2.0, 1.0, 60.0)
			if _bomb_led:
				_bomb_led.emission_energy_multiplier = 6.0
				var tw := create_tween()
				tw.tween_property(_bomb_led, "emission_energy_multiplier", 0.5, 0.12)
	var cand: Actor = null
	for a in actors:
		var act: Actor = a
		if act.alive and act.team == 1 and act.use_held and act.hspeed < 1.4 and act.global_position.distance_to(bomb_pos) < 2.6:
			cand = act
			break
	if cand:
		if defuser != cand:
			defuse_prog = 0.0
		defuser = cand
		defuse_prog += delta
		var need := DEFUSE_KIT_TIME if cand.has_kit else DEFUSE_TIME
		if defuse_prog >= need:
			_defused(cand)
	else:
		defuser = null
		defuse_prog = 0.0
	if bomb_time_left <= 0.0 and not round_over:
		_explode()


func _plant(planter: Actor) -> void:
	bomb_planted = true
	bomb_dropped = false
	bomb_time_left = BOMB_TIME
	bomb_pos = planter.global_position
	planter.has_bomb = false
	planter.money = mini(16000, planter.money + 300)
	plant_prog = 0.0
	_beep_t = 0.0
	_spawn_bomb_node(Color(1.0, 0.1, 0.05))
	Sfx.play("plant")
	hud.show_banner("БОМБА ЗАЛОЖЕНА", Color(1.0, 0.3, 0.2), 2.5)
	_assign_goals()


func _spawn_bomb_node(color: Color) -> void:
	if bomb_node and is_instance_valid(bomb_node):
		bomb_node.queue_free()
	bomb_node = Node3D.new()
	world.add_child(bomb_node)
	bomb_node.global_position = bomb_pos
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.42, 0.14, 0.3)
	body.mesh = bm
	body.position.y = 0.07
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.12, 0.13, 0.15)
	dm.metallic = 0.7
	dm.roughness = 0.4
	body.material_override = dm
	bomb_node.add_child(body)
	var led := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.07, 0.04, 0.07)
	led.mesh = lm
	led.position = Vector3(0.12, 0.16, 0.0)
	_bomb_led = StandardMaterial3D.new()
	_bomb_led.albedo_color = color
	_bomb_led.emission_enabled = true
	_bomb_led.emission = color
	_bomb_led.emission_energy_multiplier = 2.0
	led.material_override = _bomb_led
	bomb_node.add_child(led)
	_bomb_light = OmniLight3D.new()
	_bomb_light.light_color = color
	_bomb_light.light_energy = 1.2
	_bomb_light.omni_range = 5.0
	_bomb_light.position.y = 0.3
	bomb_node.add_child(_bomb_light)


func _explode() -> void:
	bomb_planted = false
	Sfx.play("explosion")
	Fx.burst(fx_root, bomb_pos + Vector3(0, 0.5, 0), Vector3.UP, Color(1.0, 0.55, 0.1), 60, 14.0, 0.2, 1.2, true)
	Fx.burst(fx_root, bomb_pos + Vector3(0, 0.3, 0), Vector3.UP, Color(0.2, 0.2, 0.2), 30, 8.0, 0.3, 2.0)
	Fx.flash(fx_root, bomb_pos + Vector3(0, 1.0, 0), 3.0, true)
	for a in actors:
		var act: Actor = a
		if not act.alive:
			continue
		var d := act.global_position.distance_to(bomb_pos)
		if d < 24.0:
			act.take_damage(600.0 * (1.0 - d / 24.0), null, false, "БОМБА", bomb_pos)
	if player.global_position.distance_to(bomb_pos) < 45.0:
		player.cam_shake = 0.25
	if bomb_node and is_instance_valid(bomb_node):
		bomb_node.queue_free()
		bomb_node = null
	_end_round(0, "Бомба взорвана")


func _defused(by: Actor) -> void:
	by.money = mini(16000, by.money + 300)
	Sfx.play("defused")
	bomb_planted = false
	if _bomb_led:
		_bomb_led.albedo_color = Color(0.2, 1.0, 0.3)
		_bomb_led.emission = Color(0.2, 1.0, 0.3)
	_end_round(1, "Бомба обезврежена")


func _check_round_end() -> void:
	if round_over or phase != "live":
		return
	var alive_t := 0
	var alive_ct := 0
	for a in actors:
		var act: Actor = a
		if act.alive:
			if act.team == 0:
				alive_t += 1
			else:
				alive_ct += 1
	if bomb_planted:
		if alive_ct == 0:
			_end_round(0, "Защитники уничтожены")
	else:
		if alive_ct == 0:
			_end_round(0, "Защитники уничтожены")
		elif alive_t == 0:
			_end_round(1, "Атакующие уничтожены")
		elif time_left <= 0.0:
			_end_round(1, "Время вышло")


func _end_round(winner_side: int, reason: String) -> void:
	if round_over:
		return
	round_over = true
	phase = "ended"
	phase_t = END_DELAY
	var winner_squad := 0 if squad_side[0] == winner_side else 1
	var loser_squad := 1 - winner_squad
	score[winner_squad] += 1
	loss_streak[winner_squad] = 0
	loss_streak[loser_squad] += 1
	var lose_pay := 1400 + 500 * mini(loss_streak[loser_squad] - 1, 4)
	for a in actors:
		var act: Actor = a
		act.set_meta("survived", act.alive)
		if act.squad == winner_squad:
			act.money = mini(16000, act.money + 3250)
		else:
			act.money = mini(16000, act.money + lose_pay)
	for a in actors:
		(a as Actor).frozen = false
	if winner_squad == 0:
		hud.show_banner("РАУНД ВЫИГРАН\n%s" % reason, Color(0.4, 1.0, 0.5), 4.0)
		Sfx.play("win")
	else:
		hud.show_banner("РАУНД ПРОИГРАН\n%s" % reason, Color(1.0, 0.4, 0.35), 4.0)
		Sfx.play("lose")
	player.use_held = false


func _after_round() -> void:
	if score[0] >= WIN_ROUNDS or score[1] >= WIN_ROUNDS or round_no >= MAX_ROUNDS:
		_finish_match()
		return
	if round_no == MAX_ROUNDS / 2:
		squad_side = [squad_side[1], squad_side[0]]
		loss_streak = [0, 0]
		hud.show_banner("СМЕНА СТОРОН", UI.CYAN, 2.5)
	_start_round()


func _finish_match() -> void:
	phase = "over"
	var won: bool = score[0] > score[1]
	var draw: bool = score[0] == score[1]
	var reward := Inventory.add_match_result(player.kills, player.deaths, player.damage_total, player.headshots, won, round_no)
	Inventory.stats["shots"] += player.shots_fired
	Inventory.stats["hits"] += player.shots_hit
	Inventory.save_data()
	var acc := 100.0 * float(player.shots_hit) / maxf(1.0, float(player.shots_fired))
	var rows := [
		"Счёт: %d : %d" % [score[0], score[1]],
		"Убийств: %d   Смертей: %d" % [player.kills, player.deaths],
		"Урон: %d   Хедшотов: %d" % [player.damage_total, player.headshots],
		"Точность: %.0f%%" % acc,
	]
	var title := "НИЧЬЯ"
	var col := Color(0.8, 0.85, 1.0)
	if won:
		title = "ПОБЕДА"
		col = Color(0.4, 1.0, 0.5)
	elif not draw:
		title = "ПОРАЖЕНИЕ"
		col = Color(1.0, 0.4, 0.35)
	Sfx.play("win" if won else "lose")
	hud.show_end(title, col, rows, reward)


func _on_actor_died(victim: Actor, killer: Actor, wid: String, headshot: bool) -> void:
	hud.add_kill(killer, victim, wid, headshot)
	if killer and killer != victim and killer.team != victim.team:
		var rw := 300
		if WeaponsDB.WEAPONS.has(wid):
			rw = int(WeaponsDB.get_weapon(wid)["reward"])
		killer.money = mini(16000, killer.money + rw)
	if victim == player:
		player.spectate_target = killer
	if polygon:
		if victim != player:
			victim.set_meta("respawn", _clock + 2.5)
		return
	if victim.has_bomb:
		victim.has_bomb = false
		bomb_dropped = true
		bomb_pos = victim.global_position
		_spawn_bomb_node(Color(1.0, 0.8, 0.2))
		_bomb_light.light_energy = 0.6
		_assign_goals()
	_check_round_end()


func _update_prompt() -> void:
	use_prompt = ""
	use_progress = 0.0
	use_action_name = "ДЕЙСТВИЕ"
	if phase != "live" or not player.alive:
		return
	if player.has_bomb and not bomb_planted and site_at(player.global_position) != "":
		use_prompt = "Удерживайте — закладка бомбы"
		use_action_name = "ЗАЛОЖИТЬ"
		use_progress = plant_prog / PLANT_TIME
	elif bomb_planted and player.team == 1 and player.global_position.distance_to(bomb_pos) < 2.8:
		use_prompt = "Удерживайте — обезвреживание"
		use_action_name = "ОБЕЗВРЕДИТЬ"
		if defuser == player:
			use_progress = defuse_prog / (DEFUSE_KIT_TIME if player.has_kit else DEFUSE_TIME)


# ------------------------------------------------------------------ полигон

func _start_polygon() -> void:
	squad_side = [1, 0]
	_create_player(1)
	player.money = 16000
	player.reset_round(map.ct_spawns[0], -PI * 0.5, false)
	player.give_weapon("m4a1s")
	player.give_weapon("deagle", false)
	player.armor = 100
	player.has_helmet = true
	hud = _make_hud()
	phase = "live"
	for i in map.target_spots.size():
		var b := _create_bot(1, 0)
		b.passive = true
		b.display_name = "Мишень %d" % (i + 1)
		var spot: Vector3 = map.target_spots[i]
		b.set_meta("spot", spot)
		b.reset_round(spot, PI * 0.5 + randf_range(-0.4, 0.4), false)
	hud.show_banner("ПОЛИГОН", UI.CYAN, 2.0)


func _poly_tick() -> void:
	for x in bots:
		var b: Bot = x
		if not b.alive and b.has_meta("respawn") and _clock > float(b.get_meta("respawn")):
			b.remove_meta("respawn")
			var spot: Vector3 = b.get_meta("spot", Vector3.ZERO)
			b.reset_round(spot, PI * 0.5 + randf_range(-0.4, 0.4), false)
			b.passive = true
