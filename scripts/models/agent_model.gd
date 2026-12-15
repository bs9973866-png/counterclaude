class_name AgentModel
extends Node3D
## Процедурная модель агента из примитивов с анимациями: ходьба, приседание, дыхание, смерть.
## Агент смотрит в -Z. Используется в меню (превью), у ботов и для третьего лица.

var t := 0.0
var idle_t := 0.0
var crouch_amt := 0.0
var dead := false

var body: Node3D
var torso: Node3D
var head: Node3D
var arm_r: Node3D
var arm_l: Node3D
var fore_r: Node3D
var fore_l: Node3D
var leg_r: Node3D
var leg_l: Node3D
var shin_r: Node3D
var shin_l: Node3D
var weapon_holder: Node3D
var weapon_node: Node3D
var team := 0


static func _mat(c: Color, rough: float = 0.8, metal: float = 0.0, emit: Color = Color(0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if emit != Color(0, 0, 0):
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = 1.5
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func build(p_team: int) -> void:
	team = p_team
	var cloth: Color
	var vest: Color
	var accent: Color
	if team == 0:
		cloth = Color(0.32, 0.27, 0.19)
		vest = Color(0.16, 0.14, 0.12)
		accent = Color(1.0, 0.55, 0.1)
	else:
		cloth = Color(0.12, 0.16, 0.26)
		vest = Color(0.08, 0.1, 0.16)
		accent = Color(0.3, 0.65, 1.0)
	var m_cloth := _mat(cloth, 0.9)
	var m_vest := _mat(vest, 0.7, 0.2)
	var m_skin := _mat(Color(0.78, 0.6, 0.48), 0.7)
	var m_dark := _mat(Color(0.05, 0.05, 0.06), 0.5, 0.4)
	var m_accent := _mat(accent, 0.4, 0.2, accent)

	body = _pivot(self, Vector3.ZERO)
	# таз и торс
	_box(body, Vector3(0.36, 0.2, 0.22), Vector3(0, 0.95, 0), m_cloth)
	torso = _pivot(body, Vector3(0, 1.05, 0))
	_box(torso, Vector3(0.44, 0.52, 0.25), Vector3(0, 0.27, 0), m_cloth)
	_box(torso, Vector3(0.47, 0.42, 0.29), Vector3(0, 0.3, 0.0), m_vest)
	_box(torso, Vector3(0.1, 0.06, 0.02), Vector3(-0.1, 0.4, -0.155), m_accent)
	_box(torso, Vector3(0.34, 0.05, 0.3), Vector3(0, 0.07, 0), m_dark)
	# голова
	head = _pivot(torso, Vector3(0, 0.6, 0))
	_box(head, Vector3(0.2, 0.23, 0.22), Vector3(0, 0.12, 0), m_skin)
	_box(head, Vector3(0.24, 0.12, 0.26), Vector3(0, 0.25, 0.0), m_vest)
	_box(head, Vector3(0.22, 0.07, 0.04), Vector3(0, 0.15, -0.115), m_dark)
	_box(head, Vector3(0.05, 0.03, 0.02), Vector3(0.0, 0.3, -0.135), m_accent)
	# руки
	arm_r = _pivot(torso, Vector3(0.3, 0.5, 0))
	_box(arm_r, Vector3(0.12, 0.3, 0.12), Vector3(0, -0.15, 0), m_cloth)
	_box(arm_r, Vector3(0.13, 0.08, 0.13), Vector3(0, -0.02, 0), m_vest)
	fore_r = _pivot(arm_r, Vector3(0, -0.3, 0))
	_box(fore_r, Vector3(0.1, 0.28, 0.1), Vector3(0, -0.14, 0), m_cloth)
	_box(fore_r, Vector3(0.09, 0.09, 0.09), Vector3(0, -0.31, 0), m_dark)
	arm_l = _pivot(torso, Vector3(-0.3, 0.5, 0))
	_box(arm_l, Vector3(0.12, 0.3, 0.12), Vector3(0, -0.15, 0), m_cloth)
	_box(arm_l, Vector3(0.13, 0.08, 0.13), Vector3(0, -0.02, 0), m_vest)
	fore_l = _pivot(arm_l, Vector3(0, -0.3, 0))
	_box(fore_l, Vector3(0.1, 0.28, 0.1), Vector3(0, -0.14, 0), m_cloth)
	_box(fore_l, Vector3(0.09, 0.09, 0.09), Vector3(0, -0.31, 0), m_dark)
	# ноги
	leg_r = _pivot(body, Vector3(0.11, 0.92, 0))
	_box(leg_r, Vector3(0.16, 0.45, 0.17), Vector3(0, -0.22, 0), m_cloth)
	shin_r = _pivot(leg_r, Vector3(0, -0.45, 0))
	_box(shin_r, Vector3(0.14, 0.4, 0.15), Vector3(0, -0.2, 0), m_cloth)
	_box(shin_r, Vector3(0.16, 0.1, 0.26), Vector3(0, -0.43, -0.04), m_dark)
	leg_l = _pivot(body, Vector3(-0.11, 0.92, 0))
	_box(leg_l, Vector3(0.16, 0.45, 0.17), Vector3(0, -0.22, 0), m_cloth)
	shin_l = _pivot(leg_l, Vector3(0, -0.45, 0))
	_box(shin_l, Vector3(0.14, 0.4, 0.15), Vector3(0, -0.2, 0), m_cloth)
	_box(shin_l, Vector3(0.16, 0.1, 0.26), Vector3(0, -0.43, -0.04), m_dark)
	# держатель оружия перед грудью
	weapon_holder = _pivot(torso, Vector3(0.12, 0.28, -0.3))
	_pose_arms(0.0)


func set_weapon(id: String, skin_id: String) -> void:
	if weapon_node and is_instance_valid(weapon_node):
		weapon_node.queue_free()
		weapon_node = null
	if id == "":
		return
	weapon_node = WeaponModel.build(id, skin_id)
	weapon_holder.add_child(weapon_node)
	var w: Dictionary = WeaponsDB.get_weapon(id)
	if w["slot"] == 2:
		weapon_node.rotation_degrees = Vector3(0, 0, 0)
		weapon_node.position = Vector3(0, -0.05, -0.08)
	else:
		weapon_node.position = Vector3.ZERO


func _pose_arms(pitch: float) -> void:
	arm_r.rotation = Vector3(1.25 + pitch * 0.6, 0.0, -0.32)
	fore_r.rotation = Vector3(0.45, 0.0, 0.0)
	arm_l.rotation = Vector3(1.3 + pitch * 0.6, 0.0, 0.5)
	fore_l.rotation = Vector3(0.8, 0.0, 0.0)


## speed01 — доля максимальной скорости (0 стоит … 1 бежит).
func animate(delta: float, speed01: float, crouching: bool, pitch: float = 0.0) -> void:
	if dead:
		return
	idle_t += delta
	t += delta * (3.0 + speed01 * 7.0)
	var sw := sin(t) * 0.95 * speed01
	crouch_amt = move_toward(crouch_amt, 1.0 if crouching else 0.0, delta * 7.0)
	leg_r.rotation.x = sw + crouch_amt * 0.9
	leg_l.rotation.x = -sw + crouch_amt * 0.9
	shin_r.rotation.x = -(absf(sin(t * 0.5)) * 0.9 * speed01) - crouch_amt * 1.5 - maxf(0.0, -sw) * 0.6
	shin_l.rotation.x = -(absf(cos(t * 0.5)) * 0.9 * speed01) - crouch_amt * 1.5 - maxf(0.0, sw) * 0.6
	body.position.y = -0.38 * crouch_amt + absf(sin(t)) * 0.03 * speed01
	torso.rotation.x = 0.04 * speed01 - crouch_amt * 0.1
	torso.scale.y = 1.0 + sin(idle_t * 1.6) * 0.012
	torso.rotation.y = sin(t) * 0.08 * speed01
	head.rotation.x = clampf(pitch, -1.2, 1.2) * 0.6
	_pose_arms(clampf(pitch, -1.2, 1.2))


func play_death(headshot: bool) -> void:
	if dead:
		return
	dead = true
	var tw := create_tween()
	tw.set_parallel(true)
	var back := -PI * 0.5
	tw.tween_property(self, "rotation:x", back, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", 0.1, 0.55)
	tw.tween_property(arm_r, "rotation:x", -0.6, 0.4)
	tw.tween_property(arm_l, "rotation:x", -0.4, 0.4)
	tw.tween_property(arm_r, "rotation:z", -1.0, 0.4)
	tw.tween_property(arm_l, "rotation:z", 1.0, 0.4)
	tw.tween_property(head, "rotation:x", -0.5 if not headshot else -1.1, 0.3)


func revive() -> void:
	dead = false
	rotation = Vector3.ZERO
	position.y = 0.0
	crouch_amt = 0.0
	arm_r.rotation.z = -0.32
	arm_l.rotation.z = 0.5
