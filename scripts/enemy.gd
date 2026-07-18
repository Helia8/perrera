extends CharacterBody2D

const GRAVITY := 1500.0
const PATROL_SPEED := 70.0
const PATROL_HALF_RANGE := 150.0
const DETECT_RANGE_X := 200.0
const DETECT_RANGE_Y := 90.0
const ATTACK_COOLDOWN := 0.6
const ROPE_ATTACK_COOLDOWN := 1.0
const STUN_TIME := 1.5
const PARRY_KNOCKBACK := 260.0
const REST_ANGLE := 0.6


const JUMP_ATTACK_RANGE_X := 260.0
const JUMP_ATTACK_VY := -700.0
const JUMP_ATTACK_VX_MAX := 320.0
const THROW_WINDUP := 0.45
const THROW_RECOVER := 0.45

enum State { PATROL, ATTACK, STUNNED, JUMP_ATTACK, THROW, RESTED }






const FLOW_SEGMENTS := 6
const GUARD_PARRIES := 2

const COLOR_NORMAL := Color(0.85, 0.25, 0.3)
const COLOR_WINDUP := Color(1.0, 0.75, 0.2)
const COLOR_STUNNED := Color(0.4, 0.6, 1.0)
const COLOR_THROW := Color(0.8, 0.35, 0.9)

const ProjectileScene := preload("res://scenes/projectile.tscn")

var state: State = State.PATROL
var state_timer := 0.0
var facing := -1
var patrol_center_x := 0.0
var attack_cooldown := 0.0
var attacks: Array[AttackData] = []
var attack_index := 0
var air_attack: AttackData
var has_thrown := false

const SPIN_PARRIES_NEEDED := AttackLibrary.SPIN_REVOLUTIONS
var spin_parry_count := 0

var flow_pattern: Array = []
var flow := 0
var guard_open := false
var parry_count := 0

var visual_angles := Vector2.ZERO

@onready var facing_node: Node2D = $Facing
@onready var weapon_pivot: Node2D = $Facing/WeaponPivot
@onready var attack_ctrl: AttackController = $Facing/AttackController
@onready var contact_area: Area2D = $ContactArea
@onready var body_rect: ColorRect = $BodyRect
@onready var visualizer: CombatVisualizer = $Visualizer


func _ready() -> void:
	patrol_center_x = global_position.x
	attacks = [AttackLibrary.enemy_slash(), AttackLibrary.enemy_spin()]
	air_attack = AttackLibrary.enemy_air_slash()
	attack_ctrl.hit_landed.connect(_on_hit_landed)
	weapon_pivot.rotation = REST_ANGLE
	body_rect.color = COLOR_NORMAL
	visualizer.add_area(contact_area, _contact_debug_color)
	_generate_flow_pattern()




func _generate_flow_pattern() -> void:
	flow_pattern.clear()
	var kind := "A" if randi() % 2 == 0 else "D"
	while flow_pattern.size() < FLOW_SEGMENTS:
		for i in randi_range(1, 3):
			if flow_pattern.size() < FLOW_SEGMENTS:
				flow_pattern.append(kind)
		kind = "D" if kind == "A" else "A"


func flow_state() -> String:
	return flow_pattern[clampi(flow, 0, flow_pattern.size() - 1)]


func register_parry() -> void:
	if state == State.RESTED or guard_open:
		return
	parry_count += 1
	if parry_count >= GUARD_PARRIES:
		guard_open = true
		FX.burst(self, global_position + Vector2(0, -40), Color(0.35, 0.95, 1.0),
			12, Vector2.UP, 120.0, 220.0)




func flow_attack(source_pos: Vector2) -> void:
	if state == State.RESTED or not guard_open:
		return
	var seg_color := Color(0.3, 0.55, 1.0) if flow_state() == "A" else Color(1.0, 0.55, 0.15)
	flow = mini(flow + 1, flow_pattern.size())
	guard_open = false
	parry_count = 0
	FX.burst(self, global_position + Vector2(0, -40), seg_color, 14, Vector2.UP, 100.0, 260.0)
	if flow >= flow_pattern.size():
		_put_to_rest()
	else:
		stun_from(source_pos)


func _put_to_rest() -> void:
	attack_ctrl.cancel()
	state = State.RESTED
	velocity.x = 0.0
	body_rect.color = Color(0.28, 0.28, 0.33)
	FX.burst(self, global_position, Color(0.6, 0.6, 0.7), 20, Vector2.UP, 160.0, 300.0)


func _contact_debug_color() -> Color:
	if state == State.STUNNED or state == State.RESTED:
		return Color(0.5, 0.5, 0.5, 0.5)
	return Color(1.0, 0.35, 0.35, 0.9)


func _physics_process(delta: float) -> void:
	state_timer -= delta
	attack_cooldown -= delta
	velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)

	var player := get_tree().get_first_node_in_group("player") as Node2D

	match state:
		State.PATROL:
			velocity.x = facing * PATROL_SPEED
			if is_on_wall() \
					or (facing < 0 and global_position.x <= patrol_center_x - PATROL_HALF_RANGE) \
					or (facing > 0 and global_position.x >= patrol_center_x + PATROL_HALF_RANGE):
				facing = -facing
			weapon_pivot.rotation = lerpf(weapon_pivot.rotation, REST_ANGLE, 10.0 * delta)
			if attack_cooldown <= 0.0 and player:
				if player.get("hanging"):
					facing = 1 if player.global_position.x > global_position.x else -1
					if absf(player.global_position.x - global_position.x) <= JUMP_ATTACK_RANGE_X:
						_start_jump_attack(player)
					else:
						_start_throw()
				elif _player_in_range(player):
					facing = 1 if player.global_position.x > global_position.x else -1
					_start_attack()
		State.ATTACK:
			velocity.x = 0.0
			_animate_weapon(delta)
			if attack_ctrl.phase == AttackController.Phase.IDLE:
				attack_cooldown = ATTACK_COOLDOWN
				body_rect.color = COLOR_NORMAL
				state = State.PATROL
		State.JUMP_ATTACK:

			_animate_weapon(delta)
			if state_timer <= 0.0 and is_on_floor():
				velocity.x = 0.0
				if attack_ctrl.phase == AttackController.Phase.IDLE:
					attack_cooldown = ROPE_ATTACK_COOLDOWN
					body_rect.color = COLOR_NORMAL
					state = State.PATROL
		State.THROW:
			velocity.x = 0.0
			weapon_pivot.rotation = lerpf(weapon_pivot.rotation, -2.2, 9.0 * delta)
			if not has_thrown:
				body_rect.color = COLOR_NORMAL.lerp(COLOR_THROW,
					clampf(1.0 - state_timer / THROW_WINDUP, 0.0, 1.0))
				if state_timer <= 0.0:
					has_thrown = true
					_spawn_projectile(player)
					state_timer = THROW_RECOVER
			elif state_timer <= 0.0:
				attack_cooldown = ROPE_ATTACK_COOLDOWN
				body_rect.color = COLOR_NORMAL
				state = State.PATROL
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			weapon_pivot.rotation = lerpf(weapon_pivot.rotation, REST_ANGLE + 0.9, 5.0 * delta)
			if state_timer <= 0.0:
				body_rect.color = COLOR_NORMAL
				state = State.PATROL
		State.RESTED:
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			weapon_pivot.rotation = lerpf(weapon_pivot.rotation, REST_ANGLE + 1.3, 3.0 * delta)

	facing_node.scale.x = facing
	move_and_slide()

	if state != State.STUNNED and state != State.RESTED:
		_check_contact()


func _start_attack() -> void:
	var attack := attacks[attack_index]
	attack_index = (attack_index + 1) % attacks.size()
	spin_parry_count = 0
	visual_angles = _weapon_angles_for(attack)
	attack_ctrl.play(attack)
	state = State.ATTACK


func _is_spinning() -> bool:
	return attack_ctrl.attack != null and attack_ctrl.attack.attack_name == "mace_spin"


func _start_jump_attack(player: Node2D) -> void:
	var dx := player.global_position.x - global_position.x
	velocity.y = JUMP_ATTACK_VY
	velocity.x = clampf(dx / 0.5, -JUMP_ATTACK_VX_MAX, JUMP_ATTACK_VX_MAX)
	visual_angles = _weapon_angles_for(air_attack)
	attack_ctrl.play(air_attack)
	state = State.JUMP_ATTACK
	state_timer = 0.15


func _start_throw() -> void:
	has_thrown = false
	state = State.THROW
	state_timer = THROW_WINDUP


func _spawn_projectile(player: Node2D) -> void:
	var projectile := ProjectileScene.instantiate()
	var spawn := global_position + Vector2(20.0 * facing, -14.0)
	projectile.global_position = spawn
	get_parent().add_child(projectile)
	var target := player.global_position if player else spawn + Vector2(facing * 100.0, 0)
	projectile.setup(target - spawn)




func _weapon_angles_for(attack: AttackData) -> Vector2:
	if attack.hitboxes.is_empty():
		return Vector2(REST_ANGLE, REST_ANGLE)
	var hb: AttackHitbox = attack.hitboxes[0]
	if hb.motion == AttackHitbox.Motion.ARC:

		return Vector2(deg_to_rad(hb.rotation_start_deg + 90.0), deg_to_rad(hb.rotation_end_deg + 90.0))
	var dir := hb.position_end - hb.position_start
	var angle := dir.angle() if dir.length() > 0.01 else 0.0
	return Vector2(angle - 0.35, angle)


func _animate_weapon(delta: float) -> void:
	match attack_ctrl.phase:
		AttackController.Phase.STARTUP:

			weapon_pivot.rotation = lerpf(weapon_pivot.rotation, visual_angles.x, 5.0 * delta)
			body_rect.color = COLOR_NORMAL.lerp(COLOR_WINDUP, attack_ctrl.phase_progress())
		AttackController.Phase.ACTIVE:
			if _is_spinning():
				weapon_pivot.rotation = visual_angles.x \
					+ attack_ctrl.active_progress() * TAU * AttackLibrary.SPIN_REVOLUTIONS
			else:
				weapon_pivot.rotation = lerpf(weapon_pivot.rotation, visual_angles.y, 30.0 * delta)
			body_rect.color = COLOR_NORMAL
		AttackController.Phase.RECOVERY:

			weapon_pivot.rotation = lerpf(weapon_pivot.rotation, REST_ANGLE, 3.5 * delta)


func _player_in_range(player: Node2D) -> bool:
	var d := player.global_position - global_position
	return absf(d.x) <= DETECT_RANGE_X and absf(d.y) <= DETECT_RANGE_Y


func _on_hit_landed(target_owner: Node, _target_area: Area2D) -> void:
	if not target_owner.is_in_group("player"):
		return
	var damage := attack_ctrl.attack.damage if attack_ctrl.attack else 1
	var result: String = target_owner.receive_attack(attack_ctrl, damage)
	if result == "parried":


		if _is_spinning():
			spin_parry_count += 1
			if spin_parry_count >= SPIN_PARRIES_NEEDED:
				_on_parried(target_owner as Node2D)
			else:
				FX.burst(self, global_position + Vector2(0, -44),
					Color(0.35, 0.95, 1.0), 6, Vector2.UP, 90.0, 180.0)
		else:
			_on_parried(target_owner as Node2D)


func _check_contact() -> void:
	for area in contact_area.get_overlapping_areas():
		if not area.is_in_group("player_hurtbox"):
			continue
		var player := area.owner
		var result: String = player.receive_attack(contact_area, 1)
		if result == "parried":
			_on_parried(player as Node2D)
		return





func _on_parried(player: Node2D) -> void:
	register_parry()
	if state == State.RESTED or state == State.STUNNED:
		return
	attack_ctrl.cancel()
	velocity.x = signf(global_position.x - player.global_position.x) * 120.0
	body_rect.color = Color.WHITE
	var tween := create_tween()
	tween.tween_property(body_rect, "color", COLOR_NORMAL, 0.25)
	attack_cooldown = maxf(attack_cooldown, ATTACK_COOLDOWN)
	state = State.PATROL



func stun_from(source_pos: Vector2) -> void:
	if state == State.RESTED:
		return
	attack_ctrl.cancel()
	velocity.x = signf(global_position.x - source_pos.x) * PARRY_KNOCKBACK
	velocity.y = -160.0
	body_rect.color = Color.WHITE
	var tween := create_tween()
	tween.tween_property(body_rect, "color", COLOR_STUNNED, 0.25)
	state = State.STUNNED
	state_timer = STUN_TIME
