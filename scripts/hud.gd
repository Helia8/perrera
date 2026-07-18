extends CanvasLayer

const MASK_SIZE := Vector2(30, 30)
const MASK_GAP := 8.0
const COLOR_FULL := Color(0.95, 0.95, 1.0)
const COLOR_EMPTY := Color(0.25, 0.25, 0.3)

var masks: Array[ColorRect] = []


func _ready() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.health_changed.connect(_on_health_changed)


func _on_health_changed(hp: int, max_hp: int) -> void:
	while masks.size() < max_hp:
		var rect := ColorRect.new()
		rect.size = MASK_SIZE
		rect.position = Vector2(60.0 + masks.size() * (MASK_SIZE.x + MASK_GAP), 60.0)
		add_child(rect)
		masks.append(rect)
	for i in masks.size():
		masks[i].color = COLOR_FULL if i < hp else COLOR_EMPTY
