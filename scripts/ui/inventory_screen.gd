extends Control
## Инвентарь: вкладки оружия, 3D-предпросмотр с вращением, список скинов, покупка/экипировка, кейсы.

const OFFSET_Z := {"ak47": 0.3, "m4a1s": 0.3, "awp": 0.3, "deagle": 0.1, "knife": 0.1, "p9": 0.1}
const CAM_DIST := {"ak47": 1.9, "m4a1s": 1.9, "awp": 2.5, "deagle": 1.0, "knife": 1.0, "p9": 1.0}

var _weapon := "ak47"
var _skin := "default"
var _svp: SubViewport
var _pivot: Node3D
var _cam: Camera3D
var _model: Node3D
var _name_label: Label
var _rarity_label: Label
var _action_btn: Button
var _coins_label: Label
var _skin_list: VBoxContainer
var _time := 0.0
var _yaw := 0.0
var _tab_buttons := {}
var _case_overlay: Control


func _ready() -> void:
	add_child(UI.make_background())
	_build_ui()
	_select_weapon("ak47")
	Inventory.changed.connect(_refresh_coins)


func _build_ui() -> void:
	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right"]:
		mc.add_theme_constant_override("margin_" + s, 30)
	mc.add_theme_constant_override("margin_top", 20)
	mc.add_theme_constant_override("margin_bottom", 20)
	add_child(mc)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	mc.add_child(root)

	# верхняя строка
	var top := HBoxContainer.new()
	root.add_child(top)
	var back := UI.button("‹ Назад", Vector2(150, 52), 22)
	back.pressed.connect(func():
		Sfx.play("ui_back")
		GameState.to_menu())
	top.add_child(back)
	var title := UI.label("  ИНВЕНТАРЬ", 38, UI.ACCENT)
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	top.add_child(title)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	_coins_label = UI.label("", 28, Color(1.0, 0.85, 0.3))
	top.add_child(_coins_label)
	_refresh_coins()

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)

	# вкладки оружия
	var tabs := VBoxContainer.new()
	tabs.custom_minimum_size = Vector2(230, 0)
	tabs.add_theme_constant_override("separation", 10)
	body.add_child(tabs)
	var group := ButtonGroup.new()
	for w in WeaponsDB.SKIN_WEAPONS:
		var b := UI.button(WeaponsDB.get_weapon(w)["name"], Vector2(0, 64), 22)
		b.toggle_mode = true
		b.button_group = group
		var wid: String = w
		b.pressed.connect(func(): _select_weapon(wid))
		tabs.add_child(b)
		_tab_buttons[w] = b
	var case_btn := UI.accent_button("▣ КЕЙС  ·  %d" % Inventory.CASE_PRICE, UI.CYAN, Vector2(0, 70), 24)
	case_btn.add_theme_color_override("font_color", Color.BLACK)
	case_btn.add_theme_color_override("font_hover_color", Color.BLACK)
	case_btn.pressed.connect(_open_case)
	tabs.add_child(case_btn)

	# центр: превью
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 8)
	body.add_child(center)
	var pv_panel := UI.panel(Color(0.03, 0.04, 0.08, 0.7), Color(0.2, 0.26, 0.4, 0.8))
	pv_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(pv_panel)
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.mouse_filter = Control.MOUSE_FILTER_PASS
	cont.gui_input.connect(_on_preview_input)
	pv_panel.add_child(cont)
	_svp = SubViewport.new()
	_svp.own_world_3d = true
	_svp.transparent_bg = true
	_svp.msaa_3d = Viewport.MSAA_2X
	cont.add_child(_svp)
	_build_preview_world()
	_name_label = UI.label("", 30, Color.WHITE, 1)
	center.add_child(_name_label)
	_rarity_label = UI.label("", 20, Color.WHITE, 1)
	center.add_child(_rarity_label)
	_action_btn = UI.accent_button("", UI.ACCENT, Vector2(0, 62), 26)
	_action_btn.pressed.connect(_on_action)
	center.add_child(_action_btn)

	# справа: скины
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(400, 0)
	body.add_child(right)
	right.add_child(UI.label("СКИНЫ", 22, UI.CYAN))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_skin_list = VBoxContainer.new()
	_skin_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skin_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_skin_list)


func _build_preview_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.33, 0.45)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	_svp.add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_svp.add_child(_cam)
	_cam.position = Vector3(0, 0.12, 1.9)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, -30, 0)
	key.light_energy = 1.4
	_svp.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.5, 1.0, -1.5)
	rim.light_color = Color(0.0, 0.9, 0.85)
	rim.light_energy = 4.0
	rim.omni_range = 6.0
	_svp.add_child(rim)
	var rim2 := OmniLight3D.new()
	rim2.position = Vector3(1.8, 0.6, -1.2)
	rim2.light_color = Color(1.0, 0.5, 0.15)
	rim2.light_energy = 4.0
	rim2.omni_range = 6.0
	_svp.add_child(rim2)
	_pivot = Node3D.new()
	_svp.add_child(_pivot)


func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_yaw += event.relative.x * 0.012
	elif event is InputEventScreenDrag:
		_yaw += event.relative.x * 0.012


func _process(delta: float) -> void:
	_time += delta
	if _pivot:
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, _yaw + PI * 0.5 + sin(_time * 0.6) * 0.35, delta * 6.0)
		_pivot.rotation.x = sin(_time * 0.8) * 0.06


func _refresh_coins() -> void:
	if _coins_label:
		_coins_label.text = "● %d" % Inventory.coins


func _select_weapon(w: String) -> void:
	_weapon = w
	_skin = Inventory.skin_of(w)
	if _tab_buttons.has(w):
		_tab_buttons[w].button_pressed = true
	_rebuild_skin_list()
	_update_preview()


func _rebuild_skin_list() -> void:
	for c in _skin_list.get_children():
		c.queue_free()
	for s in WeaponsDB.skins_of(_weapon):
		var sid: String = s["id"]
		var rar: int = s["rarity"]
		var col: Color = WeaponsDB.RARITY_COLORS[rar]
		var owned := Inventory.is_owned(_weapon, sid)
		var eq := Inventory.skin_of(_weapon) == sid
		var status := "ЭКИПИРОВАНО" if eq else ("В ИНВЕНТАРЕ" if owned else "● %d" % WeaponsDB.skin_price(_weapon, sid))
		var b := UI.button("%s\n%s  ·  %s" % [s["name"], WeaponsDB.RARITY_NAMES[rar], status], Vector2(0, 78), 20)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var n := UI.sb(Color(0.08, 0.1, 0.17, 0.92), Color(0.22, 0.28, 0.42), 2, 10)
		n.border_width_left = 10
		n.border_color = col
		var h := UI.sb(Color(0.13, 0.17, 0.28, 0.96), col, 2, 10, 10, Color(col.r, col.g, col.b, 0.3))
		h.border_width_left = 10
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", h)
		if sid == _skin:
			var sel := UI.sb(Color(0.16, 0.2, 0.34, 0.98), Color.WHITE, 3, 10)
			sel.border_width_left = 10
			b.add_theme_stylebox_override("normal", sel)
		b.pressed.connect(func():
			_skin = sid
			_update_preview()
			_rebuild_skin_list())
		_skin_list.add_child(b)


func _update_preview() -> void:
	if _model and is_instance_valid(_model):
		_model.queue_free()
	_model = WeaponModel.build(_weapon, _skin)
	_model.position = Vector3(0, 0, float(OFFSET_Z.get(_weapon, 0.3)))
	_pivot.add_child(_model)
	_cam.position = Vector3(0, 0.1, float(CAM_DIST.get(_weapon, 1.9)))
	var s := WeaponsDB.get_skin(_weapon, _skin)
	var rar: int = s["rarity"]
	_name_label.text = "%s  |  %s" % [WeaponsDB.get_weapon(_weapon)["name"], s["name"]]
	_rarity_label.text = WeaponsDB.RARITY_NAMES[rar]
	_rarity_label.add_theme_color_override("font_color", WeaponsDB.RARITY_COLORS[rar])
	_refresh_action()


func _refresh_action() -> void:
	var owned := Inventory.is_owned(_weapon, _skin)
	if owned:
		if Inventory.skin_of(_weapon) == _skin:
			_action_btn.text = "ЭКИПИРОВАНО ✓"
			_action_btn.disabled = true
		else:
			_action_btn.text = "ЭКИПИРОВАТЬ"
			_action_btn.disabled = false
	else:
		var price := WeaponsDB.skin_price(_weapon, _skin)
		_action_btn.text = "КУПИТЬ  ·  ● %d" % price
		_action_btn.disabled = Inventory.coins < price


func _on_action() -> void:
	if Inventory.is_owned(_weapon, _skin):
		Inventory.equip(_weapon, _skin)
		Sfx.play("swap")
	else:
		if Inventory.buy(_weapon, _skin):
			Sfx.play("buy")
			Inventory.equip(_weapon, _skin)
	_rebuild_skin_list()
	_refresh_action()


# ------------------------------------------------------------------ кейсы

func _open_case() -> void:
	if _case_overlay and is_instance_valid(_case_overlay):
		return
	if Inventory.coins < Inventory.CASE_PRICE:
		Sfx.play("empty")
		return
	var result := Inventory.open_case()
	if result.is_empty():
		return
	_case_overlay = Control.new()
	_case_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_case_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_case_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_case_overlay.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	center.add_child(v)
	var title := UI.label("ОТКРЫТИЕ КЕЙСА...", 36, UI.CYAN, 1)
	v.add_child(title)
	var slot := UI.panel(Color(0.05, 0.07, 0.12, 0.98), UI.CYAN)
	slot.custom_minimum_size = Vector2(620, 150)
	v.add_child(slot)
	var l := UI.label("", 34, Color.WHITE, 1)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.add_child(l)
	var ok := UI.accent_button("ЗАБРАТЬ", UI.ACCENT, Vector2(0, 60), 26)
	ok.visible = false
	v.add_child(ok)
	ok.pressed.connect(func():
		_case_overlay.queue_free()
		_case_overlay = null
		_select_weapon(str(result["weapon"]))
		_skin = str(result["skin"])
		_update_preview()
		_rebuild_skin_list())

	# прокрутка с замедлением
	var all: Array = []
	for w in WeaponsDB.SKIN_WEAPONS:
		for s in WeaponsDB.skins_of(w):
			if s["id"] != "default":
				all.append({"w": w, "s": s})
	var delay := 0.05
	for i in 26:
		var pick: Dictionary = all[randi() % all.size()]
		var sk: Dictionary = pick["s"]
		l.text = "%s  |  %s" % [WeaponsDB.get_weapon(pick["w"])["short"], sk["name"]]
		l.add_theme_color_override("font_color", WeaponsDB.RARITY_COLORS[sk["rarity"]])
		Sfx.play("ui_hover", -6.0, 0.8 + 0.02 * i)
		await get_tree().create_timer(delay).timeout
		delay *= 1.12
		if not is_instance_valid(_case_overlay):
			return
	var rs := WeaponsDB.get_skin(str(result["weapon"]), str(result["skin"]))
	var rc: Color = WeaponsDB.RARITY_COLORS[rs["rarity"]]
	l.text = "%s  |  %s" % [WeaponsDB.get_weapon(str(result["weapon"]))["short"], rs["name"]]
	l.add_theme_color_override("font_color", rc)
	title.text = "ДУБЛИКАТ — возврат монет" if result.get("duplicate", false) else "НОВЫЙ СКИН!"
	title.add_theme_color_override("font_color", rc)
	slot.add_theme_stylebox_override("panel", UI.sb(Color(0.05, 0.07, 0.12, 0.98), rc, 4, 14, 30, Color(rc.r, rc.g, rc.b, 0.6)))
	Sfx.play("win")
	ok.visible = true
	_refresh_coins()
