class_name AttackLibrary












static func enemy_slash() -> AttackData:
	var shaft := CapsuleShape2D.new()
	shaft.radius = 6.0
	shaft.height = 42.0

	var shaft_swing := AttackHitbox.new()
	shaft_swing.shape = shaft
	shaft_swing.motion = AttackHitbox.Motion.ARC
	shaft_swing.arc_center = Vector2.ZERO


	shaft_swing.position_start = Vector2(30, 0).rotated(deg_to_rad(-135.0))
	shaft_swing.rotation_start_deg = -225.0
	shaft_swing.rotation_end_deg = -30.0

	var head := CircleShape2D.new()
	head.radius = 14.0

	var head_swing := AttackHitbox.new()
	head_swing.shape = head
	head_swing.motion = AttackHitbox.Motion.ARC
	head_swing.arc_center = Vector2.ZERO
	head_swing.position_start = Vector2(56, 0).rotated(deg_to_rad(-135.0))
	head_swing.rotation_start_deg = -225.0
	head_swing.rotation_end_deg = -30.0

	var a := AttackData.new()
	a.attack_name = "mace_smash"
	a.damage = 1
	a.startup = 0.7
	a.active = 0.25
	a.recovery = 0.9
	a.hitboxes = [shaft_swing, head_swing]
	return a




static func enemy_air_slash() -> AttackData:
	var shaft := CapsuleShape2D.new()
	shaft.radius = 7.0
	shaft.height = 48.0

	var shaft_swing := AttackHitbox.new()
	shaft_swing.shape = shaft
	shaft_swing.motion = AttackHitbox.Motion.ARC
	shaft_swing.arc_center = Vector2.ZERO

	shaft_swing.position_start = Vector2(34, 0).rotated(deg_to_rad(-170.0))
	shaft_swing.rotation_start_deg = -260.0
	shaft_swing.rotation_end_deg = -60.0

	var head := CircleShape2D.new()
	head.radius = 15.0

	var head_swing := AttackHitbox.new()
	head_swing.shape = head
	head_swing.motion = AttackHitbox.Motion.ARC
	head_swing.arc_center = Vector2.ZERO
	head_swing.position_start = Vector2(60, 0).rotated(deg_to_rad(-170.0))
	head_swing.rotation_start_deg = -260.0
	head_swing.rotation_end_deg = -60.0

	var a := AttackData.new()
	a.attack_name = "air_smash"
	a.damage = 1
	a.startup = 0.5
	a.active = 0.3
	a.recovery = 0.5
	a.hitboxes = [shaft_swing, head_swing]
	return a





const SPIN_REVOLUTIONS := 3

static func enemy_spin() -> AttackData:
	var start_deg := 30.0

	var shaft := CapsuleShape2D.new()
	shaft.radius = 6.0
	shaft.height = 42.0

	var shaft_spin := AttackHitbox.new()
	shaft_spin.shape = shaft
	shaft_spin.motion = AttackHitbox.Motion.ARC
	shaft_spin.arc_center = Vector2.ZERO
	shaft_spin.position_start = Vector2(30, 0).rotated(deg_to_rad(start_deg))
	shaft_spin.rotation_start_deg = start_deg - 90.0
	shaft_spin.rotation_end_deg = start_deg - 90.0 + 360.0 * SPIN_REVOLUTIONS

	var head := CircleShape2D.new()
	head.radius = 14.0

	var head_spin := AttackHitbox.new()
	head_spin.shape = head
	head_spin.motion = AttackHitbox.Motion.ARC
	head_spin.arc_center = Vector2.ZERO
	head_spin.position_start = Vector2(56, 0).rotated(deg_to_rad(start_deg))
	head_spin.rotation_start_deg = start_deg - 90.0
	head_spin.rotation_end_deg = start_deg - 90.0 + 360.0 * SPIN_REVOLUTIONS

	var a := AttackData.new()
	a.attack_name = "mace_spin"
	a.damage = 1
	a.startup = 0.8
	a.active = 1.8
	a.recovery = 0.8
	a.rehit_interval = 0.5
	a.hitboxes = [shaft_spin, head_spin]
	return a
