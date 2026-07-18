class_name AttackData
extends Resource



@export var attack_name := "attack"
@export var damage := 1

@export_group("Phases (seconds)")
@export var startup := 0.4
@export var active := 0.2
@export var recovery := 0.5



@export var rehit_interval := 0.0

@export_group("Hitboxes")
@export var hitboxes: Array[AttackHitbox] = []


func total_time() -> float:
	return startup + active + recovery
