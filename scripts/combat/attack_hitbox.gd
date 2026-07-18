class_name AttackHitbox
extends Resource









enum Motion { STATIC, LINEAR, ARC }

@export var shape: Shape2D
@export_range(0.0, 1.0) var t_start := 0.0
@export_range(0.0, 1.0) var t_end := 1.0
@export var motion: Motion = Motion.STATIC
@export var position_start := Vector2.ZERO
@export var position_end := Vector2.ZERO
@export var rotation_start_deg := 0.0
@export var rotation_end_deg := 0.0
@export var arc_center := Vector2.ZERO

@export var easing := 1.0


func pose_at(t: float) -> Transform2D:

	t = clampf(t, 0.0, 1.0)
	if easing != 1.0:
		t = ease(t, easing)
	var rot_deg := lerpf(rotation_start_deg, rotation_end_deg, t)
	var pos := position_start
	match motion:
		Motion.STATIC:
			rot_deg = rotation_start_deg
		Motion.LINEAR:
			pos = position_start.lerp(position_end, t)
		Motion.ARC:
			var swept := deg_to_rad(rot_deg - rotation_start_deg)
			pos = arc_center + (position_start - arc_center).rotated(swept)
	return Transform2D(deg_to_rad(rot_deg), pos)
