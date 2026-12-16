class_name Fx
extends RefCounted
## Лёгкие визуальные эффекты: частицы попаданий, трассеры, вспышки, следы от пуль.

static var _decals: Array = []


static func burst(parent: Node, pos: Vector3, normal: Vector3, color: Color, count: int = 10, speed: float = 3.0, size: float = 0.03, life: float = 0.5, glow: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = count
	p.lifetime = life
	p.explosiveness = 1.0
	p.direction = normal if normal.length() > 0.01 else Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.8, 0)
	var m := SphereMesh.new()
	m.radius = size
	m.height = size * 2.0
	m.radial_segments = 4
	m.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if glow:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(life + 0.3)
	tw.tween_callback(p.queue_free)


static func tracer(parent: Node, from: Vector3, to: Vector3, color: Color = Color(1.0, 0.85, 0.45)) -> void:
	var d := to - from
	var dist := d.length()
	if dist < 1.0 or parent == null or not is_instance_valid(parent):
		return
	var dir := d / dist
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.012, 1.6)
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mi.material_override = mat
	parent.add_child(mi)
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	mi.global_transform = Transform3D(Basis.looking_at(dir, up), from + dir * 0.8)
	var t := clampf(dist / 220.0, 0.03, 0.3)
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", to - dir * 0.8, t)
	tw.tween_callback(mi.queue_free)


static func flash(parent: Node, pos: Vector3, size: float = 0.07, light: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 6
	sm.rings = 3
	mi.mesh = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.4)
	mi.material_override = mat
	parent.add_child(mi)
	mi.global_position = pos
	if light:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.35)
		l.light_energy = 2.5
		l.omni_range = 6.0
		l.shadow_enabled = false
		mi.add_child(l)
	var tw := mi.create_tween()
	tw.tween_interval(0.045)
	tw.tween_callback(mi.queue_free)


static func decal(parent: Node, pos: Vector3, normal: Vector3) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.1, 0.1)
	mi.mesh = qm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.05, 0.04, 0.03, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	parent.add_child(mi)
	mi.global_position = pos + normal * 0.012
	var up := Vector3.UP if absf(normal.y) < 0.95 else Vector3.RIGHT
	mi.look_at(pos - normal, up)
	_decals.append(mi)
	while _decals.size() > 40:
		var old = _decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()


static func clear_decals() -> void:
	for d in _decals:
		if is_instance_valid(d):
			d.queue_free()
	_decals.clear()
