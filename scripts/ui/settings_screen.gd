extends Control
## Настройки: экран (формат 4:3/16:9…), управление и раскладка кнопок, прицел, звук, игра.
## Может использоваться как отдельная сцена (из меню) или как оверлей (из паузы): тогда задан on_close.

signal closed

var embedded := false
var _content: VBoxContainer
var _tab := "screen"
var _tab_buttons := {}
var _editor: Control

const TABS := [["screen", "Экран"], ["controls", "Управление"], ["crosshair", "Прицел"], ["audio", "Звук"], ["game", "Игра"]]
const COLOR_PRESETS := ["#00ffcc", "#33ff33", "#ffffff", "#ffee33", "#ff3b3b", "#ff55dd", "#33aaff"]


func _ready() -> void:
	if not embedded:
		add_child(UI.make_background())
	else:
		var dim := ColorRect.new()
		dim.color = Color(0.02, 0.03, 0.06, 0.96)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(dim)
	_build()
	_show_tab("screen")


func _build() -> void:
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
	var top := HBoxContainer.new()
	root.add_child(top)
	var back := UI.button("‹ Назад", Vector2(150, 52), 22)
	back.pressed.connect(_on_back)
	top.add_child(back)
	var title := UI.label("  НАСТРОЙКИ", 38, UI.ACCENT)
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	top.add_child(title)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root.add_child(body)
	var tabs := VBoxContainer.new()
	tabs.custom_minimum_size = Vector2(230, 0)
	tabs.add_theme_constant_override("separation", 10)
	body.add_child(tabs)
	var group := ButtonGroup.new()
	for t in TABS:
		var b := UI.button(t[1], Vector2(0, 62), 22)
		b.toggle_mode = true
		b.button_group = group
		var tid: String = t[0]
		b.pressed.connect(func(): _show_tab(tid))
		tabs.add_child(b)
		_tab_buttons[tid] = b
	var panel := UI.panel(Color(0.05, 0.07, 0.12, 0.9), Color(0.2, 0.26, 0.4, 0.8))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 14)
	scroll.add_child(_content)


func _on_back() -> void:
	Sfx.play("ui_back")
	Settings.save_settings()
	Inventory.save_data()
	if embedded:
		closed.emit()
		queue_free()
	else:
		GameState.to_menu()


func _show_tab(tab: String) -> void:
	_tab = tab
	if _tab_buttons.has(tab):
		_tab_buttons[tab].button_pressed = true
	for c in _content.get_children():
		c.queue_free()
	match tab:
		"screen":
			_tab_screen()
		"controls":
			_tab_controls()
		"crosshair":
			_tab_crosshair()
		"audio":
			_tab_audio()
		"game":
			_tab_game()


func _commit() -> void:
	Settings.apply()
	Settings.save_settings()


# ------------------------------------------------------------------ виджеты

func _header(text: String) -> void:
	_content.add_child(UI.label(text, 26, UI.CYAN))


func _hint(text: String) -> void:
	var l := UI.label(text, 17, Color(0.62, 0.68, 0.82))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(560, 0)
	_content.add_child(l)


func _row(title: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var l := UI.label(title, 22)
	l.custom_minimum_size = Vector2(290, 0)
	h.add_child(l)
	_content.add_child(h)
	return h


var _next_fmt := "%.2f"


func _slider(title: String, minv: float, maxv: float, step: float, value: float, on_change: Callable) -> void:
	var fmt := _next_fmt
	_next_fmt = "%.2f"
	var h := _row(title)
	var s := HSlider.new()
	s.min_value = minv
	s.max_value = maxv
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(340, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var vl := UI.label(fmt % value, 20, UI.ACCENT)
	vl.custom_minimum_size = Vector2(70, 0)
	h.add_child(vl)
	s.value_changed.connect(func(v: float):
		on_change.call(v)
		vl.text = fmt % v)


func _option(title: String, items: Array, selected: int, on_select: Callable) -> OptionButton:
	var h := _row(title)
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(320, 48)
	for it in items:
		o.add_item(str(it))
	o.select(selected)
	o.item_selected.connect(func(i: int): on_select.call(i))
	h.add_child(o)
	return o


func _check(title: String, value: bool, on_toggle: Callable) -> void:
	var h := _row(title)
	var c := CheckButton.new()
	c.button_pressed = value
	c.toggled.connect(func(v: bool): on_toggle.call(v))
	h.add_child(c)


# ------------------------------------------------------------------ вкладки

func _tab_screen() -> void:
	_header("Изображение")
	var keys: Array = Settings.ASPECT_MODES.keys()
	var names: Array = []
	for k in keys:
		names.append(Settings.ASPECT_MODES[k])
	_option("Формат экрана", names, keys.find(Settings.aspect_mode), func(i: int):
		Settings.aspect_mode = str(keys[i])
		_commit())
	_hint("«4:3 растянутый» — как у киберспортсменов: картинка сужена по горизонтали и растянута на весь экран, цели выглядят шире. «4:3 (чёрные полосы)» — обычный 4:3 с полосами по бокам. Применяется при входе в матч.")
	_next_fmt = "%.0f°"
	_slider("Поле зрения (FOV)", 60.0, 110.0, 1.0, Settings.fov, func(v: float):
		Settings.fov = v
		_commit())
	_header("Графика")
	_option("Пресет качества", ["Низкое", "Среднее", "Высокое"], Settings.quality, func(i: int):
		Settings.set_quality(i)
		_commit()
		_show_tab("screen"))
	_next_fmt = "%.2f"
	_slider("Разрешение 3D", 0.5, 1.0, 0.05, Settings.render_scale, func(v: float):
		Settings.render_scale = v
		_commit())
	_option("Лимит FPS", ["30", "60", "90", "120"], [30, 60, 90, 120].find(Settings.fps_cap), func(i: int):
		Settings.fps_cap = [30, 60, 90, 120][i]
		_commit())
	_option("Сглаживание (MSAA)", ["Выкл", "2×", "4×"], Settings.msaa, func(i: int):
		Settings.msaa = i
		_commit())
	_check("Тени", Settings.shadows, func(v: bool):
		Settings.shadows = v
		_commit())
	_check("Показывать FPS", Settings.show_fps, func(v: bool):
		Settings.show_fps = v
		_commit())


func _tab_controls() -> void:
	_header("Управление")
	_slider("Чувствительность", 0.2, 3.0, 0.05, Settings.sens, func(v: float):
		Settings.sens = v
		_commit())
	_check("Инвертировать вертикаль", Settings.invert_y, func(v: bool):
		Settings.invert_y = v
		_commit())
	_check("Вибрация при уроне", Settings.vibration, func(v: bool):
		Settings.vibration = v
		_commit())
	_slider("Размер кнопок", 0.6, 1.6, 0.05, Settings.touch_scale, func(v: float):
		Settings.touch_scale = v
		_commit())
	_slider("Прозрачность кнопок", 0.2, 1.0, 0.05, Settings.touch_alpha, func(v: float):
		Settings.touch_alpha = v
		_commit())
	var b := UI.accent_button("РАСПОЛОЖЕНИЕ КНОПОК…", UI.CYAN, Vector2(0, 64), 24)
	b.add_theme_color_override("font_color", Color.BLACK)
	b.add_theme_color_override("font_hover_color", Color.BLACK)
	b.pressed.connect(_open_layout_editor)
	_content.add_child(b)
	_hint("В редакторе перетаскивайте кнопки пальцем. Правая половина экрана вне кнопок — обзор камерой.")


func _tab_crosshair() -> void:
	_header("Прицел")
	var pv := Panel.new()
	pv.custom_minimum_size = Vector2(0, 150)
	pv.add_theme_stylebox_override("panel", UI.sb(Color(0.15, 0.17, 0.2), Color(0.3, 0.34, 0.4), 2, 10))
	_content.add_child(pv)
	var ch := Crosshair.new()
	ch.set_anchors_preset(Control.PRESET_FULL_RECT)
	pv.add_child(ch)
	var c: Dictionary = Settings.crosshair
	_option("Стиль", ["Крест", "Т-образный", "Круг", "Уголки"], int(c["style"]), func(i: int):
		c["style"] = i
		_commit())
	var h := _row("Цвет")
	for hex in COLOR_PRESETS:
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(46, 46)
		var col := Color.from_string(hex, Color.WHITE)
		cb.add_theme_stylebox_override("normal", UI.sb(col, Color.WHITE if c["color"] == hex else Color(0, 0, 0, 0.5), 3, 23))
		cb.add_theme_stylebox_override("hover", UI.sb(col.lightened(0.2), Color.WHITE, 3, 23))
		cb.add_theme_stylebox_override("pressed", UI.sb(col, Color.WHITE, 3, 23))
		var hx: String = hex
		cb.pressed.connect(func():
			c["color"] = hx
			_commit()
			_show_tab("crosshair"))
		h.add_child(cb)
	_next_fmt = "%.0f"
	_slider("Длина линий", 2.0, 22.0, 1.0, float(c["size"]), func(v: float):
		c["size"] = v
		_commit())
	_next_fmt = "%.0f"
	_slider("Зазор", 0.0, 16.0, 1.0, float(c["gap"]), func(v: float):
		c["gap"] = v
		_commit())
	_next_fmt = "%.1f"
	_slider("Толщина", 1.0, 6.0, 0.5, float(c["thick"]), func(v: float):
		c["thick"] = v
		_commit())
	_slider("Непрозрачность", 0.3, 1.0, 0.05, float(c["alpha"]), func(v: float):
		c["alpha"] = v
		_commit())
	_check("Точка в центре", bool(c["dot"]), func(v: bool):
		c["dot"] = v
		_commit())
	_check("Чёрная обводка", bool(c["outline"]), func(v: bool):
		c["outline"] = v
		_commit())


func _tab_audio() -> void:
	_header("Звук")
	_slider("Общая громкость", 0.0, 1.0, 0.05, Settings.vol_master, func(v: float):
		Settings.vol_master = v
		_commit())
	_slider("Эффекты", 0.0, 1.0, 0.05, Settings.vol_sfx, func(v: float):
		Settings.vol_sfx = v
		_commit())
	_slider("Музыка", 0.0, 1.0, 0.05, Settings.vol_music, func(v: float):
		Settings.vol_music = v
		_commit())
	var t := UI.button("Проверить звук выстрела", Vector2(0, 56), 22)
	t.pressed.connect(func(): Sfx.play("ak47"))
	_content.add_child(t)


func _tab_game() -> void:
	_header("Игра")
	_option("Сложность ботов", ["Легко", "Нормально", "Сложно"], Settings.difficulty, func(i: int):
		Settings.difficulty = i
		_commit())
	var h := _row("Имя игрока")
	var le := LineEdit.new()
	le.text = Inventory.player_name
	le.max_length = 14
	le.custom_minimum_size = Vector2(320, 48)
	le.text_changed.connect(func(tx: String):
		Inventory.player_name = tx if tx.strip_edges() != "" else "Агент")
	h.add_child(le)
	_hint("Раундов в матче: 8 (смена сторон после 4-го). Побеждает первый, кто выиграет 5 раундов.")


# ------------------------------------------------------------------ редактор раскладки

func _open_layout_editor() -> void:
	if _editor and is_instance_valid(_editor):
		return
	_editor = Control.new()
	_editor.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_editor)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.08, 0.97)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_editor.add_child(dim)
	var tc := TouchControls.new()
	tc.edit_mode = true
	tc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_editor.add_child(tc)
	var bar := HBoxContainer.new()
	bar.position = Vector2(300, 16)
	bar.add_theme_constant_override("separation", 12)
	_editor.add_child(bar)
	var save := UI.accent_button("Готово", UI.ACCENT, Vector2(170, 54), 22)
	save.pressed.connect(func():
		Settings.save_settings()
		_editor.queue_free()
		_editor = null)
	bar.add_child(save)
	var reset := UI.button("Сбросить", Vector2(170, 54), 22)
	reset.pressed.connect(func():
		Settings.reset_layout()
		tc.queue_redraw())
	bar.add_child(reset)
	var info := UI.label("Перетаскивайте кнопки", 20, Color(0.7, 0.76, 0.9))
	info.position = Vector2(300, 80)
	_editor.add_child(info)
