extends "res://scripts/character_base.gd"

@export var vertical_speed := 230.0

func _init() -> void:
	movement_type = "Air"

func _physics_process(_delta: float) -> void:
	velocity.x = horizontal_velocity()
	velocity.y = Input.get_axis("move_up", "move_down") * vertical_speed
	set_crouched(false)
	move_and_slide()

