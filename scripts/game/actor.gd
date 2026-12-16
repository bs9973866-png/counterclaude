class_name Actor
extends CharacterBody3D
## Базовый класс бойца (игрок и боты): движение, здоровье/броня, оружие, стрельба (hitscan), смерть.

signal died(victim: Actor, killer: Actor, weapon_id: String, headshot: bool)
signal damaged(victim: Actor, attacker: Actor, amount: int, headshot: bool)
signal weapon_changed

const WALK_SPEED := 3.2
const RUN_SPEED := 6.2
const CROUCH_SPEED := 2.4
const GRAVITY := 24.0
const JUMP_VEL := 6.8
const HEAD_MULT := 3.1

var team := 0               # 0 = T, 1 = CT (сторона; меняется на смене сторон)
var squad := 0              # 0 = команда игрока, 1 = противник (не меняется)
var display_name := "Bot"
var hp := 100
var armor := 0
var has_helmet := false
var has_kit := false
var has_bomb := false
var money := 800
var alive := true
var is_player := false
var frozen := false
var passive := false        # мишень на полигоне: не стреляет и не двигается

var weapons := {0: "", 1: "p9", 2: "knife"}
var ammo := {}
var skins := {}
var cur_slot := 1
var cur_id := "p9"
var clock := 0.0
var next_fire := 0.0
var reloading := false
var reload_end := 0.0
var scoped := false

var yaw := 0.0
var pitch := 0.0
var crouching := false
var walking := false
var wish_dir := Vector3.ZERO
var wants_jump := false
var use_held := false
var spread_add := 0.0
var hspeed := 0.0

var kills := 0
var deaths := 0
var damage_round := 0
var damage_total := 0
var headshots := 0
var shots_fired := 0
var shots_hit := 0

var fx_root: Node3D
var model: AgentModel
var shape_node: CollisionShape3D
var capsule: CapsuleShape3D
var _step_timer := 0.0


func setup(p_team: int, p_name: String, p_fx_root: Node3D) -> void:
	team = p_team
	display_name = p_name
	fx_root = p_fx_root
	collision_layer = 2
	collision_mask = 1 | 2
	floor_snap_length = 0.3
	capsule = CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape_node = CollisionShape3D.new()
	shape_node.shape = capsule
	shape_node.position.y = 0.9
	add_child(shape_node)
	model = AgentModel.new()
	model.build(team)
	add_child(model)
	give_defaults()


func give_defaults() -> void:
	weapons = {0: "", 1: "p9", 2: "knife"}
	ammo = {}
	for id in ["p9"]:
		var w: Dictionary = WeaponsDB.get_weapon(id)
		ammo[id] = [w["mag"], w["reserve"]]
	armor = 0
	has_helmet = false
	has_kit = false
	cur_slot = 1
	cur_id = "p9"
	switch_slot(1, true)


func set_team(t: int) -> void:
	team = t
	var was_weapon := cur_id
	if model:
		model.queue_free()
	model = AgentModel.new()
	model.build(team)
	add_child(model)
	model.set_weapon(was_weapon, skin_for(was_weapon))


func skin_for(id: String) -> String:
	if is_player:
		return Inventory.skin_of(id) if WeaponsDB.SKIN_WEAPONS.has(id) else "default"
	return str(skins.get(id, "default"))


func eye_height() -> float:
	return 1.15 if crouching else 1.6


func eye_pos() -> Vector3:
	return global_position + Vector3(0, eye_height(), 0)


func aim_basis() -> Basis:
	return Basis.from_euler(Vector3(pitch, yaw, 0.0))


func aim_dir() -> Vector3:
	return -aim_basis().z


func forward_flat() -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


func right_flat() -> Vector3:
	return Vector3(cos(yaw), 0.0, -sin(yaw))


func weapon_data() -> Dictionary:
	return WeaponsDB.get_weapon(cur_id)


func muzzle_pos() -> Vector3:
	if model and model.weapon_node and is_instance_valid(model.weapon_node):
		var mz := model.weapon_node.get_node_or_null("Muzzle")
		if mz:
			return (mz as Node3D).global_position
	return eye_pos() + aim_dir() * 0.6


# ------------------------------------------------------------------ оружие

func has_weapon(id: String) -> bool:
	return weapons.values().has(id)


func give_weapon(id: String, equip: bool = true) -> void:
	var w: Dictionary = WeaponsDB.get_weapon(id)
	var slot: int = w["slot"]
	weapons[slot] = id
	ammo[id] = [w["mag"], w["reserve"]]
	if equip:
		switch_slot(slot, true)
	elif slot == cur_slot:
		switch_slot(slot, true)


func best_slot() -> int:
	if weapons[0] != "":
		return 0
	return 1


func switch_slot(slot: int, force: bool = false) -> void:
	if weapons.get(slot, "") == "":
		return
	if slot == cur_slot and not force:
		return
	cur_slot = slot
	cur_id = weapons[slot]
	reloading = false
	scoped = false
	spread_add = 0.0
	next_fire = clock + float(weapon_data()["draw"])
	if model:
		model.set_weapon(cur_id, skin_for(cur_id))
	weapon_changed.emit()


func start_reload() -> void:
	var w := weapon_data()
	if w["slot"] == 2 or reloading or not alive:
		return
	var a: Array = ammo[cur_id]
	if a[0] >= w["mag"] or a[1] <= 0:
		return
	reloading = true
	scoped = false
	reload_end = clock + float(w["reload"])
	Sfx.play3d("reload", fx_root, global_position + Vector3(0, 1.2, 0), -4.0)


func _update_reload() -> void:
	if reloading and clock >= reload_end:
		var w := weapon_data()
		var a: Array = ammo[cur_id]
		var take := mini(int(w["mag"]) - int(a[0]), int(a[1]))
		a[0] += take
		a[1] -= take
		reloading = false


func ammo_text() -> String:
	var w := weapon_data()
	if w["slot"] == 2:
		return ""
	var a: Array = ammo[cur_id]
	return "%d / %d" % [a[0], a[1]]


func refill_ammo() -> void:
	for id in ammo.keys():
		var w: Dictionary = WeaponsDB.get_weapon(id)
		ammo[id] = [w["mag"], w["reserve"]]


func can_fire() -> bool:
	return alive and not frozen and not reloading and clock >= next_fire and not passive


func _cast(origin: Vector3, dir: Vector3, dist: float) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * dist, 3, [get_rid()])
	q.collide_with_areas = false
	return space.intersect_ray(q)


func _spread_dir(spread: float) -> Vector3:
	var b := aim_basis()
	var ang := randf() * TAU
	var r := randf() * spread
	return (b * Vector3(cos(ang) * r, sin(ang) * r, -1.0)).normalized()


func fire() -> bool:
	if not can_fire():
		return false
	var w := weapon_data()
	if w["slot"] == 2:
		return _melee(w)
	var a: Array = ammo[cur_id]
	if a[0] <= 0:
		Sfx.play3d("empty", fx_root, global_position, -6.0)
		next_fire = clock + 0.3
		if a[1] > 0:
			start_reload()
		return false
	a[0] -= 1
	next_fire = clock + float(w["rate"])
	shots_fired += 1
	var sp: float = w["spread"]
	if cur_id == "awp":
		sp = 0.0 if (scoped and hspeed < 1.5) else 0.07
	else:
		sp += spread_add + clampf(hspeed / RUN_SPEED, 0.0, 1.0) * 0.014
		if crouching:
			sp *= 0.6
	if not is_on_floor():
		sp += 0.06
	var origin := eye_pos()
	var mpos := muzzle_pos()
	var dir := _spread_dir(sp)
	var hit := _cast(origin, dir, float(w["range"]))
	var end_pt := origin + dir * minf(float(w["range"]), 80.0)
	var killed_fx := false
	if not hit.is_empty():
		end_pt = hit["position"]
		var col = hit["collider"]
		var n: Vector3 = hit["normal"]
		if col is Actor:
			var tgt: Actor = col
			if tgt.alive and tgt.team != team:
				shots_hit += 1
				var dist := origin.distance_to(end_pt)
				var hs: bool = (end_pt.y - tgt.global_position.y) > (tgt.eye_height() - 0.2)
				var dmg: float = float(w["damage"]) * pow(0.985, dist / 10.0)
				if hs and cur_id != "awp":
					dmg *= HEAD_MULT
				elif hs:
					dmg *= 1.5
				tgt.take_damage(dmg, self, hs, cur_id, origin)
				Fx.burst(fx_root, end_pt, n, Color(0.8, 0.05, 0.05), 8 if not hs else 14, 3.0, 0.025, 0.45)
				killed_fx = true
		else:
			Fx.burst(fx_root, end_pt, n, Color(0.85, 0.72, 0.5), 5, 2.0, 0.025, 0.4)
			Fx.decal(fx_root, end_pt, n)
	Fx.tracer(fx_root, mpos, end_pt)
	Fx.flash(fx_root, mpos, 0.06, is_player)
	var snd: String = str(w.get("snd", "p9"))
	if is_player:
		Sfx.play(snd, -2.0)
	else:
		Sfx.play3d(snd, fx_root, global_position + Vector3(0, 1.4, 0), 0.0, 1.0, 90.0)
	spread_add = minf(spread_add + float(w["spread_inc"]), 0.05)
	_on_fired(w, killed_fx)
	if a[0] <= 0 and a[1] > 0:
		start_reload()
	return true


func _melee(w: Dictionary) -> bool:
	next_fire = clock + float(w["rate"])
	Sfx.play3d("knife", fx_root, global_position + Vector3(0, 1.3, 0), -2.0)
	var hit := _cast(eye_pos(), aim_dir(), float(w["range"]))
	if not hit.is_empty() and hit["collider"] is Actor:
		var tgt: Actor = hit["collider"]
		if tgt.alive and tgt.team != team:
			var behind := tgt.aim_dir().dot(aim_dir()) > 0.35
			var dmg: float = float(w["backstab"]) if behind else float(w["damage"])
			shots_hit += 1
			tgt.take_damage(dmg, self, false, "knife", eye_pos())
			Fx.burst(fx_root, hit["position"], hit["normal"], Color(0.8, 0.05, 0.05), 10, 3.0, 0.025, 0.4)
	_on_fired(w, false)
	return true


func take_damage(amount: float, attacker: Actor, headshot: bool, wid: String, from_pos: Vector3) -> void:
	if not alive:
		return
	var dmg := amount
	if armor > 0 and (not headshot or has_helmet):
		var hp_part := dmg * 0.55
		armor = maxi(0, armor - int((dmg - hp_part) * 0.5))
		dmg = hp_part
	var loss := maxi(1, int(round(dmg)))
	var dealt := mini(loss, hp)
	hp -= loss
	if attacker and attacker != self:
		attacker.damage_round += dealt
		attacker.damage_total += dealt
	damaged.emit(self, attacker, dealt, headshot)
	_on_damaged(attacker, dealt, headshot, from_pos)
	if attacker and attacker != self:
		attacker._on_dealt(self, dealt, headshot, hp <= 0)
	if hp <= 0:
		hp = 0
		die(attacker, wid, headshot)
	else:
		Sfx.play3d("hit", fx_root, global_position + Vector3(0, 1.2, 0), -2.0)


func die(killer: Actor, wid: String, headshot: bool) -> void:
	if not alive:
		return
	alive = false
	deaths += 1
	wish_dir = Vector3.ZERO
	use_held = false
	scoped = false
	if killer and killer != self:
		killer.kills += 1
		if headshot:
			killer.headshots += 1
	collision_layer = 0
	shape_node.set_deferred("disabled", true)
	model.play_death(headshot)
	Sfx.play3d("death", fx_root, global_position + Vector3(0, 1.0, 0), -2.0, 1.0)
	_on_died(killer, wid, headshot)
	died.emit(self, killer, wid, headshot)


# виртуальные хуки
func _on_fired(_w: Dictionary, _hit_enemy: bool) -> void:
	pass


func _on_damaged(_attacker: Actor, _dealt: int, _headshot: bool, _from_pos: Vector3) -> void:
	pass


func _on_dealt(_target: Actor, _dealt: int, _headshot: bool, _killed: bool) -> void:
	pass


func _on_died(_killer: Actor, _wid: String, _headshot: bool) -> void:
	pass


func _control(_delta: float) -> void:
	pass


# ------------------------------------------------------------------ жизненный цикл

func reset_round(pos: Vector3, face_yaw: float, keep_gear: bool) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	yaw = face_yaw
	pitch = 0.0
	rotation.y = yaw
	hp = 100
	alive = true
	collision_layer = 2
	shape_node.disabled = false
	model.revive()
	crouching = false
	capsule.height = 1.8
	shape_node.position.y = 0.9
	reloading = false
	scoped = false
	spread_add = 0.0
	damage_round = 0
	has_bomb = false
	use_held = false
	wish_dir = Vector3.ZERO
	if not keep_gear:
		give_defaults()
	else:
		refill_ammo()
		switch_slot(best_slot(), true)


func set_crouch(on: bool) -> void:
	if crouching == on:
		return
	crouching = on
	capsule.height = 1.3 if on else 1.8
	shape_node.position.y = capsule.height * 0.5


func _physics_process(delta: float) -> void:
	clock += delta
	if not alive:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		move_and_slide()
		return
	if frozen or passive:
		wish_dir = Vector3.ZERO
		wants_jump = false
	else:
		_control(delta)
	_update_reload()
	spread_add = move_toward(spread_add, 0.0, delta * 0.12)
	var w := weapon_data()
	var limit := RUN_SPEED * float(w["speed"])
	if crouching:
		limit = CROUCH_SPEED * float(w["speed"])
	elif walking:
		limit = WALK_SPEED
	var target := Vector2(wish_dir.x, wish_dir.z) * limit
	var hv := Vector2(velocity.x, velocity.z)
	var accel := 48.0 if is_on_floor() else 10.0
	hv = hv.move_toward(target, accel * delta)
	velocity.x = hv.x
	velocity.z = hv.y
	if is_on_floor():
		velocity.y = 0.0
		if wants_jump and not crouching:
			velocity.y = JUMP_VEL
	else:
		velocity.y -= GRAVITY * delta
	wants_jump = false
	move_and_slide()
	hspeed = Vector2(velocity.x, velocity.z).length()
	rotation.y = yaw
	if is_on_floor() and hspeed > 4.2 and not walking and not crouching:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.36
			if is_player:
				Sfx.play("step", -16.0)
			else:
				Sfx.play3d("step", fx_root, global_position, -4.0, randf_range(0.9, 1.1), 40.0)
	if model and not is_player:
		model.animate(delta, clampf(hspeed / RUN_SPEED, 0.0, 1.0), crouching, pitch)
