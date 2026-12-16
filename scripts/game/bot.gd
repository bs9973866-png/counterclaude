class_name Bot
extends Actor
## ИИ бота: движение по навигационной сетке, обзор с проверкой видимости, реакция, прицеливание
## с ошибкой, стрельба очередями, страйф в бою, поиск цели по последней известной позиции.

const DIFF := [
	{"react": 0.55, "turn": 5.0, "err": 0.055, "burst": 0.5, "stand": 0.0},
	{"react": 0.34, "turn": 8.0, "err": 0.032, "burst": 0.8, "stand": 0.3},
	{"react": 0.20, "turn": 12.0, "err": 0.017, "burst": 1.1, "stand": 0.6},
]

var map: MapBuilder
var get_enemies: Callable
var diff := 1
var goal := Vector3.ZERO
var has_goal := false
var goal_reach := 2.0
var path := PackedVector3Array()
var path_i := 0
var target: Actor = null
var seen_t := 0.0
var lost_t := 99.0
var last_known := Vector3.ZERO
var watch_yaw := 0.0

var _think_t := 0.0
var _strafe := 1.0
var _strafe_t := 0.0
var _stuck_t := 0.0
var _stuck_ref := Vector3.ZERO
var _stuck_check := 0.0
var _err := Vector2.ZERO
var _err_t := 0.0
var _burst_t := 0.0
var _pause_t := 0.0
var _scope_wait := 0.0


func set_goal(pos: Vector3, reach: float = 2.0) -> void:
	goal = pos
	goal_reach = reach
	has_goal = true
	_repath()


func clear_goal() -> void:
	has_goal = false
	path = PackedVector3Array()


func at_goal() -> bool:
	if not has_goal:
		return false
	return Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < goal_reach


func _repath() -> void:
	if map == null:
		return
	path = map.find_path(global_position, goal)
	path_i = 0


func _on_damaged(attacker: Actor, _dealt: int, _headshot: bool, _from_pos: Vector3) -> void:
	if attacker and attacker.alive and attacker.team != team and target == null:
		target = attacker
		last_known = attacker.global_position
		lost_t = 0.0
		seen_t = float(DIFF[diff]["react"]) + 0.01


func _on_died(_killer: Actor, _wid: String, _headshot: bool) -> void:
	target = null
	use_held = false


func _can_see(t: Actor) -> bool:
	var from := eye_pos()
	var chest := t.global_position + Vector3(0, t.eye_height() - 0.35, 0)
	var to := chest - from
	var dist := to.length()
	if dist > 90.0:
		return false
	var dir := to / maxf(dist, 0.001)
	if dist > 7.0 and dir.dot(aim_dir()) < 0.45:
		return false
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, chest, 1, [get_rid()])
	return space.intersect_ray(q).is_empty()


func _pick_target() -> void:
	var best: Actor = null
	var best_d := 1e9
	var enemies: Array = get_enemies.call(self)
	for e in enemies:
		var a: Actor = e
		if not a.alive:
			continue
		var d := global_position.distance_to(a.global_position)
		if d < best_d and _can_see(a):
			best = a
			best_d = d
	if best != null:
		if best != target:
			seen_t = 0.0
		target = best
		last_known = best.global_position
		lost_t = 0.0
		if squad == 0:
			best.set_meta("spot", clock)
	else:
		if target != null and (not target.alive):
			target = null
			lost_t = 99.0


func _control(delta: float) -> void:
	var p: Dictionary = DIFF[diff]
	_think_t -= delta
	if _think_t <= 0.0:
		_think_t = 0.12
		_pick_target()
	lost_t += delta
	if target != null:
		if not target.alive:
			target = null
		elif lost_t > 0.3 and not _can_see(target):
			pass
		else:
			seen_t += delta
	if target != null and lost_t > 3.5:
		target = null
	_err_t -= delta
	if _err_t <= 0.0:
		_err_t = 0.35
		_err = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * float(p["err"])
	wants_jump = false
	use_held = use_held and not reloading
	if target != null and target.alive:
		_combat(delta, p)
	else:
		_patrol(delta, p)
	_check_stuck(delta)


func _combat(delta: float, p: Dictionary) -> void:
	var visible_now := lost_t < 0.35
	var aim_pt := target.global_position + Vector3(0, target.eye_height() - 0.2, 0)
	if cur_id == "awp" or randf() < 0.0:
		pass
	var to := aim_pt - eye_pos()
	var flat := Vector2(to.x, to.z)
	var want_yaw := atan2(-to.x, -to.z) + _err.x
	var want_pitch := atan2(to.y, flat.length()) + _err.y
	if not visible_now:
		to = last_known + Vector3(0, 1.2, 0) - eye_pos()
		want_yaw = atan2(-to.x, -to.z)
		want_pitch = 0.0
	var dy := wrapf(want_yaw - yaw, -PI, PI)
	var turn: float = float(p["turn"])
	yaw += clampf(dy, -turn * delta, turn * delta)
	pitch = move_toward(pitch, clampf(want_pitch, -1.2, 1.2), turn * 0.7 * delta)
	var aim_err := absf(dy)
	var dist := global_position.distance_to(target.global_position)
	var w := weapon_data()
	# движение: страйф / стойка / приближение к последней позиции
	_strafe_t -= delta
	if _strafe_t <= 0.0:
		_strafe_t = randf_range(0.5, 1.4)
		_strafe = -_strafe if randf() < 0.7 else _strafe
		_pause_t = randf_range(0.0, 0.25) if randf() < float(p["stand"]) else 0.0
	_pause_t = maxf(0.0, _pause_t - delta)
	if visible_now:
		if _pause_t > 0.0 or aim_err < 0.04 and randf() < float(p["stand"]) * 0.02:
			wish_dir = Vector3.ZERO
		else:
			wish_dir = right_flat() * _strafe
		walking = false
		if w["slot"] == 2 or dist > 45.0 and cur_id != "awp":
			wish_dir += forward_flat()
			wish_dir = wish_dir.normalized()
		set_crouch(dist > 22.0 and aim_err < 0.08 and wish_dir == Vector3.ZERO)
	else:
		set_crouch(false)
		_follow(delta, last_known)
	# стрельба
	if not visible_now or seen_t < float(p["react"]):
		return
	if w["slot"] == 2:
		if dist < 2.3 and aim_err < 0.4:
			fire()
		return
	if cur_id == "awp":
		if not scoped and not reloading and dist > 8.0:
			scoped = true
			_scope_wait = 0.35
		_scope_wait -= delta
		if scoped and _scope_wait > 0.0:
			return
		if aim_err < 0.012 and hspeed < 1.2:
			if fire():
				scoped = false
		return
	var thresh := 0.05 + clampf(8.0 / maxf(dist, 4.0), 0.0, 1.5) * 0.04
	if aim_err < thresh:
		_burst_t -= delta
		if _burst_t > -0.35:
			if w["auto"]:
				if _burst_t > 0.0 or randf() < 0.1:
					fire()
				elif _burst_t < -0.3:
					_burst_t = float(p["burst"]) * randf_range(0.6, 1.3)
			else:
				if randf() < 0.6:
					fire()
		else:
			_burst_t = float(p["burst"]) * randf_range(0.6, 1.3)
		if _burst_t <= -0.35:
			_burst_t = float(p["burst"]) * randf_range(0.6, 1.3)


func _patrol(delta: float, p: Dictionary) -> void:
	scoped = false
	set_crouch(false)
	if has_goal and not at_goal():
		walking = false
		_follow(delta, goal)
		if use_held:
			use_held = false
	else:
		wish_dir = Vector3.ZERO
		# на позиции: осматриваемся
		var wy := watch_yaw + sin(clock * 0.7 + float(get_instance_id() % 7)) * 0.7
		var dy := wrapf(wy - yaw, -PI, PI)
		yaw += clampf(dy, -2.0 * delta, 2.0 * delta)
		pitch = move_toward(pitch, 0.0, delta)
		if weapon_data()["slot"] != 2 and ammo.has(cur_id) and ammo[cur_id][0] < int(weapon_data()["mag"]) * 0.5:
			start_reload()
	if target == null and lost_t < 4.0 and lost_t > 0.5 and not has_goal:
		pass


func _follow(delta: float, dest: Vector3) -> void:
	if path.size() == 0 or path_i >= path.size():
		if map != null and global_position.distance_to(dest) > 2.0:
			path = map.find_path(global_position, dest)
			path_i = 0
		if path.size() == 0:
			wish_dir = Vector3.ZERO
			return
	while path_i < path.size() - 1 and Vector2(path[path_i].x - global_position.x, path[path_i].z - global_position.z).length() < 1.0:
		path_i += 1
	var wp := path[mini(path_i, path.size() - 1)]
	var to := Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)
	if to.length() < 0.5 and path_i >= path.size() - 1:
		wish_dir = Vector3.ZERO
		return
	wish_dir = to.normalized()
	if target == null or lost_t > 0.35:
		var want_yaw := atan2(-wish_dir.x, -wish_dir.z)
		var dy := wrapf(want_yaw - yaw, -PI, PI)
		yaw += clampf(dy, -7.0 * delta, 7.0 * delta)
		pitch = move_toward(pitch, 0.0, 3.0 * delta)


func _check_stuck(delta: float) -> void:
	_stuck_check -= delta
	if _stuck_check > 0.0:
		return
	_stuck_check = 0.6
	var moved := global_position.distance_to(_stuck_ref)
	_stuck_ref = global_position
	if wish_dir.length() > 0.1 and moved < 0.25:
		_stuck_t += 0.6
		if _stuck_t >= 1.2:
			_stuck_t = 0.0
			wants_jump = true
			if has_goal and map != null:
				var detour := map.random_point_near(global_position, 5.0)
				path = map.find_path(global_position, detour)
				path_i = 0
	else:
		_stuck_t = 0.0
