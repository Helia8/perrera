class_name AttackController
extends Area2D





signal phase_changed(phase: Phase)
signal hit_landed(target_owner: Node, target_area: Area2D)

enum Phase { IDLE, STARTUP, ACTIVE, RECOVERY }

@export var target_group := &"player_hurtbox"

var attack: AttackData
var phase: Phase = Phase.IDLE
var elapsed := 0.0

var _shape_nodes: Array[CollisionShape2D] = []
var _hit_owners := {}


func _ready() -> void:
	monitoring = false
	z_index = 100


func play(a: AttackData) -> void:
	cancel()
	attack = a
	phase = Phase.STARTUP
	elapsed = 0.0
	for hb in attack.hitboxes:
		var cs := CollisionShape2D.new()
		cs.shape = hb.shape
		cs.disabled = true
		add_child(cs)
		_shape_nodes.append(cs)
	phase_changed.emit(phase)


func cancel() -> void:
	attack = null
	phase = Phase.IDLE
	elapsed = 0.0
	set_deferred("monitoring", false)
	for cs in _shape_nodes:
		cs.queue_free()
	_shape_nodes.clear()
	_hit_owners.clear()
	queue_redraw()


func active_progress() -> float:
	if attack == null or attack.active <= 0.0:
		return 0.0
	return clampf((elapsed - attack.startup) / attack.active, 0.0, 1.0)


func phase_progress() -> float:
	if attack == null:
		return 0.0
	match phase:
		Phase.STARTUP:
			return clampf(elapsed / attack.startup, 0.0, 1.0) if attack.startup > 0.0 else 1.0
		Phase.ACTIVE:
			return active_progress()
		Phase.RECOVERY:
			var t := elapsed - attack.startup - attack.active
			return clampf(t / attack.recovery, 0.0, 1.0) if attack.recovery > 0.0 else 1.0
	return 0.0


func _physics_process(delta: float) -> void:
	if phase == Phase.IDLE or attack == null:
		return
	elapsed += delta

	var new_phase: Phase
	if elapsed < attack.startup:
		new_phase = Phase.STARTUP
	elif elapsed < attack.startup + attack.active:
		new_phase = Phase.ACTIVE
	elif elapsed < attack.total_time():
		new_phase = Phase.RECOVERY
	else:
		new_phase = Phase.IDLE

	if new_phase != phase:
		phase = new_phase
		monitoring = phase == Phase.ACTIVE
		if phase == Phase.IDLE:
			cancel()
			phase_changed.emit(Phase.IDLE)
			return
		phase_changed.emit(phase)

	if phase == Phase.ACTIVE:
		_update_hitboxes()
		_scan_hits()

	if CombatDebug.enabled:
		queue_redraw()


func _update_hitboxes() -> void:
	var t := active_progress()
	for i in _shape_nodes.size():
		var hb := attack.hitboxes[i]
		var cs := _shape_nodes[i]
		var on := t >= hb.t_start and t <= hb.t_end
		cs.disabled = not on
		if on:
			var pose := hb.pose_at(_local_t(hb, t))
			cs.position = pose.origin
			cs.rotation = pose.get_rotation()


func _local_t(hb: AttackHitbox, t_active: float) -> float:
	var span := hb.t_end - hb.t_start
	if span <= 0.0:
		return 0.0
	return (t_active - hb.t_start) / span


func _scan_hits() -> void:


	var new_hits: Array[Area2D] = []
	for area in get_overlapping_areas():
		if not area.is_in_group(target_group):
			continue
		var target := area.owner if area.owner else area
		if _hit_owners.has(target):
			if attack.rehit_interval <= 0.0 \
					or elapsed - _hit_owners[target] < attack.rehit_interval:
				continue
		_hit_owners[target] = elapsed
		new_hits.append(area)
	for area in new_hits:
		if phase != Phase.ACTIVE:
			break
		hit_landed.emit(area.owner if area.owner else area, area)


func _draw() -> void:
	if not CombatDebug.enabled or attack == null or phase == Phase.IDLE:
		return
	var t := active_progress()
	for hb in attack.hitboxes:
		match phase:
			Phase.STARTUP:

				var pulse := 0.55 + 0.35 * sin(elapsed * 25.0)
				CombatDebug.draw_shape(self, hb.shape, hb.pose_at(0.0),
					Color(1.0, 0.6, 0.1, 0.10), Color(1.0, 0.6, 0.1, pulse))
			Phase.ACTIVE:
				if t < hb.t_start:
					CombatDebug.draw_shape(self, hb.shape, hb.pose_at(0.0),
						Color(1.0, 0.6, 0.1, 0.08), Color(1.0, 0.6, 0.1, 0.5))
				elif t <= hb.t_end:
					CombatDebug.draw_shape(self, hb.shape, hb.pose_at(_local_t(hb, t)),
						Color(1.0, 0.1, 0.15, 0.40), Color(1.0, 0.2, 0.2, 1.0))
			Phase.RECOVERY:
				CombatDebug.draw_shape(self, hb.shape, hb.pose_at(1.0),
					Color(0.6, 0.6, 0.6, 0.06), Color(0.6, 0.6, 0.6, 0.4))
