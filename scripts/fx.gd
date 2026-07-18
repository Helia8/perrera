class_name FX





const GRAVITY := Vector2(0, 500)

static func burst(host: Node, global_pos: Vector2, color: Color,
		count := 12, direction := Vector2.UP, spread_deg := 180.0,
		speed := 240.0, lifetime := 0.45, size := 4.0) -> void:
	var tree := host.get_tree()
	if tree == null:
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = count
	p.lifetime = lifetime
	p.explosiveness = 1.0
	p.direction = direction
	p.spread = spread_deg / 2.0
	p.gravity = GRAVITY
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color.r, color.g, color.b, 1.0))
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	p.z_index = 90
	p.position = global_pos
	p.emitting = true
	p.finished.connect(p.queue_free)
	tree.root.add_child.call_deferred(p)




static func parry_spark(host: Node, pos: Vector2, toward: Vector2) -> void:
	burst(host, pos, Color(1.0, 0.9, 0.25), 16, toward, 90.0, 340.0, 0.4, 4.0)


static func hit_burst(host: Node, pos: Vector2, away: Vector2) -> void:
	burst(host, pos, Color(1.0, 0.25, 0.2), 16, away, 130.0, 280.0, 0.5, 4.0)


static func grapple_kick(host: Node, pos: Vector2, opposite: Vector2) -> void:
	burst(host, pos, Color(0.55, 0.38, 0.2), 10, opposite, 70.0, 200.0, 0.45, 3.5)
