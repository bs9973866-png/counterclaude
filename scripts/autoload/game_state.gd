extends Node
## Глобальное состояние: выбранный режим, смена сцен с затемнением, тема интерфейса, FPS-счётчик.

var mode := "compete"        # "compete" (бомба, 8 раундов с ботами) | "polygon" (тренировка)
var map_id := "dune"
var player_team := 2         # 0 = T, 1 = CT, 2 = выбрать в матче

var _fade: ColorRect
var _fps: Label
var _changing := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.theme = UI.make_theme()
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_fps = Label.new()
	_fps.position = Vector2(10, 6)
	_fps.add_theme_font_size_override("font_size", 18)
	_fps.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
	layer.add_child(_fps)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.4)


func _process(_delta: float) -> void:
	_fps.visible = Settings.show_fps
	if Settings.show_fps:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()


func change_scene(path: String) -> void:
	if _changing:
		return
	_changing = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.25)
	await tw.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, 0.35)
	await tw2.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_changing = false


func start_match(new_mode: String, team: int = 2) -> void:
	mode = new_mode
	player_team = team
	change_scene("res://scenes/match.tscn")


func to_menu() -> void:
	change_scene("res://scenes/menu.tscn")


func quit_game() -> void:
	get_tree().quit()
