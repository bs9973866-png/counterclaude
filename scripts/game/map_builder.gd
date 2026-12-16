class_name MapBuilder
extends RefCounted
## Процедурная карта "Dune" (оригинальная пустынная карта: два плана, мид, лестницы-лейны) и полигон.
## Строит геометрию + коллизии, точки спавна, зоны закладки и навигационную сетку (AStar2D) для ботов.

const CELL := 1.5
const BOUNDS := Rect2(-46.0, -31.0, 92.0, 62.0)

var root: Node3D
var obstacles: Array[Rect2] = []
var t_spawns: Array[Vector3] = []
var ct_spawns: Array[Vector3] = []
var sites := {}
var target_spots: Array[Vector3] = []
var astar := AStar2D.new()
var grid_w := 0
var grid_h := 0
var _free := {}

var _m_ground: StandardMaterial3D
var _m_wall: StandardMaterial3D
var _m_wall2: StandardMaterial3D
var _m_crate: StandardMaterial3D
var _m_metal: StandardMaterial3D


func _make_mats() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.04
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var nt := NoiseTexture2D.new()
	nt.noise = noise
	nt.width = 256
	nt.height = 256
	nt.seamless = true
	_m_ground = _tri_mat(Color(0.86, 0.74, 0.52), nt, 0.12)
	_m_wall = _tri_mat(Color(0.82, 0.68, 0.46), nt, 0.2)
	_m_wall2 = _tri_mat(Color(0.64, 0.5, 0.34), nt, 0.25)
	_m_crate = _tri_mat(Color(0.6, 0.38, 0.18), nt, 0.4)
	_m_metal = StandardMaterial3D.new()
	_m_metal.albedo_color = Color(0.25, 0.3, 0.3)
	_m_metal.metallic = 0.6
	_m_metal.roughness = 0.5


func _tri_mat(c: Color, tex: Texture2D, scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	m.roughness = 0.95
	return m


## Коробка со статической коллизией. Если h >= 0.9, она учитывается как препятствие для ботов.
func _box(cx: float, cz: float, sx: float, sz: float, h: float, mat: Material, y0: float = 0.0, nav: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(cx, y0 + h * 0.5, cz)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(sx, h, sz)
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(sx, h, sz)
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	root.add_child(body)
	if nav and h >= 0.9:
		obstacles.append(Rect2(cx - sx * 0.5, cz - sz * 0.5, sx, sz))
	return body


func _ground(w: float, d: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(0, -0.5, 0)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, 1.0, d)
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, 1.0, d)
	mi.mesh = bm
	mi.material_override = _m_ground
	body.add_child(mi)
	root.add_child(body)


func _label(text: String, pos: Vector3, size: int, color: Color, billboard: bool = true) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.8)
	l.position = pos
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(l)


func _site_marker(id: String, center: Vector3, radius: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.02
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.25, 0.15, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.2, 0.1)
	mat.emission_energy_multiplier = 0.6
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = center + Vector3(0, 0.02, 0)
	root.add_child(mi)
	_label(id, center + Vector3(0, 4.2, 0), 220, Color(1.0, 0.4, 0.2))
	sites[id] = {"pos": center, "radius": radius}


func build_dune(parent: Node3D) -> void:
	root = Node3D.new()
	root.name = "Map"
	parent.add_child(root)
	_make_mats()
	_ground(100.0, 70.0)
	# периметр
	_box(0, -31, 94, 2, 7, _m_wall2)
	_box(0, 31, 94, 2, 7, _m_wall2)
	_box(-46, 0, 2, 64, 7, _m_wall2)
	_box(46, 0, 2, 64, 7, _m_wall2)
	# комнаты спавнов (выход по центру)
	_box(-30, -19, 2, 24, 6, _m_wall)
	_box(-30, 19, 2, 24, 6, _m_wall)
	_box(30, -19, 2, 24, 6, _m_wall)
	_box(30, 19, 2, 24, 6, _m_wall)
	# длинные разделители между лейнами и мидом
	_box(-8, -9, 26, 2, 5, _m_wall)
	_box(-8, 9, 26, 2, 5, _m_wall)
	# укрытия в лейнах
	_box(-16, -20, 3, 3, 1.7, _m_crate)
	_box(-4, -22, 3, 5, 2.6, _m_wall2)
	_box(-10, -14, 2, 2, 1.1, _m_crate)
	_box(-16, 20, 3, 3, 1.7, _m_crate)
	_box(-4, 22, 3, 5, 2.6, _m_wall2)
	_box(-10, 14, 2, 2, 1.1, _m_crate)
	_box(-8, 0, 2.4, 2.4, 1.1, _m_crate)
	# плаза и подходы к плентам
	_box(18, 0, 5, 5, 3.4, _m_wall)
	_box(10, -2.5, 2, 2, 1.5, _m_crate)
	_box(10, 2.5, 2, 2, 1.5, _m_crate)
	_box(26, 0, 2, 6, 2.6, _m_wall2)
	# плент A
	_box(10, -25, 2, 10, 4, _m_wall)
	_box(15, -15, 3, 3, 1.7, _m_crate)
	_box(27, -24, 3, 3, 1.7, _m_crate)
	_box(22, -10.5, 5, 1.5, 1.1, _m_crate)
	_box(21, -19, 2, 2, 1.1, _m_metal)
	# плент B (зеркально)
	_box(10, 25, 2, 10, 4, _m_wall)
	_box(15, 15, 3, 3, 1.7, _m_crate)
	_box(27, 24, 3, 3, 1.7, _m_crate)
	_box(22, 10.5, 5, 1.5, 1.1, _m_crate)
	_box(21, 19, 2, 2, 1.1, _m_metal)
	# декоративные навесы (над головой, без навигации)
	_box(-38, 0, 8, 1.0, 0.4, _m_wall2, 4.2, false)
	_box(38, 0, 8, 1.0, 0.4, _m_wall2, 4.2, false)
	_site_marker("A", Vector3(21, 0, -19), 6.5)
	_site_marker("B", Vector3(21, 0, 19), 6.5)
	_label("АТАКА", Vector3(-38, 3.2, 0), 150, Color(1.0, 0.6, 0.15))
	_label("ОБОРОНА", Vector3(38, 3.2, 0), 150, Color(0.3, 0.65, 1.0))
	_label("MID", Vector3(-8, 4.2, 0), 140, Color(1, 1, 1, 0.5))
	# спавны
	for i in 10:
		var z := -14.0 + float(i % 5) * 7.0
		var xo := 0.0 if i < 5 else 4.0
		t_spawns.append(Vector3(-41.0 + xo, 0.0, z))
		ct_spawns.append(Vector3(41.0 - xo, 0.0, z))
	_build_nav()


func build_polygon(parent: Node3D) -> void:
	root = Node3D.new()
	root.name = "Map"
	parent.add_child(root)
	_make_mats()
	_ground(100.0, 70.0)
	_box(0, -31, 94, 2, 7, _m_wall2)
	_box(0, 31, 94, 2, 7, _m_wall2)
	_box(-46, 0, 2, 64, 7, _m_wall2)
	_box(46, 0, 2, 64, 7, _m_wall2)
	# стрельбище: полосы дальности и мишени
	for i in 5:
		var x := -26.0 + float(i) * 12.0
		_label("%d м" % int(absf(x + 36.0)), Vector3(x, 0.6, -7.0), 90, Color(0.2, 1.0, 0.8, 0.9), false)
		var strip := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.4, 0.02, 14.0)
		strip.mesh = bm
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.2, 1.0, 0.8)
		sm.emission_enabled = true
		sm.emission = Color(0.1, 0.8, 0.6)
		strip.material_override = sm
		strip.position = Vector3(x, 0.02, 0)
		root.add_child(strip)
	# укрытия
	_box(-8, -10, 3, 1, 1.3, _m_crate)
	_box(-8, 10, 3, 1, 1.3, _m_crate)
	_box(6, -12, 2, 2, 2.2, _m_wall2)
	_box(6, 12, 2, 2, 2.2, _m_wall2)
	_box(16, 0, 1, 6, 2.0, _m_metal)
	_box(30, -14, 6, 1.4, 2.6, _m_wall)
	_box(30, 14, 6, 1.4, 2.6, _m_wall)
	_label("ПОЛИГОН", Vector3(-30, 4.0, -18), 180, UI.CYAN)
	t_spawns.append(Vector3(-38, 0, 0))
	ct_spawns.append(Vector3(-38, 0, 0))
	for p in [Vector3(-12, 0, -16), Vector3(-6, 0, 14), Vector3(4, 0, -5), Vector3(8, 0, 6), Vector3(14, 0, -14),
			Vector3(22, 0, 3), Vector3(24, 0, -8), Vector3(34, 0, 0), Vector3(36, 0, 10), Vector3(12, 0, 18)]:
		target_spots.append(p)
	_build_nav()


func _build_nav() -> void:
	grid_w = int(ceil(BOUNDS.size.x / CELL))
	grid_h = int(ceil(BOUNDS.size.y / CELL))
	for gy in grid_h:
		for gx in grid_w:
			var p := _cell_pos(gx, gy)
			var blocked := false
			if p.x < BOUNDS.position.x + 1.5 or p.x > BOUNDS.end.x - 1.5 or p.y < BOUNDS.position.y + 1.5 or p.y > BOUNDS.end.y - 1.5:
				blocked = true
			else:
				for r in obstacles:
					if r.grow(0.6).has_point(p):
						blocked = true
						break
			if not blocked:
				var id := gx + gy * grid_w
				astar.add_point(id, p)
				_free[id] = true
	var dirs := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]
	for gy in grid_h:
		for gx in grid_w:
			var id := gx + gy * grid_w
			if not _free.has(id):
				continue
			for d in dirs:
				var nx: int = gx + d.x
				var ny: int = gy + d.y
				if nx < 0 or ny < 0 or nx >= grid_w or ny >= grid_h:
					continue
				var nid := nx + ny * grid_w
				if not _free.has(nid):
					continue
				if d.x != 0 and d.y != 0:
					if not _free.has(gx + d.x + gy * grid_w) or not _free.has(gx + (gy + d.y) * grid_w):
						continue
				astar.connect_points(id, nid, true)


func _cell_pos(gx: int, gy: int) -> Vector2:
	return Vector2(BOUNDS.position.x + (gx + 0.5) * CELL, BOUNDS.position.y + (gy + 0.5) * CELL)


func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	if astar.get_point_count() == 0:
		return out
	var a := astar.get_closest_point(Vector2(from.x, from.z))
	var b := astar.get_closest_point(Vector2(to.x, to.z))
	if a < 0 or b < 0:
		return out
	var pts := astar.get_point_path(a, b)
	for p in pts:
		out.append(Vector3(p.x, 0.0, p.y))
	return out


func random_point_near(center: Vector3, radius: float) -> Vector3:
	for i in 12:
		var ang := randf() * TAU
		var r := sqrt(randf()) * radius
		var cand := Vector2(center.x + cos(ang) * r, center.z + sin(ang) * r)
		var id := astar.get_closest_point(cand)
		if id >= 0:
			var q := astar.get_point_position(id)
			if q.distance_to(cand) < CELL * 1.2:
				return Vector3(q.x, 0.0, q.y)
	var id2 := astar.get_closest_point(Vector2(center.x, center.z))
	var q2 := astar.get_point_position(id2)
	return Vector3(q2.x, 0.0, q2.y)


func spawn_for_team(team: int, index: int) -> Vector3:
	var list := t_spawns if team == 0 else ct_spawns
	return list[index % list.size()]
