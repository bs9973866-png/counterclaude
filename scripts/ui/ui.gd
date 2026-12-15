class_name UI
extends RefCounted
## Помощники для интерфейса: стили, тема, кнопки с анимацией.

const ACCENT := Color(1.0, 0.48, 0.1)
const CYAN := Color(0.0, 1.0, 0.8)
const BG_DARK := Color(0.04, 0.05, 0.09)
const PANEL := Color(0.07, 0.09, 0.15, 0.88)
const T_COLOR := Color(1.0, 0.6, 0.15)
const CT_COLOR := Color(0.25, 0.6, 1.0)


static func sb(bg: Color, border: Color = Color(0, 0, 0, 0), bw: int = 0, radius: int = 10, shadow: float = 0.0, shadow_col: Color = Color(0, 0, 0, 0.4)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	if shadow > 0.0:
		s.shadow_size = int(shadow)
		s.shadow_color = shadow_col
	return s


static func make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 22
	th.set_stylebox("normal", "Button", sb(Color(0.08, 0.1, 0.17, 0.92), Color(0.25, 0.32, 0.48), 2, 10))
	th.set_stylebox("hover", "Button", sb(Color(0.13, 0.17, 0.28, 0.96), ACCENT, 2, 10, 8, Color(1.0, 0.48, 0.1, 0.25)))
	th.set_stylebox("pressed", "Button", sb(ACCENT.darkened(0.45), ACCENT, 2, 10))
	th.set_stylebox("disabled", "Button", sb(Color(0.06, 0.07, 0.1, 0.7), Color(0.15, 0.17, 0.22), 2, 10))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color.WHITE)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", Color.WHITE)
	th.set_color("font_disabled_color", "Button", Color(0.45, 0.48, 0.55))
	th.set_stylebox("panel", "PanelContainer", sb(PANEL, Color(0.2, 0.26, 0.4, 0.8), 2, 14))
	th.set_stylebox("panel", "Panel", sb(PANEL, Color(0.2, 0.26, 0.4, 0.8), 2, 14))
	th.set_color("font_color", "Label", Color(0.92, 0.95, 1.0))
	# слайдеры
	var grab := sb(ACCENT, Color.WHITE, 2, 12)
	th.set_stylebox("slider", "HSlider", sb(Color(0.15, 0.18, 0.28), Color(0, 0, 0, 0), 0, 6))
	th.set_stylebox("grabber_area", "HSlider", sb(ACCENT.darkened(0.2), Color(0, 0, 0, 0), 0, 6))
	th.set_stylebox("grabber_area_highlight", "HSlider", sb(ACCENT, Color(0, 0, 0, 0), 0, 6))
	var ic := GradientTexture2D.new()
	ic.width = 30
	ic.height = 30
	ic.fill = GradientTexture2D.FILL_RADIAL
	ic.fill_from = Vector2(0.5, 0.5)
	ic.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, ACCENT)
	ic.gradient = g
	th.set_icon("grabber", "HSlider", ic)
	th.set_icon("grabber_highlight", "HSlider", ic)
	th.set_constant("center_grabber", "HSlider", 0)
	th.set_stylebox("normal", "OptionButton", sb(Color(0.08, 0.1, 0.17, 0.92), Color(0.25, 0.32, 0.48), 2, 10))
	th.set_stylebox("hover", "OptionButton", sb(Color(0.13, 0.17, 0.28, 0.96), ACCENT, 2, 10))
	th.set_stylebox("pressed", "OptionButton", sb(ACCENT.darkened(0.45), ACCENT, 2, 10))
	th.set_stylebox("normal", "CheckButton", StyleBoxEmpty.new())
	th.set_stylebox("hover", "CheckButton", StyleBoxEmpty.new())
	th.set_stylebox("pressed", "CheckButton", StyleBoxEmpty.new())
	th.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	th.set_stylebox("panel", "PopupMenu", sb(Color(0.06, 0.08, 0.13, 0.98), ACCENT, 2, 8))
	th.set_stylebox("hover", "PopupMenu", sb(ACCENT.darkened(0.5), Color(0, 0, 0, 0), 0, 6))
	return th


static func label(text: String, size: int = 22, color: Color = Color(0.92, 0.95, 1.0), align: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align as HorizontalAlignment
	return l


static func button(text: String, min_size: Vector2 = Vector2(0, 56), font_size: int = 24) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	fx_button(b)
	return b


static func accent_button(text: String, color: Color = ACCENT, min_size: Vector2 = Vector2(0, 64), font_size: int = 28) -> Button:
	var b := button(text, min_size, font_size)
	b.add_theme_stylebox_override("normal", sb(color.darkened(0.25), color, 2, 12, 14, Color(color.r, color.g, color.b, 0.35)))
	b.add_theme_stylebox_override("hover", sb(color, Color.WHITE, 2, 12, 22, Color(color.r, color.g, color.b, 0.6)))
	b.add_theme_stylebox_override("pressed", sb(color.darkened(0.5), color, 2, 12))
	return b


static func fx_button(b: Button) -> void:
	b.pivot_offset = b.size * 0.5
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func():
		if b.disabled:
			return
		Sfx.play("ui_hover", -10.0)
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.04, 1.04), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.mouse_exited.connect(func():
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.12))
	b.pressed.connect(func():
		Sfx.play("ui_click", -4.0))


static func panel(color: Color = PANEL, border: Color = Color(0.2, 0.26, 0.4, 0.8), radius: int = 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(color, border, 2, radius))
	return p


static func margin(child: Control, m: int = 16) -> MarginContainer:
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", m)
	mc.add_theme_constant_override("margin_right", m)
	mc.add_theme_constant_override("margin_top", m)
	mc.add_theme_constant_override("margin_bottom", m)
	mc.add_child(child)
	return mc


## Анимированный фон (сетка, лучи, свечение).
static func make_background() -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform vec4 c1 : source_color = vec4(0.02, 0.03, 0.07, 1.0);
uniform vec4 c2 : source_color = vec4(0.12, 0.05, 0.22, 1.0);
uniform vec4 accent : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform vec4 accent2 : source_color = vec4(0.0, 0.9, 0.8, 1.0);
void fragment() {
	vec2 uv = UV;
	float t = TIME;
	vec3 col = mix(c1.rgb, c2.rgb, clamp(uv.y + 0.12 * sin(t * 0.3 + uv.x * 3.0), 0.0, 1.0));
	// диагональные лучи
	float s = sin((uv.x - uv.y * 0.55) * 16.0 - t * 0.7);
	col += accent.rgb * smoothstep(0.93, 1.0, s) * 0.10;
	float s2 = sin((uv.x - uv.y * 0.55) * 7.0 + t * 0.4);
	col += accent2.rgb * smoothstep(0.96, 1.0, s2) * 0.07;
	// свечения
	float d = length((uv - vec2(0.30, 0.62)) * vec2(1.4, 1.0));
	col += accent.rgb * 0.38 * exp(-d * 3.6);
	float d2 = length((uv - vec2(0.82, 0.1)) * vec2(1.2, 1.0));
	col += accent2.rgb * 0.14 * exp(-d2 * 4.5);
	// перспективная сетка внизу
	float gy = (uv.y - 0.72);
	if (gy > 0.0) {
		float z = 1.0 / (gy + 0.02);
		float gx = (uv.x - 0.5) * z * 2.0;
		float line = max(smoothstep(0.96, 1.0, abs(sin(gx * 3.14159))), smoothstep(0.94, 1.0, abs(sin(z * 0.5 - t * 1.2))));
		col += accent.rgb * line * gy * 1.6;
	}
	// виньетка
	float v = smoothstep(1.1, 0.3, length((uv - 0.5) * vec2(1.1, 1.3)));
	col *= mix(0.55, 1.0, v);
	COLOR = vec4(col, 1.0);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	return r


static func embers(area: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 60
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(area.x * 0.5, 10)
	p.position = Vector2(area.x * 0.5, area.y + 20)
	p.direction = Vector2(0.2, -1)
	p.spread = 25.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 90.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 4.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.6, 0.2, 0.0))
	g.add_point(0.2, Color(1.0, 0.55, 0.15, 0.9))
	g.set_color(g.get_point_count() - 1, Color(1.0, 0.2, 0.05, 0.0))
	p.color_ramp = g
	return p
