class_name Projectile
extends Area2D




const SPEED := 380.0
const DEFLECT_SPEED_MULT := 1.3
const LIFETIME := 5.0

var velocity := Vector2.ZERO
var deflected := false
var life := LIFETIME

@onready var rect: ColorRect = $Rect
@onready var shape: CollisionShape2D = $CollisionShape2D


func setup(dir: Vector2) -> void:
	velocity = dir.normalized() * SPEED


func _physics_process(delta: float) -> void:
	life -= delta
	global_position += velocity * delta
	rotation += 9.0 * delta

	if life <= 0.0:
		queue_free()
		return

	if deflected:
		for body in get_overlapping_bodies():
			if body.has_method("stun_from"):
				if body.has_method("register_parry"):
					body.register_parry()
				body.stun_from(global_position)
				queue_free()
				return
	else:
		for area in get_overlapping_areas():
			if not area.is_in_group("player_hurtbox"):
				continue
			var result: String = area.owner.receive_attack(self, 1)
			if result == "parried":
				_deflect()
			elif result == "hit":
				queue_free()
				return
			break

	if CombatDebug.enabled:
		queue_redraw()


func _deflect() -> void:
	deflected = true
	velocity = -velocity * DEFLECT_SPEED_MULT
	life = LIFETIME
	rect.color = Color(0.35, 0.9, 1.0)
	set_deferred("collision_mask", 4)


func _draw() -> void:
	if not CombatDebug.enabled or shape == null:
		return
	var c := Color(0.3, 0.9, 1.0, 1.0) if deflected else Color(1.0, 0.2, 0.2, 1.0)
	CombatDebug.draw_shape(self, shape.shape, Transform2D(),
		Color(c.r, c.g, c.b, 0.25), c)
