class_name Crosshair
extends Control
## Прицел по настройкам: стиль, цвет, размер, зазор, толщина, точка, обводка, прозрачность.
## extra_gap расширяет прицел при стрельбе/движении (разброс).

var extra_gap := 0.0
var use_settings := true
var cfg := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var c: Dictionary = Settings.crosshair if use_settings else cfg
	var col := Settings.crosshair_color() if use_settings else Color.from_string(str(c.get("color", "#00ffcc")), Color.GREEN)
	var center := size * 0.5
	var style := int(c.get("style", 0))
	var length := float(c.get("size", 9.0))
	var gap := float(c.get("gap", 4.0)) + extra_gap
	var th := float(c.get("thick", 2.0))
	var outline := bool(c.get("outline", true))
	var dot := bool(c.get("dot", false))
	var ol := Color(0, 0, 0, col.a * 0.85)
	if style == 0:
		# классический крест
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var a: Vector2 = center + d * gap
			var b: Vector2 = center + d * (gap + length)
			if outline:
				draw_line(a - d * 1.0, b + d * 1.0, ol, th + 2.0)
			draw_line(a, b, col, th)
	elif style == 1:
		# Т-образный (без верхней линии)
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
			var a2: Vector2 = center + d * gap
			var b2: Vector2 = center + d * (gap + length)
			if outline:
				draw_line(a2 - d * 1.0, b2 + d * 1.0, ol, th + 2.0)
			draw_line(a2, b2, col, th)
	elif style == 2:
		# круг
		var r := gap + length * 0.5
		if outline:
			draw_arc(center, r, 0.0, TAU, 40, ol, th + 2.0, true)
		draw_arc(center, r, 0.0, TAU, 40, col, th, true)
	else:
		# уголки
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				var corner := center + Vector2(sx, sy) * (gap + length * 0.6)
				var h := corner + Vector2(-sx * length * 0.6, 0)
				var v := corner + Vector2(0, -sy * length * 0.6)
				if outline:
					draw_line(corner, h, ol, th + 2.0)
					draw_line(corner, v, ol, th + 2.0)
				draw_line(corner, h, col, th)
				draw_line(corner, v, col, th)
	if dot:
		if outline:
			draw_circle(center, th + 1.6, ol)
		draw_circle(center, th * 0.8 + 0.4, col)
