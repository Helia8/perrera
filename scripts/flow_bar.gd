extends Node2D






const WIDTH := 70.0
const HEIGHT := 7.0
const Y_OFFSET := -62.0

const COLOR_ASC := Color(0.3, 0.55, 1.0)
const COLOR_DESC := Color(1.0, 0.55, 0.15)
const COLOR_RESTED := Color(0.25, 0.25, 0.3)

var enemy: Node


func _ready() -> void:
	enemy = get_parent()
	z_index = 95


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var pattern: Array = enemy.flow_pattern
	if pattern.is_empty():
		return
	var flow: int = enemy.flow
	var rested: bool = enemy.state == enemy.State.RESTED
	var origin := Vector2(-WIDTH / 2.0, Y_OFFSET)
	var seg_w := WIDTH / pattern.size()

	draw_rect(Rect2(origin - Vector2(1, 1), Vector2(WIDTH + 2, HEIGHT + 2)),
		Color(0, 0, 0, 0.55), true)

	for i in pattern.size():
		var c: Color = COLOR_ASC if pattern[i] == "A" else COLOR_DESC
		if rested:
			c = COLOR_RESTED
		elif i >= flow:
			c = Color(c.r, c.g, c.b, 0.3)
		draw_rect(Rect2(origin + Vector2(i * seg_w, 0), Vector2(seg_w - 0.5, HEIGHT)), c, true)

	if rested:
		return


	var cur: int = clampi(flow, 0, pattern.size() - 1)
	var cur_color: Color = COLOR_ASC if pattern[cur] == "A" else COLOR_DESC
	draw_rect(Rect2(origin + Vector2(cur * seg_w, -3), Vector2(seg_w - 0.5, 2)), cur_color, true)




	if enemy.guard_open:
		var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 90.0)
		draw_rect(Rect2(origin - Vector2(2, 2), Vector2(WIDTH + 4, HEIGHT + 4)),
			Color(cur_color.r, cur_color.g, cur_color.b, pulse), false, 2.0)
	else:
		draw_rect(Rect2(origin - Vector2(2, 2), Vector2(WIDTH + 4, HEIGHT + 4)),
			Color(cur_color.r, cur_color.g, cur_color.b, 0.9), false, 2.0)

		draw_rect(Rect2(origin, Vector2(WIDTH, HEIGHT)), Color(1, 1, 1, 0.25), true)
