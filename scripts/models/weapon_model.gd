class_name WeaponModel
extends RefCounted
## Процедурные 3D-модели оружия из примитивов. Ствол смотрит в -Z, начало координат у рукояти.
## Скин применяется шейдером (см. Skins). Дочерний Marker3D "Muzzle" — дульный срез.

static func _std(c: Color, metal: float = 0.5, rough: float = 0.5, emit: Color = Color(0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if emit != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = 1.6
	return m


## kind: "b" — коробка (size = x,y,z); "c" — цилиндр вдоль Z (size.x = радиус, size.y = длина).
static func _p(root: Node3D, kind: String, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if kind == "c":
		var cm := CylinderMesh.new()
		cm.top_radius = size.x
		cm.bottom_radius = size.x
		cm.height = size.y
		cm.radial_segments = 12
		cm.rings = 1
		mi.mesh = cm
		mi.rotation_degrees = Vector3(90.0, 0.0, 0.0) + rot_deg
	else:
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


static func build(id: String, skin_id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Weapon_" + id
	var skin: ShaderMaterial = Skins.make_material_for(id, skin_id)
	var dark := _std(Color(0.06, 0.06, 0.07), 0.7, 0.45)
	var metal := _std(Color(0.38, 0.4, 0.45), 0.9, 0.3)
	var muzzle_z := -0.9
	match id:
		"ak47":
			muzzle_z = _ak(root, skin, dark, metal)
		"m4a1s":
			muzzle_z = _m4(root, skin, dark, metal)
		"awp":
			muzzle_z = _awp(root, skin, dark, metal)
		"deagle":
			muzzle_z = _pistol(root, skin, dark, metal)
		"p9":
			muzzle_z = _pistol(root, skin, dark, metal)
			root.scale = Vector3(0.85, 0.85, 0.85)
		"knife":
			muzzle_z = _knife(root, skin, dark, metal)
	var mz := Marker3D.new()
	mz.name = "Muzzle"
	mz.position = Vector3(0, 0.02, muzzle_z)
	root.add_child(mz)
	return root


static func _ak(r: Node3D, skin: Material, dark: Material, metal: Material) -> float:
	_p(r, "b", Vector3(0.07, 0.1, 0.42), Vector3(0, 0.02, -0.12), skin)
	_p(r, "b", Vector3(0.066, 0.075, 0.3), Vector3(0, 0.0, -0.46), skin)
	_p(r, "b", Vector3(0.05, 0.02, 0.3), Vector3(0, 0.07, -0.46), dark)
	_p(r, "c", Vector3(0.014, 0.34, 0), Vector3(0, 0.03, -0.78), metal)
	_p(r, "c", Vector3(0.011, 0.3, 0), Vector3(0, 0.075, -0.66), dark)
	_p(r, "b", Vector3(0.012, 0.05, 0.012), Vector3(0, 0.07, -0.93), dark)
	_p(r, "b", Vector3(0.03, 0.02, 0.04), Vector3(0, 0.075, 0.0), dark)
	_p(r, "b", Vector3(0.05, 0.24, 0.075), Vector3(0, -0.15, -0.2), dark, Vector3(14, 0, 0))
	_p(r, "b", Vector3(0.045, 0.13, 0.055), Vector3(0, -0.1, 0.07), dark, Vector3(-18, 0, 0))
	_p(r, "b", Vector3(0.055, 0.11, 0.3), Vector3(0, -0.005, 0.36), skin, Vector3(-6, 0, 0))
	return -0.96


static func _m4(r: Node3D, skin: Material, dark: Material, metal: Material) -> float:
	_p(r, "b", Vector3(0.065, 0.1, 0.38), Vector3(0, 0.02, -0.1), skin)
	_p(r, "b", Vector3(0.07, 0.08, 0.32), Vector3(0, 0.0, -0.45), skin)
	_p(r, "b", Vector3(0.035, 0.025, 0.32), Vector3(0, 0.075, -0.1), dark)
	_p(r, "c", Vector3(0.026, 0.3, 0), Vector3(0, 0.0, -0.78), skin)
	_p(r, "c", Vector3(0.012, 0.1, 0), Vector3(0, 0.0, -0.64), dark)
	_p(r, "b", Vector3(0.045, 0.2, 0.07), Vector3(0, -0.14, -0.14), dark, Vector3(5, 0, 0))
	_p(r, "b", Vector3(0.045, 0.12, 0.055), Vector3(0, -0.1, 0.06), dark, Vector3(-18, 0, 0))
	_p(r, "b", Vector3(0.045, 0.09, 0.24), Vector3(0, 0.0, 0.27), dark)
	_p(r, "b", Vector3(0.03, 0.03, 0.05), Vector3(0, 0.11, -0.1), metal)
	return -0.95


static func _awp(r: Node3D, skin: Material, dark: Material, metal: Material) -> float:
	var lens := _std(Color(0.1, 0.5, 1.0), 0.2, 0.1, Color(0.1, 0.5, 1.0))
	_p(r, "b", Vector3(0.07, 0.11, 0.5), Vector3(0, 0.02, -0.1), skin)
	_p(r, "b", Vector3(0.06, 0.08, 0.35), Vector3(0, 0.0, -0.5), skin)
	_p(r, "c", Vector3(0.017, 0.72, 0), Vector3(0, 0.03, -0.78), metal)
	_p(r, "b", Vector3(0.04, 0.04, 0.09), Vector3(0, 0.03, -1.17), dark)
	_p(r, "c", Vector3(0.034, 0.34, 0), Vector3(0, 0.145, -0.12), dark)
	_p(r, "c", Vector3(0.044, 0.08, 0), Vector3(0, 0.145, -0.3), dark)
	_p(r, "c", Vector3(0.04, 0.06, 0), Vector3(0, 0.145, 0.07), dark)
	_p(r, "c", Vector3(0.032, 0.006, 0), Vector3(0, 0.145, -0.342), lens)
	_p(r, "b", Vector3(0.02, 0.04, 0.02), Vector3(0, 0.095, -0.2), metal)
	_p(r, "b", Vector3(0.02, 0.04, 0.02), Vector3(0, 0.095, -0.03), metal)
	_p(r, "b", Vector3(0.07, 0.014, 0.014), Vector3(0.05, 0.04, 0.12), dark)
	_p(r, "b", Vector3(0.022, 0.022, 0.022), Vector3(0.09, 0.04, 0.12), dark)
	_p(r, "b", Vector3(0.055, 0.15, 0.36), Vector3(0, -0.01, 0.4), skin, Vector3(-4, 0, 0))
	_p(r, "b", Vector3(0.045, 0.12, 0.055), Vector3(0, -0.1, 0.1), dark, Vector3(-16, 0, 0))
	_p(r, "b", Vector3(0.04, 0.08, 0.1), Vector3(0, -0.09, -0.1), dark)
	return -1.2


static func _pistol(r: Node3D, skin: Material, dark: Material, metal: Material) -> float:
	_p(r, "b", Vector3(0.042, 0.065, 0.28), Vector3(0, 0.03, -0.1), skin)
	_p(r, "b", Vector3(0.046, 0.045, 0.24), Vector3(0, -0.018, -0.08), metal)
	_p(r, "b", Vector3(0.042, 0.13, 0.06), Vector3(0, -0.09, 0.04), dark, Vector3(-12, 0, 0))
	_p(r, "b", Vector3(0.01, 0.04, 0.05), Vector3(0, -0.06, -0.07), metal)
	_p(r, "b", Vector3(0.015, 0.015, 0.015), Vector3(0, 0.07, 0.04), dark)
	_p(r, "b", Vector3(0.012, 0.012, 0.012), Vector3(0, 0.07, -0.22), dark)
	return -0.25


static func _knife(r: Node3D, skin: Material, dark: Material, metal: Material) -> float:
	_p(r, "b", Vector3(0.03, 0.034, 0.14), Vector3(0, 0, 0.04), dark)
	_p(r, "b", Vector3(0.022, 0.065, 0.022), Vector3(0, 0, -0.045), metal)
	_p(r, "b", Vector3(0.011, 0.05, 0.22), Vector3(0, 0.005, -0.17), skin)
	_p(r, "b", Vector3(0.011, 0.04, 0.04), Vector3(0, -0.003, -0.29), skin, Vector3(45, 0, 0))
	_p(r, "b", Vector3(0.013, 0.008, 0.16), Vector3(0, 0.012, -0.15), dark)
	_p(r, "b", Vector3(0.034, 0.04, 0.02), Vector3(0, 0, 0.115), metal)
	for i in 5:
		_p(r, "b", Vector3(0.012, 0.008, 0.012), Vector3(0, 0.032, -0.08 - i * 0.026), dark)
	return -0.32
