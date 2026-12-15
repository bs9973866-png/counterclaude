extends Node
## Настройки игры: экран, управление, прицел, звук, раскладка кнопок.

const PATH := "user://settings.json"

const ASPECT_MODES := {
	"native": "Во весь экран",
	"16:9": "16:9",
	"16:10": "16:10",
	"4:3": "4:3 (чёрные полосы)",
	"4:3s": "4:3 растянутый",
}

const DEFAULT_LAYOUT := {
	"joystick": Vector2(0.13, 0.72),
	"fire": Vector2(0.88, 0.68),
	"jump": Vector2(0.77, 0.86),
	"crouch": Vector2(0.93, 0.89),
	"reload": Vector2(0.72, 0.64),
	"scope": Vector2(0.80, 0.46),
	"use": Vector2(0.60, 0.80),
	"buy": Vector2(0.10, 0.30),
	"slot0": Vector2(0.965, 0.28),
	"slot1": Vector2(0.965, 0.38),
	"slot2": Vector2(0.965, 0.48),
	"score": Vector2(0.88, 0.08),
	"pause": Vector2(0.96, 0.08),
}

var aspect_mode := "native"
var fov := 90.0
var sens := 1.0
var invert_y := false
var vibration := true
var show_fps := false
var quality := 1
var render_scale := 0.85
var fps_cap := 60
var shadows := true
var msaa := 0
var vol_master := 0.9
var vol_sfx := 1.0
var vol_music := 0.6
var touch_scale := 1.0
var touch_alpha := 0.6
var difficulty := 1
var crosshair := {
	"style": 0, "color": "#00ffcc", "size": 9.0, "gap": 4.0,
	"thick": 2.0, "dot": false, "outline": true, "alpha": 1.0,
}
var layout := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in DEFAULT_LAYOUT:
		layout[k] = DEFAULT_LAYOUT[k]
	_setup_buses()
	load_settings()
	apply()


func _setup_buses() -> void:
	for bus_name in ["SFX", "Music"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func apply() -> void:
	Engine.max_fps = fps_cap
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(vol_master, 0.0001)))
	var sfx_i := AudioServer.get_bus_index("SFX")
	var mus_i := AudioServer.get_bus_index("Music")
	if sfx_i >= 0:
		AudioServer.set_bus_volume_db(sfx_i, linear_to_db(maxf(vol_sfx, 0.0001)))
	if mus_i >= 0:
		AudioServer.set_bus_volume_db(mus_i, linear_to_db(maxf(vol_music, 0.0001)))


func set_quality(q: int) -> void:
	quality = q
	match q:
		0:
			render_scale = 0.6
			shadows = false
			msaa = 0
			fps_cap = 60
		1:
			render_scale = 0.85
			shadows = true
			msaa = 0
			fps_cap = 60
		_:
			render_scale = 1.0
			shadows = true
			msaa = 1
			fps_cap = 90
	apply()


func crosshair_color() -> Color:
	var c := Color.from_string(str(crosshair["color"]), Color(0, 1, 0.8))
	c.a = float(crosshair["alpha"])
	return c


func layout_pos(name_id: String) -> Vector2:
	if layout.has(name_id):
		return layout[name_id]
	return DEFAULT_LAYOUT[name_id]


func reset_layout() -> void:
	for k in DEFAULT_LAYOUT:
		layout[k] = DEFAULT_LAYOUT[k]


## Горизонтальный FOV (для 16:9) -> вертикальный FOV камеры.
func vertical_fov(h_fov: float = -1.0) -> float:
	if h_fov < 0.0:
		h_fov = fov
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(h_fov) * 0.5) / (16.0 / 9.0)))


func save_settings() -> void:
	var d := {
		"aspect_mode": aspect_mode, "fov": fov, "sens": sens, "invert_y": invert_y,
		"vibration": vibration, "show_fps": show_fps, "quality": quality,
		"render_scale": render_scale, "fps_cap": fps_cap, "shadows": shadows, "msaa": msaa,
		"vol_master": vol_master, "vol_sfx": vol_sfx, "vol_music": vol_music,
		"touch_scale": touch_scale, "touch_alpha": touch_alpha, "difficulty": difficulty,
		"crosshair": crosshair, "layout": {},
	}
	for k in layout:
		var v: Vector2 = layout[k]
		d["layout"][k] = [v.x, v.y]
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()


func load_settings() -> void:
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
	aspect_mode = str(d.get("aspect_mode", aspect_mode))
	if not ASPECT_MODES.has(aspect_mode):
		aspect_mode = "native"
	fov = float(d.get("fov", fov))
	sens = float(d.get("sens", sens))
	invert_y = bool(d.get("invert_y", invert_y))
	vibration = bool(d.get("vibration", vibration))
	show_fps = bool(d.get("show_fps", show_fps))
	quality = int(d.get("quality", quality))
	render_scale = float(d.get("render_scale", render_scale))
	fps_cap = int(d.get("fps_cap", fps_cap))
	shadows = bool(d.get("shadows", shadows))
	msaa = int(d.get("msaa", msaa))
	vol_master = float(d.get("vol_master", vol_master))
	vol_sfx = float(d.get("vol_sfx", vol_sfx))
	vol_music = float(d.get("vol_music", vol_music))
	touch_scale = float(d.get("touch_scale", touch_scale))
	touch_alpha = float(d.get("touch_alpha", touch_alpha))
	difficulty = int(d.get("difficulty", difficulty))
	if d.has("crosshair") and typeof(d["crosshair"]) == TYPE_DICTIONARY:
		for k in d["crosshair"]:
			crosshair[k] = d["crosshair"][k]
	if d.has("layout") and typeof(d["layout"]) == TYPE_DICTIONARY:
		for k in d["layout"]:
			var a = d["layout"][k]
			if typeof(a) == TYPE_ARRAY and a.size() == 2 and DEFAULT_LAYOUT.has(k):
				layout[k] = Vector2(float(a[0]), float(a[1]))
