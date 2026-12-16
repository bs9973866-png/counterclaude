class_name Player
extends Actor
## Игрок: камера от первого лица, сенсорное и клавиатурное управление, вьюмодель оружия с анимациями.

signal hit_marker(killed: bool, headshot: bool)
signal hurt(angle: float)

var cam: Camera3D
var view_root: Node3D
var view_weapon: Node3D
var arm_r: MeshInstance3D
var arm_l: MeshInstance3D
var touch: TouchControls

var recoil_acc := 0.0
var bob_t := 0.0
var cam_h := 1.6
var cam_shake := 0.0
var swap_t := 1.0
var kick := 0.0
var kick_rot := 0.0
var knife_t := 0.0
var sway := Vector2.ZERO
var look_in := Vector2.ZERO
var _fire_prev := false
var _semi_pending := false
var _crouch_key := false
var scope_amt := 0.0
var spectate_target: Actor = null
var input_enabled := true


func _ready_player() -> void:
	is_player = true
	model.visible = false
	cam = Camera3D.new()
	cam.near = 0.02
	cam.far = 250.0
	cam.fov = Settings.vertical_fov()
	cam.current = true
	add_child(cam)
	cam.top_level = true
	view_root = Node3D.new()
	cam.add_child(view_root)
	var sleeve := Color(0.3, 0.25, 0.17) if team == 0 else Color(0.12, 0.16, 0.26)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = sleeve
	sm.roughness = 0.9
	var glove := StandardMaterial3D.new()
	glove.albedo_color = Color(0.07, 0.07, 0.08)
	arm_r = _mk_arm(sm, glove)
	arm_l = _mk_arm(sm, glove)
	weapon_changed.connect(_rebuild_view)
	_rebuild_view()


func _mk_arm(sleeve: Material, glove: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.075, 0.075, 0.42)
	mi.mesh = bm
	mi.material_override = sleeve
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hand := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.085, 0.085, 0.11)
	hand.mesh = hm
	hand.material_override = glove
	hand.position = Vector3(0, 0, -0.23)
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(hand)
	view_root.add_child(mi)
	return mi


func _rebuild_view() -> void:
	if view_root == null:
		return
	if view_weapon and is_instance_valid(view_weapon):
		view_weapon.queue_free()
	view_weapon = WeaponModel.build(cur_id, skin_for(cur_id))
	view_root.add_child(view_weapon)
	var w := weapon_data()
	var slot: int = w["slot"]
	if slot == 2:
		view_weapon.position = Vector3(0.2, -0.2, -0.35)
		view_weapon.rotation_degrees = Vector3(10, 15, 15)
		arm_r.position = Vector3(0.24, -0.27, 0.0)
		arm_r.rotation_degrees = Vector3(-8, 10, 0)
		arm_l.visible = false
	else:
		arm_l.visible = true
		var off := Vector3(0.17, -0.19, -0.34)
		if cur_id == "awp":
			off = Vector3(0.16, -0.2, -0.26)
		elif slot == 1:
			off = Vector3(0.14, -0.14, -0.42)
		view_weapon.position = off
		view_weapon.rotation_degrees = Vector3.ZERO
		arm_r.position = off + Vector3(0.02, -0.07, 0.16)
		arm_r.rotation_degrees = Vector3(-10, 4, 0)
		var lz := -0.4 if slot == 0 else -0.28
		arm_l.position = off + Vector3(-0.1, -0.07, lz)
		arm_l.rotation_degrees = Vector3(-6, -22, 0)
	swap_t = 0.0
	scope_amt = 0.0
	Sfx.play("draw", -8.0)


func set_team(t: int) -> void:
	super.set_team(t)
	if model:
		model.visible = false


func muzzle_pos() -> Vector3:
	if view_weapon and is_instance_valid(view_weapon) and not scoped:
		var mz := view_weapon.get_node_or_null("Muzzle")
		if mz:
			return (mz as Node3D).global_position
	return eye_pos() + aim_dir() * 0.5 + right_flat() * 0.1 - Vector3(0, 0.1, 0)


func bind_touch(t: TouchControls) -> void:
	touch = t
	touch.jump_pressed.connect(func(): wants_jump = true)
	touch.reload_pressed.connect(start_reload)
	touch.scope_pressed.connect(toggle_scope)
	touch.slot_pressed.connect(select_slot)
	touch.crouch_toggled.connect(func(on: bool): set_crouch(on))


func select_slot(slot: int) -> void:
	if not alive or frozen:
		return
	if weapons.get(slot, "") == "" or slot == cur_slot:
		return
	switch_slot(slot)
	Sfx.play("swap", -6.0)


func toggle_scope() -> void:
	if not alive or reloading:
		return
	if weapon_data()["scope"]:
		scoped = not scoped


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or not alive:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_in += event.relative * 0.8
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				start_reload()
			KEY_1:
				select_slot(0)
			KEY_2:
				select_slot(1)
			KEY_3:
				select_slot(2)
			KEY_SPACE:
				wants_jump = true
			KEY_Q:
				toggle_scope()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		toggle_scope()


func _control(delta: float) -> void:
	if not input_enabled:
		wish_dir = Vector3.ZERO
		return
	var mv := Vector2.ZERO
	if touch:
		mv = touch.move_vec
		look_in += touch.take_look() * 1.15
	if Input.is_key_pressed(KEY_W):
		mv.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		mv.y += 1.0
	if Input.is_key_pressed(KEY_A):
		mv.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		mv.x += 1.0
	mv = mv.limit_length(1.0)
	walking = Input.is_key_pressed(KEY_SHIFT) or (mv.length() > 0.01 and mv.length() < 0.5)
	wish_dir = right_flat() * mv.x + forward_flat() * (-mv.y)
	var key_crouch := Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C)
	if key_crouch != _crouch_key:
		_crouch_key = key_crouch
		set_crouch(key_crouch)
	# обзор
	var fov_k := 0.35 if scoped else 1.0
	var s := 0.0032 * Settings.sens * fov_k
	yaw -= look_in.x * s
	var dy := look_in.y * s * (-1.0 if Settings.invert_y else 1.0)
	pitch = clampf(pitch - dy, -1.5, 1.5)
	look_in = Vector2.ZERO
	sway = sway.lerp(Vector2(-touch.look_delta.x if touch else 0.0, 0.0), 0.1)
	# стрельба
	var held := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if touch and touch.fire_held:
		held = true
	use_held = Input.is_key_pressed(KEY_E) or (touch != null and touch.use_held)
	var w := weapon_data()
	if held:
		if w["auto"] or w["slot"] == 2:
			fire()
		else:
			if not _fire_prev:
				_semi_pending = true
			if _semi_pending and fire():
				_semi_pending = false
	else:
		_semi_pending = false
	_fire_prev = held
	if reloading and scoped:
		scoped = false


func _on_fired(w: Dictionary, _hit_enemy: bool) -> void:
	if not is_player:
		return
	var k: float = w["kick"]
	if w["slot"] == 2:
		knife_t = 0.28
		return
	var kr := deg_to_rad(k * 0.55)
	pitch = clampf(pitch + kr, -1.5, 1.5)
	recoil_acc += kr
	yaw += randf_range(-0.0025, 0.0025) * k
	kick = 0.05 + k * 0.012
	kick_rot = 0.03 + k * 0.012
	cam_shake = maxf(cam_shake, 0.002 * k)
	if cur_id == "awp":
		scoped = false


func _on_damaged(attacker: Actor, dealt: int, _headshot: bool, from_pos: Vector3) -> void:
	cam_shake = maxf(cam_shake, 0.02 + dealt * 0.0005)
	Sfx.play("hurt", -2.0)
	if Settings.vibration:
		Input.vibrate_handheld(clampi(dealt * 3, 30, 200))
	var to := from_pos - global_position
	to.y = 0.0
	if to.length() > 0.1:
		var ang := atan2(to.x, -to.z) - yaw
		hurt.emit(ang)


func _on_dealt(_target: Actor, _dealt: int, headshot: bool, killed: bool) -> void:
	hit_marker.emit(killed, headshot)
	Sfx.play("headshot" if headshot else "hit", -2.0)
	if killed:
		Sfx.play("kill")


func _on_died(_killer: Actor, _wid: String, _headshot: bool) -> void:
	scoped = false
	if touch:
		touch.release_all()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_update_camera(delta)


func _update_camera(delta: float) -> void:
	if cam == null:
		return
	var target_h := eye_height()
	cam_h = lerpf(cam_h, target_h, clampf(delta * 14.0, 0.0, 1.0))
	if alive:
		var pos := global_position + Vector3(0, cam_h, 0)
		cam.global_position = pos
		var roll := -clampf(velocity.dot(right_flat()) * 0.0035, -0.03, 0.03)
		cam.global_transform.basis = Basis.from_euler(Vector3(pitch, yaw, roll))
		if cam_shake > 0.0:
			cam.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * cam_shake
			cam_shake = move_toward(cam_shake, 0.0, delta * 0.12)
	else:
		# камера падает на пол и смотрит на убийцу/вперёд
		var pos2 := global_position + Vector3(0, 0.35, 0)
		cam.global_position = cam.global_position.lerp(pos2, clampf(delta * 3.0, 0.0, 1.0))
		var look_target := cam.global_position + aim_dir()
		if spectate_target and is_instance_valid(spectate_target):
			look_target = spectate_target.global_position + Vector3(0, 1.4, 0)
		var xf := cam.global_transform.looking_at(look_target, Vector3.UP)
		cam.global_transform.basis = cam.global_transform.basis.slerp(xf.basis, clampf(delta * 3.0, 0.0, 1.0))
	# восстановление отдачи
	var rec := recoil_acc * clampf(delta * 3.5, 0.0, 1.0)
	recoil_acc -= rec
	pitch -= rec * 0.5
	# FOV и прицел
	var base_fov := Settings.vertical_fov()
	var target_fov := base_fov
	if scoped:
		target_fov = 16.0 if cur_id == "awp" else base_fov * 0.5
	cam.fov = lerpf(cam.fov, target_fov, clampf(delta * 14.0, 0.0, 1.0))
	scope_amt = move_toward(scope_amt, 1.0 if (scoped and cur_id == "awp") else 0.0, delta * 8.0)
	_animate_view(delta)


func _animate_view(delta: float) -> void:
	if view_root == null:
		return
	view_root.visible = alive and scope_amt < 0.6
	bob_t += delta * (hspeed * 1.7 + 0.4)
	var moving := clampf(hspeed / RUN_SPEED, 0.0, 1.0)
	if not is_on_floor():
		moving = 0.0
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO
	pos.x += sin(bob_t) * 0.012 * moving
	pos.y += absf(cos(bob_t)) * 0.014 * moving - 0.006 * moving
	pos.y += sin(clock * 1.4) * 0.002
	# покачивание при взгляде
	pos.x += clampf(sway.x * 0.0006, -0.03, 0.03)
	rot.y += clampf(sway.x * 0.0012, -0.05, 0.05)
	# разворот оружия при взятии
	if swap_t < 1.0:
		swap_t = minf(1.0, swap_t + delta / maxf(float(weapon_data()["draw"]), 0.1))
		var e := 1.0 - pow(1.0 - swap_t, 3.0)
		pos.y -= (1.0 - e) * 0.35
		rot.x -= (1.0 - e) * 0.9
	# отдача
	kick = move_toward(kick, 0.0, delta * 0.7)
	kick_rot = move_toward(kick_rot, 0.0, delta * 0.55)
	pos.z += kick
	rot.x += kick_rot
	# перезарядка
	if reloading:
		var total := maxf(float(weapon_data()["reload"]), 0.1)
		var p := clampf(1.0 - (reload_end - clock) / total, 0.0, 1.0)
		var s := sin(p * PI)
		pos.y -= s * 0.16
		rot.x -= s * 0.55
		rot.z += s * 0.35
		rot.y += s * 0.2
	# удар ножом
	if knife_t > 0.0:
		knife_t = maxf(0.0, knife_t - delta)
		var q := 1.0 - knife_t / 0.28
		var sw := sin(q * PI)
		pos.x -= sw * 0.22
		pos.z -= sw * 0.18
		rot.z += sw * 1.0
		rot.y -= sw * 0.7
	# бег с оружием — лёгкий наклон
	rot.z += sin(bob_t) * 0.01 * moving
	view_root.position = pos
	view_root.rotation = rot
	if scoped and cur_id != "awp":
		view_root.position.y -= 0.02
