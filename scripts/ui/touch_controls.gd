class_name TouchControls
extends Control
## Сенсорное управление: плавающий стик, обзор свайпом, кнопки (позиции берутся из Settings.layout).
## В режиме edit_mode кнопки можно перетаскивать (редактор раскладки).

signal jump_pressed
signal reload_pressed
signal scope_pressed
signal buy_pressed
signal crouch_toggled(on: bool)
signal slot_pressed(slot: int)
signal pause_pressed
signal score_changed(down: bool)

const NAMES := ["joystick", "fire", "jump", "crouch", "reload", "scope", "use", "buy", "slot0", "slot1", "slot2", "score", "pause"]
const BASE_R := {
	"joystick": 90.0, "fire": 72.0, "jump": 46.0, "crouch": 40.0, "reload": 42.0, "scope": 42.0,
	"use": 58.0, "buy": 44.0, "slot0": 28.0, "slot1": 28.0, "slot2": 28.0, "score": 26.0, "pause": 26.0,
}
const LABELS := {
	"fire": "ОГОНЬ", "jump": "ПРЫЖОК", "crouch": "ПРИСЕСТЬ", "reload": "ПЕРЕЗАР.", "scope": "ПРИЦЕЛ",
	"use": "ДЕЙСТВИЕ", "buy": "ЗАКУП", "slot0": "1", "slot1": "2", "slot2": "3", "score": "ТАБ", "pause": "II",
}

var edit_mode := false
var enabled := true
var move_vec := Vector2.ZERO
var look_delta := Vector2.ZERO
var fire_held := false
var use_held := false
var crouch_on := false
var buy_visible := false
var use_visible := false
var scope_visible := false
var use_text := "ДЕЙСТВИЕ"
var scope_text := "ПРИЦЕЛ"
var active_slot := 1
var held_slots := [true, true, true]

var _touches := {}
var _pressed_names := {}
var _joy_center := Vector2.ZERO
var _joy_knob := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func take_look() -> Vector2:
	var d := look_delta
	look_delta = Vector2.ZERO
	return d


func set_crouch(on: bool) -> void:
	crouch_on = on


func release_all() -> void:
	_touches.clear()
	_pressed_names.clear()
	fire_held = false
	use_held = false
	move_vec = Vector2.ZERO
	_joy_knob = Vector2.ZERO
	look_delta = Vector2.ZERO
	score_changed.emit(false)


## Размер области: если Control ещё не растянут, берём размер экрана.
func _vs() -> Vector2:
	var s := size
	if s.x < 10.0 or s.y < 10.0:
		s = get_viewport_rect().size
	return s


func _btn_pos(n: String) -> Vector2:
	return Settings.layout_pos(n) * _vs()


func _btn_radius(n: String) -> float:
	return float(BASE_R[n]) * Settings.touch_scale


func _is_visible_btn(n: String) -> bool:
	if edit_mode:
		return true
	match n:
		"buy":
			return buy_visible
		"use":
			return use_visible
		"scope":
			return scope_visible
		"slot0":
			return held_slots[0]
		"slot1":
			return held_slots[1]
		"slot2":
			return held_slots[2]
	return true


func _hit(pos: Vector2) -> String:
	var best := ""
	var best_d := 1e9
	for n in NAMES:
		if not _is_visible_btn(n):
			continue
		var r := _btn_radius(n) * (1.5 if n == "joystick" else 1.12)
		var d := pos.distance_to(_btn_pos(n))
		if d <= r and d < best_d:
			best = n
			best_d = d
	return best


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position, event.relative)


func _press(idx: int, pos: Vector2) -> void:
	var b := _hit(pos)
	if edit_mode:
		if b != "":
			_touches[idx] = b
		return
	if not enabled:
		return
	if b == "joystick":
		_touches[idx] = "joystick"
		_joy_center = _btn_pos("joystick")
		_joy_update(pos)
	elif b != "":
		_touches[idx] = b
		_btn_down(b)
	elif pos.x > _vs().x * 0.3:
		_touches[idx] = "look"


func _release(idx: int) -> void:
	if not _touches.has(idx):
		return
	var role: String = _touches[idx]
	_touches.erase(idx)
	if role == "joystick":
		move_vec = Vector2.ZERO
		_joy_knob = Vector2.ZERO
	elif role != "look":
		_btn_up(role)


func _drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	if not _touches.has(idx):
		return
	var role: String = _touches[idx]
	if edit_mode:
		var np := Vector2(clampf(pos.x / _vs().x, 0.03, 0.97), clampf(pos.y / _vs().y, 0.05, 0.95))
		Settings.layout[role] = np
		return
	if role == "joystick":
		_joy_update(pos)
	elif role == "look":
		look_delta += rel


func _joy_update(pos: Vector2) -> void:
	var r := _btn_radius("joystick")
	var off := pos - _joy_center
	if off.length() > r:
		off = off.normalized() * r
	_joy_knob = off
	var v := off / r
	move_vec = v if v.length() > 0.12 else Vector2.ZERO


func _btn_down(n: String) -> void:
	_pressed_names[n] = true
	match n:
		"fire":
			fire_held = true
		"jump":
			jump_pressed.emit()
		"crouch":
			crouch_on = not crouch_on
			crouch_toggled.emit(crouch_on)
		"reload":
			reload_pressed.emit()
		"scope":
			scope_pressed.emit()
		"use":
			use_held = true
		"buy":
			buy_pressed.emit()
		"slot0":
			slot_pressed.emit(0)
		"slot1":
			slot_pressed.emit(1)
		"slot2":
			slot_pressed.emit(2)
		"pause":
			pause_pressed.emit()
		"score":
			score_changed.emit(true)


func _btn_up(n: String) -> void:
	_pressed_names.erase(n)
	match n:
		"fire":
			fire_held = false
		"use":
			use_held = false
		"score":
			score_changed.emit(false)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var a := Settings.touch_alpha
	for n in NAMES:
		if not _is_visible_btn(n):
			continue
		var c := _btn_pos(n)
		var r := _btn_radius(n)
		var pressed: bool = _pressed_names.has(n) or (n == "crouch" and crouch_on)
		if n.begins_with("slot"):
			pressed = pressed or (int(n.substr(4)) == active_slot)
		var accent := UI.ACCENT
		if n == "fire":
			accent = Color(1.0, 0.3, 0.2)
		elif n == "use":
			accent = UI.CYAN
		elif n == "buy":
			accent = Color(1.0, 0.85, 0.25)
		if n == "joystick":
			draw_circle(c, r, Color(0.08, 0.1, 0.16, a * 0.5))
			draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, a * 0.7), 3.0, true)
			draw_arc(c, r * 0.45, 0.0, TAU, 32, Color(1, 1, 1, a * 0.25), 2.0, true)
			var kc := c + _joy_knob
			draw_circle(kc, r * 0.4, Color(accent.r, accent.g, accent.b, a * 0.9))
			draw_arc(kc, r * 0.4, 0.0, TAU, 32, Color.WHITE, 2.0, true)
			continue
		var fill := Color(0.08, 0.1, 0.16, a * 0.75)
		if pressed:
			fill = Color(accent.r, accent.g, accent.b, a)
		draw_circle(c, r, fill)
		draw_arc(c, r, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, minf(1.0, a + 0.3)), 3.0, true)
		var label: String = LABELS[n]
		if n == "use":
			label = use_text
		elif n == "scope":
			label = scope_text
		if n == "fire":
			# значок прицела
			for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_line(c + d * r * 0.18, c + d * r * 0.5, Color(1, 1, 1, 0.95), 4.0)
			draw_circle(c, 4.0, Color(1, 1, 1, 0.95))
			continue
		var fs := int(clampf(r * 0.34, 11.0, 24.0))
		if n.begins_with("slot") or n == "pause" or n == "score":
			fs = int(clampf(r * 0.8, 14.0, 26.0))
		var ts := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(font, c + Vector2(-ts.x * 0.5, ts.y * 0.3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.95))
