extends "res://scripts/character_base.gd"

@export var jump_speed := 390.0
@export var gravity := 980.0

func _init() -> void:
	movement_type = "Ground"

func _physics_process(delta: float) -> void:
	velocity.x = horizontal_velocity()
	if is_on_floor():
		if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("move_up"):
			velocity.y = -jump_speed
		else:
			velocity.y = 0.0
	else:
		velocity.y += gravity * delta
	set_crouched(is_on_floor() and Input.is_action_pressed("move_down"))
	move_and_slide()

