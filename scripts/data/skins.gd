class_name Skins
extends RefCounted
## Процедурный шейдер скинов: один шейдер, разные паттерны/цвета.

const SHADER_CODE := """
shader_type spatial;
render_mode cull_disabled;

uniform vec4 base_color : source_color = vec4(0.2, 0.2, 0.2, 1.0);
uniform vec4 accent_color : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform int pattern = 0;
uniform float metal = 0.6;
uniform float rough = 0.4;
uniform float emit = 0.0;
uniform float pattern_scale = 7.0;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec3 p = lpos * pattern_scale;
	float m = 0.0;
	vec3 col = base_color.rgb;
	if (pattern == 1) {
		m = step(0.5, fract((p.z + p.y * 1.5) * 0.8));
	} else if (pattern == 2) {
		float n = vnoise(p.zy * 1.3 + p.xx) * 0.6 + vnoise(p.zy * 3.1) * 0.4;
		m = step(0.52, n);
	} else if (pattern == 3) {
		m = smoothstep(-0.25, 0.25, lpos.z * 1.6 + sin(lpos.y * 12.0) * 0.04);
	} else if (pattern == 4) {
		vec2 g = p.zy * 1.4;
		vec2 r = vec2(1.0, 1.7320508);
		vec2 h = r * 0.5;
		vec2 a = mod(g, r) - h;
		vec2 b = mod(g - h, r) - h;
		vec2 gv = dot(a, a) < dot(b, b) ? a : b;
		float d = max(abs(gv.x) * 0.866 + abs(gv.y) * 0.5, abs(gv.x));
		m = smoothstep(0.38, 0.46, d);
	} else if (pattern == 5) {
		col = hsv2rgb(vec3(fract(lpos.z * 1.2 + lpos.y * 2.0), 0.55, 0.95));
		m = 0.0;
	} else if (pattern == 6) {
		float zig = abs(fract(p.z * 0.5 + 0.5) - 0.5) * 2.0;
		m = step(abs(p.y * 0.8 - zig + 0.3), 0.18);
	}
	if (pattern == 5) {
		ALBEDO = mix(col, accent_color.rgb, 0.25);
		EMISSION = col * emit;
	} else {
		ALBEDO = mix(base_color.rgb, accent_color.rgb, m);
		EMISSION = accent_color.rgb * m * emit;
	}
	METALLIC = metal;
	ROUGHNESS = rough;
}
"""

static var _shader: Shader = null


static func get_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	return _shader


static func make_material(skin: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = get_shader()
	m.set_shader_parameter("base_color", skin["base"])
	m.set_shader_parameter("accent_color", skin["accent"])
	m.set_shader_parameter("pattern", int(skin["pattern"]))
	m.set_shader_parameter("metal", float(skin["metal"]))
	m.set_shader_parameter("rough", float(skin["rough"]))
	m.set_shader_parameter("emit", float(skin["emit"]))
	return m


static func make_material_for(weapon: String, skin_id: String) -> ShaderMaterial:
	return make_material(WeaponsDB.get_skin(weapon, skin_id))
