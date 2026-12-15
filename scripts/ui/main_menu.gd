extends Control
## Главное меню: анимированный фон, 3D-агент на подиуме, кнопки с анимацией, выбор режима.

var _svp: SubViewport
var _pivot: Node3D
var _agent: AgentModel
var _ring: Node3D
var _time := 0.0
var _yaw := 0.45
var _dragging := false
var _coins_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _stats_label: Label
var _buttons: Array[Button] = []
var _popup: Control
var _sel_diff := 1
var _title_a: Label
var _title_b: Label


func _ready() -> void:
	Sfx.play_music("menu")
	add_child(UI.make_background())
	var vp := get_viewport_rect().size
	add_child(UI.embers(vp))
	_build_preview()
	_build_layout()
	Inventory.changed.connect(_refresh_profile)
	_refresh_profile()
	_animate_in()


func _build_preview() -> void:
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.anchor_right = 0.62
	cont.anchor_bottom = 1.0
	cont.mouse_filter = Control.MOUSE_FILTER_PASS
	cont.gui_input.connect(_on_preview_input)
	add_child(cont)
	_svp = SubViewport.new()
	_svp.own_world_3d = true
	_svp.transparent_bg = true
	_svp.msaa_3d = Viewport.MSAA_2X
	cont.add_child(_svp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.28, 0.4)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.1
	var we := WorldEnvironment.new()
	we.environment = env
	_svp.add_child(we)

	var cam := Camera3D.new()
	cam.fov = 36.0
	cam.position = Vector3(0.0, 1.2, 4.4)
	_svp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.25, 4.4), Vector3(0.0, 0.95, 0.0))

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, -35, 0)
	key.light_color = Color(1.0, 0.9, 0.78)
	key.light_energy = 1.3
	_svp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-2.2, 2.2, -2.0)
	rim.light_color = Color(0.0, 0.9, 0.85)
	rim.light_energy = 6.0
	rim.omni_range = 9.0
	_svp.add_child(rim)
	var rim2 := OmniLight3D.new()
	rim2.position = Vector3(2.6, 1.2, -1.6)
	rim2.light_color = Color(1.0, 0.5, 0.15)
	rim2.light_energy = 6.0
	rim2.omni_range = 9.0
	_svp.add_child(rim2)

	# подиум
	var plat := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.15
	cyl.bottom_radius = 1.25
	cyl.height = 0.1
	plat.mesh = cyl
	plat.position.y = -0.05
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.06, 0.07, 0.1)
	pm.metallic = 0.8
	pm.roughness = 0.3
	plat.material_override = pm
	_svp.add_child(plat)
	_ring = Node3D.new()
	_svp.add_child(_ring)
	for rr in [1.18, 1.45]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = rr
		tm.outer_radius = rr + 0.035
		tm.rings = 48
		tm.ring_segments = 6
		ring.mesh = tm
		ring.position.y = 0.01
		var rm := StandardMaterial3D.new()
		rm.albedo_color = UI.ACCENT
		rm.emission_enabled = true
		rm.emission = UI.ACCENT
		rm.emission_energy_multiplier = 3.0
		ring.material_override = rm
		_ring.add_child(ring)

	_pivot = Node3D.new()
	_svp.add_child(_pivot)
	_agent = AgentModel.new()
	_agent.build(0)
	_pivot.add_child(_agent)
	_agent.set_weapon("ak47", Inventory.skin_of("ak47"))
	_pivot.rotation.y = _yaw


func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_yaw += event.relative.x * 0.01
	elif event is InputEventScreenDrag:
		_yaw += event.relative.x * 0.01


func _build_layout() -> void:
	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.add_theme_constant_override("margin_left", 36)
	mc.add_theme_constant_override("margin_right", 36)
	mc.add_theme_constant_override("margin_top", 24)
	mc.add_theme_constant_override("margin_bottom", 18)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mc)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.add_child(vb)

	# верхняя панель
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top)
	var logo := VBoxContainer.new()
	logo.add_theme_constant_override("separation", -6)
	top.add_child(logo)
	var tl := HBoxContainer.new()
	tl.add_theme_constant_override("separation", 12)
	logo.add_child(tl)
	_title_a = _glow_label("COUNTER", 58, Color.WHITE)
	_title_b = _glow_label("CLAUDE", 58, UI.ACCENT)
	tl.add_child(_title_a)
	tl.add_child(_title_b)
	logo.add_child(UI.label("MOBILE TACTICAL FPS  ·  GODOT 4", 16, UI.CYAN))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp)
	top.add_child(_build_profile_card())

	# середина
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(mid)
	var left_sp := Control.new()
	left_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_sp.size_flags_stretch_ratio = 1.5
	left_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(left_sp)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(430, 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(col)

	var play := UI.accent_button("▶  ИГРАТЬ", UI.ACCENT, Vector2(0, 82), 34)
	play.pressed.connect(_open_play_popup)
	col.add_child(play)
	_buttons.append(play)
	var poly := UI.button("◎  ПОЛИГОН  ·  тренировка", Vector2(0, 62), 24)
	poly.pressed.connect(func(): GameState.start_match("polygon", 1))
	col.add_child(poly)
	_buttons.append(poly)
	var inv := UI.button("▣  ИНВЕНТАРЬ  ·  скины", Vector2(0, 62), 24)
	inv.pressed.connect(func(): GameState.change_scene("res://scenes/inventory.tscn"))
	col.add_child(inv)
	_buttons.append(inv)
	var st := UI.button("⚙  НАСТРОЙКИ", Vector2(0, 62), 24)
	st.pressed.connect(func(): GameState.change_scene("res://scenes/settings.tscn"))
	col.add_child(st)
	_buttons.append(st)
	var quit := UI.button("✕  ВЫХОД", Vector2(0, 52), 20)
	quit.pressed.connect(func(): GameState.quit_game())
	col.add_child(quit)
	_buttons.append(quit)

	# нижняя строка
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bottom)
	bottom.add_child(UI.label("Перетаскивайте агента, чтобы вращать  ·  v0.1 прототип", 16, Color(0.6, 0.66, 0.8)))


func _glow_label(text: String, size: int, color: Color) -> Label:
	var l := UI.label(text, size, color)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_color_override("font_shadow_color", Color(color.r, color.g, color.b, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.add_theme_constant_override("shadow_outline_size", 14)
	return l


func _build_profile_card() -> Control:
	var p := UI.panel(Color(0.06, 0.08, 0.14, 0.85), UI.ACCENT.darkened(0.3))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(UI.margin(v, 12))
	_level_label = UI.label("", 20, Color.WHITE)
	v.add_child(_level_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(260, 12)
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("background", UI.sb(Color(0.12, 0.14, 0.22), Color(0, 0, 0, 0), 0, 6))
	_xp_bar.add_theme_stylebox_override("fill", UI.sb(UI.ACCENT, Color(0, 0, 0, 0), 0, 6))
	v.add_child(_xp_bar)
	_coins_label = UI.label("", 24, Color(1.0, 0.85, 0.3))
	v.add_child(_coins_label)
	_stats_label = UI.label("", 16, Color(0.7, 0.76, 0.9))
	v.add_child(_stats_label)
	return p


func _refresh_profile() -> void:
	_level_label.text = "%s  ·  Уровень %d" % [Inventory.player_name, Inventory.level()]
	_xp_bar.value = Inventory.level_progress() * 100.0
	_coins_label.text = "● %d монет" % Inventory.coins
	_stats_label.text = "K/D %.2f  ·  убийств %d  ·  урон %d" % [Inventory.kd(), Inventory.stats["kills"], Inventory.stats["damage"]]
	if _agent:
		_agent.set_weapon("ak47", Inventory.skin_of("ak47"))


func _animate_in() -> void:
	var i := 0
	for b in _buttons:
		b.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.12 * i + 0.2)
		tw.tween_property(b, "modulate:a", 1.0, 0.3)
		i += 1


func _process(delta: float) -> void:
	_time += delta
	if _agent:
		_agent.animate(delta, 0.0, false, 0.0)
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, _yaw + sin(_time * 0.5) * 0.12, delta * 6.0)
		_ring.rotation.y += delta * 0.4
	# пульсация логотипа
	var k := 0.75 + 0.25 * sin(_time * 2.2)
	if _title_b:
		_title_b.add_theme_color_override("font_shadow_color", Color(UI.ACCENT.r, UI.ACCENT.g, UI.ACCENT.b, 0.35 + 0.4 * k))
	# кнопка "ИГРАТЬ" слегка дышит
	if _buttons.size() > 0 and not _buttons[0].is_hovered():
		var s := 1.0 + 0.012 * sin(_time * 3.0)
		_buttons[0].scale = Vector2(s, s)


# ------------------------------------------------------------------ окно выбора режима

func _open_play_popup() -> void:
	if _popup and is_instance_valid(_popup):
		return
	_popup = Control.new()
	_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_popup)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup.add_child(center)
	var panel := UI.panel(Color(0.05, 0.07, 0.12, 0.97), UI.ACCENT)
	panel.custom_minimum_size = Vector2(860, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(UI.margin(v, 22))
	v.add_child(UI.label("ЗАКЛАДКА БОМБЫ", 36, UI.ACCENT))
	v.add_child(UI.label("8 раундов против ботов 5×5 · закупка · бомба · смена сторон", 18, Color(0.7, 0.76, 0.9)))

	v.add_child(UI.label("КАРТА", 18, UI.CYAN))
	var maps := HBoxContainer.new()
	maps.add_theme_constant_override("separation", 12)
	v.add_child(maps)
	var m1 := UI.accent_button("DUNE\nпрототип · доступна", UI.ACCENT, Vector2(260, 86), 22)
	maps.add_child(m1)
	var m2 := UI.button("DUST-2\nскоро", Vector2(260, 86), 22)
	m2.disabled = true
	maps.add_child(m2)
	var m3 := UI.button("MIRAGE\nскоро", Vector2(260, 86), 22)
	m3.disabled = true
	maps.add_child(m3)

	v.add_child(UI.label("СЛОЖНОСТЬ БОТОВ", 18, UI.CYAN))
	var diff := HBoxContainer.new()
	diff.add_theme_constant_override("separation", 12)
	v.add_child(diff)
	_sel_diff = Settings.difficulty
	var group := ButtonGroup.new()
	var names := ["Легко", "Нормально", "Сложно"]
	for i in 3:
		var b := UI.button(names[i], Vector2(180, 54), 22)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = (i == _sel_diff)
		var idx := i
		b.pressed.connect(func(): _sel_diff = idx)
		diff.add_child(b)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var back := UI.button("Назад", Vector2(200, 64), 24)
	back.pressed.connect(_close_popup)
	row.add_child(back)
	var go := UI.accent_button("В БОЙ!", UI.ACCENT, Vector2(0, 64), 30)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(func():
		Settings.difficulty = _sel_diff
		Settings.save_settings()
		GameState.start_match("compete", 2))
	row.add_child(go)

	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	panel.pivot_offset = Vector2(430, 220)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(dim, "color:a", 0.6, 0.2)
	tw.tween_property(panel, "modulate:a", 1.0, 0.2)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _close_popup() -> void:
	if _popup and is_instance_valid(_popup):
		_popup.queue_free()
		_popup = null
