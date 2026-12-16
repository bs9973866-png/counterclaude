class_name Hud
extends Node
## Интерфейс матча: радар, здоровье/броня/патроны, лента убийств, баннеры, прицел, оптика,
## индикаторы урона и попаданий, закуп, пауза, выбор стороны, табло и итоги матча.

var m: Node                 # match.gd
var player: Player
var polygon := false

var world_layer: CanvasLayer
var touch_layer: CanvasLayer
var menu_layer: CanvasLayer
var touch: TouchControls
var crosshair: Crosshair
var overlay: Control
var radar: Control

var lbl_score: Label
var lbl_timer: Label
var lbl_round: Label
var lbl_hp: Label
var lbl_armor: Label
var lbl_ammo: Label
var lbl_weapon: Label
var lbl_money: Label
var lbl_banner: Label
var lbl_prompt: Label
var lbl_stats: Label
var bar_prompt: ProgressBar
var bar_hp: ProgressBar
var feed: VBoxContainer
var score_panel: Control
var score_body: VBoxContainer

var overlays_open := 0
var _buy: Control
var _pause: Control
var _team_sel: Control
var _end: Control
var _settings: Control
var _banner_t := 0.0
var flash := 0.0
var hit_t := 0.0
var hit_kill := false
var dmg_marks: Array = []


class RadarView extends Control:
	var hud: Hud

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		hud._draw_radar(self)


class OverlayView extends Control:
	var hud: Hud

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		hud._draw_overlay(self)


func setup(p_match: Node, p_player: Player, p_polygon: bool) -> void:
	m = p_match
	player = p_player
	polygon = p_polygon
	world_layer = CanvasLayer.new()
	world_layer.layer = 2
	add_child(world_layer)
	touch_layer = CanvasLayer.new()
	touch_layer.layer = 3
	add_child(touch_layer)
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 10
	menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu_layer)
	_build_world()
	touch = TouchControls.new()
	touch_layer.add_child(touch)
	player.bind_touch(touch)
	touch.buy_pressed.connect(open_buy)
	touch.pause_pressed.connect(open_pause)
	touch.score_changed.connect(func(down: bool): score_panel.visible = down)
	player.hit_marker.connect(_on_hit_marker)
	player.hurt.connect(_on_hurt)


func _full(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _anchored(l: Control, ax: float, ay: float, ox: float, oy: float, w: float = 0.0, h: float = 0.0) -> void:
	l.anchor_left = ax
	l.anchor_right = ax
	l.anchor_top = ay
	l.anchor_bottom = ay
	l.offset_left = ox
	l.offset_top = oy
	l.offset_right = ox + w
	l.offset_bottom = oy + h
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _outlined(l: Label, size: int, color: Color) -> Label:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return l


func _build_world() -> void:
	var root := Control.new()
	_full(root)
	world_layer.add_child(root)

	crosshair = Crosshair.new()
	_full(crosshair)
	root.add_child(crosshair)

	overlay = OverlayView.new()
	(overlay as OverlayView).hud = self
	_full(overlay)
	root.add_child(overlay)

	# радар
	radar = RadarView.new()
	(radar as RadarView).hud = self
	radar.position = Vector2(14, 14)
	radar.custom_minimum_size = Vector2(230, 155)
	radar.size = Vector2(230, 155)
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(radar)

	# счёт и таймер
	var top := VBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", -4)
	_anchored(top, 0.5, 0.0, -150, 8, 300, 80)
	root.add_child(top)
	lbl_score = _outlined(UI.label("", 30, Color.WHITE, 1), 30, Color.WHITE)
	lbl_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(lbl_score)
	lbl_timer = _outlined(UI.label("", 34, UI.ACCENT, 1), 34, UI.ACCENT)
	lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(lbl_timer)
	lbl_round = _outlined(UI.label("", 16, Color(0.75, 0.8, 0.9), 1), 16, Color(0.75, 0.8, 0.9))
	lbl_round.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(lbl_round)

	# деньги
	lbl_money = _outlined(UI.label("", 26, Color(1.0, 0.85, 0.3)), 26, Color(1.0, 0.85, 0.3))
	_anchored(lbl_money, 0.0, 0.0, 16, 178, 220, 36)
	root.add_child(lbl_money)

	# статистика полигона
	lbl_stats = _outlined(UI.label("", 20, UI.CYAN), 20, UI.CYAN)
	_anchored(lbl_stats, 0.0, 0.0, 16, 176, 300, 100)
	root.add_child(lbl_stats)

	# здоровье и броня
	var hp_box := VBoxContainer.new()
	_anchored(hp_box, 0.0, 1.0, 22, -120, 250, 100)
	root.add_child(hp_box)
	lbl_hp = _outlined(UI.label("", 48, Color.WHITE), 48, Color.WHITE)
	hp_box.add_child(lbl_hp)
	bar_hp = ProgressBar.new()
	bar_hp.custom_minimum_size = Vector2(230, 10)
	bar_hp.show_percentage = false
	bar_hp.max_value = 100
	bar_hp.add_theme_stylebox_override("background", UI.sb(Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), 0, 5))
	bar_hp.add_theme_stylebox_override("fill", UI.sb(Color(0.3, 1.0, 0.45), Color(0, 0, 0, 0), 0, 5))
	hp_box.add_child(bar_hp)
	lbl_armor = _outlined(UI.label("", 22, UI.CT_COLOR), 22, UI.CT_COLOR)
	hp_box.add_child(lbl_armor)

	# оружие и патроны
	var ab := VBoxContainer.new()
	_anchored(ab, 0.5, 1.0, -120, -96, 240, 90)
	root.add_child(ab)
	lbl_ammo = _outlined(UI.label("", 44, Color.WHITE, 1), 44, Color.WHITE)
	lbl_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ab.add_child(lbl_ammo)
	lbl_weapon = _outlined(UI.label("", 20, Color(0.75, 0.8, 0.9), 1), 20, Color(0.75, 0.8, 0.9))
	lbl_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ab.add_child(lbl_weapon)

	# баннер
	lbl_banner = _outlined(UI.label("", 64, Color.WHITE, 1), 64, Color.WHITE)
	lbl_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchored(lbl_banner, 0.5, 0.2, -500, 0, 1000, 90)
	lbl_banner.modulate.a = 0.0
	root.add_child(lbl_banner)

	# подсказка/прогресс действия
	lbl_prompt = _outlined(UI.label("", 24, Color.WHITE, 1), 24, Color.WHITE)
	lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anchored(lbl_prompt, 0.5, 0.6, -300, 0, 600, 34)
	root.add_child(lbl_prompt)
	bar_prompt = ProgressBar.new()
	bar_prompt.show_percentage = false
	bar_prompt.max_value = 1.0
	_anchored(bar_prompt, 0.5, 0.6, -150, 38, 300, 14)
	bar_prompt.add_theme_stylebox_override("background", UI.sb(Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), 0, 6))
	bar_prompt.add_theme_stylebox_override("fill", UI.sb(UI.ACCENT, Color(0, 0, 0, 0), 0, 6))
	root.add_child(bar_prompt)

	# лента убийств
	feed = VBoxContainer.new()
	feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	_anchored(feed, 1.0, 0.0, -430, 112, 410, 220)
	root.add_child(feed)

	# табло (по удержанию кнопки ТАБ)
	score_panel = UI.panel(Color(0.04, 0.06, 0.1, 0.92), UI.ACCENT.darkened(0.2))
	score_panel.visible = false
	_anchored(score_panel, 0.5, 0.5, -400, -230, 800, 460)
	score_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(score_panel)
	score_body = VBoxContainer.new()
	score_panel.add_child(UI.margin(score_body, 14))


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	flash = move_toward(flash, 0.0, delta * 1.8)
	hit_t = move_toward(hit_t, 0.0, delta * 4.0)
	for d in dmg_marks:
		d["t"] -= delta
	dmg_marks = dmg_marks.filter(func(d): return d["t"] > 0.0)
	if _banner_t > 0.0:
		_banner_t -= delta
		lbl_banner.modulate.a = clampf(_banner_t * 2.0, 0.0, 1.0)

	var hp := maxi(player.hp, 0)
	lbl_hp.text = "♥ %d" % hp
	lbl_hp.add_theme_color_override("font_color", Color.WHITE if hp > 30 else Color(1.0, 0.35, 0.3))
	bar_hp.value = hp
	lbl_armor.text = "◆ %d%s" % [player.armor, "  +шлем" if player.has_helmet else ""] if player.armor > 0 else ""
	lbl_ammo.text = player.ammo_text()
	var wd := player.weapon_data()
	lbl_weapon.text = ("%s  ·  перезарядка..." % wd["name"]) if player.reloading else str(wd["name"])
	lbl_money.text = "$ %d" % player.money
	lbl_money.visible = not polygon
	lbl_stats.visible = polygon
	if polygon:
		var acc := 100.0 * float(player.shots_hit) / maxf(1.0, float(player.shots_fired))
		lbl_stats.text = "Убийств: %d\nУрон: %d\nПопаданий: %d / %d (%.0f%%)\nХедшотов: %d" % [player.kills, player.damage_total, player.shots_hit, player.shots_fired, acc, player.headshots]
		lbl_score.text = "ПОЛИГОН"
		lbl_timer.text = ""
		lbl_round.text = "тренировка · мишени возрождаются"
	else:
		var s0: int = m.score[0]
		var s1: int = m.score[1]
		var my_col: Color = UI.T_COLOR if m.side_of(0) == 0 else UI.CT_COLOR
		var en_col: Color = UI.CT_COLOR if m.side_of(0) == 0 else UI.T_COLOR
		lbl_score.text = "%d : %d" % [s0, s1]
		lbl_score.add_theme_color_override("font_color", Color.WHITE)
		lbl_timer.text = m.timer_text()
		lbl_timer.add_theme_color_override("font_color", Color(1.0, 0.3, 0.25) if m.bomb_planted else UI.ACCENT)
		lbl_round.text = "Раунд %d / %d  ·  %s" % [mini(m.round_no, m.MAX_ROUNDS), m.MAX_ROUNDS, "АТАКА" if m.side_of(0) == 0 else "ОБОРОНА"]
		lbl_round.add_theme_color_override("font_color", my_col)
		lbl_score.add_theme_color_override("font_shadow_color", en_col)

	# прицел
	crosshair.visible = player.alive and not (player.scoped and player.cur_id == "awp")
	crosshair.extra_gap = player.spread_add * 260.0 + clampf(player.hspeed / 6.0, 0.0, 1.0) * 6.0 + (10.0 if not player.is_on_floor() else 0.0)
	if player.cur_id == "awp":
		crosshair.extra_gap += 14.0
	if wd["slot"] == 2:
		crosshair.visible = false

	# кнопки касаний
	var open := overlays_open > 0
	touch.enabled = (not open) and player.alive
	touch.visible = not open
	touch.buy_visible = m.can_buy() and not polygon_buy_hidden()
	touch.use_visible = m.use_prompt != ""
	touch.use_text = m.use_action_name
	touch.scope_visible = bool(wd["scope"])
	touch.scope_text = "ВЫЙТИ" if player.scoped else "ПРИЦЕЛ"
	touch.active_slot = player.cur_slot
	touch.held_slots = [player.weapons[0] != "", player.weapons[1] != "", true]
	touch.crouch_on = player.crouching

	# подсказка действия
	if m.use_prompt != "":
		lbl_prompt.text = m.use_prompt
		bar_prompt.visible = m.use_progress > 0.001
		bar_prompt.value = m.use_progress
	else:
		lbl_prompt.text = ""
		bar_prompt.visible = false
	if score_panel.visible:
		_refresh_score()
	_mouse_capture()


func polygon_buy_hidden() -> bool:
	return false


func _mouse_capture() -> void:
	if DisplayServer.is_touchscreen_available():
		return
	var want := overlays_open == 0 and player.alive
	if want and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not want and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		if event.keycode == KEY_ESCAPE and event.pressed:
			if _pause and is_instance_valid(_pause):
				close_pause()
			elif overlays_open == 0:
				open_pause()
		elif event.keycode == KEY_B and event.pressed and overlays_open == 0:
			open_buy()
		elif event.keycode == KEY_TAB:
			score_panel.visible = event.pressed


# ------------------------------------------------------------------ события

func show_banner(text: String, color: Color = Color.WHITE, secs: float = 2.5) -> void:
	lbl_banner.text = text
	lbl_banner.add_theme_color_override("font_color", color)
	lbl_banner.modulate.a = 1.0
	_banner_t = secs


func add_kill(killer: Actor, victim: Actor, wid: String, headshot: bool) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UI.sb(Color(0.03, 0.04, 0.08, 0.75), Color(1, 0.4, 0.2, 0.9) if (killer and killer.is_player) or victim.is_player else Color(0, 0, 0, 0), 2, 8))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	row.add_child(UI.margin(h, 6))
	h.alignment = BoxContainer.ALIGNMENT_END
	if killer:
		h.add_child(UI.label(killer.display_name, 18, UI.T_COLOR if killer.team == 0 else UI.CT_COLOR))
	var wn: String = str(WeaponsDB.get_weapon(wid)["short"]) if WeaponsDB.WEAPONS.has(wid) else wid
	h.add_child(UI.label("[%s%s]" % [wn, " ✦" if headshot else ""], 17, Color(0.9, 0.9, 0.9)))
	h.add_child(UI.label(victim.display_name, 18, UI.T_COLOR if victim.team == 0 else UI.CT_COLOR))
	feed.add_child(row)
	while feed.get_child_count() > 5:
		feed.get_child(0).queue_free()
		feed.remove_child(feed.get_child(0))
	var tw := row.create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(row, "modulate:a", 0.0, 0.6)
	tw.tween_callback(row.queue_free)


func _on_hit_marker(killed: bool, _hs: bool) -> void:
	hit_t = 1.0
	hit_kill = killed


func _on_hurt(angle: float) -> void:
	flash = 1.0
	dmg_marks.append({"a": angle, "t": 1.4})


# ------------------------------------------------------------------ рисование

func _rp(v: Vector3, sc: float) -> Vector2:
	return (Vector2(v.x, v.z) - MapBuilder.BOUNDS.position) * sc


func _draw_radar(c: Control) -> void:
	var sc: float = c.size.x / MapBuilder.BOUNDS.size.x
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.02, 0.04, 0.08, 0.72))
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.35, 0.45, 0.65, 0.9), false, 2.0)
	var map: MapBuilder = m.map
	for r in map.obstacles:
		var rr: Rect2 = r
		c.draw_rect(Rect2((rr.position - MapBuilder.BOUNDS.position) * sc, rr.size * sc), Color(0.5, 0.56, 0.68, 0.6))
	var font := ThemeDB.fallback_font
	for sid in map.sites:
		var sp := _rp(map.sites[sid]["pos"], sc)
		c.draw_arc(sp, map.sites[sid]["radius"] * sc, 0.0, TAU, 24, Color(1.0, 0.35, 0.2, 0.8), 2.0)
		c.draw_string(font, sp + Vector2(-6, 7), sid, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.5, 0.3))
	if m.bomb_planted:
		var bp := _rp(m.bomb_pos, sc)
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
		c.draw_circle(bp, 5.0, Color(1.0, 0.1, 0.1, 0.5 + 0.5 * pulse))
	elif m.bomb_dropped:
		c.draw_circle(_rp(m.bomb_pos, sc), 4.0, Color(1.0, 0.8, 0.2))
	for a in m.actors:
		var act: Actor = a
		if not act.alive:
			continue
		var col: Color = UI.T_COLOR if act.team == 0 else UI.CT_COLOR
		var p := _rp(act.global_position, sc)
		if act.squad == 0:
			if act.is_player:
				var f := Vector2(-sin(act.yaw), -cos(act.yaw))
				var rt := Vector2(-f.y, f.x)
				c.draw_colored_polygon(PackedVector2Array([p + f * 8.0, p - f * 5.0 + rt * 5.0, p - f * 5.0 - rt * 5.0]), Color.WHITE)
			else:
				c.draw_circle(p, 4.0, col)
		else:
			var spotted: bool = act.has_meta("spot") and (m.clock_now() - float(act.get_meta("spot"))) < 1.6
			if spotted or polygon:
				c.draw_circle(p, 4.5, Color(1.0, 0.2, 0.2))
				c.draw_arc(p, 6.5, 0.0, TAU, 12, Color(1, 1, 1, 0.8), 1.5)


func _draw_overlay(c: Control) -> void:
	var sz := c.size
	var ctr := sz * 0.5
	if flash > 0.0:
		c.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.8, 0.0, 0.0, flash * 0.28))
	# оптика AWP
	if player and player.scope_amt > 0.01:
		var a := clampf(player.scope_amt, 0.0, 1.0)
		var r := sz.y * 0.46
		var blk := Color(0, 0, 0, a)
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var pts := PackedVector2Array()
				pts.append(ctr + Vector2(0, sy * ctr.y))
				pts.append(ctr + Vector2(sx * ctr.x, sy * ctr.y))
				pts.append(ctr + Vector2(sx * ctr.x, 0))
				pts.append(ctr + Vector2(sx * r, 0))
				var v0 := Vector2(sx, 0)
				var v1 := Vector2(0, sy)
				for k in range(1, 17):
					pts.append(ctr + v0.slerp(v1, float(k) / 16.0) * r)
				c.draw_colored_polygon(pts, blk)
		c.draw_arc(ctr, r, 0.0, TAU, 64, Color(0, 0, 0, a), 4.0, true)
		c.draw_line(Vector2(ctr.x - r, ctr.y), Vector2(ctr.x + r, ctr.y), Color(0, 0, 0, a * 0.9), 2.0)
		c.draw_line(Vector2(ctr.x, ctr.y - r), Vector2(ctr.x, ctr.y + r), Color(0, 0, 0, a * 0.9), 2.0)
		c.draw_circle(ctr, 2.5, Color(1.0, 0.15, 0.1, a))
	# направление урона
	for d in dmg_marks:
		var ang: float = float(d["a"]) - PI * 0.5
		var al := clampf(float(d["t"]), 0.0, 1.0)
		c.draw_arc(ctr, minf(sz.y * 0.3, 210.0), ang - 0.3, ang + 0.3, 12, Color(1.0, 0.1, 0.1, al), 12.0, true)
	# маркер попадания
	if hit_t > 0.0:
		var col := Color(1.0, 0.25, 0.2, hit_t) if hit_kill else Color(1, 1, 1, hit_t)
		var g := 9.0 + (1.0 - hit_t) * 5.0
		for dv in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			c.draw_line(ctr + dv * g, ctr + dv * (g + 9.0), col, 3.0)


# ------------------------------------------------------------------ модальные окна

func _modal(title: String, color: Color, width: float) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(root)
	overlays_open += 1
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(cc)
	var panel := UI.panel(Color(0.04, 0.06, 0.11, 0.97), color)
	panel.custom_minimum_size = Vector2(width, 0)
	cc.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(UI.margin(v, 20))
	v.add_child(UI.label(title, 34, color))
	panel.modulate.a = 0.0
	panel.pivot_offset = Vector2(width * 0.5, 200)
	panel.scale = Vector2(0.94, 0.94)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(dim, "color:a", 0.55, 0.18)
	tw.tween_property(panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return {"root": root, "box": v}


func _close(root: Control) -> void:
	if root and is_instance_valid(root):
		root.queue_free()
		overlays_open = maxi(0, overlays_open - 1)


# ------------------------------------------------------------------ закуп

func open_buy() -> void:
	if _buy and is_instance_valid(_buy):
		return
	if not m.can_buy():
		Sfx.play("empty")
		return
	var d := _modal("ЗАКУПКА", Color(1.0, 0.85, 0.25), 960)
	_buy = d["root"]
	var box: VBoxContainer = d["box"]
	var money := UI.label("", 28, Color(1.0, 0.85, 0.3))
	box.add_child(money)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	box.add_child(cols)
	var close := UI.accent_button("ГОТОВО", UI.ACCENT, Vector2(0, 60), 26)
	close.pressed.connect(close_buy)
	box.add_child(close)
	_rebuild_buy(cols, money)


func close_buy() -> void:
	_close(_buy)
	_buy = null


func _shop_entries() -> Array:
	var side: int = player.team
	var out: Array = []
	for id in ["deagle", "ak47", "m4a1s", "awp"]:
		var w: Dictionary = WeaponsDB.get_weapon(id)
		var tm: int = w["team"]
		if tm != -1 and tm != side and not polygon:
			continue
		out.append({"id": id, "name": w["name"], "price": int(w["price"]), "cat": "Пистолеты" if w["slot"] == 1 else "Винтовки", "owned": player.has_weapon(id)})
	out.append({"id": "kevlar", "name": "Бронежилет", "price": 650, "cat": "Снаряжение", "owned": player.armor >= 100})
	out.append({"id": "kevlar_helmet", "name": "Бронежилет + шлем", "price": 1000, "cat": "Снаряжение", "owned": player.armor >= 100 and player.has_helmet})
	if side == 1:
		out.append({"id": "kit", "name": "Набор сапёра", "price": 400, "cat": "Снаряжение", "owned": player.has_kit})
	return out


func _rebuild_buy(cols: HBoxContainer, money: Label) -> void:
	for c in cols.get_children():
		c.queue_free()
		cols.remove_child(c)
	money.text = "$ %d" % player.money
	var cats := {}
	for e in _shop_entries():
		if not cats.has(e["cat"]):
			cats[e["cat"]] = []
		cats[e["cat"]].append(e)
	for cat in cats:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 8)
		cols.add_child(col)
		col.add_child(UI.label(str(cat).to_upper(), 20, UI.CYAN))
		for e in cats[cat]:
			var ent: Dictionary = e
			var txt := "%s\n$ %d" % [ent["name"], ent["price"]]
			if ent["owned"]:
				txt = "%s\nесть" % ent["name"]
			var b := UI.button(txt, Vector2(0, 76), 21)
			b.disabled = bool(ent["owned"]) or player.money < int(ent["price"])
			var iid: String = ent["id"]
			b.pressed.connect(func():
				if m.buy(iid):
					_rebuild_buy(cols, money))
			col.add_child(b)


# ------------------------------------------------------------------ пауза / выбор стороны / итоги

func open_pause() -> void:
	if _pause and is_instance_valid(_pause):
		return
	if overlays_open > 0 and not (_buy and is_instance_valid(_buy)):
		return
	if _buy and is_instance_valid(_buy):
		close_buy()
	var d := _modal("ПАУЗА", UI.ACCENT, 560)
	_pause = d["root"]
	var box: VBoxContainer = d["box"]
	get_tree().paused = true
	var resume := UI.accent_button("ПРОДОЛЖИТЬ", UI.ACCENT, Vector2(0, 64), 26)
	resume.pressed.connect(close_pause)
	box.add_child(resume)
	if not polygon:
		var side := UI.button("Сменить сторону (рестарт матча)", Vector2(0, 58), 22)
		side.pressed.connect(func():
			close_pause()
			open_team_select(true))
		box.add_child(side)
	var st := UI.button("Настройки", Vector2(0, 58), 22)
	st.pressed.connect(_open_settings)
	box.add_child(st)
	var quit := UI.button("Выйти в меню", Vector2(0, 58), 22)
	quit.pressed.connect(func():
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		GameState.to_menu())
	box.add_child(quit)


func close_pause() -> void:
	_close(_pause)
	_pause = null
	get_tree().paused = false


func _open_settings() -> void:
	if _settings and is_instance_valid(_settings):
		return
	var s: Control = load("res://scripts/ui/settings_screen.gd").new()
	s.embedded = true
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	menu_layer.add_child(s)
	_settings = s
	s.closed.connect(func():
		_settings = null
		m.apply_graphics())


func open_team_select(restart: bool = false) -> void:
	if _team_sel and is_instance_valid(_team_sel):
		return
	var d := _modal("ВЫБЕРИТЕ СТОРОНУ", UI.CYAN, 900)
	_team_sel = d["root"]
	var box: VBoxContainer = d["box"]
	if not restart:
		get_tree().paused = true
	box.add_child(UI.label("8 раундов · смена сторон после 4-го · до 5 побед", 20, Color(0.7, 0.76, 0.9)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var defs := [["АТАКА\nзакладывают бомбу", UI.T_COLOR, 0], ["ОБОРОНА\nзащищают точки", UI.CT_COLOR, 1], ["СЛУЧАЙНО", UI.CYAN, -1]]
	for df in defs:
		var b := UI.accent_button(str(df[0]), df[1], Vector2(0, 150), 26)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var side: int = df[2]
		b.pressed.connect(func():
			_close(_team_sel)
			_team_sel = null
			get_tree().paused = false
			m.choose_side(side if side >= 0 else randi() % 2))
		row.add_child(b)
	if restart:
		var cancel := UI.button("Отмена", Vector2(0, 54), 22)
		cancel.pressed.connect(func():
			_close(_team_sel)
			_team_sel = null
			get_tree().paused = false)
		box.add_child(cancel)


func show_end(result: String, color: Color, rows: Array, reward: Dictionary) -> void:
	var d := _modal(result, color, 760)
	_end = d["root"]
	var box: VBoxContainer = d["box"]
	get_tree().paused = true
	for r in rows:
		box.add_child(UI.label(str(r), 24, Color(0.9, 0.93, 1.0)))
	box.add_child(UI.label("Награда: +%d монет  ·  +%d опыта" % [reward["coins"], reward["xp"]], 26, Color(1.0, 0.85, 0.3)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var menu := UI.button("В меню", Vector2(0, 64), 24)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.pressed.connect(func():
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		GameState.to_menu())
	row.add_child(menu)
	var again := UI.accent_button("РЕВАНШ", UI.ACCENT, Vector2(0, 64), 26)
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.pressed.connect(func():
		get_tree().paused = false
		GameState.start_match("compete", 2))
	row.add_child(again)


func _refresh_score() -> void:
	for c in score_body.get_children():
		c.queue_free()
		score_body.remove_child(c)
	score_body.add_child(UI.label("ТАБЛО", 28, UI.ACCENT))
	for squad in [0, 1]:
		var side: int = m.side_of(squad)
		var col: Color = UI.T_COLOR if side == 0 else UI.CT_COLOR
		var head := UI.label("%s   (%d)" % ["ВАША КОМАНДА" if squad == 0 else "ПРОТИВНИК", m.score[squad]], 22, col)
		score_body.add_child(head)
		for a in m.actors:
			var act: Actor = a
			if act.squad != squad:
				continue
			var line := "%s%s     У %d   С %d   Урон %d" % [act.display_name, "" if act.alive else "  ✝", act.kills, act.deaths, act.damage_total]
			score_body.add_child(UI.label(line, 20, Color.WHITE if act.alive else Color(0.55, 0.58, 0.65)))
