extends CharacterBody2D

signal health_changed(hp: int, max_hp: int)

const MAX_HP := 5

const SPEED := 330.0
const ACCEL := 2800.0
const FRICTION := 3600.0
const AIR_ACCEL := 2200.0
const AIR_FRICTION := 1400.0

const JUMP_VELOCITY := -560.0
const GRAVITY := 1500.0
const FALL_GRAVITY := 2100.0
const APEX_GRAVITY_MULT := 0.55
const APEX_THRESHOLD := 60.0
const MAX_FALL_SPEED := 950.0
const JUMP_CUT_MULT := 0.45
const COYOTE_TIME := 0.1
const JUMP_BUFFER := 0.12

const DASH_SPEED := 750.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.45

const PIERCE_STARTUP_COLOR := Color(0.3, 0.55, 1.0)
const PIERCE_RECOVERY_COLOR := Color(1.0, 0.55, 0.15)
const PIERCE_SPEED_MULT := 1.3
const PIERCE_DASH_EXTEND := 0.05
const PIERCE_IFRAMES := 0.45

const PARRY_ACTIVE := 0.18
const PARRY_RECOVERY := 0.22
const PARRY_COOLDOWN := 0.1
const PARRY_SUCCESS_HITSTOP := 0.09
const PARRY_SUCCESS_INVULN := 0.35

const HANG_SPEED := 150.0
const ROPE_HANG_OFFSET := 20.0
const GRAPPLE_APEX_WINDOW := 90.0
const GRAPPLE_PULL_SPEED := 950.0
const GRAPPLE_PULL_ACCEL := 4000.0
const GRAPPLE_BOOST := Vector2(700.0, -520.0)
const GRAPPLE_BOOST_X_MAX := 900.0
const ROPE_SLIDE_DECEL := 900.0
const REGRAB_DELAY := 0.25

const HURT_INVULN := 1.0
const HURT_LOCK := 0.18
const HURT_KNOCKBACK := Vector2(280.0, -240.0)

var hp := MAX_HP
var facing := 1
var spawn_position := Vector2.ZERO

var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var can_air_dash := true
var parry_timer := 0.0
var parry_cd_timer := 0.0
var invuln_timer := 0.0
var hurt_lock_timer := 0.0
var dash_speed := DASH_SPEED
var pierced_enemies: Array[Node] = []
var hanging := false
var grappling := false
var rope_ref: Rope
var regrab_timer := 0.0

@onready var body_rect: ColorRect = $BodyRect
@onready var parry_shield: Node2D = $ParryShield
@onready var shield_rect: ColorRect = $ParryShield/ShieldRect
@onready var hurtbox: Area2D = $Hurtbox
@onready var parry_box: Area2D = $ParryBox
@onready var visualizer: CombatVisualizer = $Visualizer


func _ready() -> void:
	add_to_group("player")
	spawn_position = global_position
	parry_shield.visible = false
	visualizer.add_area(hurtbox, _hurtbox_debug_color)
	visualizer.add_area(parry_box, _parry_debug_color)
	health_changed.emit.call_deferred(hp, MAX_HP)


func _hurtbox_debug_color() -> Color:
	if is_dashing() or invuln_timer > 0.0:
		return Color(0.6, 0.6, 0.6, 0.6)
	return Color(0.2, 1.0, 0.3, 0.9)


func _parry_debug_color() -> Color:
	if is_parry_active():
		return Color(0.3, 0.9, 1.0, 1.0)
	if is_parrying():
		return Color(0.3, 0.9, 1.0, 0.35)
	return Color(0, 0, 0, 0)


func is_dashing() -> bool:
	return dash_timer > 0.0


func is_parrying() -> bool:
	return parry_timer > 0.0


func is_parry_active() -> bool:
	return parry_timer > PARRY_RECOVERY


func _physics_process(delta: float) -> void:
	coyote_timer -= delta
	jump_buffer_timer -= delta
	dash_timer -= delta
	dash_cooldown_timer -= delta
	parry_timer -= delta
	parry_cd_timer -= delta
	invuln_timer -= delta
	hurt_lock_timer -= delta
	regrab_timer -= delta

	var input_dir := Input.get_axis("move_left", "move_right")

	if Input.is_action_just_pressed("parry") and not is_parrying() \
			and parry_cd_timer <= 0.0 and not is_dashing() and hurt_lock_timer <= 0.0:
		parry_timer = PARRY_ACTIVE + PARRY_RECOVERY

	if hanging:
		_process_hanging(delta, input_dir)
		return

	if grappling:
		_process_grappling(delta, input_dir)
		return

	if Input.is_action_just_pressed("jump"):
		if _try_grapple():
			_update_visuals()
			return
		jump_buffer_timer = JUMP_BUFFER

	if is_on_floor():
		coyote_timer = COYOTE_TIME
		can_air_dash = true

	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0.0 \
			and not is_dashing() and not is_parry_active() and hurt_lock_timer <= 0.0:
		if is_on_floor() or can_air_dash:
			_start_dash(input_dir)

	if is_dashing():
		velocity.x = facing * dash_speed
		velocity.y = 0.0
		if dash_timer - delta <= 0.0:
			velocity.x = facing * SPEED
	else:
		var g := GRAVITY
		if velocity.y > 0.0:
			g = FALL_GRAVITY
		elif absf(velocity.y) < APEX_THRESHOLD and not is_on_floor():
			g = GRAVITY * APEX_GRAVITY_MULT
		velocity.y = minf(velocity.y + g * delta, MAX_FALL_SPEED)

		if jump_buffer_timer > 0.0 and coyote_timer > 0.0:
			velocity.y = JUMP_VELOCITY
			jump_buffer_timer = 0.0
			coyote_timer = 0.0
			_squash(Vector2(0.8, 1.25))
		if Input.is_action_just_released("jump") and velocity.y < 0.0:
			velocity.y *= JUMP_CUT_MULT

		if hurt_lock_timer <= 0.0:
			if input_dir != 0.0:
				var accel := ACCEL if is_on_floor() else AIR_ACCEL
				velocity.x = move_toward(velocity.x, input_dir * SPEED, accel * delta)
				facing = 1 if input_dir > 0.0 else -1
			else:
				var fric := FRICTION if is_on_floor() else AIR_FRICTION
				velocity.x = move_toward(velocity.x, 0.0, fric * delta)

	var was_airborne := not is_on_floor()
	move_and_slide()
	if was_airborne and is_on_floor() and velocity.y >= 0.0:
		_squash(Vector2(1.2, 0.8))

	if is_dashing():
		_check_dash_pierce()

	_update_visuals()


func _try_grapple() -> bool:
	if hanging or grappling or regrab_timer > 0.0 or is_on_floor() or is_dashing():
		return false
	if absf(velocity.y) > GRAPPLE_APEX_WINDOW:
		return false
	var rope := get_tree().get_first_node_in_group("rope") as Rope
	if rope == null:
		return false
	if global_position.x < rope.x_min() or global_position.x > rope.x_max():
		return false
	if global_position.y <= rope.global_position.y + ROPE_HANG_OFFSET:
		return false
	grappling = true
	rope_ref = rope
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	_squash(Vector2(0.85, 1.2))
	return true


func _grapple_target() -> Vector2:
	return Vector2(
		clampf(global_position.x, rope_ref.x_min(), rope_ref.x_max()),
		rope_ref.global_position.y + ROPE_HANG_OFFSET)


func _process_grappling(delta: float, input_dir: float) -> void:
	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0.0:
		grappling = false
		regrab_timer = REGRAB_DELAY
		var dir := 0.0
		if input_dir != 0.0:
			dir = signf(input_dir)
		elif absf(velocity.x) > 40.0:
			dir = signf(velocity.x)
		else:
			dir = float(facing)
		facing = int(dir)
		var boost_x := clampf(absf(velocity.x) * 1.25, GRAPPLE_BOOST.x, GRAPPLE_BOOST_X_MAX)
		var boost_y := clampf(GRAPPLE_BOOST.y + minf(velocity.y, 0.0) * 0.35, -780.0, -450.0)
		velocity = Vector2(dir * boost_x, boost_y)
		dash_cooldown_timer = DASH_COOLDOWN
		can_air_dash = false
		FX.grapple_kick(self, global_position, -velocity.normalized())
		_squash(Vector2(0.7, 1.4))
		_update_visuals()
		return

	if global_position.x < rope_ref.x_min() or global_position.x > rope_ref.x_max():
		grappling = false
		regrab_timer = REGRAB_DELAY
		_update_visuals()
		return

	var hang_y := rope_ref.global_position.y + ROPE_HANG_OFFSET

	if input_dir != 0.0:
		velocity.x = move_toward(velocity.x, input_dir * SPEED,
			AIR_ACCEL * 0.5 * delta)
	velocity.y = move_toward(velocity.y, -GRAPPLE_PULL_SPEED, GRAPPLE_PULL_ACCEL * delta)
	move_and_slide()

	if global_position.y <= hang_y + GRAPPLE_PULL_SPEED * delta * 0.5:
		grappling = false
		hanging = true
		global_position.y = hang_y
		global_position.x = clampf(global_position.x, rope_ref.x_min(), rope_ref.x_max())
		velocity.y = 0.0
		can_air_dash = true
		_squash(Vector2(1.15, 0.85))
	_update_visuals()


func _release_rope() -> void:
	hanging = false
	grappling = false
	regrab_timer = REGRAB_DELAY


func _process_hanging(delta: float, input_dir: float) -> void:
	velocity.y = 0.0
	var decel := 2200.0 if absf(velocity.x) <= HANG_SPEED + 5.0 else ROPE_SLIDE_DECEL
	velocity.x = move_toward(velocity.x, input_dir * HANG_SPEED, decel * delta)
	if input_dir != 0.0 and hurt_lock_timer <= 0.0:
		facing = 1 if input_dir > 0.0 else -1

	if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("jump"):
		_release_rope()
		velocity.y = JUMP_VELOCITY
		_squash(Vector2(0.8, 1.25))
	elif Input.is_action_just_pressed("move_down"):
		_release_rope()
		velocity.y = 80.0
	elif Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0.0 \
			and not is_parry_active():
		_release_rope()
		_start_dash(input_dir)

	move_and_slide()
	if hanging and rope_ref:
		global_position.x = clampf(global_position.x, rope_ref.x_min(), rope_ref.x_max())
		global_position.y = rope_ref.global_position.y + ROPE_HANG_OFFSET
	_update_visuals()


func _start_dash(input_dir: float) -> void:
	if input_dir != 0.0:
		facing = 1 if input_dir > 0.0 else -1
	dash_timer = DASH_TIME
	dash_cooldown_timer = DASH_COOLDOWN
	dash_speed = DASH_SPEED
	pierced_enemies.clear()
	parry_timer = 0.0
	if not is_on_floor():
		can_air_dash = false
	_squash(Vector2(1.35, 0.7))


func _check_dash_pierce() -> void:
	for area in hurtbox.get_overlapping_areas():
		var enemy := area.owner
		if enemy == null or not enemy.has_method("flow_attack") or pierced_enemies.has(enemy):
			continue
		var ctrl = enemy.get("attack_ctrl")
		if ctrl == null:
			continue
		var dash_dir := Vector2(facing, 0)
		match ctrl.phase:
			AttackController.Phase.STARTUP:
				pierced_enemies.append(enemy)
				FX.burst(self, global_position, PIERCE_STARTUP_COLOR, 14, dash_dir, 100.0, 300.0)
				if enemy.guard_open and enemy.flow_state() == "A":
					_flow_attack_reward(enemy)
			AttackController.Phase.RECOVERY:
				pierced_enemies.append(enemy)
				FX.burst(self, global_position, PIERCE_RECOVERY_COLOR, 16, dash_dir, 100.0, 320.0)
				if enemy.guard_open and enemy.flow_state() == "D":
					_flow_attack_reward(enemy)


func _flow_attack_reward(enemy: Node) -> void:
	dash_speed *= PIERCE_SPEED_MULT
	dash_timer += PIERCE_DASH_EXTEND
	invuln_timer = maxf(invuln_timer, PIERCE_IFRAMES)
	enemy.flow_attack(global_position)


func receive_attack(attacker: Area2D, damage := 1) -> String:
	if is_dashing() or invuln_timer > 0.0:
		return "ignored"
	if is_parry_active() and (hanging or parry_box.overlaps_area(attacker)):
		_on_parry_success(attacker.global_position)
		return "parried"
	_take_damage(attacker.global_position, damage)
	return "hit"


func _on_parry_success(from_pos: Vector2) -> void:
	parry_timer = 0.0
	parry_cd_timer = 0.0
	dash_cooldown_timer = 0.0
	can_air_dash = true
	invuln_timer = PARRY_SUCCESS_INVULN
	velocity.x = signf(global_position.x - from_pos.x) * 140.0
	var toward := (from_pos - global_position).normalized()
	if toward == Vector2.ZERO:
		toward = Vector2.UP
	FX.parry_spark(self, global_position + toward * 18.0, toward)
	_flash_shield()
	_hitstop(PARRY_SUCCESS_HITSTOP)


func _take_damage(from_pos: Vector2, damage := 1) -> void:
	if hanging or grappling:
		_release_rope()
	hp -= damage
	health_changed.emit(hp, MAX_HP)
	invuln_timer = HURT_INVULN
	hurt_lock_timer = HURT_LOCK
	parry_timer = 0.0
	velocity = Vector2(signf(global_position.x - from_pos.x) * HURT_KNOCKBACK.x, HURT_KNOCKBACK.y)
	var away := (global_position - from_pos).normalized()
	if away == Vector2.ZERO:
		away = Vector2.UP
	FX.hit_burst(self, global_position, away)
	_hitstop(0.06)
	if hp <= 0:
		_die()


func _die() -> void:
	hanging = false
	grappling = false
	global_position = spawn_position
	velocity = Vector2.ZERO
	hp = MAX_HP
	invuln_timer = HURT_INVULN
	health_changed.emit(hp, MAX_HP)


func _hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func _squash(target: Vector2) -> void:
	body_rect.scale = target
	var tween := create_tween()
	tween.tween_property(body_rect, "scale", Vector2.ONE, 0.15) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _flash_shield() -> void:
	parry_shield.visible = true
	shield_rect.color = Color.WHITE
	parry_shield.scale = Vector2(1.7, 1.7)
	var tween := create_tween()
	tween.tween_property(parry_shield, "scale", Vector2.ONE, 0.2) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(shield_rect, "color", Color(0.35, 0.9, 1.0, 1.0), 0.2)


func _draw() -> void:
	if grappling and rope_ref:
		draw_line(Vector2.ZERO, _grapple_target() - global_position,
			Color(0.9, 0.95, 1.0, 0.7), 2.0)


func _update_visuals() -> void:
	queue_redraw()
	body_rect.pivot_offset = body_rect.size * 0.5

	parry_shield.position.x = 18.0 * facing
	parry_box.position.x = 16.0 * facing
	if is_parrying():
		parry_shield.visible = true
		if is_parry_active():
			shield_rect.color.a = 1.0
		else:
			shield_rect.color.a = 0.35
	elif invuln_timer <= PARRY_SUCCESS_INVULN - 0.2 or invuln_timer <= 0.0:
		if parry_shield.scale.is_equal_approx(Vector2.ONE):
			parry_shield.visible = false

	if invuln_timer > 0.0 and hurt_lock_timer <= 0.0:
		modulate.a = 0.4 if fmod(invuln_timer, 0.15) < 0.075 else 1.0
	else:
		modulate.a = 1.0

	if is_dashing():
		body_rect.color = Color(0.75, 0.95, 1.0)
	else:
		body_rect.color = Color(0.92, 0.92, 0.95)
