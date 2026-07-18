extends Node



func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_hitboxes"):
		CombatDebug.enabled = not CombatDebug.enabled
